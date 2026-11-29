package com.proyecto.servicios.model.onboarding;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;

/** Resultado de validar una referencia. Solo con valida=true se permite pagar. */
@Getter
@Setter
@JsonInclude(JsonInclude.Include.NON_NULL)
public class ReferenciaValidacionResponse {

    private boolean valida;
    /** true si GestoPago la verificó (verifyReference); false si solo se revisó el formato. */
    private boolean verificadaConProveedor;
    private String mensaje;
    private String codigoProveedor;
    /** Adeudo que informa el proveedor: &gt; 0 por pagar, 0 al corriente, &lt; 0 saldo a favor. */
    private BigDecimal saldoPendiente;
    private Integer idServicio;
    private Integer idProducto;
    private String servicio;
    private String producto;
    private String tipoDestino;
    private String destino;
    /** Minutos que dura la validación; después hay que validar de nuevo. */
    private Integer vigenciaMinutos;
}
