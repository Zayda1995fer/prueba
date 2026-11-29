package com.proyecto.servicios.service;

import com.proyecto.servicios.model.catalogo.ServicioCatalogoResponse;

import java.util.List;
import java.util.Optional;

public interface CatalogoService {

    /** Catálogo de servicios activos con sus productos, agrupado por proveedor. */
    List<ServicioCatalogoResponse> obtenerCatalogo();

    /** Logo PNG del proveedor (se descarga de GestoPago una vez y se guarda en memoria). */
    Optional<byte[]> obtenerLogo(int idServicio);
}
