import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/core/api_cliente.dart';
import 'package:gestopago_app/estado/sesion_estado.dart';
import 'package:gestopago_app/pantallas/registro_pantalla.dart';
import 'package:gestopago_app/ui/tema.dart';
import 'package:provider/provider.dart';

/// Recorre el registro como lo haría una persona: llena el paso 1 y avanza al paso 2.
void main() {
  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => SesionEstado(ApiCliente()),
      child: MaterialApp(theme: Tema.construir(), home: const RegistroPantalla()),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> escribir(WidgetTester tester, String etiqueta, String texto) async {
    await tester.enterText(find.widgetWithText(TextFormField, etiqueta), texto);
  }

  int paso(WidgetTester tester) => tester.widget<Stepper>(find.byType(Stepper)).currentStep;

  testWidgets('el botón Siguiente se ve y con datos válidos pasa al paso de contacto', (tester) async {
    await abrir(tester);

    // El botón existe y se dibujó (antes no aparecía y no se podía avanzar)
    expect(tester.takeException(), isNull);
    expect(find.text('Siguiente'), findsWidgets);

    await escribir(tester, 'Nombre', 'Zayda');
    await escribir(tester, 'Segundo nombre (opcional)', 'Fernanda');
    await escribir(tester, 'Apellido paterno', 'Vargas');
    await escribir(tester, 'Apellido materno', 'Vargas');
    await escribir(tester, 'CURP', 'VAVZ050624MGTRRYA0');
    await escribir(tester, 'RFC con homoclave', 'VAVZ0506244M2');

    // Fecha de nacimiento: se acepta la fecha que propone el calendario
    await tester.tap(find.text('Fecha de nacimiento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(paso(tester), 0);
    await tester.tap(find.text('Siguiente').first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(paso(tester), 1);
    expect(find.text('Teléfono celular (10 dígitos)'), findsOneWidget);
  });

  testWidgets('con un dato inválido se queda en el paso y explica el error', (tester) async {
    await abrir(tester);

    await escribir(tester, 'Nombre', 'Zayda');
    await escribir(tester, 'Apellido paterno', 'Vargas');
    await escribir(tester, 'Apellido materno', 'Vargas');
    await escribir(tester, 'CURP', 'ABC');
    await escribir(tester, 'RFC con homoclave', 'VAVZ0506244M2');
    await tester.tap(find.text('Siguiente').first);
    await tester.pumpAndSettle();

    expect(paso(tester), 0);
    expect(find.text('La CURP debe tener 18 caracteres'), findsOneWidget);
  });
}
