import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/ui/tema.dart';

/// Los botones del tema deben poder ir dentro de una Row (como "Siguiente / Atrás" del registro).
/// Un ancho mínimo infinito en el tema hace que el botón no se dibuje y el usuario no pueda avanzar.
void main() {
  testWidgets('FilledButton y OutlinedButton del tema funcionan dentro de una Row', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: Tema.construir(),
      home: Scaffold(
        body: Row(children: [
          FilledButton(onPressed: () {}, child: const Text('Siguiente')),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: () {}, child: const Text('Enviar código')),
        ]),
      ),
    ));

    expect(tester.takeException(), isNull);
    expect(find.text('Siguiente'), findsOneWidget);
    expect(tester.getSize(find.byType(FilledButton)).width, lessThan(400));
  });

  testWidgets('en un ListView el botón sigue ocupando todo el ancho', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: Tema.construir(),
      home: Scaffold(
        body: ListView(children: [FilledButton(onPressed: () {}, child: const Text('Continuar'))]),
      ),
    ));

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(FilledButton)).width, 800);
  });
}
