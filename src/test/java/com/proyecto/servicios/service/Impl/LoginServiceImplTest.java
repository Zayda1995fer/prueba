package com.proyecto.servicios.service.Impl;

import com.proyecto.servicios.exception.CatalogoError;
import com.proyecto.servicios.exception.NegocioException;
import com.proyecto.servicios.entity.onboarding.Sesion;
import com.proyecto.servicios.entity.onboarding.Login;
import com.proyecto.servicios.model.onboarding.LoginRequest;
import com.proyecto.servicios.model.onboarding.LoginResponse;
import com.proyecto.servicios.repositorys.onboarding.ClienteRepository;
import com.proyecto.servicios.repositorys.onboarding.DatosBiometricosLoginRepository;
import com.proyecto.servicios.repositorys.onboarding.SesionRepository;
import com.proyecto.servicios.repositorys.onboarding.LoginRepository;
import com.proyecto.servicios.service.CifradoService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDateTime;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class LoginServiceImplTest {

    @Mock
    private LoginRepository loginRepository;
    @Mock
    private DatosBiometricosLoginRepository datosBiometricosLoginRepository;
    @Mock
    private ClienteRepository clienteRepository;
    @Mock
    private PasswordEncoder passwordEncoder;
    @Mock
    private CifradoService cifradoService;
    @Mock
    private SesionRepository sesionRepository;

    private LoginServiceImpl loginService;

    @BeforeEach
    void setUp() {
        loginService = new LoginServiceImpl(
                loginRepository, datosBiometricosLoginRepository, clienteRepository, passwordEncoder, cifradoService,
                sesionRepository);
        ReflectionTestUtils.setField(loginService, "sessionTimeoutMinutes", 5L);
    }

    private Login loginDeEjemplo() {
        Login login = new Login();
        login.setId(1);
        login.setClienteId(10);
        login.setUsuario("juan.garcia");
        login.setContrasena("hash-guardado");
        login.setActivo(true);
        return login;
    }

    @Test
    void autenticar_conCredencialesCorrectas_devuelveTokenPlanoYGuardaCifrado() {
        Login login = loginDeEjemplo();
        LoginRequest request = new LoginRequest();
        request.setUsuario("juan.garcia");
        request.setContrasena("Password123");

        // No probamos aquí el algoritmo de cifrado real (eso se cubre en
        // CifradoServiceImplTest); solo simulamos su comportamiento.
        when(cifradoService.hashParaBusqueda(anyString())).thenAnswer(inv -> "HASH(" + inv.getArgument(0) + ")");
        when(loginRepository.findByUsuario("juan.garcia")).thenReturn(Optional.of(login));
        when(passwordEncoder.matches("Password123", "hash-guardado")).thenReturn(true);
        request.setPlataforma("MOVIL");
        when(sesionRepository.save(any(Sesion.class))).thenAnswer(inv -> inv.getArgument(0));

        LoginResponse response = loginService.autenticar(request);

        // La respuesta al cliente lleva el token EN CLARO (es lo que va a usar)
        assertThat(response.getTokenSesion()).isNotBlank();
        assertThat(response.getDuracionSesionMinutos()).isEqualTo(5);
        assertThat(response.getIdCliente()).isEqualTo(10);

        // Pero lo que se guardó en la "base de datos" (el mock) está cifrado/hasheado,
        // nunca el token plano
        var captor = org.mockito.ArgumentCaptor.forClass(Sesion.class);
        org.mockito.Mockito.verify(sesionRepository).save(captor.capture());
        assertThat(captor.getValue().getTokenHash()).isEqualTo("HASH(" + response.getTokenSesion() + ")");
        assertThat(captor.getValue().getPlataforma()).isEqualTo(Sesion.PLATAFORMA_MOVIL);
        assertThat(captor.getValue().getLoginId()).isEqualTo(1);
    }

    @Test
    void autenticar_usuarioNoExiste_lanzaCredencialesInvalidas() {
        LoginRequest request = new LoginRequest();
        request.setUsuario("no-existe");
        request.setContrasena("cualquiera");

        when(loginRepository.findByUsuario("no-existe")).thenReturn(Optional.empty());

        assertThatThrownBy(() -> loginService.autenticar(request))
                .isInstanceOfSatisfying(NegocioException.class, ex -> assertThat(ex.getError()).isEqualTo(CatalogoError.CREDENCIALES_INVALIDAS));
    }

    @Test
    void autenticar_contrasenaIncorrecta_lanzaCredencialesInvalidas() {
        Login login = loginDeEjemplo();
        LoginRequest request = new LoginRequest();
        request.setUsuario("juan.garcia");
        request.setContrasena("incorrecta");

        when(loginRepository.findByUsuario("juan.garcia")).thenReturn(Optional.of(login));
        when(passwordEncoder.matches("incorrecta", "hash-guardado")).thenReturn(false);

        assertThatThrownBy(() -> loginService.autenticar(request))
                .isInstanceOfSatisfying(NegocioException.class, ex -> assertThat(ex.getError()).isEqualTo(CatalogoError.CREDENCIALES_INVALIDAS));
    }

    @Test
    void autenticar_accesoInactivo_lanzaCredencialesInvalidas() {
        Login login = loginDeEjemplo();
        login.setActivo(false);
        LoginRequest request = new LoginRequest();
        request.setUsuario("juan.garcia");
        request.setContrasena("Password123");

        when(loginRepository.findByUsuario("juan.garcia")).thenReturn(Optional.of(login));

        assertThatThrownBy(() -> loginService.autenticar(request))
                .isInstanceOfSatisfying(NegocioException.class, ex -> assertThat(ex.getError()).isEqualTo(CatalogoError.ACCESO_INACTIVO))
                .hasMessageContaining("inactivo");
    }

    @Test
    void validarSesion_dentroDelLimiteDeCincoMinutos_renuevaYRegresaClienteId() {
        Sesion datos = new Sesion();
        datos.setLoginId(1);
        datos.setTokenHash("HASH(token-123)");
        datos.setUltimaActividad(LocalDateTime.now().minusMinutes(2));

        Login login = loginDeEjemplo();

        when(cifradoService.hashParaBusqueda("token-123")).thenReturn("HASH(token-123)");
        when(sesionRepository.findByTokenHashAndActivaTrue("HASH(token-123)"))
                .thenReturn(Optional.of(datos));
        when(sesionRepository.save(datos)).thenReturn(datos);
        when(loginRepository.findById(1)).thenReturn(Optional.of(login));

        Integer clienteId = loginService.validarSesion("token-123");

        assertThat(clienteId).isEqualTo(10);
    }

    @Test
    void validarSesion_pasaronMasDeCincoMinutos_lanzaSesionExpirada() {
        Sesion datos = new Sesion();
        datos.setLoginId(1);
        datos.setTokenHash("HASH(token-123)");
        datos.setUltimaActividad(LocalDateTime.now().minusMinutes(6));

        when(cifradoService.hashParaBusqueda("token-123")).thenReturn("HASH(token-123)");
        when(sesionRepository.findByTokenHashAndActivaTrue("HASH(token-123)"))
                .thenReturn(Optional.of(datos));

        assertThatThrownBy(() -> loginService.validarSesion("token-123"))
                .isInstanceOfSatisfying(NegocioException.class, ex -> assertThat(ex.getError()).isEqualTo(CatalogoError.SESION_EXPIRADA));
    }

    @Test
    void validarSesion_tokenInexistente_lanzaCredencialesInvalidas() {
        when(cifradoService.hashParaBusqueda("token-falso")).thenReturn("HASH(token-falso)");
        when(sesionRepository.findByTokenHashAndActivaTrue("HASH(token-falso)"))
                .thenReturn(Optional.empty());

        assertThatThrownBy(() -> loginService.validarSesion("token-falso"))
                .isInstanceOfSatisfying(NegocioException.class, ex -> assertThat(ex.getError()).isEqualTo(CatalogoError.TOKEN_INVALIDO));
    }

    @Test
    void cerrarSesion_desactivaLaSesionDeEseToken() {
        Sesion sesion = new Sesion();
        sesion.setLoginId(1);
        sesion.setActiva(true);
        when(cifradoService.hashParaBusqueda("token-123")).thenReturn("HASH(token-123)");
        when(sesionRepository.findByTokenHashAndActivaTrue("HASH(token-123)")).thenReturn(Optional.of(sesion));

        loginService.cerrarSesion("token-123");

        assertThat(sesion.getActiva()).isFalse();
        org.mockito.Mockito.verify(sesionRepository).save(sesion);
    }

    @Test
    void cerrarSesion_tokenQueNoExiste_noHaceNada() {
        when(cifradoService.hashParaBusqueda("x")).thenReturn("HASH(x)");
        when(sesionRepository.findByTokenHashAndActivaTrue("HASH(x)")).thenReturn(Optional.empty());

        loginService.cerrarSesion("x");

        org.mockito.Mockito.verify(sesionRepository, org.mockito.Mockito.never()).save(any());
    }
}
