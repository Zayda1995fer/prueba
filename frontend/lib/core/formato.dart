import 'package:intl/intl.dart';

/// Conversión segura de los valores JSON del backend y formatos para mostrar.
class Formato {
  Formato._();

  static final NumberFormat _moneda = NumberFormat.currency(locale: 'es_MX', symbol: r'$', decimalDigits: 2);
  static final DateFormat _fecha = DateFormat('dd/MM/yyyy HH:mm');

  static String moneda(num? valor) => valor == null ? '-' : _moneda.format(valor);

  static String fecha(DateTime? valor) => valor == null ? '-' : _fecha.format(valor);

  /// Los montos llegan como número (350.0) o como texto ("350.00").
  static double? decimal(dynamic valor) {
    if (valor == null) return null;
    if (valor is num) return valor.toDouble();
    return double.tryParse(valor.toString().replaceAll(',', ''));
  }

  static int? entero(dynamic valor) {
    if (valor == null) return null;
    if (valor is int) return valor;
    return int.tryParse(valor.toString());
  }

  /// Fechas "2026-11-28 13:59:38", "2026-11-28T13:59:38" o [2026,11,28,13,59,38].
  static DateTime? fechaDe(dynamic valor) {
    if (valor == null) return null;
    if (valor is List && valor.length >= 3) {
      final p = valor.map((e) => (e as num).toInt()).toList();
      return DateTime(p[0], p[1], p[2], p.length > 3 ? p[3] : 0, p.length > 4 ? p[4] : 0, p.length > 5 ? p[5] : 0);
    }
    return DateTime.tryParse(valor.toString().replaceFirst(' ', 'T'));
  }
}
