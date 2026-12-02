package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.client.ConfiguracionGestoPagoException;
import com.proyecto.servicios.client.GestoPagoApi;
import com.proyecto.servicios.client.GestoPagoApi.RespuestaHttp;
import com.proyecto.servicios.entity.gestopago.GestoPagoToken;
import com.proyecto.servicios.entity.onboarding.Pago;
import com.proyecto.servicios.entity.onboarding.ProductoPago;
import com.proyecto.servicios.exception.CatalogoError;
import com.proyecto.servicios.exception.NegocioException;
import com.proyecto.servicios.model.gestopago.ResultadoGestoPago;
import com.proyecto.servicios.service.GestoPagoGateway.VerificacionReferencia;
import com.proyecto.servicios.service.GestoPagoTokenService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** Respuestas tomadas de la especificación de GestoPago (Postman). */
@ExtendWith(MockitoExtension.class)
class GestoPagoGatewayImplTest {

    static final String XML_EXITO = """
            <?xml version='1.0' encoding='UTF-8'?>
            <RESPONSE><ID_TX>291620941</ID_TX><NUM_AUTORIZACION>100074211</NUM_AUTORIZACION><SALDO>154997.91</SALDO>
            <COMISION>6.0</COMISION><FECHA>25/Feb/2022 18:59:34</FECHA><MONTO>937.99</MONTO>
            <MENSAJE><CODIGO>01</CODIGO><TEXTO>Operacion realizada con exito</TEXTO><REFERENCIA>25720381</REFERENCIA></MENSAJE>
            </RESPONSE>""";
    static final String XML_PIN = """
            <RESPONSE><ID_TX>291676393</ID_TX><NUM_AUTORIZACION>65765544</NUM_AUTORIZACION>
            <MENSAJE><CODIGO>01</CODIGO><PIN>40919958</PIN><legend><![CDATA[Visita www.netflix.com/codigo]]></legend></MENSAJE>
            </RESPONSE>""";
    static final String XML_SALDO_INSUFICIENTE = """
            <RESPONSE><NUM_AUTORIZACION>-1</NUM_AUTORIZACION>
            <MENSAJE><CODIGO>02</CODIGO><TEXTO>Saldo insuficiente</TEXTO></MENSAJE></RESPONSE>""";
    static final String XML_TIMEOUT = """
            <RESPONSE><NUM_AUTORIZACION>-1</NUM_AUTORIZACION><MENSAJE><CODIGO>82</CODIGO>
            <TEXTO>Tiempo de espera alcanzado, la transacción no ha sido registrada</TEXTO></MENSAJE></RESPONSE>""";
    static final String XML_CONFIRM_APLICADA = """
            <RESPONSE><NUM_AUTORIZACION>100024988</NUM_AUTORIZACION><MENSAJE><CODIGO>06</CODIGO>
            <TEXTO>La transaccion fue aplicada exitosamente. Autorizacion [100024988] idTicket[291437188]</TEXTO>
            <ID_TX>291437188</ID_TX></MENSAJE></RESPONSE>""";
    static final String XML_CONFIRM_NO_APLICADA = """
            <RESPONSE><NUM_AUTORIZACION>0</NUM_AUTORIZACION><MENSAJE><CODIGO>70</CODIGO>
            <TEXTO>La transaccion no fue aplicada</TEXTO><ID_TX>-1</ID_TX></MENSAJE></RESPONSE>""";
    static final String TOKEN_EXPIRADO =
            "{ \"success\": false, \"token\": \"EXPIRED\", \"message\": \"Your token is expired.\" }";

    @Mock
    private GestoPagoApi api;
    @Mock
    private GestoPagoTokenService tokenService;

    private GestoPagoGatewayImpl gateway;
    private Pago pago;
    private ProductoPago producto;

    @BeforeEach
    void setUp() {
        gateway = new GestoPagoGatewayImpl(api, tokenService);
        ReflectionTestUtils.setField(gateway, "idDistribuidor", 83);
        ReflectionTestUtils.setField(gateway, "codigoDispositivo", "GPS83-TPV-17");

        pago = new Pago();
        pago.setId(10);
        pago.setPayloadTx("{\"idProducto\":205,\"idServicio\":76}");
        producto = new ProductoPago();
        producto.setIdProducto(205);
        producto.setIdServicio(76);
    }

    private void conToken(String token) {
        GestoPagoToken t = new GestoPagoToken();
        t.setToken(token);
        when(tokenService.obtenerTokenActivo(83, "GPS83-TPV-17")).thenReturn(Optional.of(t));
    }

    private void respondeEnvio(int status, String cuerpo) {
        when(api.enviarCifrado(eq(GestoPagoApi.SEND_TX), anyString(), anyString(), eq(10)))
                .thenReturn(new RespuestaHttp(status, cuerpo));
    }

    // ------------------------------- sendTx -------------------------------

    @Test
    void envio_codigo01_esExitosoConAutorizacionYTicket() {
        conToken("tk");
        respondeEnvio(200, XML_EXITO);

        ResultadoGestoPago r = gateway.enviarPago(pago, producto);

        assertThat(r.getTipo()).isEqualTo(ResultadoGestoPago.Tipo.EXITOSO);
        assertThat(r.getFolio()).isEqualTo("100074211");
        assertThat(r.getIdTx()).isEqualTo("291620941");
        verify(api).enviarCifrado(GestoPagoApi.SEND_TX, "tk", pago.getPayloadTx(), 10);
    }

    @Test
    void envio_tarjetaDeRegalo_devuelveElPin() {
        conToken("tk");
        respondeEnvio(200, XML_PIN);

        ResultadoGestoPago r = gateway.enviarPago(pago, producto);

        assertThat(r.getTipo()).isEqualTo(ResultadoGestoPago.Tipo.EXITOSO);
        assertThat(r.getPin()).isEqualTo("40919958");
    }

    @Test
    void envio_codigoDeError_esRechazoConElTextoDelProveedor() {
        conToken("tk");
        respondeEnvio(200, XML_SALDO_INSUFICIENTE);

        ResultadoGestoPago r = gateway.enviarPago(pago, producto);

        assertThat(r.getTipo()).isEqualTo(ResultadoGestoPago.Tipo.RECHAZADO);
        assertThat(r.getCodigo()).isEqualTo("02");
        assertThat(r.getMensaje()).isEqualTo("Saldo insuficiente");
    }

    @Test
    void envio_codigo82_esIndeterminadoPorqueSeDebeConfirmar() {
        conToken("tk");
        respondeEnvio(200, XML_TIMEOUT);

        assertThat(gateway.enviarPago(pago, producto).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.INDETERMINADO);
    }

    @Test
    void envio_sinRespuesta_esIndeterminadoNuncaRechazo() {
        conToken("tk");
        when(api.enviarCifrado(any(), any(), any(), any()))
                .thenThrow(new GestoPagoApi.SinRespuestaException("timeout", null));

        assertThat(gateway.enviarPago(pago, producto).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.INDETERMINADO);
    }

    @Test
    void envio_respuestaQueNoEsXml_esIndeterminado() {
        conToken("tk");
        respondeEnvio(200, "<html>error</html");

        assertThat(gateway.enviarPago(pago, producto).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.INDETERMINADO);
    }

    @Test
    void envio_error500_esIndeterminado() {
        conToken("tk");
        respondeEnvio(500, "");

        assertThat(gateway.enviarPago(pago, producto).getCodigo()).isEqualTo("HTTP_500");
        assertThat(gateway.enviarPago(pago, producto).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.INDETERMINADO);
    }

    @Test
    void envio_error400_esRechazo() {
        conToken("tk");
        respondeEnvio(400, "");

        assertThat(gateway.enviarPago(pago, producto).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.RECHAZADO);
    }

    @Test
    void envio_429_esRechazoPorProveedorNoDisponible() {
        conToken("tk");
        respondeEnvio(429, "");

        ResultadoGestoPago r = gateway.enviarPago(pago, producto);
        assertThat(r.getTipo()).isEqualTo(ResultadoGestoPago.Tipo.RECHAZADO);
        assertThat(r.getError()).isEqualTo(CatalogoError.GESTOPAGO_NO_DISPONIBLE);
    }

    @Test
    void envio_tokenExpirado_seRenuevaYSeReintentaUnaVez() {
        GestoPagoToken viejo = new GestoPagoToken();
        viejo.setToken("viejo");
        GestoPagoToken nuevo = new GestoPagoToken();
        nuevo.setToken("nuevo");
        when(tokenService.obtenerTokenActivo(83, "GPS83-TPV-17")).thenReturn(Optional.of(viejo), Optional.of(nuevo));
        when(api.enviarCifrado(GestoPagoApi.SEND_TX, "viejo", pago.getPayloadTx(), 10))
                .thenReturn(new RespuestaHttp(403, TOKEN_EXPIRADO));
        when(api.enviarCifrado(GestoPagoApi.SEND_TX, "nuevo", pago.getPayloadTx(), 10))
                .thenReturn(new RespuestaHttp(200, XML_EXITO));

        assertThat(gateway.enviarPago(pago, producto).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.EXITOSO);
        verify(tokenService).renovarToken();
    }

    @Test
    void envio_tokenRechazadoDosVeces_esRechazoSinCargo() {
        conToken("tk");
        respondeEnvio(403, TOKEN_EXPIRADO);

        ResultadoGestoPago r = gateway.enviarPago(pago, producto);

        assertThat(r.getTipo()).isEqualTo(ResultadoGestoPago.Tipo.RECHAZADO);
        assertThat(r.getError()).isEqualTo(CatalogoError.GESTOPAGO_SIN_TOKEN);
        verify(api, times(2)).enviarCifrado(any(), any(), any(), any());
    }

    @Test
    void envio_sinToken_esRechazoYNoLlamaAlProveedor() {
        when(tokenService.obtenerTokenActivo(83, "GPS83-TPV-17")).thenReturn(Optional.empty());

        ResultadoGestoPago r = gateway.enviarPago(pago, producto);

        assertThat(r.getTipo()).isEqualTo(ResultadoGestoPago.Tipo.RECHAZADO);
        assertThat(r.getError()).isEqualTo(CatalogoError.GESTOPAGO_SIN_TOKEN);
        verify(api, never()).enviarCifrado(any(), any(), any(), any());
    }

    // ------------------------------- confirmTx -------------------------------

    @Test
    void confirmacion_mandaElMismoPayloadQueElEnvio() {
        conToken("tk");
        when(api.enviarCifrado(GestoPagoApi.CONFIRM_TX, "tk", pago.getPayloadTx(), 10))
                .thenReturn(new RespuestaHttp(200, XML_CONFIRM_APLICADA));

        ResultadoGestoPago r = gateway.consultarPago(pago);

        assertThat(r.getTipo()).isEqualTo(ResultadoGestoPago.Tipo.EXITOSO);
        assertThat(r.getFolio()).isEqualTo("100024988");
        assertThat(r.getIdTx()).isEqualTo("291437188");
    }

    @Test
    void confirmacion_codigo70_esRechazo() {
        conToken("tk");
        when(api.enviarCifrado(eq(GestoPagoApi.CONFIRM_TX), anyString(), anyString(), eq(10)))
                .thenReturn(new RespuestaHttp(200, XML_CONFIRM_NO_APLICADA));

        assertThat(gateway.consultarPago(pago).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.RECHAZADO);
    }

    @Test
    void confirmacion_codigoDesconocido_noDecideNada() {
        conToken("tk");
        when(api.enviarCifrado(eq(GestoPagoApi.CONFIRM_TX), anyString(), anyString(), eq(10)))
                .thenReturn(new RespuestaHttp(200, XML_SALDO_INSUFICIENTE));

        assertThat(gateway.consultarPago(pago).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.INDETERMINADO);
    }

    @Test
    void confirmacion_error400_noEsPruebaDeRechazo() {
        conToken("tk");
        when(api.enviarCifrado(eq(GestoPagoApi.CONFIRM_TX), anyString(), anyString(), eq(10)))
                .thenReturn(new RespuestaHttp(400, ""));

        assertThat(gateway.consultarPago(pago).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.INDETERMINADO);
    }

    @Test
    void confirmacion_sinToken_esIndeterminado() {
        when(tokenService.obtenerTokenActivo(83, "GPS83-TPV-17")).thenReturn(Optional.empty());

        assertThat(gateway.consultarPago(pago).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.INDETERMINADO);
    }

    // ------------------------------- verifyReference -------------------------------

    @Test
    void verificarReferencia_valida_devuelveElAdeudo() {
        conToken("tk");
        when(api.enviarCifrado(eq(GestoPagoApi.VERIFY_REFERENCE), eq("tk"), anyString(), isNull()))
                .thenReturn(new RespuestaHttp(200, "<RESPONSE><MENSAJE><CODIGO>01</CODIGO>"
                        + "<TEXTO>Referencia Valida</TEXTO><SALDO>1034.5</SALDO></MENSAJE></RESPONSE>"));

        VerificacionReferencia v = gateway.verificarReferencia(108, 272, "5610440665");

        assertThat(v.valida()).isTrue();
        assertThat(v.saldo()).isEqualByComparingTo(new BigDecimal("1034.5"));
        verify(api).enviarCifrado(GestoPagoApi.VERIFY_REFERENCE, "tk",
                "{\"idProducto\":272,\"idServicio\":108,\"referencia\":\"5610440665\"}", null);
    }

    @Test
    void verificarReferencia_invalida_devuelveElMotivo() {
        conToken("tk");
        when(api.enviarCifrado(eq(GestoPagoApi.VERIFY_REFERENCE), anyString(), anyString(), isNull()))
                .thenReturn(new RespuestaHttp(200, "<RESPONSE><MENSAJE><CODIGO>02</CODIGO>"
                        + "<TEXTO>Referencia Invalida</TEXTO></MENSAJE></RESPONSE>"));

        VerificacionReferencia v = gateway.verificarReferencia(107, 271, "TMX00000000000000000000000");

        assertThat(v.valida()).isFalse();
        assertThat(v.mensaje()).isEqualTo("Referencia Invalida");
    }

    @Test
    void verificarReferencia_sinRespuesta_avisaQueElProveedorNoEstaDisponible() {
        conToken("tk");
        when(api.enviarCifrado(any(), any(), any(), any()))
                .thenThrow(new GestoPagoApi.SinRespuestaException("x", null));

        assertThatThrownBy(() -> gateway.verificarReferencia(108, 272, "5610440665"))
                .isInstanceOf(NegocioException.class)
                .extracting(e -> ((NegocioException) e).getError())
                .isEqualTo(CatalogoError.GESTOPAGO_NO_DISPONIBLE);
    }

    @Test
    void verificarReferencia_error500_avisaQueElProveedorNoEstaDisponible() {
        conToken("tk");
        when(api.enviarCifrado(any(), any(), any(), any())).thenReturn(new RespuestaHttp(500, ""));

        assertThatThrownBy(() -> gateway.verificarReferencia(108, 272, "5610440665"))
                .isInstanceOf(NegocioException.class);
    }

    static final String XML_IP_NO_AUTORIZADA = "<RESPONSE><NUM_AUTORIZACION>-1</NUM_AUTORIZACION><MENSAJE><CODIGO>05</CODIGO>"
            + "<TEXTO>{validationCompleted=false, codigoDispositivo=GPS83-TPV-17, IP=1.2.3.4, isValid=false, "
            + "validIPS=(83): [3.3.3.3]}</TEXTO></MENSAJE></RESPONSE>";

    @Test
    void envio_ipNoAutorizada_esRechazoSinCargoConMensajeClaro() {
        conToken("tk");
        respondeEnvio(200, XML_IP_NO_AUTORIZADA);

        ResultadoGestoPago r = gateway.enviarPago(pago, producto);

        assertThat(r.getTipo()).isEqualTo(ResultadoGestoPago.Tipo.RECHAZADO);
        assertThat(r.getError()).isEqualTo(CatalogoError.GESTOPAGO_IP_NO_AUTORIZADA);
        assertThat(r.getMensaje()).isNull();
    }

    @Test
    void verificarReferencia_ipNoAutorizada_noRevelaLaListaDeIps() {
        conToken("tk");
        when(api.enviarCifrado(any(), any(), any(), any())).thenReturn(new RespuestaHttp(200, XML_IP_NO_AUTORIZADA));

        assertThatThrownBy(() -> gateway.verificarReferencia(108, 272, "5610440665"))
                .isInstanceOf(NegocioException.class)
                .hasMessageNotContaining("validIPS")
                .extracting(e -> ((NegocioException) e).getError())
                .isEqualTo(CatalogoError.GESTOPAGO_IP_NO_AUTORIZADA);
    }

    // ------------------------- claves de GestoPago sin configurar -------------------------

    @Test
    void envio_sinClavesDeCifrado_esRechazoLimpioYSeDevuelveElSaldo() {
        conToken("tk");
        when(api.enviarCifrado(any(), any(), any(), any()))
                .thenThrow(new ConfiguracionGestoPagoException("falta GESTOPAGO_AES_KEY"));

        ResultadoGestoPago r = gateway.enviarPago(pago, producto);

        // No salió nada hacia el proveedor: no queda "por conciliar", se rechaza
        assertThat(r.getTipo()).isEqualTo(ResultadoGestoPago.Tipo.RECHAZADO);
        assertThat(r.getCodigo()).isEqualTo("CONFIGURACION");
        assertThat(r.getError()).isEqualTo(CatalogoError.GESTOPAGO_NO_DISPONIBLE);
    }

    @Test
    void confirmacion_sinClavesDeCifrado_noDecideNada() {
        conToken("tk");
        when(api.enviarCifrado(any(), any(), any(), any()))
                .thenThrow(new ConfiguracionGestoPagoException("falta GESTOPAGO_AES_KEY"));

        assertThat(gateway.consultarPago(pago).getTipo()).isEqualTo(ResultadoGestoPago.Tipo.INDETERMINADO);
    }

    @Test
    void verificarReferencia_sinClavesDeCifrado_avisaQueElProveedorNoEstaDisponible() {
        conToken("tk");
        when(api.enviarCifrado(any(), any(), any(), any()))
                .thenThrow(new ConfiguracionGestoPagoException("falta GESTOPAGO_AES_KEY"));

        assertThatThrownBy(() -> gateway.verificarReferencia(108, 272, "5610440665"))
                .isInstanceOf(NegocioException.class)
                .extracting(e -> ((NegocioException) e).getError())
                .isEqualTo(CatalogoError.GESTOPAGO_NO_DISPONIBLE);
    }
}
