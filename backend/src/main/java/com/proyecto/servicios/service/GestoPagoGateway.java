package com.proyecto.servicios.service;

import com.proyecto.servicios.entity.onboarding.Pago;
import com.proyecto.servicios.entity.onboarding.ProductoPago;
import com.proyecto.servicios.model.gestopago.ResultadoGestoPago;

import java.math.BigDecimal;

/**
 * Única puerta hacia GestoPago. Traduce todo lo que puede pasar en la red
 * (éxito, rechazo, timeout, errores 4xx/5xx) a un ResultadoGestoPago, para que el
 * resto del sistema decida con una regla simple y no con excepciones de HTTP.
 */
public interface GestoPagoGateway {

    /** Envía el pago (sendTx) con el payload guardado en el pago. Nunca lanza excepción ni reintenta el envío. */
    ResultadoGestoPago enviarPago(Pago pago, ProductoPago producto);

    /** Pregunta al proveedor qué pasó con un pago ya enviado (confirmTx, mismos datos). Nunca lanza excepción. */
    ResultadoGestoPago consultarPago(Pago pago);

    /**
     * Verifica una referencia con el proveedor (verifyReference) usando el producto de consulta.
     * Lanza NegocioException si el proveedor no está disponible.
     */
    VerificacionReferencia verificarReferencia(int idServicio, int idProductoConsulta, String referencia);

    /** Resultado de verifyReference. saldo &gt; 0 es adeudo, 0 al corriente, &lt; 0 saldo a favor. */
    record VerificacionReferencia(boolean valida, String codigo, String mensaje, BigDecimal saldo) {
    }
}
