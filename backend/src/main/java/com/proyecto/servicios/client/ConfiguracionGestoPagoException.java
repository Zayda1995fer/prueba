package com.proyecto.servicios.client;

/**
 * Faltan o son inválidas las claves de GestoPago (GESTOPAGO_AES_KEY / GESTOPAGO_AES_IV). Es un error de
 * configuración del servidor: no se envió nada al proveedor, así que un pago se puede rechazar y devolver el saldo.
 */
public class ConfiguracionGestoPagoException extends IllegalStateException {

    public ConfiguracionGestoPagoException(String mensaje) {
        super(mensaje);
    }
}
