package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.entity.onboarding.ProductoPago;
import com.proyecto.servicios.model.catalogo.ServicioCatalogoResponse;
import com.proyecto.servicios.repositorys.onboarding.ProductoPagoRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CatalogoServiceImplTest {

    @Mock
    private ProductoPagoRepository repositorio;

    private static ProductoPago producto(int idProducto, int idServicio, String servicio, String categoria,
                                         String min, String max, Integer consulta) {
        ProductoPago p = new ProductoPago();
        p.setIdProducto(idProducto);
        p.setIdServicio(idServicio);
        p.setServicio(servicio);
        p.setNombre(servicio + " " + idProducto);
        p.setCategoria(categoria);
        p.setTipoDestino(ProductoPago.DESTINO_TELEFONO);
        p.setMontoMinimo(new BigDecimal(min));
        p.setMontoMaximo(new BigDecimal(max));
        p.setComision(BigDecimal.ZERO);
        p.setIdProductoConsulta(consulta);
        p.setActivo(true);
        return p;
    }

    @Test
    void agrupaLosProductosPorProveedorConSuLogo() {
        when(repositorio.findByActivoTrueOrderByCategoriaAscServicioAscNombreAsc()).thenReturn(List.of(
                producto(1, 2, "Telcel", "Recargas", "50", "50", null),
                producto(2, 2, "Telcel", "Recargas", "100", "100", null),
                producto(205, 76, "CFE", "Servicios", "1", "10000", 272)));

        List<ServicioCatalogoResponse> catalogo = new CatalogoServiceImpl(repositorio).obtenerCatalogo();

        assertThat(catalogo).hasSize(2);
        ServicioCatalogoResponse telcel = catalogo.get(0);
        assertThat(telcel.getServicio()).isEqualTo("Telcel");
        assertThat(telcel.getLogoUrl()).isEqualTo("/catalogo/logo/2");
        assertThat(telcel.getProductos()).hasSize(2);
        assertThat(telcel.getProductos().get(0).getMontoFijo()).isEqualByComparingTo("50");
        assertThat(telcel.isVerificaReferencia()).isFalse();

        ServicioCatalogoResponse cfe = catalogo.get(1);
        assertThat(cfe.isVerificaReferencia()).isTrue();
        assertThat(cfe.getProductos().get(0).getMontoFijo()).isNull();
    }

    @Test
    void logo_seDescargaUnaSolaVezYSeGuardaEnMemoria() {
        AtomicInteger descargas = new AtomicInteger();
        CatalogoServiceImpl servicio = new CatalogoServiceImpl(repositorio) {
            @Override
            protected byte[] descargarLogo(int idServicio) {
                descargas.incrementAndGet();
                return idServicio == 79 ? new byte[]{1, 2, 3} : new byte[0];
            }
        };

        assertThat(servicio.obtenerLogo(79)).hasValueSatisfying(png -> assertThat(png).hasSize(3));
        assertThat(servicio.obtenerLogo(79)).isPresent();
        assertThat(servicio.obtenerLogo(5)).isEmpty();
        assertThat(servicio.obtenerLogo(0)).isEmpty();
        assertThat(descargas).hasValue(2);
    }

    @Test
    void logo_errorDeRedNoSeRecuerda() {
        AtomicInteger descargas = new AtomicInteger();
        CatalogoServiceImpl servicio = new CatalogoServiceImpl(repositorio) {
            @Override
            protected byte[] descargarLogo(int idServicio) {
                descargas.incrementAndGet();
                return null;
            }
        };

        assertThat(servicio.obtenerLogo(79)).isEmpty();
        assertThat(servicio.obtenerLogo(79)).isEmpty();
        assertThat(descargas).hasValue(2);
    }
}
