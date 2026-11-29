package com.proyecto.servicios.model.gestopago;

import lombok.Builder;
import lombok.Getter;

/**
 * Respuesta XML de GestoPago ya interpretada. Todas las operaciones (sendTx, confirmTx,
 * verifyReference) devuelven un subconjunto de estos campos dentro de &lt;RESPONSE&gt;.
 */
@Getter
@Builder
public class RespuestaGestoPago {

    /** "01" = éxito. Otro valor es un error (06 duplicado, 70 no aplicada, 82 timeout...). */
    private final String codigo;
    private final String texto;
    private final String idTx;
    private final String numAutorizacion;
    private final String saldo;
    private final String monto;
    private final String comision;
    private final String fecha;
    private final String referencia;
    private final String pin;
    private final String leyenda;
}
