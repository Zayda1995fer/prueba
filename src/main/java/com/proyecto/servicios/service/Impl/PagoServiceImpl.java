package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.entity.onboarding.Cuenta;
import com.proyecto.servicios.entity.onboarding.Pago;
import com.proyecto.servicios.entity.onboarding.ProductoPago;
import com.proyecto.servicios.exception.CatalogoError;
import com.proyecto.servicios.exception.NegocioException;
import com.proyecto.servicios.model.gestopago.ResultadoGestoPago;
import com.proyecto.servicios.model.onboarding.PagoConsultaRequest;
import com.proyecto.servicios.model.onboarding.PagoRequest;
import com.proyecto.servicios.model.onboarding.PagoResponse;
import com.proyecto.servicios.repositorys.onboarding.CuentaRepository;
import com.proyecto.servicios.repositorys.onboarding.PagoRepository;
import com.proyecto.servicios.repositorys.onboarding.ProductoPagoRepository;
import com.proyecto.servicios.service.GestoPagoGateway;
import com.proyecto.servicios.service.PagoService;
import com.proyecto.servicios.service.PagoTransaccionService;
import com.proyecto.servicios.service.PagoTransaccionService.Reserva;
import com.proyecto.servicios.service.ReferenciaService;
import com.proyecto.servicios.validation.ValidadorPago;
import com.proyecto.servicios.validation.VerificadorTitular;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * Orquesta el pago. Esta clase NO es transaccional a propósito:
 *   0) verifica que el cliente de la sesión sea el titular de la solicitud,
 *   1) valida contra el catálogo y exige que la referencia se haya validado antes,
 *   2) reserva el saldo (transacción corta),
 *   3) llama a GestoPago (sin transacción ni bloqueos abiertos),
 *   4) registra el resultado (transacción corta).
 * Así un proveedor lento nunca deja la cuenta bloqueada, y un fallo entre el paso 2 y el 4
 * lo resuelve la conciliación: el pago queda PENDIENTE con el saldo retenido.
 */
@Slf4j
@Service
public class PagoServiceImpl implements PagoService {

    private final ValidadorPago validador;
    private final PagoTransaccionService transacciones;
    private final GestoPagoGateway gateway;
    private final PagoRepository pagoRepository;
    private final ProductoPagoRepository productoRepository;
    private final CuentaRepository cuentaRepository;
    private final ReferenciaService referencias;

    @Value("${app.pagos.historial.limite:100}")
    private int limiteHistorial = 100;

    public PagoServiceImpl(ValidadorPago validador, PagoTransaccionService transacciones, GestoPagoGateway gateway,
                           PagoRepository pagoRepository, ProductoPagoRepository productoRepository,
                           CuentaRepository cuentaRepository, ReferenciaService referencias) {
        this.validador = validador;
        this.transacciones = transacciones;
        this.gateway = gateway;
        this.pagoRepository = pagoRepository;
        this.productoRepository = productoRepository;
        this.cuentaRepository = cuentaRepository;
        this.referencias = referencias;
    }

    @Override
    public PagoResponse pagar(PagoRequest request, Integer clienteAutenticado) {
        VerificadorTitular.verificar(clienteAutenticado, request.getIdUser());
        ProductoPago producto = validador.validar(request);
        exigirReferenciaValidada(request, producto);

        Reserva reserva = transacciones.reservar(request, producto);
        Pago pago = reserva.pago();

        if (reserva.repeticion()) {
            return respuestaDePagoExistente(pago, producto);
        }

        ResultadoGestoPago resultado = gateway.enviarPago(pago, producto);
        pago = transacciones.registrarResultado(pago.getId(), resultado, false);

        if (Pago.ESTATUS_RECHAZADO.equals(pago.getEstatus())) {
            throw errorDeRechazo(pago, resultado);
        }
        log.info("Pago={} terminó con estatus {}", pago.getId(), pago.getEstatus());
        return armarRespuesta(pago, producto, true);
    }

    @Override
    public PagoResponse consultarPago(PagoConsultaRequest request, Integer clienteAutenticado) {
        VerificadorTitular.verificar(clienteAutenticado, request.getIdUser());
        Pago pago = pagoRepository.findByIdSolicitud(request.getIdSolicitud().toLowerCase())
                .filter(p -> p.getClienteId().equals(request.getIdUser()))
                // Mismo error si no existe o es de otro cliente: no se revela qué solicitudes existen
                .orElseThrow(() -> new NegocioException(CatalogoError.PAGO_NO_ENCONTRADO));
        ProductoPago producto = productoRepository.findById(pago.getIdProducto()).orElseThrow(
                () -> new NegocioException(CatalogoError.PRODUCTO_PAGO_NO_ENCONTRADO, pago.getIdProducto()));
        return armarRespuesta(pago, producto, true);
    }

    @Override
    public List<PagoResponse> historial(Integer clienteAutenticado) {
        // Solo los pagos del cliente de la sesión: el id nunca se toma del request
        List<Pago> pagos = pagoRepository.findByClienteIdOrderByFechaCreacionDesc(clienteAutenticado,
                PageRequest.of(0, limiteHistorial));
        Map<Integer, ProductoPago> productos = productoRepository
                .findAllById(pagos.stream().map(Pago::getIdProducto).distinct().toList())
                .stream().collect(Collectors.toMap(ProductoPago::getIdProducto, Function.identity()));
        return pagos.stream()
                .map(p -> armarRespuesta(p, productos.get(p.getIdProducto()), false))
                .toList();
    }

    // El paso de validación es obligatorio: sin él no se permite continuar con el pago
    private void exigirReferenciaValidada(PagoRequest request, ProductoPago producto) {
        if (ProductoPago.DESTINO_NINGUNO.equals(producto.getTipoDestino())) {
            return;
        }
        if (!referencias.estaValidada(request.getIdUser(), producto.getIdProducto(), ValidadorPago.destinoDe(request))) {
            throw new NegocioException(CatalogoError.REFERENCIA_NO_VALIDADA);
        }
    }

    // Solicitud repetida: se responde con lo que ya pasó, sin volver a cobrar
    private PagoResponse respuestaDePagoExistente(Pago pago, ProductoPago producto) {
        if (Pago.ESTATUS_RECHAZADO.equals(pago.getEstatus())) {
            throw new NegocioException(CatalogoError.PAGO_RECHAZADO, pago.getCodigoRespuesta());
        }
        return armarRespuesta(pago, producto, true);
    }

    private NegocioException errorDeRechazo(Pago pago, ResultadoGestoPago resultado) {
        boolean propio = resultado.getTipo() == ResultadoGestoPago.Tipo.RECHAZADO && resultado.getError() != null;
        CatalogoError error = propio ? resultado.getError() : CatalogoError.PAGO_RECHAZADO;
        if (error != CatalogoError.PAGO_RECHAZADO) {
            return new NegocioException(error);
        }
        if (pago.getMensajeProveedor() != null && !pago.getMensajeProveedor().isBlank()) {
            return new NegocioException(CatalogoError.PAGO_RECHAZADO_PROVEEDOR, pago.getMensajeProveedor(),
                    pago.getCodigoRespuesta());
        }
        return new NegocioException(error, pago.getCodigoRespuesta());
    }

    private PagoResponse armarRespuesta(Pago pago, ProductoPago producto, boolean conSaldo) {
        PagoResponse response = new PagoResponse();
        response.setIdSolicitud(pago.getIdSolicitud());
        // PENDIENTE solo existe en medio del flujo: para el cliente es lo mismo que "por conciliar"
        response.setEstatus(Pago.ESTATUS_PENDIENTE.equals(pago.getEstatus())
                ? Pago.ESTATUS_POR_CONCILIAR : pago.getEstatus());
        response.setFolioTransaccion(pago.getFolioTransaccion());
        response.setIdTransaccionProveedor(pago.getIdTx());
        response.setIdServicio(pago.getIdServicio());
        response.setIdProducto(pago.getIdProducto());
        response.setLogoUrl(CatalogoServiceImpl.RUTA_LOGO + pago.getIdServicio());
        if (producto != null) {
            response.setProducto(producto.getNombre());
            response.setServicio(producto.getServicio());
            response.setCategoria(producto.getCategoria());
            response.setTipoDestino(producto.getTipoDestino());
        }
        response.setMonto(pago.getMonto());
        response.setComision(pago.getComision());
        boolean conDestino = !ValidadorPago.SIN_DESTINO.equals(pago.getDestino());
        if (conDestino) {
            response.setDestino(ValidadorPago.enmascarar(pago.getDestino()));
            response.setReferencia(pago.getDestino());
        }
        response.setPin(pago.getPin());
        response.setMensajeProveedor(pago.getMensajeProveedor());
        response.setCodigoRespuesta(pago.getCodigoRespuesta());
        response.setFechaPago(pago.getFechaCreacion());
        if (conSaldo) {
            // El saldo se lee al momento de responder: refleja el descuento (o el reintegro) ya confirmado
            Cuenta cuenta = cuentaRepository.findById(pago.getCuentaId())
                    .orElseThrow(() -> new NegocioException(CatalogoError.CUENTA_NO_ENCONTRADA, pago.getCuentaId()));
            response.setSaldoActual(cuenta.getSaldo());
        }
        return response;
    }
}
