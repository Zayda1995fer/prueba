package com.proyecto.servicios.service.Impl;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sun.net.httpserver.HttpServer;
import jakarta.mail.Session;
import jakarta.mail.internet.MimeMessage;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.test.util.ReflectionTestUtils;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.Properties;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** Con BREVO_API_KEY el correo sale por HTTPS (único camino que funciona en Render gratis); sin ella, por SMTP. */
@ExtendWith(MockitoExtension.class)
class EnviadorCorreoImplTest {

    @Mock
    private JavaMailSender mailSender;

    private HttpServer servidor;
    private final AtomicReference<String> cuerpoRecibido = new AtomicReference<>();
    private final AtomicReference<String> llaveRecibida = new AtomicReference<>();
    private final AtomicInteger estadoRespuesta = new AtomicInteger(201);
    private EnviadorCorreoImpl enviador;

    @BeforeEach
    void setUp() throws IOException {
        servidor = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        servidor.createContext("/v3/smtp/email", ex -> {
            cuerpoRecibido.set(new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            llaveRecibida.set(ex.getRequestHeaders().getFirst("api-key"));
            byte[] respuesta = "{\"messageId\":\"x\"}".getBytes(StandardCharsets.UTF_8);
            ex.sendResponseHeaders(estadoRespuesta.get(), respuesta.length);
            try (OutputStream os = ex.getResponseBody()) {
                os.write(respuesta);
            }
        });
        servidor.start();
        enviador = new EnviadorCorreoImpl(mailSender);
        ReflectionTestUtils.setField(enviador, "brevoUrl",
                "http://127.0.0.1:" + servidor.getAddress().getPort() + "/v3/smtp/email");
    }

    @AfterEach
    void tearDown() {
        servidor.stop(0);
    }

    @Test
    void conLlaveDeBrevo_mandaElCorreoPorHttpConLosCamposQueEsperaLaApi() throws Exception {
        ReflectionTestUtils.setField(enviador, "brevoApiKey", "LLAVE-SECRETA");

        enviador.enviar("avisos@correo.com", "Pago de Servicios", "ana@correo.com", "Ana",
                "Pago realizado: CFE", "texto plano", "<b>html</b>");

        assertThat(llaveRecibida.get()).isEqualTo("LLAVE-SECRETA");
        JsonNode json = new ObjectMapper().readTree(cuerpoRecibido.get());
        assertThat(json.at("/sender/email").asText()).isEqualTo("avisos@correo.com");
        assertThat(json.at("/sender/name").asText()).isEqualTo("Pago de Servicios");
        assertThat(json.at("/to/0/email").asText()).isEqualTo("ana@correo.com");
        assertThat(json.at("/to/0/name").asText()).isEqualTo("Ana");
        assertThat(json.get("subject").asText()).isEqualTo("Pago realizado: CFE");
        assertThat(json.get("htmlContent").asText()).isEqualTo("<b>html</b>");
        assertThat(json.get("textContent").asText()).isEqualTo("texto plano");
        verify(mailSender, never()).send(any(MimeMessage.class));
    }

    @Test
    void siBrevoRechazaElEnvio_lanzaExcepcionSinFiltrarElCuerpo() {
        ReflectionTestUtils.setField(enviador, "brevoApiKey", "LLAVE-SECRETA");
        estadoRespuesta.set(401);

        assertThatThrownBy(() -> enviador.enviar("a@a.com", "A", "ana@correo.com", "Ana", "s", "t", "h"))
                .isInstanceOf(IllegalStateException.class)
                .hasMessageContaining("HTTP 401")
                .hasMessageNotContaining("ana@correo.com");
    }

    @Test
    void siBrevoNoResponde_lanzaExcepcion() {
        ReflectionTestUtils.setField(enviador, "brevoApiKey", "LLAVE-SECRETA");
        ReflectionTestUtils.setField(enviador, "brevoUrl", "http://127.0.0.1:1/v3/smtp/email");

        assertThatThrownBy(() -> enviador.enviar("a@a.com", "A", "ana@correo.com", "Ana", "s", "t", "h"))
                .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void sinLlaveDeBrevo_usaElSmtpConfigurado() {
        MimeMessage mensaje = new MimeMessage(Session.getInstance(new Properties()));
        when(mailSender.createMimeMessage()).thenReturn(mensaje);

        enviador.enviar("avisos@correo.com", "Pago de Servicios", "ana@correo.com", "Ana",
                "Pago realizado: CFE", "texto", "<b>html</b>");

        verify(mailSender).send(mensaje);
        assertThat(cuerpoRecibido.get()).isNull();   // no se llamó a Brevo
    }

    @Test
    void alArrancar_avisaQueTransporteUsaSinLanzarExcepcion() {
        org.assertj.core.api.Assertions.assertThatCode(enviador::registrarTransporte).doesNotThrowAnyException();

        ReflectionTestUtils.setField(enviador, "brevoApiKey", "LLAVE");
        org.assertj.core.api.Assertions.assertThatCode(enviador::registrarTransporte).doesNotThrowAnyException();
    }
}
