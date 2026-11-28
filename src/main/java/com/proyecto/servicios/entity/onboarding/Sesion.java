package com.proyecto.servicios.entity.onboarding;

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

/** Sesión de un dispositivo (web o móvil). Solo se guarda el hash del token. */
@Entity
@Table(name = "sesiones")
@Getter
@Setter
public class Sesion {

    private static final ZoneId ZONA_HORARIA = ZoneId.of("America/Mexico_City");
    public static final String PLATAFORMA_WEB = "WEB";
    public static final String PLATAFORMA_MOVIL = "MOVIL";

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @Column(name = "login_id", nullable = false, updatable = false)
    private Integer loginId;

    @Column(name = "token_hash", nullable = false, updatable = false, unique = true)
    private String tokenHash;

    @Column(name = "plataforma", nullable = false)
    private String plataforma = PLATAFORMA_WEB;

    @Column(name = "ultima_actividad", nullable = false)
    private LocalDateTime ultimaActividad;

    @Column(name = "fecha_creacion", nullable = false, updatable = false)
    private LocalDateTime fechaCreacion;

    @Column(name = "activa", nullable = false)
    private Boolean activa = true;

    @PrePersist
    void alCrear() {
        fechaCreacion = LocalDateTime.now(ZONA_HORARIA);
        if (ultimaActividad == null) {
            ultimaActividad = fechaCreacion;
        }
    }
}
