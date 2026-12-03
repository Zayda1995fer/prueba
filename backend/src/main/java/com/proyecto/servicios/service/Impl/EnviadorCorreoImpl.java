package com.proyecto.servicios.service.Impl;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.proyecto.servicios.service.EnviadorCorreo;
import jakarta.annotation.PostConstruct;
import jakarta.mail.internet.MimeMessage;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

/**
 * Si hay BREVO_API_KEY el correo sale por la API HTTPS de Brevo (puerto 443). Es lo que funciona en
 * Render: su plan gratis bloquea el SMTP saliente (puertos 25, 465 y 587). Sin esa llave se usa el
 * SMTP configurado en spring.mail.*, pensado para correr en la computadora del desarrollador.
 */
@Slf4j
@Service
public class EnviadorCorreoImpl implements EnviadorCorreo {

    private static final ObjectMapper JSON = new ObjectMapper();

    private final JavaMailSender mailSender;
    private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

    @Value("${app.correo.brevo-api-key:}")
    private String brevoApiKey = "";

    @Value("${app.correo.brevo-url:https://api.brevo.com/v3/smtp/email}")
    private String brevoUrl = "https://api.brevo.com/v3/smtp/email";

    public EnviadorCorreoImpl(JavaMailSender mailSender) {
        this.mailSender = mailSender;
    }

    @PostConstruct
    void registrarTransporte() {
        if (brevoApiKey != null && !brevoApiKey.isBlank()) {
            log.info("Correo: se enviará por la API HTTPS de Brevo");
        } else {
            log.warn("Correo: falta BREVO_API_KEY; se usaría SMTP, que Render gratis bloquea. Configura BREVO_API_KEY");
        }
    }

    @Override
    public void enviar(String remitente, String nombreRemitente, String para, String nombreDestino,
                       String asunto, String texto, String html) {
        if (brevoApiKey != null && !brevoApiKey.isBlank()) {
            porBrevo(remitente, nombreRemitente, para, nombreDestino, asunto, texto, html);
        } else {
            porSmtp(remitente, nombreRemitente, para, asunto, texto, html);
        }
    }

    private void porBrevo(String remitente, String nombreRemitente, String para, String nombreDestino,
                          String asunto, String texto, String html) {
        ObjectNode cuerpo = JSON.createObjectNode();
        cuerpo.putObject("sender").put("email", remitente).put("name", nombreRemitente);
        cuerpo.putArray("to").addObject().put("email", para).put("name", nombreDestino == null ? para : nombreDestino);
        cuerpo.put("subject", asunto);
        cuerpo.put("htmlContent", html);
        cuerpo.put("textContent", texto);
        try {
            HttpRequest peticion = HttpRequest.newBuilder(URI.create(brevoUrl))
                    .timeout(Duration.ofSeconds(15))
                    .header("api-key", brevoApiKey)
                    .header("Content-Type", "application/json")
                    .header("Accept", "application/json")
                    .POST(HttpRequest.BodyPublishers.ofString(cuerpo.toString(), StandardCharsets.UTF_8))
                    .build();
            HttpResponse<String> respuesta = http.send(peticion, HttpResponse.BodyHandlers.ofString());
            if (respuesta.statusCode() < 200 || respuesta.statusCode() >= 300) {
                // Nunca se registra el cuerpo: podría traer el correo del cliente
                throw new IllegalStateException("Brevo respondió HTTP " + respuesta.statusCode());
            }
        } catch (IOException e) {
            throw new IllegalStateException("No se pudo contactar a Brevo (" + e.getClass().getSimpleName() + ")", e);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Envío por Brevo interrumpido", e);
        }
    }

    private void porSmtp(String remitente, String nombreRemitente, String para, String asunto,
                         String texto, String html) {
        try {
            MimeMessage mensaje = mailSender.createMimeMessage();
            MimeMessageHelper ayudante = new MimeMessageHelper(mensaje, true, StandardCharsets.UTF_8.name());
            ayudante.setFrom(remitente, nombreRemitente);
            ayudante.setTo(para);
            ayudante.setSubject(asunto);
            ayudante.setText(texto, html);
            mailSender.send(mensaje);
        } catch (jakarta.mail.MessagingException | java.io.UnsupportedEncodingException e) {
            throw new IllegalStateException("No se pudo armar el correo (" + e.getClass().getSimpleName() + ")", e);
        }
    }
}
