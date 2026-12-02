import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_excepcion.dart';
import '../core/formato.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../servicios/servicios_api.dart';
import '../ui/cabecera.dart';
import '../ui/tema.dart';
import '../widgets/comunes.dart';
import 'resultado_pantalla.dart';

/// Historial de pagos del usuario autenticado (lo filtra el backend por la sesión).
class HistorialPantalla extends StatefulWidget {
  const HistorialPantalla({super.key});

  @override
  State<HistorialPantalla> createState() => HistorialPantallaState();
}

class HistorialPantallaState extends State<HistorialPantalla> {
  List<Pago>? _pagos;
  ApiExcepcion? _error;
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final pagos = await PagosServicio(context.read<SesionEstado>().api).historial();
      if (mounted) setState(() => _pagos = pagos);
    } on ApiExcepcion catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FondoApp(
      child: SafeArea(
        child: Column(children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Historial de pagos',
                  style: TextStyle(color: Tema.oscuro, fontSize: 24, fontWeight: FontWeight.bold)),
            ),
          ),
          Expanded(child: _cuerpo()),
        ]),
      ),
    );
  }

  Widget _cuerpo() {
    if (_pagos == null && _cargando) return const Center(child: CircularProgressIndicator());
    if (_pagos == null && _error != null) return VistaError(error: _error!, alReintentar: cargar);
    final pagos = _pagos ?? [];
    return RefreshIndicator(
      onRefresh: cargar,
      child: pagos.isEmpty
          ? ListView(children: const [
              SizedBox(height: 80),
              Icon(Icons.receipt_long, size: 64, color: Colors.black26),
              SizedBox(height: 12),
              Center(child: Text('Aún no tienes pagos')),
            ])
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: pagos.length,
              itemBuilder: (context, i) => ContenidoCentrado(child: _RenglonPago(pagos[i], alVolver: cargar)),
            ),
    );
  }
}

class _RenglonPago extends StatelessWidget {
  const _RenglonPago(this.pago, {required this.alVolver});
  final Pago pago;
  final VoidCallback alVolver;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme;
    final cargo = pago.estado == EstadoPago.exitoso || pago.estado == EstadoPago.pendiente;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tarjeta(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        alTocar: () async {
          await Navigator.push(
              context, MaterialPageRoute(builder: (_) => ResultadoPantalla.pago(pago, desdeHistorial: true)));
          alVolver();
        },
        child: Row(children: [
          LogoServicio(idServicio: pago.idServicio, nombre: pago.servicio, tamano: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(pago.servicio,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: estilo.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: Tema.oscuro)),
              Text(pago.producto, maxLines: 1, overflow: TextOverflow.ellipsis, style: estilo.bodySmall),
              const SizedBox(height: 2),
              Text(Formato.fecha(pago.fecha), style: estilo.bodySmall?.copyWith(color: Colors.black54)),
            ]),
          ),
          const SizedBox(width: 8),
          Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${cargo ? '-' : ''}${Formato.moneda(pago.monto)}',
                style: estilo.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold, color: cargo ? Tema.oscuro : Tema.rojo)),
            const SizedBox(height: 6),
            EtiquetaEstado(pago.estado),
          ]),
        ]),
      ),
    );
  }
}
