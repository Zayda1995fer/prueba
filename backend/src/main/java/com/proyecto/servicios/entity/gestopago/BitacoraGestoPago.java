package com.proyecto.servicios.entity.gestopago;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;
import java.time.ZoneId;

/** Evidencia de cada llamada a GestoPago (petición en claro y respuesta). Nunca guarda el token. */
@Entity
@Table(name = "gestopago_bitacora")
@Getter
@Setter
public class BitacoraGestoPago {

    private static final ZoneId ZONA_HORARIA = ZoneId.of("America/Mexico_City");

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @Column(name = "operacion", nullable = false)
    private String operacion;

    @Column(name = "pago_id")
    private Integer pagoId;

    @Column(name = "http_status")
    private Integer httpStatus;

    @Column(name = "peticion", columnDefinition = "TEXT")
    private String peticion;

    @Column(name = "respuesta", columnDefinition = "TEXT")
    private String respuesta;

    @Column(name = "duracion_ms")
    private Long duracionMs;

    @Column(name = "fecha", nullable = false)
    private LocalDateTime fecha;

    @PrePersist
    void alCrear() {
        fecha = LocalDateTime.now(ZONA_HORARIA);
    }
}
