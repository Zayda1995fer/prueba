package com.proyecto.servicios.exception;

import org.springframework.http.HttpStatus;

public enum CatalogoError {

    // ---------------- No encontrado (404) ----------------
    CLIENTE_NO_ENCONTRADO(HttpStatus.NOT_FOUND, null, "No se encontró el cliente: %s"),
    CUENTA_NO_ENCONTRADA(HttpStatus.NOT_FOUND, null, "No se encontró la cuenta con número: %s"),

    // ---------------- Duplicados / conflicto (409) ----------------
    CURP_DUPLICADA(HttpStatus.CONFLICT, "curp", "Ya existe un cliente registrado con la CURP %s"),
    RFC_DUPLICADO(HttpStatus.CONFLICT, "rfc", "Ya existe un cliente registrado con el RFC %s"),
    CORREO_DUPLICADO(HttpStatus.CONFLICT, "correoElectronico", "Ya existe un cliente registrado con el correo %s"),
    USUARIO_EN_USO(HttpStatus.CONFLICT, "usuario", "El usuario '%s' ya está en uso"),
    CLIENTE_CON_ACCESO(HttpStatus.CONFLICT, null, "El cliente ya cuenta con credenciales de acceso"),
    INTEGRIDAD_DATOS(HttpStatus.CONFLICT, null, "Los datos enviados ya existen o no cumplen una regla de integridad"),

    // ---------------- Autenticación / sesión (401, 403, 429) ----------------
    CREDENCIALES_INVALIDAS(HttpStatus.UNAUTHORIZED, null, "Usuario o contraseña incorrectos"),
    ACCESO_INACTIVO(HttpStatus.UNAUTHORIZED, null, "El acceso se encuentra inactivo"),
    TOKEN_INVALIDO(HttpStatus.UNAUTHORIZED, null, "Token de sesión inválido"),
    SESION_EXPIRADA(HttpStatus.UNAUTHORIZED, null, "La sesión expiró por inactividad (límite de %s minutos)"),
    SESION_REQUERIDA(HttpStatus.UNAUTHORIZED, null,
            "Se requiere una sesión activa: envía la cabecera Authorization: Bearer <tokenSesion>"),
    OPERACION_NO_AUTORIZADA(HttpStatus.FORBIDDEN, null,
            "La sesión activa no está autorizada para operar con los datos indicados"),
    DEMASIADOS_INTENTOS(HttpStatus.TOO_MANY_REQUESTS, null, "Demasiados intentos fallidos. Intenta de nuevo en %s minuto(s)"),

    // ---------------- Reglas de negocio de Clientes / Login (400) ----------------
    RANGO_FECHAS_INVALIDO(HttpStatus.BAD_REQUEST, "fechaCreacionDesde",
            "La fecha 'fechaCreacionDesde' no puede ser posterior a 'fechaCreacionHasta'"),
    CLIENTE_MENOR_DE_EDAD(HttpStatus.BAD_REQUEST, "fechaNacimiento",
            "El cliente debe ser mayor de edad (18 años o más)"),
    EDAD_MAXIMA_EXCEDIDA(HttpStatus.BAD_REQUEST, "fechaNacimiento",
            "La fecha de nacimiento no es válida: la edad no puede ser mayor a %s años"),
    TELEFONOS_IGUALES(HttpStatus.BAD_REQUEST, "telefonoAlternativo",
            "El teléfono alternativo no puede ser igual al teléfono móvil"),
    NACIONALIDAD_NO_EXISTE(HttpStatus.BAD_REQUEST, "nacionalidad[0].id",
            "La nacionalidad indicada (id %s) no existe en el catálogo. "
                    + "Consulta GET /nacionalidades para ver las nacionalidades disponibles."),
    NACIONALIDAD_NOMBRE_NO_COINCIDE(HttpStatus.BAD_REQUEST, "nacionalidad[0].nombre",
            "El nombre de la nacionalidad \"%s\" no corresponde al id %s del catálogo (\"%s\"). "
                    + "Puede escribirse en masculino o femenino, sin importar mayúsculas ni acentos."),
    NACIONALIDAD_CLIENTE_INEXISTENTE(HttpStatus.BAD_REQUEST, null,
            "El cliente tiene un nacionalidad_id (%s) que ya no existe en el catálogo"),
    SALDO_INICIAL_NEGATIVO(HttpStatus.BAD_REQUEST, null, "El saldo inicial configurado no puede ser negativo"),
    CLIENTE_INACTIVO(HttpStatus.BAD_REQUEST, null, "No se puede crear acceso para un cliente inactivo"),
    CONTRASENA_CONTIENE_USUARIO(HttpStatus.BAD_REQUEST, "contrasena",
            "La contraseña no puede contener el nombre de usuario"),

    // ---------------- Coherencia CURP / RFC (400) ----------------
    CURP_LONGITUD(HttpStatus.BAD_REQUEST, "curp", "La CURP no tiene la longitud suficiente para validarse"),
    CURP_NOMBRE(HttpStatus.BAD_REQUEST, "curp",
            "La CURP no coincide con el nombre y apellidos capturados (se esperaba que empezara con \"%s\", "
                    + "de acuerdo al apellido paterno, apellido materno y nombre)"),
    CURP_FECHA(HttpStatus.BAD_REQUEST, "curp",
            "La CURP no coincide con la fecha de nacimiento capturada (se esperaba la fecha %s en formato AAMMDD)"),
    SEXO_INVALIDO(HttpStatus.BAD_REQUEST, "sexo",
            "El sexo debe capturarse como \"H\" o \"M\" para poder validar la CURP"),
    CURP_SEXO(HttpStatus.BAD_REQUEST, "sexo",
            "La CURP no coincide con el sexo capturado (la CURP indica \"%s\" y se capturó \"%s\")"),
    RFC_LONGITUD(HttpStatus.BAD_REQUEST, "rfc", "El RFC no tiene la longitud suficiente para validarse"),
    RFC_NOMBRE(HttpStatus.BAD_REQUEST, "rfc",
            "El RFC no coincide con el nombre y apellidos capturados (se esperaba que empezara con \"%s\")"),
    RFC_FECHA(HttpStatus.BAD_REQUEST, "rfc",
            "El RFC no coincide con la fecha de nacimiento capturada (se esperaba la fecha %s en formato AAMMDD)"),
    CURP_RFC_INCONSISTENTES(HttpStatus.BAD_REQUEST, "rfc",
            "La CURP y el RFC capturados no son consistentes entre sí"),

    // ---------------- Cifrado de datos sensibles (400) ----------------
    DATO_SENSIBLE_PROTEGER(HttpStatus.BAD_REQUEST, null, "No fue posible proteger el dato sensible"),
    DATO_SENSIBLE_LEER(HttpStatus.BAD_REQUEST, null, "No fue posible leer el dato sensible"),
    DATO_SENSIBLE_PROCESAR(HttpStatus.BAD_REQUEST, null, "No fue posible procesar el dato sensible"),

    // ---------------- Pagos con GestoPago ----------------
    PRODUCTO_PAGO_NO_ENCONTRADO(HttpStatus.NOT_FOUND, "idProducto",
            "El producto %s no existe en el catálogo o no está disponible"),
    PAGO_NO_ENCONTRADO(HttpStatus.NOT_FOUND, "idSolicitud", "No se encontró un pago con esa solicitud"),
    SERVICIO_NO_COINCIDE(HttpStatus.BAD_REQUEST, "idServicio",
            "El servicio indicado no corresponde al producto %s"),
    PAGO_REQUIERE_TELEFONO(HttpStatus.BAD_REQUEST, "telefono", "Este producto requiere el número de teléfono"),
    PAGO_REQUIERE_REFERENCIA(HttpStatus.BAD_REQUEST, "referencia", "Este producto requiere la referencia de pago"),
    PAGO_NO_ACEPTA_TELEFONO(HttpStatus.BAD_REQUEST, "telefono",
            "Este producto no lleva número de teléfono"),
    PAGO_NO_ACEPTA_REFERENCIA(HttpStatus.BAD_REQUEST, "referencia",
            "Este producto no lleva referencia"),
    REFERENCIA_NO_VALIDADA(HttpStatus.CONFLICT, "referencia",
            "Primero valida la referencia o el teléfono con POST /pagos/referencia antes de pagar"),
    PAGO_RECHAZADO_PROVEEDOR(HttpStatus.UNPROCESSABLE_ENTITY, null,
            "El proveedor no aceptó el pago: %s (código %s). No se realizó ningún cargo a tu cuenta"),
    MONTO_FUERA_DE_RANGO(HttpStatus.BAD_REQUEST, Campos.MONTO, "El monto debe estar entre %s y %s para este producto"),
    MONTO_NO_PERMITIDO(HttpStatus.BAD_REQUEST, Campos.MONTO,
            "El monto indicado no es válido para este producto. Montos permitidos: %s"),
    CUENTA_NO_PERTENECE_AL_CLIENTE(HttpStatus.BAD_REQUEST, "numeroCuenta",
            "La cuenta indicada no pertenece al cliente"),
    PAGO_CLIENTE_INACTIVO(HttpStatus.CONFLICT, null, "El cliente o la cuenta no están activos para realizar pagos"),
    SALDO_INSUFICIENTE(HttpStatus.UNPROCESSABLE_ENTITY, Campos.MONTO, "El saldo disponible no es suficiente para el pago"),
    PAGO_DUPLICADO(HttpStatus.CONFLICT, null,
            "Ya existe un pago igual en proceso o realizado hace unos instantes. Espera unos minutos antes de repetirlo"),
    IDEMPOTENCIA_CONFLICTO(HttpStatus.CONFLICT, "idSolicitud",
            "El id de solicitud ya se usó con datos distintos. Genera uno nuevo para un pago diferente"),
    DOBLE_FACTOR_INVALIDO(HttpStatus.UNAUTHORIZED, Campos.CODIGO_2FA, "El código de verificación es incorrecto"),
    DOBLE_FACTOR_NO_SOLICITADO(HttpStatus.UNAUTHORIZED, Campos.CODIGO_2FA,
            "No hay un código de verificación vigente. Solicita uno nuevo"),
    DOBLE_FACTOR_EXPIRADO(HttpStatus.UNAUTHORIZED, Campos.CODIGO_2FA,
            "El código de verificación expiró. Solicita uno nuevo"),
    DOBLE_FACTOR_BLOQUEADO(HttpStatus.TOO_MANY_REQUESTS, Campos.CODIGO_2FA,
            "Se superó el número de intentos del código. Solicita uno nuevo"),
    PAGO_RECHAZADO(HttpStatus.UNPROCESSABLE_ENTITY, null,
            "El proveedor no aceptó el pago (código %s). No se realizó ningún cargo a tu cuenta"),
    GESTOPAGO_SIN_TOKEN(HttpStatus.SERVICE_UNAVAILABLE, null,
            "El servicio de pagos no está disponible por el momento. No se realizó ningún cargo a tu cuenta"),
    GESTOPAGO_IP_NO_AUTORIZADA(HttpStatus.SERVICE_UNAVAILABLE, null,
            "GestoPago no reconoce la IP de este servidor; el administrador debe registrarla. "
                    + "No se realizó ningún cargo a tu cuenta"),
    GESTOPAGO_NO_DISPONIBLE(HttpStatus.BAD_GATEWAY, null,
            "El proveedor de pagos no pudo atender la solicitud. No se realizó ningún cargo a tu cuenta"),
    PRODUCTOS_SIN_TOKEN(HttpStatus.SERVICE_UNAVAILABLE, null,
            "No hay un token disponible para consultar el catálogo de productos"),
    PRODUCTOS_CREDENCIALES_RECHAZADAS(HttpStatus.UNAUTHORIZED, null,
            "El proveedor rechazó las credenciales para consultar el catálogo de productos"),
    PRODUCTOS_TIMEOUT(HttpStatus.GATEWAY_TIMEOUT, null,
            "El proveedor de productos no respondió a tiempo"),
    PRODUCTOS_ERROR_PROVEEDOR(HttpStatus.BAD_GATEWAY, null,
            "El proveedor de productos respondió con un error"),
    PRODUCTOS_NO_DISPONIBLE(HttpStatus.SERVICE_UNAVAILABLE, null,
            "El catálogo de productos no está disponible por el momento"),
    CABECERA_OBLIGATORIA(HttpStatus.BAD_REQUEST, null, "La cabecera '%s' es obligatoria"),

    // ---------------- Errores genéricos de la API (los usa GlobalExceptionHandler) ----------------
    ERROR_VALIDACION(HttpStatus.BAD_REQUEST, null, "Error de validación"),
    JSON_INVALIDO(HttpStatus.BAD_REQUEST, null, "El cuerpo de la petición no es un JSON válido"),
    CUERPO_OBLIGATORIO(HttpStatus.BAD_REQUEST, null,
            "El cuerpo de la petición es obligatorio y debe ser un JSON válido"),
    CAMPO_NO_PERMITIDO(HttpStatus.BAD_REQUEST, null,
            "El campo '%s' no está permitido en el objeto de la petición"),
    CAMPO_NO_PERMITIDO_EN_OBJETO(HttpStatus.BAD_REQUEST, null,
            "El campo '%s' no está permitido en el objeto '%s'"),
    CONTENT_TYPE_INVALIDO(HttpStatus.UNSUPPORTED_MEDIA_TYPE, null,
            "El Content-Type de la petición debe ser application/json"),
    RECURSO_NO_EXISTE(HttpStatus.NOT_FOUND, null, "El recurso solicitado no existe"),
    METODO_NO_PERMITIDO(HttpStatus.METHOD_NOT_ALLOWED, null, "El método HTTP no está permitido para esta ruta"),
    FORMATO_NO_DISPONIBLE(HttpStatus.NOT_ACCEPTABLE, null, "El formato de respuesta solicitado no está disponible"),
    PETICION_INVALIDA(HttpStatus.BAD_REQUEST, null, "La petición no es válida"),
    ERROR_INTERNO(HttpStatus.INTERNAL_SERVER_ERROR, null, "Ocurrió un error interno. Intenta de nuevo más tarde");

    private final HttpStatus httpStatus;
    private final String campo;
    private final String plantilla;

    CatalogoError(HttpStatus httpStatus, String campo, String plantilla) {
        this.httpStatus = httpStatus;
        this.campo = campo;
        this.plantilla = plantilla;
    }

    public HttpStatus getHttpStatus() {
        return httpStatus;
    }

    /** Campo del request al que se refiere el error por defecto; null si no aplica. */
    public String getCampo() {
        return campo;
    }

    /** Mensaje con los marcadores %s sustituidos por los argumentos. */
    public String mensaje(Object... argumentos) {
        return argumentos == null || argumentos.length == 0 ? plantilla : String.format(plantilla, argumentos);
    }

    /** Nombres de campo repetidos en el catálogo (evita duplicar literales). */
    private static final class Campos {
        static final String MONTO = "monto";
        static final String CODIGO_2FA = "codigo2fa";

        private Campos() {
        }
    }
}