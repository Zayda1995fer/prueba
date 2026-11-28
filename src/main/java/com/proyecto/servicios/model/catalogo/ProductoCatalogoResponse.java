package com.proyecto.servicios.model.catalogo;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;

/** Producto que se puede pagar. tipoDestino dice qué capturar: TELEFONO, REFERENCIA o NINGUNO. */
@Getter
@Setter
@JsonInclude(JsonInclude.Include.NON_NULL)
public class ProductoCatalogoResponse {

    private Integer idProducto;
    private Integer idServicio;
    private String nombre;
    private String tipoDestino;
    private BigDecimal montoMinimo;
    private BigDecimal montoMaximo;
    /** Monto fijo (recargas y pines); null si el usuario captura el monto. */
    private BigDecimal montoFijo;
    private BigDecimal comision;
    private String leyenda;
}
