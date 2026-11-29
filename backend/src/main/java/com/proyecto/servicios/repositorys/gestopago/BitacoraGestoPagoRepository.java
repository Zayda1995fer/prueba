package com.proyecto.servicios.repositorys.gestopago;

import com.proyecto.servicios.entity.gestopago.BitacoraGestoPago;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface BitacoraGestoPagoRepository extends JpaRepository<BitacoraGestoPago, Integer> {
}
