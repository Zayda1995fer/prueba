package com.proyecto.servicios.model.notificacion;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Datos de una operación de pago que se le muestran al cliente por correo.
 * La referencia ya viene enmascarada y no incluye el PIN ni el número completo de cuenta.
 */
public record ResumenOperacion(
        Estado estado,
        String correo,
        String nombreCliente,
        String servicio,
        String producto,
        String destinoEnmascarado,
        BigDecimal monto,
        BigDecimal comision,
        BigDecimal saldoActual,
        String terminacionCuenta,
        String folio,
        String ticket,
        String motivo,
        String idOperacion,
        LocalDateTime fecha) {

    public enum Estado {
        /** El proveedor confirmó el pago. */
        EXITOSO,
        /** El proveedor no aplicó el pago; el saldo se devolvió. */
        RECHAZADO,
        /** Aún no se sabe el resultado; el saldo queda retenido. */
        PENDIENTE,
        /** No se pudo confirmar y una persona lo revisará; el saldo queda retenido. */
        EN_REVISION
    }
}
