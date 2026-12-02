package com.proyecto.servicios.client;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.Cipher;
import javax.crypto.spec.IvParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.util.Base64;

/**
 * Cifra el JSON que se manda a GestoPago en el campo "signed" (AES-256-CBC, PKCS5, Base64),
 * con la llave y el IV que entrega el proveedor. Ambos se leen de variables de entorno.
 */
@Slf4j
@Component
public class CifradorGestoPago {

    private static final String ALGORITMO = "AES/CBC/PKCS5Padding";

    private final byte[] llave;
    private final byte[] iv;

    public CifradorGestoPago(@Value("${gestopago.cifrado.llave:}") String llaveBase64,
                             @Value("${gestopago.cifrado.iv:}") String ivBase64) {
        this.llave = decodificar(llaveBase64);
        this.iv = decodificar(ivBase64);
        if (llave.length != 32 || iv.length != 16) {
            log.warn("GestoPago: faltan GESTOPAGO_AES_KEY / GESTOPAGO_AES_IV (o no son válidas): los pagos y la "
                    + "validación de referencias se rechazarán hasta configurarlas");
        }
    }

    public String cifrar(String textoPlano) {
        return Base64.getEncoder().encodeToString(ejecutar(Cipher.ENCRYPT_MODE,
                textoPlano.getBytes(StandardCharsets.UTF_8)));
    }

    public String descifrar(String cifradoBase64) {
        return new String(ejecutar(Cipher.DECRYPT_MODE, Base64.getDecoder().decode(cifradoBase64)),
                StandardCharsets.UTF_8);
    }

    private byte[] ejecutar(int modo, byte[] datos) {
        if (llave.length != 32 || iv.length != 16) {
            throw new ConfiguracionGestoPagoException(
                    "Configura GESTOPAGO_AES_KEY (32 bytes en Base64) y GESTOPAGO_AES_IV (16 bytes en Base64)");
        }
        try {
            Cipher cipher = Cipher.getInstance(ALGORITMO);
            cipher.init(modo, new SecretKeySpec(llave, "AES"), new IvParameterSpec(iv));
            return cipher.doFinal(datos);
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException("No fue posible cifrar el payload de GestoPago", e);
        }
    }

    private static byte[] decodificar(String base64) {
        if (base64 == null || base64.isBlank()) {
            return new byte[0];
        }
        return Base64.getDecoder().decode(base64.trim());
    }
}
