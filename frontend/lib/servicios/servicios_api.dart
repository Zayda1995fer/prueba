import 'package:flutter/foundation.dart' show kIsWeb;

import '../config/configuracion.dart';
import '../core/api_cliente.dart';
import '../modelos/modelos.dart';

/// Inicio y cierre de sesión, y alta de usuarios.
class AuthServicio {
  AuthServicio(this._api);
  final ApiCliente _api;

  Future<Sesion> iniciarSesion(String usuario, String contrasena) async {
    final json = await _api.post('/login', {
      'usuario': usuario.trim(),
      'contrasena': contrasena,
      // Cada dispositivo tiene su propia sesión: entrar en el celular no cierra la web
      'plataforma': kIsWeb ? 'WEB' : 'MOVIL',
    });
    return Sesion.fromJson(json as Map<String, dynamic>);
  }

  Future<void> cerrarSesion() async {
    try {
      await _api.post('/logout');
    } catch (_) {
      // Aunque el servidor no responda, la sesión se borra del dispositivo
    }
  }

  Future<List<Nacionalidad>> nacionalidades() async {
    // El backend gratis de Render puede tardar ~50 s en "despertar": se espera más.
    // Si aun así falla, se usa el catálogo fijo para que el registro nunca se bloquee.
    try {
      final json = await _api.get('/nacionalidades', espera: const Duration(seconds: 60)) as List;
      final lista = json.map((e) => Nacionalidad.fromJson(e as Map<String, dynamic>)).toList();
      return lista.isEmpty ? Nacionalidad.respaldo : lista;
    } catch (_) {
      return Nacionalidad.respaldo;
    }
  }

  /// Paso 1 del alta: registra al cliente. Devuelve su id.
  Future<int> crearCliente(Map<String, dynamic> cliente) async {
    final respuesta = await _api.post('/clientes', cliente) as Map<String, dynamic>;
    return (respuesta['data'] as Map<String, dynamic>)['id'] as int;
  }

  /// Paso 2 del alta: crea el usuario y la contraseña. Se puede reintentar con el mismo id de cliente.
  Future<void> crearAcceso(int idCliente, String usuario, String contrasena) =>
      _api.post('/clientes/login', {'idCliente': idCliente, 'usuario': usuario.trim(), 'contrasena': contrasena});
}

class CatalogoServicio {
  CatalogoServicio(this._api);
  final ApiCliente _api;

  Future<List<Servicio>> obtener() async {
    final json = await _api.get('/catalogo') as Map<String, dynamic>;
    return (json['data'] as List).map((s) => Servicio.fromJson(s as Map<String, dynamic>)).toList();
  }
}

class CuentasServicio {
  CuentasServicio(this._api);
  final ApiCliente _api;

  Future<List<Cuenta>> activas() async {
    final json = await _api.get('/cuentas/activas') as List;
    return json.map((c) => Cuenta.fromJson(c as Map<String, dynamic>)).toList();
  }
}

/// Resultado de POST /pagos: 201 confirmado, 202 por confirmar.
class ResultadoPago {
  final Pago pago;
  final String mensaje;
  const ResultadoPago(this.pago, this.mensaje);
}

class PagosServicio {
  PagosServicio(this._api);
  final ApiCliente _api;

  Map<String, dynamic> _destino(Producto producto, String? destino) => switch (producto.tipoDestino) {
        TipoDestino.telefono => {'telefono': int.parse(destino!)},
        TipoDestino.referencia => {'referencia': destino},
        TipoDestino.ninguno => <String, dynamic>{},
      };

  Future<ValidacionReferencia> validarReferencia(Producto producto, String destino) async {
    final json = await _api.post('/pagos/referencia', {
      'idServicio': producto.idServicio,
      'idProducto': producto.idProducto,
      ..._destino(producto, destino),
    }) as Map<String, dynamic>;
    return ValidacionReferencia.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// Pide el código de un solo uso. Devuelve el código solo en modo de pruebas; si no, llega por correo.
  Future<({String? codigo, bool porCorreo, int vigencia})> solicitarCodigo(int idCliente, String numeroCuenta) async {
    final json = await _api.post('/pagos/2fa', {'numeroCuenta': numeroCuenta, 'idUser': idCliente})
        as Map<String, dynamic>;
    final data = json['data'] as Map<String, dynamic>;
    return (
      codigo: data['codigo'] as String?,
      porCorreo: data['enviadoPorCorreo'] == true,
      vigencia: (data['vigenciaMinutos'] as num?)?.toInt() ?? 5,
    );
  }

  /// [idSolicitud] se genera una vez por pago: si se reintenta (doble clic, red lenta) no se cobra dos veces.
  Future<ResultadoPago> pagar({
    required String idSolicitud,
    required int idCliente,
    required String numeroCuenta,
    required Producto producto,
    required double monto,
    required String? destino,
    required String codigo2fa,
  }) async {
    final json = await _api.post(
        '/pagos',
        {
          'idSolicitud': idSolicitud,
          'numeroCuenta': numeroCuenta,
          'idUser': idCliente,
          'idServicio': producto.idServicio,
          'idProducto': producto.idProducto,
          'monto': double.parse(monto.toStringAsFixed(2)),
          ..._destino(producto, destino),
          'codigo2fa': codigo2fa,
        },
        Configuracion.tiempoEsperaPago) as Map<String, dynamic>;
    return ResultadoPago(Pago.fromJson(json['data'] as Map<String, dynamic>), json['message'] as String? ?? '');
  }

  Future<Pago> consultar(String idSolicitud, int idCliente) async {
    final json = await _api.post('/pagos/consultar', {'idSolicitud': idSolicitud, 'idUser': idCliente})
        as Map<String, dynamic>;
    return Pago.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<List<Pago>> historial() async {
    final json = await _api.get('/pagos/historial') as Map<String, dynamic>;
    return (json['data'] as List).map((p) => Pago.fromJson(p as Map<String, dynamic>)).toList();
  }
}
