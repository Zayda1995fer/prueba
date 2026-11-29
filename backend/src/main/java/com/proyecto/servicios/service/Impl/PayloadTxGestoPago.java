package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.entity.onboarding.ProductoPago;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Arma el JSON de sendTx según las reglas de GestoPago:
 *  - tipoFront 1 (recargas): el teléfono o la referencia van en "telefono".
 *  - tipoFront 2 (pago de servicios): "telefono" fijo en 1111111111 + "referencia" y "montoPago".
 *  - idCatTipoServicio 10 y 11 (tarjetas de regalo / entretenimiento): "telefono" fijo en #1111111111.
 * El mismo JSON se guarda en el pago porque confirmTx debe repetir exactamente los mismos datos.
 */
public final class PayloadTxGestoPago {

    static final String TELEFONO_PAGO_SERVICIO = "1111111111";
    static final String TELEFONO_SIN_DESTINO = "#1111111111";
    private static final DateTimeFormatter HORA_LOCAL = DateTimeFormatter.ofPattern("yyyyMMddHHmmss");
    private static final String ALFABETO_UPC = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    private static final int LONGITUD_UPC = 15;
    private static final SecureRandom ALEATORIO = new SecureRandom();

    private PayloadTxGestoPago() {
    }

    public static Map<String, Object> construir(ProductoPago producto, String destino, BigDecimal monto,
                                                String upc, String unidad, ZoneId zona) {
        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("idProducto", producto.getIdProducto());
        payload.put("idServicio", producto.getIdServicio());
        if (producto.esPagoDeServicio()) {
            payload.put("telefono", TELEFONO_PAGO_SERVICIO);
            payload.put("referencia", destino);
            payload.put("montoPago", monto.setScale(2, RoundingMode.HALF_UP));
        } else if (ProductoPago.DESTINO_NINGUNO.equals(producto.getTipoDestino())) {
            payload.put("telefono", TELEFONO_SIN_DESTINO);
        } else {
            payload.put("telefono", destino);
        }
        payload.put("horaLocal", LocalDateTime.now(zona).format(HORA_LOCAL));
        payload.put("upc", upc);
        payload.put("unidad", unidad);
        return payload;
    }

    /** Identificador único de la operación (GestoPago acepta de 3 a 15 caracteres). */
    public static String nuevoUpc() {
        StringBuilder upc = new StringBuilder(LONGITUD_UPC);
        for (int i = 0; i < LONGITUD_UPC; i++) {
            upc.append(ALFABETO_UPC.charAt(ALEATORIO.nextInt(ALFABETO_UPC.length())));
        }
        return upc.toString();
    }
}
