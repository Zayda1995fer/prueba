/// Configuración que se define al compilar:
///   flutter run -d chrome --dart-define=API_URL=http://localhost:8081   (desarrollo local)
///   flutter run            --dart-define=API_URL=http://10.0.2.2:8081    (emulador Android)
/// Si no se pasa API_URL (o llega vacío, como pasó en el build de Render), se usa el backend de producción.
class Configuracion {
  Configuracion._();

  /// Backend de producción (Render). Es el valor por defecto para que la web y el APK funcionen
  /// aunque la variable API_URL no se haya pasado en el build.
  static const String backendProduccion = 'https://prueba-7cpb.onrender.com';

  static const String _apiDefine = String.fromEnvironment('API_URL');

  /// URL del backend (Spring Boot). La app no habla directo con GestoPago: el backend guarda las
  /// credenciales del proveedor y la app solo usa el token de sesión del usuario.
  static String get apiUrl => _apiDefine.isEmpty ? backendProduccion : _apiDefine;

  /// Un pago puede tardar hasta ~65 s (GestoPago espera 62 s antes de responder "tiempo agotado").
  static const Duration tiempoEsperaPago = Duration(seconds: 90);

  /// El backend gratis de Render se duerme y tarda ~50 s en despertar: la primera petición del día necesita margen.
  static const Duration tiempoEspera = Duration(seconds: 90);

  static String logoServicio(int idServicio) => '$apiUrl/catalogo/logo/$idServicio';
}
