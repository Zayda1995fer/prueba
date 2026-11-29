package com.proyecto.servicios.service;

import com.proyecto.servicios.model.onboarding.ReferenciaValidacionRequest;
import com.proyecto.servicios.model.onboarding.ReferenciaValidacionResponse;

public interface ReferenciaService {

    /** Revisa el formato y, si el servicio lo permite, verifica la referencia con GestoPago. */
    ReferenciaValidacionResponse validar(ReferenciaValidacionRequest request, Integer clienteAutenticado);

    /** true si ese cliente validó ese destino para ese producto hace poco (requisito para pagar). */
    boolean estaValidada(Integer clienteId, Integer idProducto, String destino);
}
