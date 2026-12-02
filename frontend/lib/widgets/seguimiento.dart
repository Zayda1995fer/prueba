import 'package:flutter/material.dart';

import '../modelos/modelos.dart';
import '../ui/tema.dart';

/// Seguimiento del pago en pasos (círculos unidos por una línea), según su estado real.
/// Nunca marca como confirmado un pago que el proveedor no confirmó.
class SeguimientoPago extends StatelessWidget {
  const SeguimientoPago({super.key, required this.estado});
  final EstadoPago estado;

  @override
  Widget build(BuildContext context) {
    final pasos = <_Paso>[
      const _Paso('Operación registrada', 'Tu solicitud se guardó y el monto se reservó.', _Marca.hecho),
      const _Paso('Enviado al proveedor', 'Tu pago se mandó a GestoPago.', _Marca.hecho),
      switch (estado) {
        EstadoPago.exitoso => const _Paso('Pago confirmado', 'El proveedor aplicó tu pago.', _Marca.hecho),
        EstadoPago.rechazado =>
          const _Paso('Pago rechazado', 'El proveedor no lo aplicó. El monto se devolvió a tu cuenta.', _Marca.error),
        EstadoPago.pendiente => const _Paso(
            'Esperando confirmación', 'El monto queda retenido; se confirmará o se devolverá solo.', _Marca.actual),
        EstadoPago.revisionManual => const _Paso(
            'En revisión', 'Un asesor lo revisará con el proveedor; el monto sigue retenido.', _Marca.actual),
      },
    ];
    return Column(children: [
      for (var i = 0; i < pasos.length; i++) _FilaPaso(pasos[i], ultimo: i == pasos.length - 1),
    ]);
  }
}

enum _Marca { hecho, actual, error }

class _Paso {
  const _Paso(this.titulo, this.detalle, this.marca);
  final String titulo;
  final String detalle;
  final _Marca marca;
}

class _FilaPaso extends StatelessWidget {
  const _FilaPaso(this.paso, {required this.ultimo});
  final _Paso paso;
  final bool ultimo;

  @override
  Widget build(BuildContext context) {
    final (fondo, borde, icono, colorIcono) = switch (paso.marca) {
      _Marca.hecho => (Tema.oscuro, Tema.oscuro, Icons.check, Colors.white),
      _Marca.actual => (Tema.tarjeta, Tema.ambar, Icons.schedule, Tema.ambar),
      _Marca.error => (Tema.rojo, Tema.rojo, Icons.close, Colors.white),
    };
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 28,
          child: Column(children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                  color: fondo, shape: BoxShape.circle, border: Border.all(color: borde, width: 2)),
              child: Icon(icono, size: 15, color: colorIcono),
            ),
            if (!ultimo)
              Expanded(child: Container(width: 2, color: Tema.oscuro.withValues(alpha: 0.35))),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: ultimo ? 0 : 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(paso.titulo,
                  style: const TextStyle(color: Tema.oscuro, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 2),
              Text(paso.detalle, style: const TextStyle(color: Colors.black54, fontSize: 13)),
            ]),
          ),
        ),
      ]),
    );
  }
}
