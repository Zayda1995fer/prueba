package com.proyecto.servicios.model.onboarding;

import com.proyecto.servicios.validation.TelefonoMexicano;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Positive;
import lombok.Getter;
import lombok.Setter;

/**
 * Validación de la referencia (o teléfono) antes de pagar. Se manda solo el campo que pide
 * el producto: telefono para recargas, referencia para pagos de servicios.
 */
@Getter
@Setter
public class ReferenciaValidacionRequest {

    public static final String PATRON_REFERENCIA = "^[A-Za-z0-9]{5,45}$";
    public static final String MENSAJE_REFERENCIA =
            "La referencia debe tener entre 5 y 45 caracteres, solo letras y números";

    @NotNull(message = "El id del servicio es obligatorio")
    @Positive(message = "El id del servicio debe ser un número positivo")
    private Integer idServicio;

    @NotNull(message = "El id del producto es obligatorio")
    @Positive(message = "El id del producto debe ser un número positivo")
    private Integer idProducto;

    @TelefonoMexicano(campo = "El teléfono")
    private Long telefono;

    @Pattern(regexp = PATRON_REFERENCIA, message = MENSAJE_REFERENCIA)
    private String referencia;
}
