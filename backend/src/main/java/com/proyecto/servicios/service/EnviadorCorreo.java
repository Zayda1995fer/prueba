package com.proyecto.servicios.service;

/** Transporte de correo. Separa "qué se dice" (NotificacionService) de "cómo sale" (HTTPS o SMTP). */
public interface EnviadorCorreo {

    /**
     * Envía un correo con versión de texto y HTML.
     * @throws RuntimeException si no se pudo entregar al proveedor de correo.
     */
    void enviar(String remitente, String nombreRemitente, String para, String nombreDestino,
                String asunto, String texto, String html);
}
