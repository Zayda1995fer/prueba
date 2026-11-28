package com.proyecto.servicios.model;

import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.List;


@Getter
@Setter
@NoArgsConstructor
public class ValidationErrorResponse {
    private Integer codigo;
    private String mensaje;
    private List<ErrorCampo> errores;
}