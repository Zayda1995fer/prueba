package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.model.notificacion.ResumenOperacion;
import com.proyecto.servicios.service.EnviadorCorreo;
import com.proyecto.servicios.service.NotificacionService;
import jakarta.annotation.PostConstruct;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.time.format.DateTimeFormatter;
import java.util.Locale;
import java.util.concurrent.Executor;
import java.util.concurrent.Executors;

/**
 * Arma los correos y los entrega al {@link EnviadorCorreo}. Si el envío falla solo se registra en el
 * log: la operación ya se registró y no se revierte. El aviso de la operación sale en segundo plano
 * para no retrasar la respuesta de la API.
 */
@Slf4j
@Service
public class NotificacionServiceImpl implements NotificacionService {

    private static final DateTimeFormatter FORMATO_FECHA = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm:ss");
    private static final String MORADO = "#5B2EC9";

    private final EnviadorCorreo enviador;
    private final Executor ejecutor;

    @Value("${app.notificaciones.activo:false}")
    private boolean activo;

    @Value("${app.notificaciones.remitente:}")
    private String remitente;

    @Value("${app.notificaciones.nombre-remitente:Pago de Servicios}")
    private String nombreRemitente = "Pago de Servicios";

    @Autowired
    public NotificacionServiceImpl(EnviadorCorreo enviador) {
        this(enviador, Executors.newFixedThreadPool(2, r -> {
            Thread hilo = new Thread(r, "correo-operaciones");
            hilo.setDaemon(true);
            return hilo;
        }));
    }

    /** Las pruebas inyectan un ejecutor directo para no depender de hilos. */
    NotificacionServiceImpl(EnviadorCorreo enviador, Executor ejecutor) {
        this.enviador = enviador;
        this.ejecutor = ejecutor;
    }

    /** Deja en los registros si el correo está listo; así se ve por qué no llega sin tener que adivinar. */
    @PostConstruct
    void registrarEstado() {
        if (!activo) {
            log.warn("Correo DESACTIVADO: pon NOTIFICACIONES_ACTIVO=true para que lleguen los avisos y los códigos 2FA");
        } else if (remitente == null || remitente.isBlank()) {
            log.warn("Correo activado pero SIN remitente: falta MAIL_REMITENTE (debe estar verificado en Brevo)");
        } else {
            log.info("Correo ACTIVADO con remitente configurado");
        }
    }

    /** Motivo seguro para el registro: los mensajes propios (p. ej. "Brevo respondió HTTP 401") no traen datos personales. */
    private static String motivo(Exception e) {
        return e instanceof IllegalStateException && e.getMessage() != null ? e.getMessage() : e.getClass().getSimpleName();
    }

    // ------------------------------------------------------------------
    // Operación de pago (exitosa, rechazada o pendiente)
    // ------------------------------------------------------------------

    @Override
    public void notificarOperacion(ResumenOperacion r) {
        if (!activo) {
            log.info("Notificaciones por correo desactivadas, no se envía aviso");
            return;
        }
        if (r.correo() == null || r.correo().isBlank() || remitente == null || remitente.isBlank()) {
            log.warn("No se envía el aviso de la operación: falta el correo del cliente o el remitente");
            return;
        }
        ejecutor.execute(() -> {
            try {
                enviador.enviar(remitente, nombreRemitente, r.correo(), r.nombreCliente(),
                        asunto(r), texto(r), html(r));
                log.info("Aviso de operación enviado, estado={}", r.estado());
            } catch (Exception e) {
                log.error("No fue posible enviar el aviso de la operación ({})", motivo(e));
            }
        });
    }

    static String asunto(ResumenOperacion r) {
        return switch (r.estado()) {
            case EXITOSO -> "Pago realizado: " + r.servicio();
            case RECHAZADO -> "Pago rechazado: " + r.servicio();
            case PENDIENTE -> "Pago en confirmación: " + r.servicio();
            case EN_REVISION -> "Pago en revisión: " + r.servicio();
        };
    }

    private static String titulo(ResumenOperacion r) {
        return switch (r.estado()) {
            case EXITOSO -> "Tu pago se realizó correctamente";
            case RECHAZADO -> "Tu pago no se pudo realizar";
            case PENDIENTE -> "Tu pago está en confirmación";
            case EN_REVISION -> "Tu pago está en revisión";
        };
    }

    private static String explicacion(ResumenOperacion r) {
        return switch (r.estado()) {
            case EXITOSO -> "El proveedor confirmó tu pago.";
            case RECHAZADO -> "El proveedor no aplicó el pago"
                    + (vacio(r.motivo()) ? "." : ": " + r.motivo() + ".")
                    + " No se realizó ningún cargo a tu cuenta: el monto ya fue devuelto.";
            case PENDIENTE -> "El proveedor aún no confirma el pago. El monto queda retenido y se confirmará o se "
                    + "devolverá automáticamente. Te avisaremos por este medio cuando se resuelva.";
            case EN_REVISION -> "No fue posible confirmar el pago con el proveedor. Un asesor lo revisará; "
                    + "el monto sigue retenido hasta resolverlo.";
        };
    }

    private static String texto(ResumenOperacion r) {
        StringBuilder t = new StringBuilder();
        t.append(String.format("Hola %s,%n%n", r.nombreCliente()));
        t.append(titulo(r)).append('.').append(System.lineSeparator());
        t.append(explicacion(r)).append(System.lineSeparator()).append(System.lineSeparator());
        for (String[] fila : filas(r)) {
            t.append(fila[0]).append(": ").append(fila[1]).append(System.lineSeparator());
        }
        t.append(System.lineSeparator()).append("Si no reconoces esta operación, comunícate con nosotros.");
        return t.toString();
    }

    private static String html(ResumenOperacion r) {
        String color = switch (r.estado()) {
            case EXITOSO -> "#14804A";
            case RECHAZADO -> "#C62828";
            default -> "#B26A00";
        };
        StringBuilder h = new StringBuilder();
        h.append("<div style=\"font-family:Arial,Helvetica,sans-serif;max-width:560px;margin:auto;")
                .append("border:1px solid #E3E0F0;border-radius:14px;overflow:hidden\">");
        h.append("<div style=\"background:").append(MORADO).append(";color:#fff;padding:18px 24px;font-size:18px\">")
                .append("Pago de Servicios</div>");
        h.append("<div style=\"padding:24px\">");
        h.append("<p style=\"margin:0 0 8px\">Hola ").append(esc(r.nombreCliente())).append(",</p>");
        h.append("<h2 style=\"margin:0 0 8px;color:").append(color).append("\">").append(esc(titulo(r))).append("</h2>");
        h.append("<p style=\"margin:0 0 16px;color:#444\">").append(esc(explicacion(r))).append("</p>");
        h.append("<table style=\"width:100%;border-collapse:collapse\">");
        for (String[] fila : filas(r)) {
            h.append("<tr><td style=\"padding:8px 0;border-top:1px solid #EEE;color:#777\">").append(esc(fila[0]))
                    .append("</td><td style=\"padding:8px 0;border-top:1px solid #EEE;text-align:right;")
                    .append("font-weight:bold\">").append(esc(fila[1])).append("</td></tr>");
        }
        h.append("</table>");
        h.append("<p style=\"margin:20px 0 0;color:#777;font-size:12px\">")
                .append("Si no reconoces esta operación, comunícate con nosotros.</p>");
        h.append("</div></div>");
        return h.toString();
    }

    /** Filas "etiqueta, valor" del resumen. Solo se incluye lo que existe. */
    private static java.util.List<String[]> filas(ResumenOperacion r) {
        java.util.List<String[]> filas = new java.util.ArrayList<>();
        filas.add(new String[]{"Estado", switch (r.estado()) {
            case EXITOSO -> "Exitoso";
            case RECHAZADO -> "Rechazado";
            case PENDIENTE -> "Pendiente de confirmar";
            case EN_REVISION -> "En revisión";
        }});
        filas.add(new String[]{"Servicio", r.servicio()});
        if (!vacio(r.producto()) && !r.producto().equals(r.servicio())) {
            filas.add(new String[]{"Producto", r.producto()});
        }
        if (!vacio(r.destinoEnmascarado())) {
            filas.add(new String[]{"Referencia", r.destinoEnmascarado()});
        }
        filas.add(new String[]{"Monto", dinero(r.monto())});
        if (r.comision() != null && r.comision().signum() > 0) {
            filas.add(new String[]{"Comisión", dinero(r.comision())});
        }
        if (!vacio(r.folio())) {
            filas.add(new String[]{"Folio de autorización", r.folio()});
        }
        if (!vacio(r.ticket())) {
            filas.add(new String[]{"Ticket del proveedor", r.ticket()});
        }
        filas.add(new String[]{"Cuenta", "•••• " + r.terminacionCuenta()});
        filas.add(new String[]{"Saldo disponible", dinero(r.saldoActual())});
        filas.add(new String[]{"Fecha", r.fecha().format(FORMATO_FECHA)});
        filas.add(new String[]{"Id de la operación", r.idOperacion()});
        return filas;
    }

    // ------------------------------------------------------------------
    // Código 2FA
    // ------------------------------------------------------------------

    @Override
    public boolean enviarCodigo2fa(String correo, String nombreCliente, String codigo, int vigenciaMinutos) {
        if (!activo || remitente == null || remitente.isBlank()) {
            return false;
        }
        try {
            String texto = String.format(Locale.US,
                    "Hola %s,%n%nTu código de verificación es: %s%n%n"
                            + "Vence en %d minutos. No lo compartas con nadie.%n"
                            + "Si no estás haciendo un pago, ignora este mensaje.",
                    nombreCliente, codigo, vigenciaMinutos);
            String html = "<div style=\"font-family:Arial,sans-serif;max-width:480px;margin:auto\">"
                    + "<p>Hola " + esc(nombreCliente) + ",</p>"
                    + "<p>Tu código de verificación es:</p>"
                    + "<p style=\"font-size:32px;letter-spacing:6px;font-weight:bold;color:" + MORADO + "\">"
                    + esc(codigo) + "</p>"
                    + "<p>Vence en " + vigenciaMinutos + " minutos. No lo compartas con nadie.<br>"
                    + "Si no estás haciendo un pago, ignora este mensaje.</p></div>";
            enviador.enviar(remitente, nombreRemitente, correo, nombreCliente,
                    "Tu código para autorizar el pago", texto, html);
            log.info("Código 2FA enviado por correo");
            return true;
        } catch (Exception e) {
            log.error("No fue posible enviar el código 2FA ({})", motivo(e));
            return false;
        }
    }

    // ------------------------------------------------------------------
    // Apoyo
    // ------------------------------------------------------------------

    private static String dinero(java.math.BigDecimal monto) {
        return monto == null ? "-" : String.format(Locale.US, "$%,.2f", monto);
    }

    private static boolean vacio(String texto) {
        return texto == null || texto.isBlank();
    }

    /** Escapa HTML: el motivo viene del proveedor y el nombre lo escribió el usuario. */
    static String esc(String texto) {
        if (texto == null) {
            return "";
        }
        return texto.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }
}
