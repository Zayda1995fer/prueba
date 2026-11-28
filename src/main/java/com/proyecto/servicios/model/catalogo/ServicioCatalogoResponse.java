package com.proyecto.servicios.model.catalogo;

import lombok.Getter;
import lombok.Setter;

import java.util.List;

/** Un proveedor del catálogo (CFE, Telcel...) con los productos que se pueden pagar. */
@Getter
@Setter
public class ServicioCatalogoResponse {

    private Integer idServicio;
    private String servicio;
    private String categoria;
    /** Ruta relativa del logo servida por este backend: GET /catalogo/logo/{idServicio}. */
    private String logoUrl;
    /** true si la referencia se verifica con GestoPago antes de pagar (verifyReference). */
    private boolean verificaReferencia;
    private List<ProductoCatalogoResponse> productos;
}
