import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/ui/cabecera.dart';
import 'package:gestopago_app/ui/tema.dart';

/// El título de cada pantalla (barra de arriba) debe distinguirse: texto blanco sobre morado, sin tinte gris.
void main() {
  double contraste(Color a, Color b) {
    final claro = a.computeLuminance() > b.computeLuminance() ? a : b;
    final oscuro = identical(claro, a) ? b : a;
    return (claro.computeLuminance() + 0.05) / (oscuro.computeLuminance() + 0.05);
  }

  testWidgets('la barra de las pantallas de detalle es violeta oscura con título blanco y en negritas', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: Tema.construir(),
      home: Scaffold(appBar: appBarOscura('Crear cuenta'), body: const SizedBox()),
    ));

    final barra = tester.widget<AppBar>(find.byType(AppBar));
    expect(barra.backgroundColor, Tema.oscuro);
    expect(barra.surfaceTintColor, Colors.transparent);

    // Color real con el que se pinta el texto del título
    final titulo = tester.widget<RichText>(find.descendant(of: find.byType(AppBar), matching: find.byType(RichText)));
    expect(titulo.text.style?.color, Colors.white);
    expect(titulo.text.style?.fontWeight, FontWeight.bold);

    // Se distingue: contraste suficiente (mínimo recomendado 4.5) del texto blanco sobre cada extremo del degradado
    expect(contraste(Colors.white, Tema.oscuro), greaterThan(4.5));
    expect(contraste(Colors.white, Tema.oscuro2), greaterThan(4.5));
  });

  testWidgets('el tema ya no deja la barra transparente (causa del título que no se veía)', (tester) async {
    final tema = Tema.construir();

    expect(tema.appBarTheme.backgroundColor, Tema.oscuro);
    expect(tema.appBarTheme.surfaceTintColor, Colors.transparent);
    expect(tema.appBarTheme.titleTextStyle?.color, Colors.white);
    expect(tema.appBarTheme.titleTextStyle?.fontWeight, FontWeight.bold);
  });
}
