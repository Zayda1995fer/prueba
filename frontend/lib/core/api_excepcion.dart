/// Error de la API ya traducido a algo que se puede mostrar al usuario.
class ApiExcepcion implements Exception {
  /// Código HTTP; 0 = sin conexión, -1 = tiempo de espera agotado.
  final int status;
  final String mensaje;

  /// Campo del formulario al que se refiere el error (si el backend lo indica).
  final String? campo;

  /// Errores de validación por campo: {"referencia": "La referencia debe tener..."}.
  final Map<String, String> errores;

  const ApiExcepcion(this.status, this.mensaje, {this.campo, this.errores = const {}});

  bool get sinConexion => status == 0;
  bool get tiempoAgotado => status == -1;

  /// 401 por sesión. Un 401 del código 2FA (campo codigo2fa) NO cierra la sesión.
  bool get sesionInvalida => status == 401 && campo != 'codigo2fa';

  /// El proveedor rechazó el pago (422) o no está disponible (502/503): no hubo cargo.
  bool get pagoRechazado => status == 422 || status == 502 || status == 503;

  /// Texto completo, con los errores por campo si los hay.
  String get detalle {
    if (errores.isEmpty) return mensaje;
    return '$mensaje\n${errores.values.map((e) => '• $e').join('\n')}';
  }

  @override
  String toString() => mensaje;
}
