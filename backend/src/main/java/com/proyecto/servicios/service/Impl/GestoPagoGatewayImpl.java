package com.proyecto.servicios.service.Impl;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.proyecto.servicios.client.ConfiguracionGestoPagoException;
import com.proyecto.servicios.client.GestoPagoApi;
import com.proyecto.servicios.client.GestoPagoApi.RespuestaHttp;
import com.proyecto.servicios.client.LectorXmlGestoPago;
import com.proyecto.servicios.entity.gestopago.GestoPagoToken;
import com.proyecto.servicios.entity.onboarding.Pago;
import com.proyecto.servicios.entity.onboarding.ProductoPago;
import com.proyecto.servicios.exception.CatalogoError;
import com.proyecto.servicios.exception.NegocioException;
import com.proyecto.servicios.model.gestopago.RespuestaGestoPago;
import com.proyecto.servicios.model.gestopago.ResultadoGestoPago;
import com.proyecto.servicios.service.GestoPagoGateway;
import com.proyecto.servicios.service.GestoPagoTokenService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;

/**
 * Reglas para interpretar a GestoPago (según su especificación):
 *  - sendTx: CODIGO "01" = aplicado. "82" = el proveedor agotó su tiempo y no sabe si se registró
 *    (INDETERMINADO: se confirma después con confirmTx). Cualquier otro código = rechazo definitivo.
 *  - confirmTx: "01" o "06 ... aplicada exitosamente" = aplicado; "70" = no aplicado; lo demás, sin decidir.
 *  - Timeout, corte de red, 5xx o respuesta ilegible = INDETERMINADO: puede que sí se haya aplicado.
 *  - 403 / token EXPIRED: se renueva el token y se reintenta una vez (el proveedor no procesó nada).
 * El token NUNCA se registra en logs.
 */
@Slf4j
@Service
public class GestoPagoGatewayImpl implements GestoPagoGateway {

    static final String CODIGO_EXITO = "01";
    static final String CODIGO_TIMEOUT_PROVEEDOR = "82";
    static final String CODIGO_YA_APLICADA = "06";
    static final String CODIGO_NO_APLICADA = "70";
    private static final String CODIGO_SIN_TOKEN = "SIN_TOKEN";
    private static final String PREFIJO_HTTP = "HTTP_";
    private static final ObjectMapper JSON = new ObjectMapper();

    private final GestoPagoApi api;
    private final GestoPagoTokenService tokenService;

    @Value("${gestopago.auth.id-distribuidor}")
    private Integer idDistribuidor;

    @Value("${gestopago.auth.codigo-dispositivo}")
    private String codigoDispositivo;

    public GestoPagoGatewayImpl(GestoPagoApi api, GestoPagoTokenService tokenService) {
        this.api = api;
        this.tokenService = tokenService;
    }

    // ------------------------------------------------------------------
    // Operaciones
    // ------------------------------------------------------------------

    @Override
    public ResultadoGestoPago enviarPago(Pago pago, ProductoPago producto) {
        log.info("Enviando pago a GestoPago, pago={}, producto={}", pago.getId(), producto.getIdProducto());
        Function<String, RespuestaHttp> llamada =
                token -> api.enviarCifrado(GestoPagoApi.SEND_TX, token, pago.getPayloadTx(), pago.getId());
        return llamar(pago.getId(), llamada, this::interpretarEnvio, false);
    }

    @Override
    public ResultadoGestoPago consultarPago(Pago pago) {
        log.info("Confirmando pago en GestoPago, pago={}", pago.getId());
        // confirmTx debe llevar exactamente los mismos parámetros que el sendTx
        Function<String, RespuestaHttp> llamada =
                token -> api.enviarCifrado(GestoPagoApi.CONFIRM_TX, token, pago.getPayloadTx(), pago.getId());
        return llamar(pago.getId(), llamada, this::interpretarConfirmacion, true);
    }

    @Override
    public VerificacionReferencia verificarReferencia(int idServicio, int idProductoConsulta, String referencia) {
        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("idProducto", idProductoConsulta);
        payload.put("idServicio", idServicio);
        payload.put("referencia", referencia);
        String json = aJson(payload);

        Function<String, RespuestaHttp> llamada =
                token -> api.enviarCifrado(GestoPagoApi.VERIFY_REFERENCE, token, json, null);
        RespuestaHttp http;
        try {
            http = conToken(llamada).orElseThrow(() -> new NegocioException(CatalogoError.GESTOPAGO_SIN_TOKEN));
        } catch (GestoPagoApi.SinRespuestaException | ConfiguracionGestoPagoException e) {
            throw new NegocioException(CatalogoError.GESTOPAGO_NO_DISPONIBLE);
        }
        if (http.status() < 200 || http.status() >= 300) {
            log.error("verifyReference respondió HTTP {}", http.status());
            throw new NegocioException(CatalogoError.GESTOPAGO_NO_DISPONIBLE);
        }
        RespuestaGestoPago respuesta = LectorXmlGestoPago.leer(http.cuerpo())
                .orElseThrow(() -> new NegocioException(CatalogoError.GESTOPAGO_NO_DISPONIBLE));
        if (ipNoAutorizada(respuesta)) {
            log.error("GestoPago rechazó la IP del servidor en verifyReference");
            throw new NegocioException(CatalogoError.GESTOPAGO_IP_NO_AUTORIZADA);
        }
        boolean valida = CODIGO_EXITO.equals(respuesta.getCodigo());
        return new VerificacionReferencia(valida, respuesta.getCodigo(), respuesta.getTexto(), decimal(respuesta.getSaldo()));
    }

    // ------------------------------------------------------------------
    // Llamada, token y errores de red
    // ------------------------------------------------------------------

    private ResultadoGestoPago llamar(Integer pagoId, Function<String, RespuestaHttp> llamada,
                                      Function<RespuestaHttp, ResultadoGestoPago> interprete, boolean esConsulta) {
        try {
            Optional<RespuestaHttp> respuesta = conToken(llamada);
            if (respuesta.isEmpty()) {
                // No salió nada hacia el proveedor: es seguro devolver el saldo
                log.error("Sin token de GestoPago, no se pudo atender el pago={}", pagoId);
                return esConsulta ? ResultadoGestoPago.indeterminado(CODIGO_SIN_TOKEN)
                        : ResultadoGestoPago.rechazado(CODIGO_SIN_TOKEN, CatalogoError.GESTOPAGO_SIN_TOKEN);
            }
            return clasificar(pagoId, respuesta.get(), interprete, esConsulta);
        } catch (GestoPagoApi.SinRespuestaException e) {
            log.error("Sin respuesta de GestoPago, pago={}: resultado desconocido", pagoId);
            return ResultadoGestoPago.indeterminado("SIN_RESPUESTA");
        } catch (ConfiguracionGestoPagoException e) {
            // Error de configuración del servidor: no salió nada hacia el proveedor, es seguro devolver el saldo
            log.error("Pago={} no enviado: faltan las claves de GestoPago en el servidor", pagoId);
            return esConsulta ? ResultadoGestoPago.indeterminado("CONFIGURACION")
                    : ResultadoGestoPago.rechazado("CONFIGURACION", CatalogoError.GESTOPAGO_NO_DISPONIBLE);
        } catch (RuntimeException e) {
            log.error("Resultado desconocido del proveedor, pago={}, error={}", pagoId, e.getClass().getSimpleName());
            return ResultadoGestoPago.indeterminado("ERROR_" + e.getClass().getSimpleName());
        }
    }

    /** Hace la llamada con el token guardado; si el proveedor lo rechaza, lo renueva y reintenta una vez. */
    private Optional<RespuestaHttp> conToken(Function<String, RespuestaHttp> llamada) {
        Optional<String> token = obtenerToken(false);
        if (token.isEmpty()) {
            return Optional.empty();
        }
        RespuestaHttp respuesta = llamada.apply(token.get());
        if (tokenRechazado(respuesta)) {
            log.warn("GestoPago rechazó el token (HTTP {}), se renueva y se reintenta una vez", respuesta.status());
            Optional<String> nuevo = obtenerToken(true);
            if (nuevo.isEmpty()) {
                return Optional.empty();
            }
            respuesta = llamada.apply(nuevo.get());
        }
        return Optional.of(respuesta);
    }

    private static boolean tokenRechazado(RespuestaHttp respuesta) {
        String cuerpo = respuesta.cuerpo() == null ? "" : respuesta.cuerpo();
        return respuesta.status() == 401 || respuesta.status() == 403 || cuerpo.contains("\"EXPIRED\"");
    }

    /**
     * Un 4xx (salvo 408 y 409) significa que el proveedor rechazó la petición sin procesarla.
     * 5xx, 408, 409 o una respuesta que no se entiende dejan la duda de si el pago se aplicó.
     */
    private ResultadoGestoPago clasificar(Integer pagoId, RespuestaHttp respuesta,
                                          Function<RespuestaHttp, ResultadoGestoPago> interprete, boolean esConsulta) {
        int status = respuesta.status();
        if (status >= 200 && status < 300) {
            return interprete.apply(respuesta);
        }
        String codigo = PREFIJO_HTTP + status;
        if (esConsulta) {
            log.error("La consulta del pago={} no fue concluyente, estado={}", pagoId, codigo);
            return ResultadoGestoPago.indeterminado(codigo);
        }
        if (tokenRechazado(respuesta)) {
            return ResultadoGestoPago.rechazado(codigo, CatalogoError.GESTOPAGO_SIN_TOKEN);
        }
        if (status == 429) {
            log.warn("GestoPago limitó la solicitud (429), pago={}", pagoId);
            return ResultadoGestoPago.rechazado(codigo, CatalogoError.GESTOPAGO_NO_DISPONIBLE);
        }
        if (status >= 400 && status < 500 && status != 408 && status != 409) {
            log.error("GestoPago rechazó la solicitud, pago={}, HTTP {}", pagoId, status);
            return ResultadoGestoPago.rechazado(codigo, CatalogoError.PAGO_RECHAZADO);
        }
        log.error("Resultado incierto con GestoPago, pago={}, estado={}", pagoId, codigo);
        return ResultadoGestoPago.indeterminado(codigo);
    }

    // ------------------------------------------------------------------
    // Interpretación de las respuestas XML
    // ------------------------------------------------------------------

    private ResultadoGestoPago interpretarEnvio(RespuestaHttp http) {
        Optional<RespuestaGestoPago> leida = LectorXmlGestoPago.leer(http.cuerpo());
        if (leida.isEmpty() || leida.get().getCodigo() == null) {
            return ResultadoGestoPago.indeterminado("RESPUESTA_ILEGIBLE");
        }
        RespuestaGestoPago r = leida.get();
        if (CODIGO_EXITO.equals(r.getCodigo())) {
            return ResultadoGestoPago.exitoso(r.getCodigo(), r.getNumAutorizacion(), r.getIdTx(), r.getPin(), r.getTexto());
        }
        if (CODIGO_TIMEOUT_PROVEEDOR.equals(r.getCodigo())) {
            return ResultadoGestoPago.indeterminado(r.getCodigo(), r.getTexto());
        }
        if (ipNoAutorizada(r)) {
            // El proveedor ni siquiera procesó la venta: es seguro devolver el saldo
            log.error("GestoPago rechazó la IP del servidor en sendTx");
            return ResultadoGestoPago.rechazado(r.getCodigo(), CatalogoError.GESTOPAGO_IP_NO_AUTORIZADA);
        }
        return ResultadoGestoPago.rechazado(r.getCodigo(), CatalogoError.PAGO_RECHAZADO, r.getTexto());
    }

    private ResultadoGestoPago interpretarConfirmacion(RespuestaHttp http) {
        Optional<RespuestaGestoPago> leida = LectorXmlGestoPago.leer(http.cuerpo());
        if (leida.isEmpty() || leida.get().getCodigo() == null) {
            return ResultadoGestoPago.indeterminado("RESPUESTA_ILEGIBLE");
        }
        RespuestaGestoPago r = leida.get();
        String texto = r.getTexto() == null ? "" : r.getTexto().toLowerCase(Locale.ROOT);
        boolean noAplicada = CODIGO_NO_APLICADA.equals(r.getCodigo()) || texto.contains("no fue aplicada");
        if (noAplicada) {
            return ResultadoGestoPago.rechazado(r.getCodigo(), CatalogoError.PAGO_RECHAZADO, r.getTexto());
        }
        boolean aplicada = CODIGO_EXITO.equals(r.getCodigo())
                || (CODIGO_YA_APLICADA.equals(r.getCodigo()) && texto.contains("aplicada"));
        if (aplicada) {
            return ResultadoGestoPago.exitoso(r.getCodigo(), r.getNumAutorizacion(), r.getIdTx(), r.getPin(), r.getTexto());
        }
        // Código que no sabemos interpretar: no se arriesga dinero, se deja por conciliar
        return ResultadoGestoPago.indeterminado(r.getCodigo(), r.getTexto());
    }

    // ------------------------------------------------------------------
    // Apoyo
    // ------------------------------------------------------------------

    private Optional<String> obtenerToken(boolean renovarAntes) {
        if (renovarAntes) {
            tokenService.renovarToken();
        }
        Optional<GestoPagoToken> token = tokenService.obtenerTokenActivo(idDistribuidor, codigoDispositivo);
        if (token.isEmpty() && !renovarAntes) {
            tokenService.renovarToken();
            token = tokenService.obtenerTokenActivo(idDistribuidor, codigoDispositivo);
        }
        return token.map(GestoPagoToken::getToken).filter(t -> !t.isBlank());
    }

    /** GestoPago solo atiende IPs registradas; si no lo está responde un texto con "validIPS". */
    static boolean ipNoAutorizada(RespuestaGestoPago respuesta) {
        String texto = respuesta.getTexto();
        return texto != null && (texto.contains("validIPS") || texto.contains("isValid=false"));
    }

    private static BigDecimal decimal(String texto) {
        if (texto == null) {
            return null;
        }
        try {
            return new BigDecimal(texto.replace(",", "").trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }

    static String aJson(Map<String, Object> datos) {
        try {
            return JSON.writeValueAsString(datos);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("No se pudo armar el JSON para GestoPago", e);
        }
    }
}
