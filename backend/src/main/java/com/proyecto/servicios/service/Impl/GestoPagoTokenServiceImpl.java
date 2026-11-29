package com.proyecto.servicios.service.Impl;

import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.proyecto.servicios.client.GestoPagoApi;
import com.proyecto.servicios.entity.gestopago.GestoPagoToken;
import com.proyecto.servicios.exception.NegocioException;
import com.proyecto.servicios.mapper.GestoPagoTokenMapper;
import com.proyecto.servicios.model.gestopago.GestoPagoAuthResponse;
import com.proyecto.servicios.repositorys.gestopago.GestoPagoTokenRepository;
import com.proyecto.servicios.service.CifradoService;
import com.proyecto.servicios.service.GestoPagoTokenService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.Optional;

/**
 * Token Bearer de GestoPago. Dura 24 h y el proveedor pide sacar uno por día (no uno por
 * petición): se renueva solo cuando el guardado ya es viejo, o cuando el proveedor lo rechaza.
 * Se guarda cifrado en la BD y solo se descifra en memoria al usarlo.
 */
@Service
@Slf4j
public class GestoPagoTokenServiceImpl implements GestoPagoTokenService {

    private static final ZoneId ZONA_HORARIA = ZoneId.of("America/Mexico_City");
    private static final ObjectMapper JSON = new ObjectMapper()
            .configure(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES, false);

    private final GestoPagoApi api;
    private final GestoPagoTokenRepository tokenRepository;
    private final GestoPagoTokenMapper tokenMapper;
    private final CifradoService cifradoService;

    @Value("${gestopago.auth.id-distribuidor}")
    private Integer idDistribuidor;

    @Value("${gestopago.auth.codigo-dispositivo}")
    private String codigoDispositivo;

    /** Antigüedad (horas) a partir de la cual se pide un token nuevo; vence a las 24 h. */
    @Value("${gestopago.auth.vigencia-horas:23}")
    private long vigenciaHoras = 23;

    public GestoPagoTokenServiceImpl(GestoPagoApi api,
                                     GestoPagoTokenRepository tokenRepository,
                                     GestoPagoTokenMapper tokenMapper,
                                     CifradoService cifradoService) {
        this.api = api;
        this.tokenRepository = tokenRepository;
        this.tokenMapper = tokenMapper;
        this.cifradoService = cifradoService;
    }

    /** Revisión periódica: solo pide token si no hay uno o si ya está por vencer. */
    @Scheduled(fixedRateString = "${gestopago.auth.refresh-rate-ms:3600000}", initialDelay = 15000)
    public void renovarSiVence() {
        Optional<GestoPagoToken> guardado = tokenRepository
                .findByIdDistribuidorAndCodigoDispositivo(idDistribuidor, codigoDispositivo);
        boolean vigente = guardado
                .filter(t -> Boolean.TRUE.equals(t.getActivo()))
                .map(GestoPagoToken::getFechaActualizacion)
                .filter(fecha -> fecha.isAfter(LocalDateTime.now(ZONA_HORARIA).minusHours(vigenciaHoras)))
                .isPresent();
        if (!vigente) {
            renovarToken();
        }
    }

    @Override
    public void renovarToken() {
        log.info("Renovando token GestoPago para distribuidor={}", idDistribuidor);
        try {
            GestoPagoApi.RespuestaHttp http = api.autenticar();
            GestoPagoAuthResponse response = http.cuerpo() == null ? null
                    : JSON.readValue(http.cuerpo(), GestoPagoAuthResponse.class);

            if (response == null || Boolean.FALSE.equals(response.getSuccess())
                    || response.getToken() == null || response.getToken().isBlank()) {
                log.error("GestoPago no entregó token (HTTP {})", http.status());
                return;
            }

            GestoPagoToken tokenEntity = tokenRepository
                    .findByIdDistribuidorAndCodigoDispositivo(idDistribuidor, codigoDispositivo)
                    .map(existing -> {
                        tokenMapper.updateEntity(response, existing);
                        return existing;
                    })
                    .orElseGet(() -> {
                        GestoPagoToken nuevo = tokenMapper.toEntity(response);
                        nuevo.setIdDistribuidor(idDistribuidor);
                        nuevo.setCodigoDispositivo(codigoDispositivo);
                        return nuevo;
                    });

            tokenEntity.setActivo(true);
            tokenEntity.setToken(cifradoService.cifrar(response.getToken()));
            tokenRepository.save(tokenEntity);
            log.info("Token GestoPago renovado correctamente");

        } catch (Exception e) {
            log.error("Error al renovar token GestoPago ({})", e.getClass().getSimpleName());
        }
    }

    @Override
    public Optional<GestoPagoToken> obtenerTokenActivo(Integer idDistribuidor, String codigoDispositivo) {
        return tokenRepository.findByIdDistribuidorAndCodigoDispositivo(idDistribuidor, codigoDispositivo)
                .filter(t -> Boolean.TRUE.equals(t.getActivo()))
                .flatMap(this::copiaDescifrada);
    }

    private Optional<GestoPagoToken> copiaDescifrada(GestoPagoToken guardado) {
        try {
            GestoPagoToken copia = new GestoPagoToken();
            copia.setId(guardado.getId());
            copia.setIdDistribuidor(guardado.getIdDistribuidor());
            copia.setCodigoDispositivo(guardado.getCodigoDispositivo());
            copia.setTokenType(guardado.getTokenType());
            copia.setExpiresIn(guardado.getExpiresIn());
            copia.setActivo(guardado.getActivo());
            copia.setFechaActualizacion(guardado.getFechaActualizacion());
            copia.setToken(cifradoService.descifrar(guardado.getToken()));
            return Optional.of(copia);
        } catch (NegocioException e) {
            log.warn("El token GestoPago guardado no se pudo descifrar; se solicitará uno nuevo");
            return Optional.empty();
        }
    }
}
