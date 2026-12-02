import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_excepcion.dart';
import '../core/formato.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../servicios/servicios_api.dart';
import '../ui/cabecera.dart';
import '../widgets/comunes.dart';
import '../widgets/seguimiento.dart';
import '../ui/tema.dart';

/// Resultado de un pago o detalle de un pago del historial. Distingue exitoso, rechazado y
/// pendiente: nunca muestra "exitoso" si el proveedor no lo confirmó.
class ResultadoPantalla extends StatefulWidget {
  const ResultadoPantalla.pago(Pago this.pagoInicial, {super.key, this.mensaje, this.desdeHistorial = false})
      : servicioRechazado = null,
        idServicioRechazado = null,
        productoRechazado = null,
        montoRechazado = null,
        referenciaRechazada = null,
        motivo = null;

  const ResultadoPantalla.rechazado({
    super.key,
    required String servicio,
    required int idServicio,
    required String producto,
    required double monto,
    required String? referencia,
    required this.motivo,
  })  : pagoInicial = null,
        mensaje = null,
        desdeHistorial = false,
        servicioRechazado = servicio,
        idServicioRechazado = idServicio,
        productoRechazado = producto,
        montoRechazado = monto,
        referenciaRechazada = referencia;

  final Pago? pagoInicial;
  final String? mensaje;
  final bool desdeHistorial;
  final String? servicioRechazado;
  final int? idServicioRechazado;
  final String? productoRechazado;
  final double? montoRechazado;
  final String? referenciaRechazada;
  final String? motivo;

  @override
  State<ResultadoPantalla> createState() => _ResultadoPantallaState();
}

class _ResultadoPantallaState extends State<ResultadoPantalla> {
  Pago? _pago;
  bool _consultando = false;

  @override
  void initState() {
    super.initState();
    _pago = widget.pagoInicial;
  }

  EstadoPago get _estado => _pago?.estado ?? EstadoPago.rechazado;

  Future<void> _actualizar() async {
    final sesion = context.read<SesionEstado>();
    setState(() => _consultando = true);
    try {
      final pago = await PagosServicio(sesion.api).consultar(_pago!.idSolicitud, sesion.sesion!.idCliente);
      setState(() => _pago = pago);
      if (mounted) mostrarMensaje(context, 'Estado actualizado: ${pago.estado.texto}');
    } on ApiExcepcion catch (e) {
      if (mounted) mostrarMensaje(context, e.detalle, error: true);
    } finally {
      if (mounted) setState(() => _consultando = false);
    }
  }

  String get _titulo => switch (_estado) {
        EstadoPago.exitoso => 'Pago realizado',
        EstadoPago.rechazado => 'Pago rechazado',
        EstadoPago.pendiente => 'Pago en confirmación',
        EstadoPago.revisionManual => 'Pago en revisión',
      };

  String get _explicacion => switch (_estado) {
        EstadoPago.exitoso => 'El proveedor confirmó tu pago.',
        EstadoPago.rechazado => widget.motivo ?? _pago?.mensajeProveedor ?? 'El proveedor no aplicó el pago.',
        EstadoPago.pendiente =>
          'El proveedor aún no confirma el pago. El monto queda retenido y se confirmará o se devolverá automáticamente.',
        EstadoPago.revisionManual =>
          'No fue posible confirmar el pago con el proveedor. Un asesor lo revisará; el monto sigue retenido.',
      };

  @override
  Widget build(BuildContext context) {
    final (fondo, color, icono) = EtiquetaEstado.colores(_estado);
    final p = _pago;
    final estilo = Theme.of(context).textTheme;
    final servicio = p?.servicio ?? widget.servicioRechazado ?? '';
    final idServicio = p?.idServicio ?? widget.idServicioRechazado ?? 0;

    return Scaffold(
      appBar: appBarOscura(widget.desdeHistorial ? 'Detalle del pago' : 'Resultado'),
      body: FondoApp(
        child: ContenidoCentrado(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            color: fondo,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Icon(icono, size: 64, color: color),
                const SizedBox(height: 8),
                Text(_titulo, style: estilo.headlineSmall?.copyWith(color: color, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(_explicacion, textAlign: TextAlign.center),
                if (_estado == EstadoPago.rechazado)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('No se realizó ningún cargo a tu cuenta.', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const TituloSeccion('Seguimiento de tu pago'),
                const SizedBox(height: 14),
                SeguimientoPago(estado: _estado),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(children: [
                  LogoServicio(idServicio: idServicio, nombre: servicio),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(servicio, style: estilo.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Tema.oscuro)),
                      Text(p?.producto ?? widget.productoRechazado ?? '', style: estilo.bodySmall),
                    ]),
                  ),
                  EtiquetaEstado(_estado),
                ]),
                const Divider(height: 24),
                Dato('Monto', Formato.moneda(p?.monto ?? widget.montoRechazado), resaltar: true),
                if ((p?.referencia ?? widget.referenciaRechazada) != null)
                  Dato('Referencia', (p?.referencia ?? widget.referenciaRechazada)!),
                if (p?.folio != null) Dato('Folio / autorización', p!.folio!),
                if (p?.idTransaccionProveedor != null) Dato('Ticket del proveedor', p!.idTransaccionProveedor!),
                if (p != null) Dato('Fecha', Formato.fecha(p.fecha)),
                if (p != null) Dato('Id de la operación', p.idSolicitud),
                if (p?.saldoActual != null) Dato('Saldo disponible', Formato.moneda(p!.saldoActual)),
                if (p?.mensajeProveedor != null && _estado != EstadoPago.rechazado)
                  Dato('Mensaje del proveedor', p!.mensajeProveedor!),
              ]),
            ),
          ),
          if (p?.pin != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.card_giftcard),
                title: const Text('Tu PIN / código'),
                subtitle: SelectableText(p!.pin!, style: estilo.titleLarge),
                trailing: IconButton(
                  tooltip: 'Copiar',
                  icon: const Icon(Icons.copy),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: p.pin!));
                    mostrarMensaje(context, 'PIN copiado');
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (p != null && (_estado == EstadoPago.pendiente || _estado == EstadoPago.revisionManual))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton.icon(
                onPressed: _consultando ? null : _actualizar,
                icon: const Icon(Icons.refresh),
                label: Text(_consultando ? 'Consultando...' : 'Consultar estado'),
              ),
            ),
          if (!widget.desdeHistorial)
            FilledButton(
              onPressed: () => Navigator.popUntil(context, (ruta) => ruta.isFirst),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: const Text('Volver al inicio'),
            ),
        ]),
        ),
      ),
    );
  }
}
