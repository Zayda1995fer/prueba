# Pago de Servicios (Flutter: web y Android)

Misma app para la web y el celular. Consume la API del backend (carpeta raíz del repositorio),
que a su vez se integra con GestoPago.

```bash
flutter pub get
# Web contra el backend local
flutter run -d chrome --dart-define=API_URL=http://localhost:8081
# Emulador Android contra el backend local
flutter run --dart-define=API_URL=http://10.0.2.2:8081
# Entregables
flutter build web --release --dart-define=API_URL=https://<backend>.onrender.com
flutter build apk --release --dart-define=API_URL=https://<backend>.onrender.com
```

Arquitectura y pantallas: `../docs/ARQUITECTURA.md`. Despliegue: `../docs/DESPLIEGUE.md`.
