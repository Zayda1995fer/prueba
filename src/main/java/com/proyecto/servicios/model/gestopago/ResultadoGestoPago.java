package com.proyecto.servicios.model.gestopago;

import com.proyecto.servicios.exception.CatalogoError;
import lombok.Getter;


@Getter
public final class ResultadoGestoPago {

    public enum Tipo { EXITOSO, RECHAZADO, INDETERMINADO }

    private final Tipo tipo;
    private final String codigo;
    private final String folio;
    private final CatalogoError error;

    private ResultadoGestoPago(Tipo tipo, String codigo, String folio, CatalogoError error) {
        this.tipo = tipo;
        this.codigo = codigo;
        this.folio = folio;
        this.error = error;
    }

    public static ResultadoGestoPago exitoso(String codigo, String folio) {
        return new ResultadoGestoPago(Tipo.EXITOSO, codigo, folio, null);
    }

    public static ResultadoGestoPago rechazado(String codigo, CatalogoError error) {
        return new ResultadoGestoPago(Tipo.RECHAZADO, codigo, null, error);
    }

    public static ResultadoGestoPago indeterminado(String codigo) {
        return new ResultadoGestoPago(Tipo.INDETERMINADO, codigo, null, null);
    }
}
