package com.proyecto.servicios.client;

import com.proyecto.servicios.entity.gestopago.BitacoraGestoPago;
import com.proyecto.servicios.repositorys.gestopago.BitacoraGestoPagoRepository;
import jakarta.annotation.PostConstruct;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.stream.Collectors;

@Slf4j
@Component
public class GestoPagoApiHttp implements GestoPagoApi {

    private static final String AUTENTICAR = "/sistema/app/jwt-gp/authenticate/";
    private static final String FORM = "application/x-www-form-urlencoded";
    private static final int MAX_TEXTO_BITACORA = 20000;

    private final CifradorGestoPago cifrador;
    private final BitacoraGestoPagoRepository bitacora;
    private final HttpClient http;

    @Value("${gestopago.auth.url}")
    private String url;

    @Value("${gestopago.api-key:}")
    private String apiKey;

    @Value("${gestopago.auth.id-distribuidor}")
    private Integer idDistribuidor;

    @Value("${gestopago.auth.codigo-dispositivo}")
    private String codigoDispositivo;

    @Value("${gestopago.auth.password}")
    private String password;

    /** GestoPago se da por vencido a los 62 s; se espera un poco más para recibir su código 82. */
    @Value("${gestopago.tiempo-espera-segundos:65}")
    private long tiempoEsperaSegundos;

    public GestoPagoApiHttp(CifradorGestoPago cifrador, BitacoraGestoPagoRepository bitacora) {
        this.cifrador = cifrador;
        this.bitacora = bitacora;
        this.http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build();
    }

    /** El token y los datos del pago solo viajan por canal cifrado. */
    @PostConstruct
    void validarTransporteSeguro() {
        if (apiKey == null || apiKey.isBlank()) {
            log.warn("GestoPago: falta GESTOPAGO_API_KEY (cabecera X-API-Key); el proveedor rechazará las peticiones");
        }
        boolean local = url.startsWith("http://localhost") || url.startsWith("http://127.0.0.1");
        if (!url.startsWith("https://") && !local) {
            throw new IllegalStateException("La URL de GestoPago debe usar https");
        }
    }

    @Override
    public RespuestaHttp autenticar() {
        Map<String, String> campos = new LinkedHashMap<>();
        campos.put("codigoDispositivo", codigoDispositivo);
        campos.put("idDistribuidor", String.valueOf(idDistribuidor));
        campos.put("password", password);
        // En la bitácora nunca va la contraseña ni el token
        String peticionBitacora = "idDistribuidor=" + idDistribuidor + "&codigoDispositivo=" + codigoDispositivo;
        RespuestaHttp respuesta = enviar("authenticate", AUTENTICAR, null, formulario(campos), peticionBitacora, null);
        return respuesta;
    }

    @Override
    public RespuestaHttp enviarCifrado(String ruta, String token, String jsonPlano, Integer pagoId) {
        Map<String, String> campos = new LinkedHashMap<>();
        campos.put("random", String.valueOf(System.currentTimeMillis()));
        campos.put("signed", cifrador.cifrar(jsonPlano));
        String operacion = ruta.substring(ruta.lastIndexOf('/') + 1).replace(".do", "");
        return enviar(operacion, ruta, token, formulario(campos), jsonPlano, pagoId);
    }

    private RespuestaHttp enviar(String operacion, String ruta, String token, String cuerpo,
                                 String peticionBitacora, Integer pagoId) {
        HttpRequest.Builder peticion = HttpRequest.newBuilder(URI.create(url + ruta))
                .timeout(Duration.ofSeconds(tiempoEsperaSegundos))
                .header("Content-Type", FORM)
                .POST(HttpRequest.BodyPublishers.ofString(cuerpo));
        if (apiKey != null && !apiKey.isBlank()) {
            peticion.header("X-API-Key", apiKey);
        }
        if (token != null) {
            peticion.header("Authorization", "Bearer " + token);
        }

        long inicio = System.currentTimeMillis();
        try {
            HttpResponse<String> respuesta = http.send(peticion.build(), HttpResponse.BodyHandlers.ofString());
            String cuerpoRespuesta = respuesta.body();
            String respuestaBitacora = "authenticate".equals(operacion) ? sinToken(cuerpoRespuesta) : cuerpoRespuesta;
            registrar(operacion, pagoId, respuesta.statusCode(), peticionBitacora, respuestaBitacora, inicio);
            log.info("GestoPago {} respondió HTTP {}, pago={}", operacion, respuesta.statusCode(), pagoId);
            return new RespuestaHttp(respuesta.statusCode(), cuerpoRespuesta);
        } catch (IOException e) {
            registrar(operacion, pagoId, null, peticionBitacora, "SIN_RESPUESTA: " + e.getClass().getSimpleName(), inicio);
            log.error("GestoPago {} no respondió ({}), pago={}", operacion, e.getClass().getSimpleName(), pagoId);
            throw new SinRespuestaException("GestoPago no respondió", e);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            registrar(operacion, pagoId, null, peticionBitacora, "INTERRUMPIDA", inicio);
            throw new SinRespuestaException("Llamada a GestoPago interrumpida", e);
        }
    }

    private void registrar(String operacion, Integer pagoId, Integer status, String peticion, String respuesta,
                           long inicio) {
        try {
            BitacoraGestoPago registro = new BitacoraGestoPago();
            registro.setOperacion(operacion);
            registro.setPagoId(pagoId);
            registro.setHttpStatus(status);
            registro.setPeticion(recortar(peticion));
            registro.setRespuesta(recortar(respuesta));
            registro.setDuracionMs(System.currentTimeMillis() - inicio);
            bitacora.save(registro);
        } catch (Exception e) {
            // La bitácora nunca debe tumbar un pago
            log.error("No se pudo guardar la bitácora de GestoPago ({})", e.getClass().getSimpleName());
        }
    }

    private static String sinToken(String cuerpo) {
        return cuerpo == null ? null : cuerpo.replaceAll("\"token\"\\s*:\\s*\"[^\"]*\"", "\"token\":\"***\"");
    }

    private static String recortar(String texto) {
        return texto == null || texto.length() <= MAX_TEXTO_BITACORA ? texto : texto.substring(0, MAX_TEXTO_BITACORA);
    }

    private static String formulario(Map<String, String> campos) {
        return campos.entrySet().stream()
                .map(e -> URLEncoder.encode(e.getKey(), StandardCharsets.UTF_8) + "="
                        + URLEncoder.encode(e.getValue() == null ? "" : e.getValue(), StandardCharsets.UTF_8))
                .collect(Collectors.joining("&"));
    }
}
