/// Configuración que se define al compilar, nunca en el código:
///   flutter run --dart-define=API_URL=http://10.0.2.2:8081
///   flutter build apk --dart-define=API_URL=https://mi-backend.onrender.com
class Configuracion {
  Configuracion._();

  /// URL del backend (Spring Boot). La app no habla directo con GestoPago: el backend guarda las
  /// credenciales del proveedor y la app solo usa el token de sesión del usuario.
  static const String apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8081');

  /// Un pago puede tardar hasta ~65 s (GestoPago espera 62 s antes de responder "tiempo agotado").
  static const Duration tiempoEsperaPago = Duration(seconds: 75);
  static const Duration tiempoEspera = Duration(seconds: 30);

  static String logoServicio(int idServicio) => '$apiUrl/catalogo/logo/$idServicio';
}
