import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/modelos/modelos.dart';
import 'package:gestopago_app/ui/cabecera.dart';
import 'package:gestopago_app/ui/tema.dart';
import 'package:gestopago_app/widgets/seguimiento.dart';

Widget _app(Widget hijo) => MaterialApp(theme: Tema.construir(), home: Scaffold(body: hijo));

void main() {
  testWidgets('el seguimiento nunca marca como confirmado un pago pendiente', (tester) async {
    await tester.pumpWidget(_app(const SeguimientoPago(estado: EstadoPago.pendiente)));

    expect(tester.takeException(), isNull);
    expect(find.text('Esperando confirmación'), findsOneWidget);
    expect(find.text('Pago confirmado'), findsNothing);
  });

  testWidgets('el seguimiento muestra confirmado, rechazado y en revisión según el estado', (tester) async {
    final casos = {
      EstadoPago.exitoso: 'Pago confirmado',
      EstadoPago.rechazado: 'Pago rechazado',
      EstadoPago.revisionManual: 'En revisión',
    };
    for (final caso in casos.entries) {
      await tester.pumpWidget(_app(SeguimientoPago(estado: caso.key)));
      expect(tester.takeException(), isNull);
      expect(find.text(caso.value), findsOneWidget, reason: '${caso.key}');
      expect(find.text('Operación registrada'), findsOneWidget);
      expect(find.text('Enviado al proveedor'), findsOneWidget);
    }
  });

  testWidgets('el fondo con patrón, el encabezado diagonal y la tarjeta se dibujan sin errores', (tester) async {
    await tester.pumpWidget(_app(FondoApp(
      child: ListView(children: [
        const FondoDiagonal(altura: 240, hijo: Center(child: Text('Mi cuenta'))),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Tarjeta(child: const Text('Contenido'), alTocar: () {}),
        ),
      ]),
    )));

    expect(tester.takeException(), isNull);
    expect(find.text('Mi cuenta'), findsOneWidget);
    expect(find.text('Contenido'), findsOneWidget);
  });

  test('la paleta mantiene contraste suficiente en lo que más se lee', () {
    double lum(Color c) => c.computeLuminance();
    double contraste(Color a, Color b) {
      final claro = lum(a) > lum(b) ? a : b;
      final oscuro = identical(claro, a) ? b : a;
      return (lum(claro) + 0.05) / (lum(oscuro) + 0.05);
    }

    expect(contraste(Colors.white, Tema.oscuro), greaterThan(7)); // botones y encabezados
    expect(contraste(Tema.oscuro, Tema.fondo), greaterThan(7)); // texto principal sobre el fondo
    expect(contraste(Tema.oscuro, Tema.tarjeta), greaterThan(7)); // texto sobre las tarjetas
  });
}
