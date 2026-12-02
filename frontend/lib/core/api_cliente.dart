import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/configuracion.dart';
import 'api_excepcion.dart';

/// Única puerta HTTP de la app: arma las peticiones JSON, agrega el token de sesión,
/// interpreta los códigos de respuesta y convierte cualquier falla en [ApiExcepcion].
class ApiCliente {
  ApiCliente({http.Client? cliente, String? baseUrl})
      : _http = cliente ?? http.Client(),
        _baseUrl = baseUrl ?? Configuracion.apiUrl;

  final http.Client _http;
  final String _baseUrl;
  /// Token de sesión del usuario (null si no ha iniciado sesión).
  String? token;

  /// Se llama cuando el backend dice que la sesión ya no es válida (401).
  VoidCallback? alExpirarSesion;

  Map<String, String> get _cabeceras => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> get(String ruta, {Duration? espera}) =>
      _enviar(() => _http.get(Uri.parse('$_baseUrl$ruta'), headers: _cabeceras), espera);

  Future<dynamic> post(String ruta, [Object? cuerpo, Duration? espera]) => _enviar(
      () => _http.post(Uri.parse('$_baseUrl$ruta'),
          headers: _cabeceras, body: cuerpo == null ? null : jsonEncode(cuerpo)),
      espera);

  /// Pide algo liviano y público para que el backend gratis (que se duerme) despierte mientras la persona escribe
  /// su usuario. Nunca falla hacia afuera: si no responde, la petición real lo volverá a intentar.
  Future<void> despertar() async {
    try {
      await get('/nacionalidades', espera: const Duration(seconds: 100));
    } catch (_) {}
  }

  Future<dynamic> put(String ruta, Object cuerpo) =>
      _enviar(() => _http.put(Uri.parse('$_baseUrl$ruta'), headers: _cabeceras, body: jsonEncode(cuerpo)), null);

  Future<dynamic> _enviar(Future<http.Response> Function() peticion, Duration? espera) async {
    http.Response respuesta;
    try {
      respuesta = await peticion().timeout(espera ?? Configuracion.tiempoEspera);
    } on TimeoutException {
      throw const ApiExcepcion(-1, 'El servidor tardó demasiado en responder. Revisa tu conexión e intenta de nuevo.');
    } on http.ClientException {
      // En móvil y web, http envuelve los errores de red (sin internet, servidor apagado) en ClientException
      throw const ApiExcepcion(0, 'No hay conexión con el servidor.');
    }

    final cuerpo = _decodificar(respuesta);
    if (respuesta.statusCode >= 200 && respuesta.statusCode < 300) {
      return cuerpo;
    }
    final error = _error(respuesta.statusCode, cuerpo);
    if (error.sesionInvalida && token != null) {
      alExpirarSesion?.call();
    }
    throw error;
  }

  static dynamic _decodificar(http.Response respuesta) {
    final texto = utf8.decode(respuesta.bodyBytes);
    if (texto.isEmpty) return null;
    try {
      return jsonDecode(texto);
    } on FormatException {
      return null;
    }
  }

  static ApiExcepcion _error(int status, dynamic cuerpo) {
    String mensaje = switch (status) {
      401 => 'Tu sesión terminó. Vuelve a iniciar sesión.',
      403 => 'No tienes permiso para esta operación.',
      404 => 'No se encontró lo que buscabas.',
      >= 500 => 'El servicio no está disponible por el momento. Intenta más tarde.',
      _ => 'No se pudo completar la operación.',
    };
    String? campo;
    final errores = <String, String>{};
    if (cuerpo is Map<String, dynamic>) {
      if (cuerpo['message'] is String && (cuerpo['message'] as String).isNotEmpty) {
        mensaje = cuerpo['message'] as String;
      }
      campo = cuerpo['field'] as String?;
      final lista = cuerpo['errors'];
      if (lista is List) {
        for (final e in lista.whereType<Map<String, dynamic>>()) {
          errores['${e['field'] ?? ''}'] = '${e['message'] ?? ''}';
        }
      }
    }
    return ApiExcepcion(status, mensaje, campo: campo, errores: errores);
  }
}
