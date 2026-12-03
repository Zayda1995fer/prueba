import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/core/api_cliente.dart';
import 'package:gestopago_app/core/validaciones.dart';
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
    // El calendario propone el 1 de enero de hace 20 años; la CURP y el RFC deben llevar esa misma fecha
    final fecha = Validaciones.fechaEsperada(DateTime(DateTime.now().year - 20));
    await escribir(tester, 'CURP', 'VAVZ${fecha}HGTRRYA0');
    await escribir(tester, 'RFC con homoclave', 'VAVZ${fecha}4M2');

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

  testWidgets('los errores aparecen mientras se escribe, sin presionar Siguiente', (tester) async {
    await abrir(tester);

    await escribir(tester, 'CURP', 'ABC');
    await tester.pump();
    expect(find.text('La CURP debe tener 18 caracteres'), findsOneWidget);

    // Un nombre con una sola letra se marca de inmediato
    await escribir(tester, 'Nombre', 'Z');
    await tester.pump();
    expect(find.textContaining('entre 2 y 40'), findsOneWidget);
  });

  testWidgets('la CURP que no coincide con el nombre se marca en vivo', (tester) async {
    await abrir(tester);

    await escribir(tester, 'Nombre', 'Zayda');
    await escribir(tester, 'Apellido paterno', 'Vargas');
    await escribir(tester, 'Apellido materno', 'Vargas');
    await escribir(tester, 'CURP', 'XXXX050624MGTRRYA0');
    await tester.pump();

    expect(find.textContaining('Las 4 primeras letras deben ser VAVZ'), findsOneWidget);
  });

  test('los requisitos de la contraseña se marcan conforme se cumplen', () {
    int cumplidos(String v, {String? usuario}) =>
        Validaciones.requisitosContrasena(v, usuario: usuario).where((r) => r.cumple).length;

    expect(cumplidos(''), 0);
    expect(cumplidos('abc'), 1);                           // solo minúscula
    expect(cumplidos('Zorro7ando!'), 6);                   // todos
    expect(cumplidos('Zorro7ando!', usuario: 'zorro'), 5); // contiene el usuario
  });

  test('la CURP y el RFC se comparan con nombre, fecha y sexo igual que en el backend', () {
    final fecha = DateTime(2005, 6, 24);
    String? curp(String v, {String sexo = 'M'}) => Validaciones.curpCoherente(v,
        paterno: 'Vargas', materno: 'Vargas', nombre: 'Zayda', fecha: fecha, sexo: sexo);

    expect(Validaciones.letrasEsperadas('Vargas', 'Vargas', 'Zayda'), 'VAVZ');
    expect(Validaciones.letrasEsperadas('Ñandú', null, 'Ángel'), 'NAXA');
    expect(curp('VAVZ050624MGTRRYA0'), isNull);
    expect(curp('VAVZ050625MGTRRYA0'), contains('050624'));
    expect(curp('VAVZ050624HGTRRYA0'), contains('sexo'));
    expect(curp('VAVZ050624HGTRRYA0', sexo: 'H'), isNull);
    // Sin fecha ni nombres todavía no se marca nada
    expect(Validaciones.curpCoherente('ZZZZ050624MGTRRYA0'), isNull);

    String? rfc(String v) => Validaciones.rfcCoherente(v,
        paterno: 'Vargas', materno: 'Vargas', nombre: 'Zayda', fecha: fecha, curp: 'VAVZ050624MGTRRYA0');
    expect(rfc('VAVZ0506244M2'), isNull);
    expect(rfc('VAVZ0506254M2'), contains('050624'));
    expect(rfc('XAVZ0506244M2'), contains('VAVZ'));
  });
}

