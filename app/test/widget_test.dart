import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/core/api_excepcion.dart';
import 'package:gestopago_app/core/formato.dart';
import 'package:gestopago_app/modelos/modelos.dart';

void main() {
  test('Pago.fromJson interpreta el estado y los montos del backend', () {
    final pago = Pago.fromJson({
      'idSolicitud': 'abc',
      'estatus': 'POR_CONCILIAR',
      'idServicio': 166,
      'servicio': 'CFE',
      'producto': 'CFE',
      'monto': 350.5,
      'fechaPago': '2026-11-28 13:59:38',
    });
    expect(pago.estado, EstadoPago.pendiente);
    expect(pago.estado.confirmado, isFalse);
    expect(pago.monto, 350.5);
    expect(pago.fecha, DateTime(2026, 11, 28, 13, 59, 38));
  });

  test('Producto con monto fijo y tipo de destino', () {
    final p = Producto.fromJson({
      'idProducto': 405, 'idServicio': 133, 'nombre': 'Recarga \$50', 'tipoDestino': 'TELEFONO',
      'montoMinimo': 50, 'montoMaximo': 50, 'montoFijo': 50, 'comision': 0,
    });
    expect(p.tipoDestino, TipoDestino.telefono);
    expect(p.montoFijo, 50);
  });

  test('Un 401 del código 2FA no cierra la sesión', () {
    expect(const ApiExcepcion(401, 'x', campo: 'codigo2fa').sesionInvalida, isFalse);
    expect(const ApiExcepcion(401, 'x').sesionInvalida, isTrue);
    expect(const ApiExcepcion(422, 'x').pagoRechazado, isTrue);
  });

  test('Formato acepta montos como texto', () {
    expect(Formato.decimal('5000.00'), 5000);
    expect(Formato.decimal(null), isNull);
  });
}
