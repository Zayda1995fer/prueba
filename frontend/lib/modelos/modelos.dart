import '../core/formato.dart';

/// Datos de la sesión que entrega POST /login.
class Sesion {
  final String token;
  final int idCliente;
  final String usuario;
  final String nombre;
  final int duracionMinutos;

  const Sesion({
    required this.token,
    required this.idCliente,
    required this.usuario,
    required this.nombre,
    required this.duracionMinutos,
  });

  factory Sesion.fromJson(Map<String, dynamic> json) => Sesion(
        token: json['tokenSesion'] as String,
        idCliente: Formato.entero(json['idCliente']) ?? 0,
        usuario: json['usuario'] as String? ?? '',
        nombre: json['nombre'] as String? ?? '',
        duracionMinutos: Formato.entero(json['duracionSesionMinutos']) ?? 15,
      );

  Map<String, dynamic> toJson() => {
        'tokenSesion': token,
        'idCliente': idCliente,
        'usuario': usuario,
        'nombre': nombre,
        'duracionSesionMinutos': duracionMinutos,
      };
}

class Cuenta {
  final String numeroCuenta;
  final double saldo;
  final String estatus;

  const Cuenta({required this.numeroCuenta, required this.saldo, required this.estatus});

  factory Cuenta.fromJson(Map<String, dynamic> json) => Cuenta(
        numeroCuenta: json['numeroCuenta'] as String,
        saldo: Formato.decimal(json['saldo']) ?? 0,
        estatus: json['estatus'] as String? ?? '',
      );

  String get terminacion =>
      numeroCuenta.length > 4 ? '•••• ${numeroCuenta.substring(numeroCuenta.length - 4)}' : numeroCuenta;
}

/// Qué tiene que capturar el usuario para un producto.
enum TipoDestino {
  telefono,
  referencia,
  ninguno;

  static TipoDestino de(String? valor) => switch (valor) {
        'TELEFONO' => TipoDestino.telefono,
        'NINGUNO' => TipoDestino.ninguno,
        _ => TipoDestino.referencia,
      };
}

class Producto {
  final int idProducto;
  final int idServicio;
  final String nombre;
  final TipoDestino tipoDestino;
  final double montoMinimo;
  final double montoMaximo;
  final double? montoFijo;
  final double comision;
  final String? leyenda;

  const Producto({
    required this.idProducto,
    required this.idServicio,
    required this.nombre,
    required this.tipoDestino,
    required this.montoMinimo,
    required this.montoMaximo,
    this.montoFijo,
    this.comision = 0,
    this.leyenda,
  });

  factory Producto.fromJson(Map<String, dynamic> json) => Producto(
        idProducto: Formato.entero(json['idProducto'])!,
        idServicio: Formato.entero(json['idServicio'])!,
        nombre: json['nombre'] as String? ?? '',
        tipoDestino: TipoDestino.de(json['tipoDestino'] as String?),
        montoMinimo: Formato.decimal(json['montoMinimo']) ?? 0,
        montoMaximo: Formato.decimal(json['montoMaximo']) ?? 0,
        montoFijo: Formato.decimal(json['montoFijo']),
        comision: Formato.decimal(json['comision']) ?? 0,
        leyenda: json['leyenda'] as String?,
      );
}

/// Un proveedor del catálogo (CFE, Telcel...).
class Servicio {
  final int idServicio;
  final String nombre;
  final String categoria;
  final bool verificaReferencia;
  final List<Producto> productos;

  const Servicio({
    required this.idServicio,
    required this.nombre,
    required this.categoria,
    required this.verificaReferencia,
    required this.productos,
  });

  factory Servicio.fromJson(Map<String, dynamic> json) => Servicio(
        idServicio: Formato.entero(json['idServicio'])!,
        nombre: json['servicio'] as String? ?? '',
        categoria: json['categoria'] as String? ?? 'Otros',
        verificaReferencia: json['verificaReferencia'] == true,
        productos: (json['productos'] as List? ?? [])
            .map((p) => Producto.fromJson(p as Map<String, dynamic>))
            .toList(),
      );

  /// Descripción corta: la instrucción del proveedor cuando existe.
  String? get descripcion => productos
      .map((p) => p.leyenda)
      .firstWhere((l) => l != null && l.trim().isNotEmpty, orElse: () => null);
}

/// Respuesta de POST /pagos/referencia.
class ValidacionReferencia {
  final bool valida;
  final bool verificadaConProveedor;
  final String mensaje;
  final double? saldoPendiente;
  final int? vigenciaMinutos;

  const ValidacionReferencia({
    required this.valida,
    required this.verificadaConProveedor,
    required this.mensaje,
    this.saldoPendiente,
    this.vigenciaMinutos,
  });

  factory ValidacionReferencia.fromJson(Map<String, dynamic> json) => ValidacionReferencia(
        valida: json['valida'] == true,
        verificadaConProveedor: json['verificadaConProveedor'] == true,
        mensaje: json['mensaje'] as String? ?? '',
        saldoPendiente: Formato.decimal(json['saldoPendiente']),
        vigenciaMinutos: Formato.entero(json['vigenciaMinutos']),
      );
}

enum EstadoPago {
  exitoso,
  rechazado,
  pendiente,
  revisionManual;

  static EstadoPago de(String? valor) => switch (valor) {
        'EXITOSO' => EstadoPago.exitoso,
        'RECHAZADO' => EstadoPago.rechazado,
        'REVISION_MANUAL' => EstadoPago.revisionManual,
        _ => EstadoPago.pendiente,
      };

  String get texto => switch (this) {
        EstadoPago.exitoso => 'Exitoso',
        EstadoPago.rechazado => 'Rechazado',
        EstadoPago.pendiente => 'Pendiente de confirmar',
        EstadoPago.revisionManual => 'En revisión',
      };

  /// Solo cuando el proveedor lo confirmó.
  bool get confirmado => this == EstadoPago.exitoso;
}

/// Un pago (resultado de pagar y renglón del historial).
class Pago {
  final String idSolicitud;
  final EstadoPago estado;
  final String? folio;
  final String? idTransaccionProveedor;
  final int idServicio;
  final String servicio;
  final String producto;
  final String? categoria;
  final double monto;
  final double comision;
  final String? referencia;
  final String? destinoEnmascarado;
  final String? pin;
  final String? mensajeProveedor;
  final double? saldoActual;
  final DateTime? fecha;

  const Pago({
    required this.idSolicitud,
    required this.estado,
    required this.idServicio,
    required this.servicio,
    required this.producto,
    required this.monto,
    this.folio,
    this.idTransaccionProveedor,
    this.categoria,
    this.comision = 0,
    this.referencia,
    this.destinoEnmascarado,
    this.pin,
    this.mensajeProveedor,
    this.saldoActual,
    this.fecha,
  });

  factory Pago.fromJson(Map<String, dynamic> json) => Pago(
        idSolicitud: json['idSolicitud'] as String? ?? '',
        estado: EstadoPago.de(json['estatus'] as String?),
        folio: json['folioTransaccion'] as String?,
        idTransaccionProveedor: json['idTransaccionProveedor'] as String?,
        idServicio: Formato.entero(json['idServicio']) ?? 0,
        servicio: json['servicio'] as String? ?? json['producto'] as String? ?? 'Servicio',
        producto: json['producto'] as String? ?? '',
        categoria: json['categoria'] as String?,
        monto: Formato.decimal(json['monto']) ?? 0,
        comision: Formato.decimal(json['comision']) ?? 0,
        referencia: json['referencia'] as String?,
        destinoEnmascarado: json['destino'] as String?,
        pin: json['pin'] as String?,
        mensajeProveedor: json['mensajeProveedor'] as String?,
        saldoActual: Formato.decimal(json['saldoActual']),
        fecha: Formato.fechaDe(json['fechaPago']),
      );
}

class Nacionalidad {
  final int id;
  final String nombre;

  const Nacionalidad(this.id, this.nombre);

  factory Nacionalidad.fromJson(Map<String, dynamic> json) =>
      Nacionalidad(Formato.entero(json['id'])!, json['nombre'] as String);

  /// Catálogo fijo que siembra el backend (mismos id). Sirve de respaldo si la red falla,
  /// para que el registro no se bloquee; el backend valida el id al enviar.
  static const List<Nacionalidad> respaldo = [
    Nacionalidad(1, 'Mexicana'), Nacionalidad(2, 'Estadounidense'), Nacionalidad(3, 'Canadiense'),
    Nacionalidad(4, 'Española'), Nacionalidad(5, 'Francesa'), Nacionalidad(6, 'Alemana'),
    Nacionalidad(7, 'Italiana'), Nacionalidad(8, 'Portuguesa'), Nacionalidad(9, 'Colombiana'),
    Nacionalidad(10, 'Argentina'), Nacionalidad(11, 'Chilena'), Nacionalidad(12, 'Peruana'),
    Nacionalidad(13, 'Brasileña'), Nacionalidad(14, 'Japonesa'), Nacionalidad(15, 'China'),
  ];

  // Igualdad por id: el menú desplegable encuentra el valor elegido aunque la lista se recargue
  @override
  bool operator ==(Object other) => other is Nacionalidad && other.id == id;

  @override
  int get hashCode => id;
}
