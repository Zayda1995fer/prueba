package com.proyecto.servicios.client;

import com.proyecto.servicios.model.gestopago.RespuestaGestoPago;
import org.junit.jupiter.api.Test;

import javax.crypto.Cipher;
import javax.crypto.spec.IvParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** Cifrado del payload "signed" y lectura de las respuestas XML de GestoPago. */
class ClienteGestoPagoTest {

    private static String aleatorioBase64(int bytes) {
        byte[] datos = new byte[bytes];
        new SecureRandom().nextBytes(datos);
        return Base64.getEncoder().encodeToString(datos);
    }

    @Test
    void cifrador_usaAes256CbcConLaLlaveYElIvDelProveedor() throws Exception {
        String llave = aleatorioBase64(32);
        String iv = aleatorioBase64(16);
        CifradorGestoPago cifrador = new CifradorGestoPago(llave, iv);
        String json = "{\"idServicio\":79,\"idProducto\":209,\"referencia\":\"40425475190118187271\"}";

        String cifrado = cifrador.cifrar(json);

        // Mismo resultado que el snippet de Java de la documentación de GestoPago
        Cipher esperado = Cipher.getInstance("AES/CBC/PKCS5Padding");
        esperado.init(Cipher.ENCRYPT_MODE, new SecretKeySpec(Base64.getDecoder().decode(llave), "AES"),
                new IvParameterSpec(Base64.getDecoder().decode(iv)));
        assertThat(cifrado).isEqualTo(Base64.getEncoder()
                .encodeToString(esperado.doFinal(json.getBytes(StandardCharsets.UTF_8))));
        assertThat(cifrador.descifrar(cifrado)).isEqualTo(json);
    }

    @Test
    void cifrador_sinLlaveConfigurada_avisaQueFaltanLasVariables() {
        CifradorGestoPago cifrador = new CifradorGestoPago("", null);

        assertThatThrownBy(() -> cifrador.cifrar("{}"))
                .isInstanceOf(ConfiguracionGestoPagoException.class)
                .hasMessageContaining("GESTOPAGO_AES_KEY");
    }

    @Test
    void lector_leeLosCamposDeUnaVentaExitosa() {
        Optional<RespuestaGestoPago> r = LectorXmlGestoPago.leer("""
                <?xml version='1.0' encoding='UTF-8'?>
                <RESPONSE><ID_TX>291437188</ID_TX><NUM_AUTORIZACION>100024988</NUM_AUTORIZACION><SALDO>157731.83</SALDO>
                <COMISION>0.7</COMISION><FECHA>25/Feb/2022 18:15:25</FECHA><MONTO>10.0</MONTO>
                <MENSAJE><CODIGO>01</CODIGO><TEXTO>Operacion realizada con exito</TEXTO><REFERENCIA></REFERENCIA></MENSAJE>
                </RESPONSE>""");

        assertThat(r).isPresent();
        assertThat(r.get().getCodigo()).isEqualTo("01");
        assertThat(r.get().getIdTx()).isEqualTo("291437188");
        assertThat(r.get().getNumAutorizacion()).isEqualTo("100024988");
        assertThat(r.get().getSaldo()).isEqualTo("157731.83");
        assertThat(r.get().getMonto()).isEqualTo("10.0");
        assertThat(r.get().getComision()).isEqualTo("0.7");
        assertThat(r.get().getFecha()).isEqualTo("25/Feb/2022 18:15:25");
        assertThat(r.get().getReferencia()).isNull();
    }

    @Test
    void lector_leeElSaldoDeVerifyReferenceDentroDeMensaje() {
        Optional<RespuestaGestoPago> r = LectorXmlGestoPago.leer(
                "<RESPONSE><MENSAJE><CODIGO>01</CODIGO><TEXTO>Referencia Valida</TEXTO><SALDO>1034.5</SALDO>"
                        + "</MENSAJE></RESPONSE>");

        assertThat(r).map(RespuestaGestoPago::getSaldo).contains("1034.5");
    }

    @Test
    void lector_textoQueNoEsXml_noSeInterpreta() {
        assertThat(LectorXmlGestoPago.leer(null)).isEmpty();
        assertThat(LectorXmlGestoPago.leer("{\"success\":false}")).isEmpty();
        assertThat(LectorXmlGestoPago.leer("<RESPONSE><MENSAJE>")).isEmpty();
    }

    @Test
    void lector_rechazaDtdParaEvitarXxe() {
        String ataque = "<?xml version=\"1.0\"?><!DOCTYPE r [<!ENTITY x SYSTEM \"file:///etc/passwd\">]>"
                + "<RESPONSE><MENSAJE><CODIGO>&x;</CODIGO></MENSAJE></RESPONSE>";

        assertThat(LectorXmlGestoPago.leer(ataque)).isEmpty();
    }
}
