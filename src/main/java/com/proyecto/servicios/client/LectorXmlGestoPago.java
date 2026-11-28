package com.proyecto.servicios.client;

import com.proyecto.servicios.model.gestopago.RespuestaGestoPago;
import org.w3c.dom.Document;
import org.w3c.dom.Element;
import org.w3c.dom.Node;
import org.w3c.dom.NodeList;
import org.xml.sax.InputSource;

import javax.xml.XMLConstants;
import javax.xml.parsers.DocumentBuilder;
import javax.xml.parsers.DocumentBuilderFactory;
import java.io.StringReader;
import java.util.Optional;

/**
 * Lee las respuestas XML de GestoPago. El parser tiene deshabilitados DTD y entidades
 * externas (evita ataques XXE). Si el texto no es XML válido devuelve Optional.empty():
 * quien llama decide (en un pago eso es "resultado desconocido", nunca "rechazado").
 */
public final class LectorXmlGestoPago {

    private LectorXmlGestoPago() {
    }

    public static Optional<RespuestaGestoPago> leer(String xml) {
        if (xml == null || !xml.trim().startsWith("<")) {
            return Optional.empty();
        }
        try {
            Element raiz = documento(xml).getDocumentElement();
            Element mensaje = primero(raiz, "MENSAJE");
            return Optional.of(RespuestaGestoPago.builder()
                    .codigo(texto(mensaje, "CODIGO"))
                    .texto(texto(mensaje, "TEXTO"))
                    .referencia(texto(mensaje, "REFERENCIA"))
                    .pin(primeroNoVacio(texto(mensaje, "PIN"), texto(raiz, "PIN")))
                    .leyenda(primeroNoVacio(texto(mensaje, "legend"), texto(raiz, "legend")))
                    .saldo(primeroNoVacio(texto(mensaje, "SALDO"), texto(raiz, "SALDO")))
                    .idTx(primeroNoVacio(texto(raiz, "ID_TX"), texto(mensaje, "ID_TX")))
                    .numAutorizacion(texto(raiz, "NUM_AUTORIZACION"))
                    .monto(texto(raiz, "MONTO"))
                    .comision(texto(raiz, "COMISION"))
                    .fecha(texto(raiz, "FECHA"))
                    .build());
        } catch (Exception e) {
            return Optional.empty();
        }
    }

    private static Document documento(String xml) throws Exception {
        DocumentBuilderFactory fabrica = DocumentBuilderFactory.newInstance();
        fabrica.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
        fabrica.setFeature("http://xml.org/sax/features/external-general-entities", false);
        fabrica.setFeature("http://xml.org/sax/features/external-parameter-entities", false);
        fabrica.setAttribute(XMLConstants.ACCESS_EXTERNAL_DTD, "");
        fabrica.setAttribute(XMLConstants.ACCESS_EXTERNAL_SCHEMA, "");
        fabrica.setXIncludeAware(false);
        fabrica.setExpandEntityReferences(false);
        DocumentBuilder builder = fabrica.newDocumentBuilder();
        builder.setErrorHandler(null);
        return builder.parse(new InputSource(new StringReader(xml.trim())));
    }

    /** Hijo directo con ese nombre (no busca en nietos, para no confundir SALDO de MENSAJE con el de RESPONSE). */
    private static Element primero(Element padre, String nombre) {
        if (padre == null) {
            return null;
        }
        NodeList hijos = padre.getChildNodes();
        for (int i = 0; i < hijos.getLength(); i++) {
            Node nodo = hijos.item(i);
            if (nodo.getNodeType() == Node.ELEMENT_NODE && nombre.equals(nodo.getNodeName())) {
                return (Element) nodo;
            }
        }
        return null;
    }

    private static String texto(Element padre, String nombre) {
        Element elemento = primero(padre, nombre);
        if (elemento == null) {
            return null;
        }
        String valor = elemento.getTextContent();
        return valor == null || valor.isBlank() ? null : valor.trim();
    }

    private static String primeroNoVacio(String a, String b) {
        return a != null ? a : b;
    }
}
