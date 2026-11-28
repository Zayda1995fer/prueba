package com.proyecto.servicios.model.gestopago;

import com.proyecto.servicios.exception.CatalogoError;
import lombok.Getter;

/**
 * Lo que sabemos de una operación después de hablar con GestoPago.
 * La diferencia entre RECHAZADO e INDETERMINADO es la base de todo el flujo:
 *  - RECHAZADO: el proveedor confirmó que NO aplicó el pago → se devuelve el saldo.
 *  - INDETERMINADO: no sabemos si lo aplicó (timeout, error 5xx...) → el saldo se queda
 *    retenido hasta conciliar; jamás se asume que falló.
 */
@Getter
public final class ResultadoGestoPago {

    public enum Tipo { EXITOSO, RECHAZADO, INDETERMINADO }

    private final Tipo tipo;
    private final String codigo;
    /** NUM_AUTORIZACION de GestoPago. */
    private final String folio;
    private final String idTx;
    private final String pin;
    /** Texto que devolvió el proveedor (p. ej. "Saldo insuficiente"). */
    private final String mensaje;
    private final CatalogoError error;

    private ResultadoGestoPago(Tipo tipo, String codigo, String folio, String idTx, String pin, String mensaje,
                               CatalogoError error) {
        this.tipo = tipo;
        this.codigo = codigo;
        this.folio = folio;
        this.idTx = idTx;
        this.pin = pin;
        this.mensaje = mensaje;
        this.error = error;
    }

    public static ResultadoGestoPago exitoso(String codigo, String folio) {
        return exitoso(codigo, folio, null, null, null);
    }

    public static ResultadoGestoPago exitoso(String codigo, String folio, String idTx, String pin, String mensaje) {
        return new ResultadoGestoPago(Tipo.EXITOSO, codigo, folio, idTx, pin, mensaje, null);
    }

    public static ResultadoGestoPago rechazado(String codigo, CatalogoError error) {
        return rechazado(codigo, error, null);
    }

    public static ResultadoGestoPago rechazado(String codigo, CatalogoError error, String mensaje) {
        return new ResultadoGestoPago(Tipo.RECHAZADO, codigo, null, null, null, mensaje, error);
    }

    public static ResultadoGestoPago indeterminado(String codigo) {
        return indeterminado(codigo, null);
    }

    public static ResultadoGestoPago indeterminado(String codigo, String mensaje) {
        return new ResultadoGestoPago(Tipo.INDETERMINADO, codigo, null, null, null, mensaje, null);
    }
}
