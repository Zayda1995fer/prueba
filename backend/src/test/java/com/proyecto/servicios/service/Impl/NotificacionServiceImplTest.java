package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.model.notificacion.ResumenOperacion;
import com.proyecto.servicios.model.notificacion.ResumenOperacion.Estado;
import com.proyecto.servicios.service.EnviadorCorreo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class NotificacionServiceImplTest {

    @Mock
    private EnviadorCorreo enviador;

    private NotificacionServiceImpl servicio;

    @BeforeEach
    void setUp() {
        // Ejecutor directo: el envío ocurre en el mismo hilo y la prueba puede verificarlo
        servicio = new NotificacionServiceImpl(enviador, Runnable::run);
        ReflectionTestUtils.setField(servicio, "activo", true);
        ReflectionTestUtils.setField(servicio, "remitente", "avisos@correo.com");
    }

    private ResumenOperacion resumen(Estado estado, String motivo) {
        return new ResumenOperacion(estado, "cliente@correo.com", "Ana", "CFE", "CFE", "****2345",
                new BigDecimal("350.00"), new BigDecimal("10.00"), new BigDecimal("1650.00"), "7890",
                estado == Estado.EXITOSO ? "FOL123" : null, estado == Estado.EXITOSO ? "TK99" : null, motivo,
                "3f2b8c1e-9a4d-4c7e-8b21-5d6e7f8a9b0c", LocalDateTime.of(2026, 12, 1, 10, 30, 0));
    }

    private record Enviado(String remitente, String para, String asunto, String texto, String html) {
    }

    private Enviado enviar(ResumenOperacion r) {
        servicio.notificarOperacion(r);
        ArgumentCaptor<String> asunto = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<String> texto = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<String> html = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<String> remitente = ArgumentCaptor.forClass(String.class);
        ArgumentCaptor<String> para = ArgumentCaptor.forClass(String.class);
        verify(enviador).enviar(remitente.capture(), anyString(), para.capture(), anyString(),
                asunto.capture(), texto.capture(), html.capture());
        return new Enviado(remitente.getValue(), para.getValue(), asunto.getValue(), texto.getValue(), html.getValue());
    }

    @Test
    void pagoExitoso_muestraMontoFolioTicketYSoloLaTerminacionDeLaCuenta() {
        Enviado correo = enviar(resumen(Estado.EXITOSO, null));

        assertThat(correo.para()).isEqualTo("cliente@correo.com");
        assertThat(correo.remitente()).isEqualTo("avisos@correo.com");
        assertThat(correo.asunto()).isEqualTo("Pago realizado: CFE");
        assertThat(correo.texto()).contains("Tu pago se realizó correctamente", "$350.00", "$10.00", "$1,650.00",
                "FOL123", "TK99", "****2345", "7890", "01/12/2026 10:30:00", "3f2b8c1e-9a4d-4c7e-8b21-5d6e7f8a9b0c");
        assertThat(correo.html()).contains("Tu pago se realizó correctamente", "FOL123");
    }

    @Test
    void pagoRechazado_explicaElMotivoYQueNoHuboCargo() {
        Enviado correo = enviar(resumen(Estado.RECHAZADO, "Saldo insuficiente"));

        assertThat(correo.asunto()).isEqualTo("Pago rechazado: CFE");
        assertThat(correo.texto()).contains("Tu pago no se pudo realizar", "Saldo insuficiente",
                "No se realizó ningún cargo", "Rechazado")
                .doesNotContain("Folio de autorización");
    }

    @Test
    void pagoRechazadoSinMotivo_sigueDiciendoQueNoHuboCargo() {
        Enviado correo = enviar(resumen(Estado.RECHAZADO, null));

        assertThat(correo.texto()).contains("El proveedor no aplicó el pago.", "No se realizó ningún cargo");
    }

    @Test
    void pagoPendiente_avisaQueElSaldoQuedaRetenidoYQueSeLeAvisara() {
        Enviado correo = enviar(resumen(Estado.PENDIENTE, null));

        assertThat(correo.asunto()).isEqualTo("Pago en confirmación: CFE");
        assertThat(correo.texto()).contains("Pendiente de confirmar", "retenido", "Te avisaremos");
    }

    @Test
    void pagoEnRevision_avisaQueUnAsesorLoRevisara() {
        Enviado correo = enviar(resumen(Estado.EN_REVISION, null));

        assertThat(correo.asunto()).isEqualTo("Pago en revisión: CFE");
        assertThat(correo.texto()).contains("En revisión", "Un asesor lo revisará");
    }

    @Test
    void elHtmlEscapaLoQueEscribioElUsuarioOMandoElProveedor() {
        Enviado correo = enviar(resumen(Estado.RECHAZADO, "<script>alert(1)</script> & más"));

        assertThat(correo.html()).doesNotContain("<script>").contains("&lt;script&gt;").contains("&amp;");
    }

    @Test
    void sinComisionNoMuestraElRenglonDeComision() {
        ResumenOperacion sinComision = new ResumenOperacion(Estado.EXITOSO, "cliente@correo.com", "Ana", "Telcel",
                "Recarga $50", null, new BigDecimal("50.00"), BigDecimal.ZERO, new BigDecimal("100.00"), "7890",
                "F1", null, null, "id", LocalDateTime.now());

        Enviado correo = enviar(sinComision);

        assertThat(correo.texto()).doesNotContain("Comisión").doesNotContain("Referencia")
                .contains("Producto: Recarga $50");
    }

    @Test
    void desactivado_noEnviaNada() {
        ReflectionTestUtils.setField(servicio, "activo", false);

        servicio.notificarOperacion(resumen(Estado.EXITOSO, null));

        verify(enviador, never()).enviar(any(), any(), any(), any(), any(), any(), any());
    }

    @Test
    void sinRemitenteConfigurado_noIntentaEnviar() {
        ReflectionTestUtils.setField(servicio, "remitente", "");

        servicio.notificarOperacion(resumen(Estado.EXITOSO, null));

        verify(enviador, never()).enviar(any(), any(), any(), any(), any(), any(), any());
    }

    @Test
    void siFallaElEnvio_noLanzaExcepcion() {
        doThrow(new IllegalStateException("proveedor caído")).when(enviador)
                .enviar(any(), any(), any(), any(), any(), any(), any());

        assertThatCode(() -> servicio.notificarOperacion(resumen(Estado.EXITOSO, null))).doesNotThrowAnyException();
    }

    @Test
    void codigo2fa_seEnviaYDevuelveTrue() {
        boolean enviado = servicio.enviarCodigo2fa("cliente@correo.com", "Ana", "123456", 5);

        assertThat(enviado).isTrue();
        ArgumentCaptor<String> texto = ArgumentCaptor.forClass(String.class);
        verify(enviador).enviar(anyString(), anyString(), anyString(), anyString(), anyString(), texto.capture(),
                anyString());
        assertThat(texto.getValue()).contains("123456", "5 minutos");
    }

    @Test
    void codigo2fa_desactivadoOConFalla_devuelveFalse() {
        doThrow(new IllegalStateException("x")).when(enviador).enviar(any(), any(), any(), any(), any(), any(), any());
        assertThat(servicio.enviarCodigo2fa("c@c.com", "Ana", "123456", 5)).isFalse();

        ReflectionTestUtils.setField(servicio, "activo", false);
        assertThat(servicio.enviarCodigo2fa("c@c.com", "Ana", "123456", 5)).isFalse();
    }

    @Test
    void alArrancar_registraElEstadoDelCorreoSinLanzarExcepcion() {
        assertThatCode(servicio::registrarEstado).doesNotThrowAnyException();   // activado con remitente

        ReflectionTestUtils.setField(servicio, "remitente", "");
        assertThatCode(servicio::registrarEstado).doesNotThrowAnyException();   // activado sin remitente

        ReflectionTestUtils.setField(servicio, "activo", false);
        assertThatCode(servicio::registrarEstado).doesNotThrowAnyException();   // desactivado
    }

    @Test
    void siBrevoRechazaLaLlave_elAvisoNoRompeElPagoNiElCodigo2fa() {
        doThrow(new IllegalStateException("Brevo respondió HTTP 401")).when(enviador)
                .enviar(any(), any(), any(), any(), any(), any(), any());

        assertThatCode(() -> servicio.notificarOperacion(resumen(Estado.EXITOSO, null))).doesNotThrowAnyException();
        assertThat(servicio.enviarCodigo2fa("c@c.com", "Ana", "123456", 5)).isFalse();
    }
}
