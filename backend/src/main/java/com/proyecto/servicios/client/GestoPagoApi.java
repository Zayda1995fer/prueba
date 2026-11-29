package com.proyecto.servicios.client;

/**
 * Llamadas HTTP a GestoPago, tal como las define su especificación:
 *  - authenticate: form-urlencoded con idDistribuidor, codigoDispositivo y password; responde JSON.
 *  - sendTx / confirmTx / verifyReference: form-urlencoded con "random" y "signed"
 *    (el JSON cifrado con AES-256-CBC); responden XML.
 * Todas llevan la cabecera X-API-Key y, salvo authenticate, "Authorization: Bearer token".
 * Cada llamada queda registrada en la bitácora (petición en claro y respuesta).
 */
public interface GestoPagoApi {

    String SEND_TX = "/sistema/service/sendTx.do";
    String CONFIRM_TX = "/sistema/service/confirmTx.do";
    String VERIFY_REFERENCE = "/sistema/service/verifyReference.do";

    /** Pide un token nuevo. Lanza SinRespuestaException si no hubo respuesta. */
    RespuestaHttp autenticar();

    /**
     * Envía el JSON cifrado a la operación indicada.
     * @throws SinRespuestaException si se agotó el tiempo o se cortó la conexión (resultado desconocido).
     */
    RespuestaHttp enviarCifrado(String ruta, String token, String jsonPlano, Integer pagoId);

    /** Respuesta HTTP en crudo. */
    record RespuestaHttp(int status, String cuerpo) {
    }

    /** No llegó respuesta: puede que el proveedor sí haya procesado la operación. */
    class SinRespuestaException extends RuntimeException {
        public SinRespuestaException(String mensaje, Throwable causa) {
            super(mensaje, causa);
        }
    }
}
