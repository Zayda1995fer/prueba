package com.proyecto.servicios.controller;

import com.proyecto.servicios.model.RespuestaExitosa;
import com.proyecto.servicios.model.catalogo.ServicioCatalogoResponse;
import com.proyecto.servicios.service.CatalogoService;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.concurrent.TimeUnit;

/** Catálogo público de servicios y productos de GestoPago (no requiere sesión). */
@RestController
public class CatalogoController {

    private final CatalogoService catalogoService;

    public CatalogoController(CatalogoService catalogoService) {
        this.catalogoService = catalogoService;
    }

    @GetMapping(value = "/catalogo", produces = MediaType.APPLICATION_JSON_VALUE)
    public ResponseEntity<RespuestaExitosa<List<ServicioCatalogoResponse>>> obtenerCatalogo() {
        return ResponseEntity.ok()
                .cacheControl(CacheControl.maxAge(10, TimeUnit.MINUTES))
                .body(RespuestaExitosa.de(HttpStatus.OK, "Catálogo consultado correctamente",
                        catalogoService.obtenerCatalogo()));
    }
}
