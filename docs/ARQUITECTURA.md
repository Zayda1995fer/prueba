# Documento técnico: Plataforma de pagos de servicios con GestoPago

## 1. Visión general

```
 App móvil Flutter (APK) ─┐                          ┌─► GestoPago (PuntoRed API)
                          ├─ HTTPS/JSON ─► Backend ──┤    authenticate · verifyReference
 App web Flutter (Render) ┘   (token de    Spring    │    sendTx · confirmTx · logos
                               sesión)     Boot  ────┴─► PostgreSQL (Neon)
```

- **Un solo backend** concentra la lógica de negocio. La web y el móvil son el **mismo código Flutter**
  compilado para dos plataformas, por eso tienen exactamente las mismas funciones.
- Las apps **no** se conectan directo a GestoPago: las credenciales del distribuidor, la API key y la
  llave AES solo existen en el servidor (variables de entorno). Las apps usan el token de sesión del usuario.
- La misma base de datos atiende a ambas apps: un usuario entra con las mismas credenciales desde la web
  o el celular, cada dispositivo con su propia sesión.

## 2. Backend (Spring Boot 3, Java 17)

| Capa | Paquete | Responsabilidad |
|---|---|---|
| Controladores | `controller` | Reciben JSON, validan con Bean Validation y delegan. Sin lógica. |
| Seguridad | `config.SesionInterceptor`, `WebConfig` | Exige `Authorization: Bearer <tokenSesion>` en `/pagos/**` y `/cuentas/**`; CORS para la web. |
| Servicios | `service.Impl` | Reglas de negocio: login, catálogo, validación de referencia, pago, conciliación. |
| Cliente GestoPago | `client` | HTTP, cifrado AES-256-CBC del payload, lectura del XML y bitácora. |
| Persistencia | `entity`, `repositorys` | JPA sobre PostgreSQL; esquema versionado con Flyway (`backend/src/main/resources/db/migration`). |
| Errores | `exception` | `CatalogoError` + `GlobalExceptionHandler`: respuesta JSON uniforme con código HTTP correcto. |

### Endpoints

| Método | Ruta | Sesión | Uso |
|---|---|---|---|
| POST | `/clientes` | No | Registrar cliente (abre su cuenta automáticamente) |
| POST | `/clientes/login` | No | Crear usuario y contraseña del cliente |
| POST | `/login` | No | Iniciar sesión (`plataforma`: WEB o MOVIL) |
| POST | `/logout` | Sí | Cerrar la sesión de ese dispositivo |
| GET | `/catalogo` | No | Servicios y productos con categoría y logo |
| GET | `/catalogo/logo/{idServicio}` | No | Logo PNG del proveedor |
| GET | `/cuentas/activas` | Sí | Cuentas y saldo del usuario |
| POST | `/pagos/referencia` | Sí | **Validar** referencia o teléfono (verifyReference) |
| POST | `/pagos/2fa` | Sí | Código de verificación de un solo uso |
| POST | `/pagos` | Sí | Pagar (201 confirmado · 202 por confirmar · 422 rechazado) |
| POST | `/pagos/consultar` | Sí | Estado actual de un pago |
| GET | `/pagos/historial` | Sí | Pagos del usuario autenticado |

### Servicios de GestoPago consumidos

| Operación | Uso en el proyecto |
|---|---|
| `authenticate` | Token Bearer (24 h). Se pide uno al día y se guarda cifrado en la BD. |
| `verifyReference` | Validar la referencia antes de pagar (servicios con producto de consulta, tipoFront 4). |
| `sendTx` | Realizar el pago. Payload según `tipoFront` (recarga, pago de servicio, tarjeta de regalo). |
| `confirmTx` | Confirmar pagos sin respuesta (timeout / código 82), con los mismos datos del `sendTx`. |
| `getProductList` | Su resultado (CSV del catálogo) se cargó en la BD; GestoPago pide no consultarlo desde el frontend. |
| Logos | `/sistema/images/gestopago/servicios/{id}.png`, servidos por el backend (el proveedor no permite CORS). |

Formato: peticiones `application/x-www-form-urlencoded` con `random` y `signed` (JSON cifrado AES-256-CBC,
Base64), cabeceras `X-API-Key` y `Authorization: Bearer`; respuestas en **XML** (`CODIGO 01` = éxito).

### Flujo de pago

1. **Validar referencia** (`/pagos/referencia`): formato + `verifyReference` cuando el servicio lo permite.
   Queda registrada 15 min para ese usuario, producto y referencia; **sin ella `/pagos` responde 409**.
2. **Código 2FA** (`/pagos/2fa`), vigente 5 min, 3 intentos; solo se guarda su hash.
3. **Pagar** (`/pagos`) con un `idSolicitud` (UUID) que genera la app: repetir la solicitud nunca cobra dos veces.
   - Transacción corta: bloquea la cuenta, valida saldo/duplicados/2FA, descuenta y guarda el pago `PENDIENTE`.
   - Llamada a `sendTx` **fuera** de la transacción.
   - Resultado: `01` → `EXITOSO` (folio = `NUM_AUTORIZACION`, ticket = `ID_TX`, PIN si aplica);
     otro código → `RECHAZADO` y se devuelve el saldo; timeout / `82` / 5xx → `POR_CONCILIAR` (saldo retenido).
4. **Conciliación** cada minuto: `confirmTx` para los pendientes (después de 62 s); `06 ...aplicada` → exitoso,
   `70` → rechazado con reintegro; tras 10 intentos → `REVISION_MANUAL`.

Nunca se muestra un pago como exitoso sin la confirmación del proveedor.

### Seguridad

- Contraseñas con BCrypt; token de sesión aleatorio, en BD solo su hash; expira por inactividad (15 min).
- Sesión por dispositivo (tabla `sesiones`) y cierre de sesión que la invalida en el servidor.
- El `idUser` del body se compara con el de la sesión (403 si no coinciden).
- Secretos solo en variables de entorno (`backend/.env.example` documenta cuáles); token de GestoPago cifrado en BD.
- XML leído con DTD/entidades externas deshabilitadas (sin XXE). Logs sin tokens, contraseñas ni referencias.
- **Bitácora** (`gestopago_bitacora`) de cada petición y respuesta con GestoPago, como exige el proveedor.

### Base de datos (Flyway)

`V1`–`V2` clientes, cuentas, login; `V3` pagos y 2FA; `V4` catálogo de GestoPago (903 productos, generado
desde el CSV con `tools/generar_catalogo.js`); `V5` campos de GestoPago en pagos, bitácora y sesiones.

## 3. Apps Flutter (web y Android)

Código en `app/lib`, Material Design 3, arquitectura por capas:

| Carpeta | Contenido |
|---|---|
| `config` | URL del backend por `--dart-define=API_URL` (no está en el código) |
| `core` | `ApiCliente` (HTTP, token, códigos de respuesta → `ApiExcepcion`), formatos |
| `modelos` | Clases con `fromJson` (Sesion, Cuenta, Servicio, Producto, Pago...) |
| `servicios` | Llamadas a cada endpoint |
| `estado` | `Provider`: sesión (token en almacenamiento seguro) y catálogo |
| `pantallas` | Login, registro, catálogo, servicio/referencia, confirmación, resultado, historial, cuenta |
| `widgets` | Logo, etiqueta de estado, error con reintento, contenedor responsivo |

- **Responsivo**: barra inferior en celular y barra lateral en pantallas anchas; catálogo en rejilla adaptable.
- **Estados** de carga, éxito y error en cada pantalla; errores de validación por campo que manda el backend.
- **Sesión**: si el backend responde 401 se vuelve al login; el token se guarda con `flutter_secure_storage`.
- **Pago**: no se puede continuar sin validar la referencia; resumen + casilla de confirmación explícita;
  resultado distingue *Exitoso*, *Rechazado* y *Pendiente de confirmar*, con folio, ticket y PIN.

## 4. Pruebas

- Backend: más de 400 pruebas automáticas (JUnit 5 + Mockito), cobertura ≈ 84 % (JaCoCo/SonarQube).
  Incluyen las respuestas XML reales de la documentación de GestoPago.
- Flutter: pruebas unitarias de modelos y errores (`flutter test`).
- Pruebas funcionales: ver la sección *Pruebas funcionales obligatorias* del enunciado; se evidencian en el video.
