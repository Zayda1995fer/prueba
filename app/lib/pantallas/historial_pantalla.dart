import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_excepcion.dart';
import '../core/formato.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../servicios/servicios_api.dart';
import '../ui/ondas.dart';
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
    return Stack(children: [
      const FondoOndas(altura: 180),
      SafeArea(
        child: Column(children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Historial de pagos',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            ),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Tema.fondo,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: _cuerpo(),
            ),
          ),
        ]),
      ),
    ]);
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
    final negativo = pago.estado == EstadoPago.exitoso || pago.estado == EstadoPago.pendiente;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: Tema.sombra),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        leading: LogoServicio(idServicio: pago.idServicio, nombre: pago.servicio, tamano: 46),
        title: Text(pago.servicio, style: estilo.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(pago.producto, maxLines: 1, overflow: TextOverflow.ellipsis, style: estilo.bodySmall),
          const SizedBox(height: 2),
          Text(Formato.fecha(pago.fecha), style: estilo.bodySmall?.copyWith(color: Colors.black45)),
        ]),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${negativo ? '-' : ''}${Formato.moneda(pago.monto)}',
              style: estilo.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold, color: negativo ? Tema.moradoOscuro : Tema.rojo)),
          const SizedBox(height: 4),
          EtiquetaEstado(pago.estado),
        ]),
        onTap: () async {
          await Navigator.push(
              context, MaterialPageRoute(builder: (_) => ResultadoPantalla.pago(pago, desdeHistorial: true)));
          alVolver();
        },
      ),
    );
  }
}
