package com.proyecto.servicios.model.onboarding;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Resultado de un pago (también es cada renglón del historial). "destino" va enmascarado;
 * "referencia" completa solo se entrega al dueño del pago, que es quien está autenticado.
 */
@Getter
@Setter
@JsonInclude(JsonInclude.Include.NON_NULL)
public class PagoResponse {

    private String idSolicitud;
    /** EXITOSO, POR_CONCILIAR, RECHAZADO o REVISION_MANUAL */
    private String estatus;
    /** NUM_AUTORIZACION de GestoPago. */
    private String folioTransaccion;
    /** ID_TX (ticket) de GestoPago. */
    private String idTransaccionProveedor;
    private Integer idServicio;
    private Integer idProducto;
    private String servicio;
    private String categoria;
    private String logoUrl;
    private String producto;
    private BigDecimal monto;
    private BigDecimal comision;
    private String tipoDestino;
    private String destino;
    private String referencia;
    private String pin;
    private String mensajeProveedor;
    private String codigoRespuesta;
    private BigDecimal saldoActual;
    private LocalDateTime fechaPago;
}
