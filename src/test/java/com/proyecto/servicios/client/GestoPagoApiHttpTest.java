package com.proyecto.servicios.client;

import com.proyecto.servicios.entity.gestopago.BitacoraGestoPago;
import com.proyecto.servicios.repositorys.gestopago.BitacoraGestoPagoRepository;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.atomic.AtomicReference;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.atLeastOnce;
import static org.mockito.Mockito.verify;

/** Llamadas HTTP reales contra un servidor local que imita a GestoPago. */
@ExtendWith(MockitoExtension.class)
class GestoPagoApiHttpTest {

    @Mock
    private BitacoraGestoPagoRepository bitacora;

    private HttpServer servidor;
    private CifradorGestoPago cifrador;
    private GestoPagoApiHttp api;
    private final AtomicReference<Map<String, String>> recibido = new AtomicReference<>();
    private final AtomicReference<String> cabeceraApiKey = new AtomicReference<>();
    private final AtomicReference<String> cabeceraToken = new AtomicReference<>();

    @BeforeEach
    void setUp() throws IOException {
        byte[] llave = new byte[32];
        byte[] iv = new byte[16];
        new SecureRandom().nextBytes(llave);
        new SecureRandom().nextBytes(iv);
        cifrador = new CifradorGestoPago(Base64.getEncoder().encodeToString(llave),
                Base64.getEncoder().encodeToString(iv));

        servidor = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        servidor.createContext("/sistema/app/jwt-gp/authenticate/", ex -> responder(ex, 200,
                "{\"success\":true,\"token\":\"TOKEN-SECRETO\"}"));
        servidor.createContext("/sistema/service/sendTx.do", ex -> responder(ex, 200,
                "<RESPONSE><MENSAJE><CODIGO>01</CODIGO></MENSAJE></RESPONSE>"));
        servidor.start();

        api = new GestoPagoApiHttp(cifrador, bitacora);
        ReflectionTestUtils.setField(api, "url", "http://127.0.0.1:" + servidor.getAddress().getPort());
        ReflectionTestUtils.setField(api, "apiKey", "API-KEY");
        ReflectionTestUtils.setField(api, "idDistribuidor", 83);
        ReflectionTestUtils.setField(api, "codigoDispositivo", "GPS83-TPV-17");
        ReflectionTestUtils.setField(api, "password", "clave-secreta");
        ReflectionTestUtils.setField(api, "tiempoEsperaSegundos", 5L);
        api.validarTransporteSeguro();
    }

    @AfterEach
    void tearDown() {
        servidor.stop(0);
    }

    private void responder(com.sun.net.httpserver.HttpExchange ex, int status, String cuerpo) throws IOException {
        String formulario = new String(ex.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
        Map<String, String> campos = new HashMap<>();
        for (String par : formulario.split("&")) {
            String[] kv = par.split("=", 2);
            campos.put(kv[0], kv.length > 1 ? URLDecoder.decode(kv[1], StandardCharsets.UTF_8) : "");
        }
        recibido.set(campos);
        cabeceraApiKey.set(ex.getRequestHeaders().getFirst("X-API-Key"));
        cabeceraToken.set(ex.getRequestHeaders().getFirst("Authorization"));
        byte[] bytes = cuerpo.getBytes(StandardCharsets.UTF_8);
        ex.sendResponseHeaders(status, bytes.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(bytes);
        }
    }

    @Test
    void autenticar_mandaFormularioConApiKeyYNoGuardaContrasenaNiToken() {
        GestoPagoApi.RespuestaHttp r = api.autenticar();

        assertThat(r.status()).isEqualTo(200);
        assertThat(recibido.get()).containsEntry("idDistribuidor", "83")
                .containsEntry("codigoDispositivo", "GPS83-TPV-17").containsEntry("password", "clave-secreta");
        assertThat(cabeceraApiKey.get()).isEqualTo("API-KEY");

        ArgumentCaptor<BitacoraGestoPago> registro = ArgumentCaptor.forClass(BitacoraGestoPago.class);
        verify(bitacora).save(registro.capture());
        assertThat(registro.getValue().getPeticion()).doesNotContain("clave-secreta");
        assertThat(registro.getValue().getRespuesta()).doesNotContain("TOKEN-SECRETO");
    }

    @Test
    void enviarCifrado_mandaRandomYSignedConElTokenBearer() {
        String json = "{\"idProducto\":582,\"idServicio\":133}";

        GestoPagoApi.RespuestaHttp r = api.enviarCifrado(GestoPagoApi.SEND_TX, "tk", json, 7);

        assertThat(r.cuerpo()).contains("<CODIGO>01</CODIGO>");
        assertThat(recibido.get()).containsKey("random");
        assertThat(cifrador.descifrar(recibido.get().get("signed"))).isEqualTo(json);
        assertThat(cabeceraToken.get()).isEqualTo("Bearer tk");

        ArgumentCaptor<BitacoraGestoPago> registro = ArgumentCaptor.forClass(BitacoraGestoPago.class);
        verify(bitacora, atLeastOnce()).save(registro.capture());
        assertThat(registro.getValue().getOperacion()).isEqualTo("sendTx");
        assertThat(registro.getValue().getPagoId()).isEqualTo(7);
        assertThat(registro.getValue().getPeticion()).isEqualTo(json);
    }

    @Test
    void sinRespuesta_lanzaSinRespuestaException() {
        ReflectionTestUtils.setField(api, "url", "http://127.0.0.1:1");

        assertThatThrownBy(() -> api.enviarCifrado(GestoPagoApi.SEND_TX, "tk", "{}", 1))
                .isInstanceOf(GestoPagoApi.SinRespuestaException.class);
    }

    @Test
    void urlSinHttps_noArranca() {
        ReflectionTestUtils.setField(api, "url", "http://gestopago.portalventas.net");

        assertThatThrownBy(() -> api.validarTransporteSeguro()).isInstanceOf(IllegalStateException.class);
    }
}
