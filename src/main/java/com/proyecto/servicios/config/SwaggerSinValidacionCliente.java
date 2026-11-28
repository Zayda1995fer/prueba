package com.proyecto.servicios.config;

import io.swagger.v3.oas.models.Operation;
import io.swagger.v3.oas.models.PathItem;
import io.swagger.v3.oas.models.parameters.Parameter;
import org.springdoc.core.customizers.OpenApiCustomizer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.util.List;

/**
 * Hace que Swagger deje enviar las peticiones aunque falten campos, para poder
 * probar las validaciones del servidor (el cliente de Swagger no bloquea el envío).
 */
@Configuration
public class SwaggerSinValidacionCliente {

    @Bean
    public OpenApiCustomizer permitirEnviarSinValidarEnSwagger() {
        return openApi -> {
            if (openApi.getPaths() != null) {
                openApi.getPaths().values().forEach(this::relajarOperaciones);
            }
        };
    }

    private void relajarOperaciones(PathItem item) {
        item.readOperations().forEach(this::relajarOperacion);
    }

    private void relajarOperacion(Operation operacion) {
        relajarParametros(operacion.getParameters());
        if (operacion.getRequestBody() != null) {
            operacion.getRequestBody().setRequired(false);
        }
    }

    // Los parámetros de ruta siguen siendo obligatorios; el resto deja de serlo
    private void relajarParametros(List<Parameter> parametros) {
        if (parametros == null) {
            return;
        }
        parametros.stream()
                .filter(p -> !"path".equals(p.getIn()))
                .forEach(p -> p.setRequired(false));
    }
}