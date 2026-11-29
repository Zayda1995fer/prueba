import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/api_cliente.dart';
import '../core/api_excepcion.dart';
import '../modelos/modelos.dart';
import '../servicios/servicios_api.dart';

/// Estado de la sesión. El token se guarda en almacenamiento seguro (Keystore en Android,
/// cifrado en el navegador) y nunca en texto plano.
class SesionEstado extends ChangeNotifier {
  SesionEstado(this.api, {FlutterSecureStorage? almacen})
      : _almacen = almacen ?? const FlutterSecureStorage(),
        auth = AuthServicio(api) {
    api.alExpirarSesion = () => _terminar(mensaje: 'Tu sesión terminó por inactividad. Vuelve a iniciar sesión.');
  }

  static const _llave = 'sesion';

  final ApiCliente api;
  final AuthServicio auth;
  final FlutterSecureStorage _almacen;

  Sesion? _sesion;
  bool _cargando = true;
  String? avisoCierre;

  Sesion? get sesion => _sesion;
  bool get autenticado => _sesion != null;
  bool get cargando => _cargando;

  /// Al abrir la app: recupera la sesión guardada y comprueba con el backend que siga vigente.
  Future<void> restaurar() async {
    try {
      final guardada = await _almacen.read(key: _llave);
      if (guardada != null) {
        final sesion = Sesion.fromJson(jsonDecode(guardada) as Map<String, dynamic>);
        api.token = sesion.token;
        await CuentasServicio(api).activas(); // 401 si ya expiró
        _sesion = sesion;
      }
    } on ApiExcepcion {
      // Sesión vencida o sin red para comprobarla: se pide iniciar sesión de nuevo
      await _limpiar();
    } catch (_) {
      await _limpiar();
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<void> iniciarSesion(String usuario, String contrasena) async {
    final sesion = await auth.iniciarSesion(usuario, contrasena);
    api.token = sesion.token;
    await _almacen.write(key: _llave, value: jsonEncode(sesion.toJson()));
    _sesion = sesion;
    avisoCierre = null;
    notifyListeners();
  }

  Future<void> cerrarSesion() async {
    await auth.cerrarSesion();
    await _terminar();
  }

  Future<void> _terminar({String? mensaje}) async {
    await _limpiar();
    avisoCierre = mensaje;
    notifyListeners();
  }

  Future<void> _limpiar() async {
    api.token = null;
    _sesion = null;
    try {
      await _almacen.delete(key: _llave);
    } catch (_) {}
  }
}
