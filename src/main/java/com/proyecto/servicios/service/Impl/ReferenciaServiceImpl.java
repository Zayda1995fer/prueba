package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.entity.onboarding.ProductoPago;
import com.proyecto.servicios.model.onboarding.ReferenciaValidacionRequest;
import com.proyecto.servicios.model.onboarding.ReferenciaValidacionResponse;
import com.proyecto.servicios.service.GestoPagoGateway;
import com.proyecto.servicios.service.GestoPagoGateway.VerificacionReferencia;
import com.proyecto.servicios.service.ReferenciaService;
import com.proyecto.servicios.validation.ValidadorPago;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Paso previo obligatorio al pago. El formato lo revisan las anotaciones del request y el
 * validador del catálogo; si el servicio tiene producto de consulta (tipoFront 4) se pregunta a
 * GestoPago con verifyReference. Una validación exitosa vale unos minutos y solo para ese
 * cliente, producto y destino: así el pago no puede saltarse este paso.
 */
@Slf4j
@Service
public class ReferenciaServiceImpl implements ReferenciaService {

    private final ValidadorPago validador;
    private final GestoPagoGateway gateway;
    private final Map<String, Instant> validadas = new ConcurrentHashMap<>();
    private final Clock reloj;

    @Value("${app.pagos.referencia.vigencia-minutos:15}")
    private int vigenciaMinutos = 15;

    @Autowired
    public ReferenciaServiceImpl(ValidadorPago validador, GestoPagoGateway gateway) {
        this(validador, gateway, Clock.systemUTC());
    }

    ReferenciaServiceImpl(ValidadorPago validador, GestoPagoGateway gateway, Clock reloj) {
        this.validador = validador;
        this.gateway = gateway;
        this.reloj = reloj;
    }

    @Override
    public ReferenciaValidacionResponse validar(ReferenciaValidacionRequest request, Integer clienteAutenticado) {
        ProductoPago producto = validador.validarProductoYDestino(request.getIdServicio(), request.getIdProducto(),
                request.getTelefono(), request.getReferencia());
        String destino = request.getTelefono() != null ? String.valueOf(request.getTelefono())
                : request.getReferencia() != null ? request.getReferencia() : ValidadorPago.SIN_DESTINO;

        ReferenciaValidacionResponse response = new ReferenciaValidacionResponse();
        response.setIdServicio(producto.getIdServicio());
        response.setIdProducto(producto.getIdProducto());
        response.setServicio(producto.getServicio());
        response.setProducto(producto.getNombre());
        response.setTipoDestino(producto.getTipoDestino());
        response.setDestino(destino);

        if (producto.getIdProductoConsulta() != null && request.getReferencia() != null) {
            VerificacionReferencia verificacion = gateway.verificarReferencia(
                    producto.getIdServicio(), producto.getIdProductoConsulta(), request.getReferencia());
            response.setVerificadaConProveedor(true);
            response.setValida(verificacion.valida());
            response.setCodigoProveedor(verificacion.codigo());
            response.setSaldoPendiente(verificacion.saldo());
            response.setMensaje(verificacion.valida()
                    ? textoONulo(verificacion.mensaje(), "Referencia válida")
                    : textoONulo(verificacion.mensaje(), "La referencia no es válida para este servicio"));
            log.info("Referencia verificada con GestoPago, servicio={}, valida={}", producto.getIdServicio(),
                    verificacion.valida());
        } else {
            response.setVerificadaConProveedor(false);
            response.setValida(true);
            response.setMensaje(ProductoPago.DESTINO_TELEFONO.equals(producto.getTipoDestino())
                    ? "Número de teléfono con formato válido"
                    : "Referencia con formato válido. Este servicio no permite consultarla antes del pago");
        }

        if (response.isValida()) {
            validadas.put(llave(clienteAutenticado, producto.getIdProducto(), destino),
                    reloj.instant().plusSeconds(vigenciaMinutos * 60L));
            response.setVigenciaMinutos(vigenciaMinutos);
        }
        return response;
    }

    @Override
    public boolean estaValidada(Integer clienteId, Integer idProducto, String destino) {
        Instant hasta = validadas.get(llave(clienteId, idProducto, destino));
        if (hasta == null) {
            return false;
        }
        if (reloj.instant().isAfter(hasta)) {
            validadas.remove(llave(clienteId, idProducto, destino));
            return false;
        }
        return true;
    }

    private static String llave(Integer clienteId, Integer idProducto, String destino) {
        return clienteId + "|" + idProducto + "|" + destino;
    }

    private static String textoONulo(String texto, String porDefecto) {
        return texto == null || texto.isBlank() ? porDefecto : texto;
    }
}
