package com.proyecto.servicios.model.onboarding;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDateTime;

@Getter
@Setter
@JsonInclude(JsonInclude.Include.NON_NULL)
public class Codigo2faResponse {

    private String codigo;
    private Integer vigenciaMinutos;
    private LocalDateTime fechaExpiracion;
}
