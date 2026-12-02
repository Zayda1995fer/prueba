import 'package:flutter/foundation.dart';

import '../core/api_excepcion.dart';
import '../modelos/modelos.dart';
import '../servicios/servicios_api.dart';

/// Catálogo de servicios con búsqueda y filtro por categoría. Se descarga una vez por sesión.
class CatalogoEstado extends ChangeNotifier {
  CatalogoEstado(this._servicio);
  final CatalogoServicio _servicio;

  List<Servicio> _servicios = [];
  bool cargando = false;
  ApiExcepcion? error;
  String busqueda = '';
  String? categoria;

  List<String> get categorias => (_servicios.map((s) => s.categoria).toSet().toList()..sort());

  List<Servicio> get visibles {
    final texto = _normalizar(busqueda);
    return _servicios.where((s) {
      final enCategoria = categoria == null || s.categoria == categoria;
      final coincide = texto.isEmpty ||
          _normalizar(s.nombre).contains(texto) ||
          s.productos.any((p) => _normalizar(p.nombre).contains(texto));
      return enCategoria && coincide;
    }).toList();
  }

  bool get vacio => _servicios.isEmpty;

  /// Todos los servicios, sin filtros (para armar la fila de populares).
  List<Servicio> get todos => _servicios;

  Future<void> cargar({bool forzar = false}) async {
    if (cargando || (!forzar && _servicios.isNotEmpty)) return;
    cargando = true;
    error = null;
    notifyListeners();
    try {
      _servicios = await _servicio.obtener();
    } on ApiExcepcion catch (e) {
      error = e;
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  void buscar(String texto) {
    busqueda = texto;
    notifyListeners();
  }

  void elegirCategoria(String? valor) {
    categoria = valor;
    notifyListeners();
  }

  static String _normalizar(String texto) => texto
      .toLowerCase()
      .replaceAll(RegExp('[áä]'), 'a')
      .replaceAll(RegExp('[éë]'), 'e')
      .replaceAll(RegExp('[íï]'), 'i')
      .replaceAll(RegExp('[óö]'), 'o')
      .replaceAll(RegExp('[úü]'), 'u')
      .trim();
}
