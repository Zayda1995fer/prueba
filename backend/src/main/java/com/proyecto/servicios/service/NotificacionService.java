package com.proyecto.servicios.service;

import com.proyecto.servicios.model.notificacion.ResumenOperacion;

/** Avisos por correo al cliente (estilo notificación de movimiento de banco). */
public interface NotificacionService {

    /**
     * Manda al cliente los datos de su operación, sea exitosa, rechazada o pendiente.
     * Se envía en segundo plano y nunca lanza excepción: el pago ya quedó registrado y no se revierte.
     */
    void notificarOperacion(ResumenOperacion resumen);

    /** Envía el código 2FA al correo del cliente. Devuelve false si el correo está desactivado o falló. */
    boolean enviarCodigo2fa(String correo, String nombreCliente, String codigo, int vigenciaMinutos);
}
