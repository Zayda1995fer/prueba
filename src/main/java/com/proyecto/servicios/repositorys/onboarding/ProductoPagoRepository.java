package com.proyecto.servicios.repositorys.onboarding;

import com.proyecto.servicios.entity.onboarding.ProductoPago;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface ProductoPagoRepository extends JpaRepository<ProductoPago, Integer> {

    List<ProductoPago> findByActivoTrueOrderByCategoriaAscServicioAscNombreAsc();

    List<ProductoPago> findByIdServicioAndActivoTrueOrderByMontoMinimoAscNombreAsc(Integer idServicio);
}
