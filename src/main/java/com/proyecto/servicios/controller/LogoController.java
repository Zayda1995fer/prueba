package com.proyecto.servicios.controller;

import com.proyecto.servicios.service.CatalogoService;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

import java.util.concurrent.TimeUnit;

/**
 * Logos de los proveedores. Es la única ruta con @PathVariable del proyecto: una imagen se pide
 * con una URL (&lt;img src&gt;), no puede llevar body. Se sirve desde este backend porque el servidor
 * de GestoPago no permite CORS y la app web no podría dibujarlos.
 */
@RestController
public class LogoController {

    private final CatalogoService catalogoService;

    public LogoController(CatalogoService catalogoService) {
        this.catalogoService = catalogoService;
    }

    @GetMapping(value = "/catalogo/logo/{idServicio:[0-9]{1,6}}", produces = MediaType.IMAGE_PNG_VALUE)
    public ResponseEntity<byte[]> logo(@PathVariable("idServicio") int idServicio) {
        return catalogoService.obtenerLogo(idServicio)
                .map(png -> ResponseEntity.ok()
                        .cacheControl(CacheControl.maxAge(7, TimeUnit.DAYS).cachePublic())
                        .contentType(MediaType.IMAGE_PNG)
                        .body(png))
                .orElseGet(() -> ResponseEntity.notFound().build());
    }
}
