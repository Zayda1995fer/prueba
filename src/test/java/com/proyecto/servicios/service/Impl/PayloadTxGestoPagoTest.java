package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.entity.onboarding.ProductoPago;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.ZoneId;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;

/** Reglas de "telefono" según tipoFront e idCatTipoServicio (especificación de sendTx). */
class PayloadTxGestoPagoTest {

    private static final ZoneId MX = ZoneId.of("America/Mexico_City");

    private static ProductoPago producto(int tipoFront, String destino) {
        ProductoPago p = new ProductoPago();
        p.setIdProducto(582);
        p.setIdServicio(133);
        p.setTipoFront(tipoFront);
        p.setTipoDestino(destino);
        return p;
    }

    @Test
    void recarga_mandaElTelefonoCapturado() {
        Map<String, Object> payload = PayloadTxGestoPago.construir(producto(1, ProductoPago.DESTINO_TELEFONO),
                "5555555551", new BigDecimal("10"), "UPC123", "083", MX);

        assertThat(payload).containsEntry("telefono", "5555555551")
                .containsEntry("idProducto", 582).containsEntry("idServicio", 133)
                .containsEntry("upc", "UPC123").containsEntry("unidad", "083")
                .doesNotContainKeys("referencia", "montoPago");
        assertThat((String) payload.get("horaLocal")).matches("\\d{14}");
    }

    @Test
    void pagoDeServicio_telefonoFijoConReferenciaYMonto() {
        Map<String, Object> payload = PayloadTxGestoPago.construir(producto(2, ProductoPago.DESTINO_REFERENCIA),
                "25720381", new BigDecimal("601.99"), "UPC123", "083", MX);

        assertThat(payload).containsEntry("telefono", "1111111111")
                .containsEntry("referencia", "25720381")
                .containsEntry("montoPago", new BigDecimal("601.99"));
    }

    @Test
    void tarjetaDeRegalo_telefonoFijoConGato() {
        Map<String, Object> payload = PayloadTxGestoPago.construir(producto(1, ProductoPago.DESTINO_NINGUNO),
                "SIN_DESTINO", new BigDecimal("300"), "UPC123", "083", MX);

        assertThat(payload).containsEntry("telefono", "#1111111111");
    }

    @Test
    void upc_esUnicoYDe15Caracteres() {
        String a = PayloadTxGestoPago.nuevoUpc();
        String b = PayloadTxGestoPago.nuevoUpc();

        assertThat(a).hasSize(15).matches("[A-Z0-9]+");
        assertThat(a).isNotEqualTo(b);
    }
}
