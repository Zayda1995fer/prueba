# Despliegue paso a paso

Resultado final:

| Pieza | Dónde | Entregable |
|---|---|---|
| Base de datos PostgreSQL | **Neon** (gratis, no caduca) | — |
| Backend Spring Boot | **Render** (Web Service, Docker) | `https://gestopago-backend.onrender.com` |
| App web Flutter | **Render** (Static Site) | **URL de entrega** |
| App móvil Flutter | Archivo `.apk` | **APK de entrega** |

La web y el APK hablan con el **mismo backend** y el backend con la **misma base**: el mismo usuario entra
en las dos con las mismas credenciales y ve el mismo historial.

---

## 1. Base de datos en Neon

1. Entra a **neon.tech** con tu cuenta de GitHub y crea un proyecto (región: la más cercana, p. ej. *AWS US East*).
2. En **Connection Details** elige *Java* / *JDBC*. Copia por separado:
   - `DB_URL` → `jdbc:postgresql://<host>/neondb?sslmode=require`
   - `DB_USUARIO` → el usuario (p. ej. `neondb_owner`)
   - `DB_CLAVE` → la contraseña
3. No tienes que crear tablas: al arrancar, el backend ejecuta las migraciones de Flyway
   (`backend/src/main/resources/db/migration`) y carga los 903 productos del catálogo.

## 2. Backend y web en Render

1. Entra a **render.com** con GitHub → **New → Blueprint** → elige el repositorio `prueba`.
   Render lee `render.yaml` y propone dos servicios: `gestopago-backend` y `gestopago-web`.
2. Llena las variables que pide (son secretas, no van en el código):

   | Variable | Valor |
   |---|---|
   | `DB_URL`, `DB_USUARIO`, `DB_CLAVE` | Los de Neon (paso 1) |
   | `GESTOPAGO_PASSWORD`, `GESTOPAGO_API_KEY` | Los que entrega GestoPago (documentación del profesor) |
   | `GESTOPAGO_AES_KEY`, `GESTOPAGO_AES_IV` | `SECRET_KEY` e `IV` de la documentación de GestoPago |
   | `CORS_ORIGENES` | URL de la web, p. ej. `https://gestopago-web.onrender.com` |
   | `API_URL` (en `gestopago-web`) | URL del backend, p. ej. `https://gestopago-backend.onrender.com` |

   `APP_AES_KEY` la genera Render sola.
3. **Apply**. El backend tarda ~5 min la primera vez; la web ~5 min (descarga Flutter y compila).
4. Prueba: abre `https://<backend>.onrender.com/catalogo` → debe responder el catálogo en JSON.

> Las URL exactas aparecen en el panel de cada servicio. Si Render les agrega un sufijo
> (p. ej. `gestopago-web-x1y2.onrender.com`), actualiza `CORS_ORIGENES` y `API_URL` con la URL real
> y vuelve a desplegar (**Manual Deploy → Deploy latest commit**).

### Plan gratuito
El backend se "duerme" tras 15 min sin uso; la primera petición tarda ~50 s en despertarlo.
Antes de una demostración abre `https://<backend>.onrender.com/catalogo` un minuto antes.

## 3. IP autorizada en GestoPago (obligatorio)

GestoPago **solo acepta peticiones de IPs registradas**. Si la IP del servidor no está en su lista,
`verifyReference` y `sendTx` responden código `05` y la app muestra:
*"GestoPago no reconoce la IP de este servidor..."*.

1. En Render → `gestopago-backend` → **Connect → Outbound** copia las IPs de salida.
2. Pide al profesor que las registre para el dispositivo `GPS83-TPV-17` (distribuidor 83).
3. Mientras no estén registradas funcionan el registro, el login, el catálogo, el historial y la
   validación de formato, pero no la verificación con el proveedor ni los pagos.

## 4. APK

```bash
cd frontend
flutter build apk --release --dart-define=API_URL=https://gestopago-backend.onrender.com
```

El archivo queda en `frontend/build/app/outputs/flutter-apk/app-release.apk`. Súbelo como entrega
(o en un *Release* de GitHub) y se instala en cualquier Android (permitir "orígenes desconocidos").

## 5. Correr todo en tu computadora

```bash
# Backend (variables en tu .env o en IntelliJ)
cd backend && ./gradlew bootRun
# App web apuntando a tu backend local
cd frontend && flutter run -d chrome --dart-define=API_URL=http://localhost:8081
# App en el emulador de Android (10.0.2.2 = tu computadora)
cd frontend && flutter run --dart-define=API_URL=http://10.0.2.2:8081
```

## 6. SonarQube Cloud (cobertura)

```bash
setx SONAR_TOKEN "tu_token"      # una sola vez, en una terminal nueva
cd backend && ./gradlew clean test jacocoTestReport sonar
```
