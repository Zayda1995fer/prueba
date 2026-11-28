package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.entity.onboarding.ProductoPago;
import com.proyecto.servicios.model.catalogo.ProductoCatalogoResponse;
import com.proyecto.servicios.model.catalogo.ServicioCatalogoResponse;
import com.proyecto.servicios.repositorys.onboarding.ProductoPagoRepository;
import com.proyecto.servicios.service.CatalogoService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;

/**
 * El catálogo sale de la BD propia: GestoPago pide no usar getProductList como fuente del
 * frontend (máximo 3 llamadas al día). Los datos se cargaron del catálogo oficial (migración V4).
 */
@Slf4j
@Service
public class CatalogoServiceImpl implements CatalogoService {

    public static final String RUTA_LOGO = "/catalogo/logo/";
    private static final byte[] SIN_LOGO = new byte[0];
    private static final int TAMANO_MAXIMO_LOGO = 512 * 1024;

    private final ProductoPagoRepository productoRepository;
    private final Map<Integer, byte[]> logos = new ConcurrentHashMap<>();
    private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

    @Value("${gestopago.logos.url:https://gestopago.portalventas.net/sistema/images/gestopago/servicios/}")
    private String urlLogos = "https://gestopago.portalventas.net/sistema/images/gestopago/servicios/";

    public CatalogoServiceImpl(ProductoPagoRepository productoRepository) {
        this.productoRepository = productoRepository;
    }

    @Override
    public List<ServicioCatalogoResponse> obtenerCatalogo() {
        Map<Integer, ServicioCatalogoResponse> servicios = new LinkedHashMap<>();
        for (ProductoPago p : productoRepository.findByActivoTrueOrderByCategoriaAscServicioAscNombreAsc()) {
            ServicioCatalogoResponse servicio = servicios.computeIfAbsent(p.getIdServicio(), id -> {
                ServicioCatalogoResponse nuevo = new ServicioCatalogoResponse();
                nuevo.setIdServicio(id);
                nuevo.setServicio(p.getServicio() != null ? p.getServicio() : p.getNombre());
                nuevo.setCategoria(p.getCategoria() != null ? p.getCategoria() : "Otros");
                nuevo.setLogoUrl(RUTA_LOGO + id);
                nuevo.setProductos(new ArrayList<>());
                return nuevo;
            });
            if (p.getIdProductoConsulta() != null) {
                servicio.setVerificaReferencia(true);
            }
            servicio.getProductos().add(aProducto(p));
        }
        return new ArrayList<>(servicios.values());
    }

    @Override
    public Optional<byte[]> obtenerLogo(int idServicio) {
        if (idServicio <= 0) {
            return Optional.empty();
        }
        byte[] logo = logos.computeIfAbsent(idServicio, this::descargarLogo);
        return logo == null || logo.length == 0 ? Optional.empty() : Optional.of(logo);
    }

    /** Descarga el PNG público de GestoPago. Si no existe se recuerda para no volver a pedirlo. */
    protected byte[] descargarLogo(int idServicio) {
        try {
            HttpRequest peticion = HttpRequest.newBuilder(URI.create(urlLogos + idServicio + ".png"))
                    .timeout(Duration.ofSeconds(10)).GET().build();
            HttpResponse<byte[]> respuesta = http.send(peticion, HttpResponse.BodyHandlers.ofByteArray());
            byte[] cuerpo = respuesta.body();
            if (respuesta.statusCode() == 200 && cuerpo != null && cuerpo.length > 0
                    && cuerpo.length <= TAMANO_MAXIMO_LOGO) {
                return cuerpo;
            }
            log.warn("GestoPago no tiene logo para el servicio {} (HTTP {})", idServicio, respuesta.statusCode());
        } catch (IOException e) {
            log.warn("No se pudo descargar el logo del servicio {} ({})", idServicio, e.getClass().getSimpleName());
            return null; // Error de red: computeIfAbsent no guarda null, se reintentará después
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
        return SIN_LOGO;
    }

    static ProductoCatalogoResponse aProducto(ProductoPago p) {
        ProductoCatalogoResponse r = new ProductoCatalogoResponse();
        r.setIdProducto(p.getIdProducto());
        r.setIdServicio(p.getIdServicio());
        r.setNombre(p.getNombre());
        r.setTipoDestino(p.getTipoDestino());
        r.setMontoMinimo(p.getMontoMinimo());
        r.setMontoMaximo(p.getMontoMaximo());
        if (p.getMontoMinimo() != null && p.getMontoMinimo().compareTo(p.getMontoMaximo()) == 0) {
            r.setMontoFijo(p.getMontoMinimo());
        }
        r.setComision(p.getComision());
        r.setLeyenda(p.getLeyenda());
        return r;
    }
}
