import 'package:flutter/material.dart';

import '../config/configuracion.dart';
import '../core/api_excepcion.dart';
import '../modelos/modelos.dart';

/// Logo del proveedor (lo sirve el backend). Si no hay imagen se muestran sus iniciales.
class LogoServicio extends StatelessWidget {
  const LogoServicio({super.key, required this.idServicio, required this.nombre, this.tamano = 48});

  final int idServicio;
  final String nombre;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final iniciales = nombre.trim().isEmpty
        ? '?'
        : nombre.trim().split(RegExp(r'\s+')).take(2).map((p) => p[0].toUpperCase()).join();
    final respaldo = Container(
      color: esquema.primaryContainer,
      alignment: Alignment.center,
      child: Text(iniciales,
          style: TextStyle(color: esquema.onPrimaryContainer, fontWeight: FontWeight.bold, fontSize: tamano / 3)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(tamano / 5),
      child: Container(
        width: tamano,
        height: tamano,
        color: Colors.white,
        padding: EdgeInsets.all(tamano / 12),
        child: Image.network(
          Configuracion.logoServicio(idServicio),
          fit: BoxFit.contain,
          semanticLabel: 'Logo de $nombre',
          errorBuilder: (_, _, _) => respaldo,
          loadingBuilder: (_, hijo, progreso) => progreso == null ? hijo : respaldo,
        ),
      ),
    );
  }
}

/// Etiqueta de color según el estado del pago.
class EtiquetaEstado extends StatelessWidget {
  const EtiquetaEstado(this.estado, {super.key});
  final EstadoPago estado;

  static (Color, Color, IconData) colores(EstadoPago estado) => switch (estado) {
        EstadoPago.exitoso => (const Color(0xFFDCF5E3), const Color(0xFF146C2E), Icons.check_circle),
        EstadoPago.rechazado => (const Color(0xFFFDE2E1), const Color(0xFFB3261E), Icons.cancel),
        EstadoPago.pendiente => (const Color(0xFFFFF1D6), const Color(0xFF8A5300), Icons.schedule),
        EstadoPago.revisionManual => (const Color(0xFFFFF1D6), const Color(0xFF8A5300), Icons.support_agent),
      };

  @override
  Widget build(BuildContext context) {
    final (fondo, texto, icono) = colores(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icono, size: 16, color: texto),
        const SizedBox(width: 4),
        Text(estado.texto, style: TextStyle(color: texto, fontWeight: FontWeight.w600, fontSize: 12)),
      ]),
    );
  }
}

/// Error con botón de reintentar.
class VistaError extends StatelessWidget {
  const VistaError({super.key, required this.error, this.alReintentar});
  final ApiExcepcion error;
  final VoidCallback? alReintentar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(error.sinConexion ? Icons.wifi_off : Icons.error_outline,
              size: 48, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 12),
          Text(error.detalle, textAlign: TextAlign.center),
          if (alReintentar != null) ...[
            const SizedBox(height: 16),
            FilledButton.tonalIcon(onPressed: alReintentar, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
          ],
        ]),
      ),
    );
  }
}

/// Limita el ancho del contenido en pantallas grandes (web) y lo centra.
class ContenidoCentrado extends StatelessWidget {
  const ContenidoCentrado({super.key, required this.child, this.anchoMaximo = 720});
  final Widget child;
  final double anchoMaximo;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: anchoMaximo), child: child),
      );
}

/// Renglón "etiqueta: valor" para resúmenes y detalles.
class Dato extends StatelessWidget {
  const Dato(this.etiqueta, this.valor, {super.key, this.resaltar = false});
  final String etiqueta;
  final String valor;
  final bool resaltar;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 2, child: Text(etiqueta, style: estilo.bodyMedium?.copyWith(color: Colors.black54))),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: SelectableText(valor,
              textAlign: TextAlign.end,
              style: resaltar
                  ? estilo.titleMedium?.copyWith(fontWeight: FontWeight.bold)
                  : estilo.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
        ),
      ]),
    );
  }
}

void mostrarMensaje(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      behavior: SnackBarBehavior.floating,
    ));
}
