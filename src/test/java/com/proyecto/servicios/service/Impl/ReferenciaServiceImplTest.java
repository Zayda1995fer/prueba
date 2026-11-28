package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.entity.onboarding.ProductoPago;
import com.proyecto.servicios.model.onboarding.ReferenciaValidacionRequest;
import com.proyecto.servicios.model.onboarding.ReferenciaValidacionResponse;
import com.proyecto.servicios.service.GestoPagoGateway;
import com.proyecto.servicios.service.GestoPagoGateway.VerificacionReferencia;
import com.proyecto.servicios.validation.ValidadorPago;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.concurrent.atomic.AtomicReference;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ReferenciaServiceImplTest {

    @Mock
    private ValidadorPago validador;
    @Mock
    private GestoPagoGateway gateway;

    private final AtomicReference<Instant> ahora = new AtomicReference<>(Instant.parse("2026-11-28T12:00:00Z"));
    private ReferenciaServiceImpl servicio;
    private ProductoPago cfe;

    @BeforeEach
    void setUp() {
        Clock reloj = new Clock() {
            @Override
            public java.time.ZoneId getZone() {
                return ZoneOffset.UTC;
            }

            @Override
            public Clock withZone(java.time.ZoneId zone) {
                return this;
            }

            @Override
            public Instant instant() {
                return ahora.get();
            }
        };
        servicio = new ReferenciaServiceImpl(validador, gateway, reloj);
        cfe = new ProductoPago();
        cfe.setIdProducto(205);
        cfe.setIdServicio(76);
        cfe.setNombre("CFE");
        cfe.setServicio("CFE");
        cfe.setTipoDestino(ProductoPago.DESTINO_REFERENCIA);
        cfe.setIdProductoConsulta(272);
    }

    private ReferenciaValidacionRequest request(String referencia) {
        ReferenciaValidacionRequest r = new ReferenciaValidacionRequest();
        r.setIdServicio(76);
        r.setIdProducto(205);
        r.setReferencia(referencia);
        return r;
    }

    @Test
    void referenciaValidaConElProveedor_quedaAutorizadaParaPagar() {
        when(validador.validarProductoYDestino(76, 205, null, "25720381")).thenReturn(cfe);
        when(gateway.verificarReferencia(76, 272, "25720381"))
                .thenReturn(new VerificacionReferencia(true, "01", "Referencia Valida", new BigDecimal("601.99")));

        ReferenciaValidacionResponse r = servicio.validar(request("25720381"), 5);

        assertThat(r.isValida()).isTrue();
        assertThat(r.isVerificadaConProveedor()).isTrue();
        assertThat(r.getSaldoPendiente()).isEqualByComparingTo("601.99");
        assertThat(r.getVigenciaMinutos()).isEqualTo(15);
        assertThat(servicio.estaValidada(5, 205, "25720381")).isTrue();
        // Solo para ese cliente, producto y referencia
        assertThat(servicio.estaValidada(6, 205, "25720381")).isFalse();
        assertThat(servicio.estaValidada(5, 205, "99999999")).isFalse();
    }

    @Test
    void referenciaRechazadaPorElProveedor_noPermitePagar() {
        when(validador.validarProductoYDestino(76, 205, null, "TMX0000")).thenReturn(cfe);
        when(gateway.verificarReferencia(76, 272, "TMX0000"))
                .thenReturn(new VerificacionReferencia(false, "02", "Referencia Invalida", null));

        ReferenciaValidacionResponse r = servicio.validar(request("TMX0000"), 5);

        assertThat(r.isValida()).isFalse();
        assertThat(r.getMensaje()).isEqualTo("Referencia Invalida");
        assertThat(servicio.estaValidada(5, 205, "TMX0000")).isFalse();
    }

    @Test
    void servicioSinConsulta_soloRevisaElFormato() {
        cfe.setIdProductoConsulta(null);
        when(validador.validarProductoYDestino(76, 205, null, "ABC12345")).thenReturn(cfe);

        ReferenciaValidacionResponse r = servicio.validar(request("ABC12345"), 5);

        assertThat(r.isValida()).isTrue();
        assertThat(r.isVerificadaConProveedor()).isFalse();
        verify(gateway, never()).verificarReferencia(anyInt(), anyInt(), anyString());
    }

    @Test
    void recarga_validaElTelefono() {
        ProductoPago telcel = new ProductoPago();
        telcel.setIdProducto(1);
        telcel.setIdServicio(2);
        telcel.setTipoDestino(ProductoPago.DESTINO_TELEFONO);
        ReferenciaValidacionRequest req = new ReferenciaValidacionRequest();
        req.setIdServicio(2);
        req.setIdProducto(1);
        req.setTelefono(5512345678L);
        when(validador.validarProductoYDestino(2, 1, 5512345678L, null)).thenReturn(telcel);

        ReferenciaValidacionResponse r = servicio.validar(req, 5);

        assertThat(r.getMensaje()).contains("teléfono");
        assertThat(servicio.estaValidada(5, 1, "5512345678")).isTrue();
    }

    @Test
    void laValidacionVence() {
        cfe.setIdProductoConsulta(null);
        when(validador.validarProductoYDestino(76, 205, null, "ABC12345")).thenReturn(cfe);
        servicio.validar(request("ABC12345"), 5);

        ahora.set(ahora.get().plusSeconds(16 * 60));

        assertThat(servicio.estaValidada(5, 205, "ABC12345")).isFalse();
        assertThat(servicio.estaValidada(5, 205, "ABC12345")).isFalse();
    }
}
