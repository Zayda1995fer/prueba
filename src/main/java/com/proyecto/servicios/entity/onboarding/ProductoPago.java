package com.proyecto.servicios.entity.onboarding;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;

/**
 * Catálogo local de lo que se puede pagar. Define qué destino exige el pago
 * (teléfono o referencia) y qué montos se aceptan, para que un monto o un
 * producto manipulado en la petición nunca llegue al proveedor.
 */
@Entity
@Table(name = "catalogo_productos_pago")
@Getter
@Setter
public class ProductoPago {

    public static final String DESTINO_TELEFONO = "TELEFONO";
    public static final String DESTINO_REFERENCIA = "REFERENCIA";

    @Id
    @Column(name = "id_producto")
    private Integer idProducto;

    @Column(name = "id_servicio", nullable = false)
    private Integer idServicio;

    @Column(name = "nombre", nullable = false)
    private String nombre;

    @Column(name = "tipo_destino", nullable = false)
    private String tipoDestino;

    @Column(name = "monto_minimo", nullable = false)
    private BigDecimal montoMinimo;

    @Column(name = "monto_maximo", nullable = false)
    private BigDecimal montoMaximo;

    /** Lista cerrada de montos separados por coma (p. ej. "50,100,200"); null si acepta cualquiera del rango. */
    @Column(name = "montos_permitidos")
    private String montosPermitidos;

    @Column(name = "activo", nullable = false)
    private Boolean activo = true;

    /** Nombre del proveedor (p. ej. "CFE", "Telcel"). */
    @Column(name = "servicio")
    private String servicio;

    @Column(name = "id_cat_tipo_servicio")
    private Integer idCatTipoServicio;

    @Column(name = "categoria")
    private String categoria;

    /** Define qué campos espera sendTx: 1 recarga/pin, 2 pago de servicio, 4 consulta de saldo. */
    @Column(name = "tipo_front")
    private Integer tipoFront;

    @Column(name = "tipo_referencia")
    private String tipoReferencia;

    @Column(name = "comision", nullable = false)
    private BigDecimal comision = BigDecimal.ZERO;

    /** Instrucciones del proveedor para el cliente. */
    @Column(name = "leyenda", columnDefinition = "TEXT")
    private String leyenda;

    @Column(name = "muestra_ayuda", nullable = false)
    private Boolean muestraAyuda = false;

    /** Producto "Consulta de saldo" (tipoFront 4) del mismo servicio; con él se verifica la referencia. */
    @Column(name = "id_producto_consulta")
    private Integer idProductoConsulta;

    public static final String DESTINO_NINGUNO = "NINGUNO";
    public static final int TIPO_FRONT_PAGO_SERVICIO = 2;

    public boolean esPagoDeServicio() {
        return tipoFront != null && tipoFront == TIPO_FRONT_PAGO_SERVICIO;
    }
}
