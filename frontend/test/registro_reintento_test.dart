import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/core/api_cliente.dart';
import 'package:gestopago_app/estado/sesion_estado.dart';
import 'package:gestopago_app/pantallas/registro_pantalla.dart';
import 'package:gestopago_app/ui/tema.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

/// Si el paso 2 del alta (usuario y contraseña) falla, el cliente ya quedó creado. Al reintentar no se debe
/// volver a crear (saldría "CURP ya registrada" y la persona quedaría atascada): solo se reintenta el acceso.
void main() {
  late int llamadasCliente;
  late int llamadasAcceso;
  late int accesoFallaHastaLlamada;

  http.Response json(int status, Object cuerpo) =>
      http.Response(jsonEncode(cuerpo), status, headers: {'content-type': 'application/json; charset=utf-8'});

  Future<void> abrir(WidgetTester tester) async {
    llamadasCliente = 0;
    llamadasAcceso = 0;
    final cliente = MockClient((peticion) async {
      if (peticion.url.path == '/nacionalidades') {
        return json(200, [{'id': 1, 'nombre': 'Mexicana'}]);
      }
      if (peticion.url.path == '/clientes') {
        llamadasCliente++;
        return json(201, {'data': {'id': 7}});
      }
      if (peticion.url.path == '/clientes/login') {
        llamadasAcceso++;
        return llamadasAcceso <= accesoFallaHastaLlamada
            ? json(409, {'success': false, 'message': 'El usuario ya está en uso'})
            : http.Response('', 201);
      }
      return json(404, {});
    });
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => SesionEstado(ApiCliente(cliente: cliente, baseUrl: 'http://prueba.test')),
      child: MaterialApp(
        theme: Tema.construir(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegistroPantalla())),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> escribir(WidgetTester tester, String etiqueta, String texto) =>
      tester.enterText(find.widgetWithText(TextFormField, etiqueta), texto);

  int paso(WidgetTester tester) => tester.widget<Stepper>(find.byType(Stepper)).currentStep;

  Future<void> siguiente(WidgetTester tester, String texto) async {
    // Cada paso trae sus propios botones; el que cuenta es el del paso actual
    await tester.tap(find.text(texto).at(paso(tester)));
    await tester.pumpAndSettle();
  }

  Future<void> llenarHastaElAcceso(WidgetTester tester) async {
    await escribir(tester, 'Nombre', 'Zayda');
    await escribir(tester, 'Apellido paterno', 'Vargas');
    await escribir(tester, 'Apellido materno', 'Vargas');
    // El calendario propone el 1 de enero de hace 20 años; la CURP y el RFC deben llevar esa fecha
    final fecha = '${((DateTime.now().year - 20) % 100).toString().padLeft(2, '0')}0101';
    await escribir(tester, 'CURP', 'VAVZ${fecha}HGTRRYA0');
    await escribir(tester, 'RFC con homoclave', 'VAVZ${fecha}4M2');
    await tester.tap(find.text('Fecha de nacimiento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await siguiente(tester, 'Siguiente');

    await escribir(tester, 'Correo electrónico', 'zayda@correo.com');
    await escribir(tester, 'Teléfono celular (10 dígitos)', '5512345678');
    await escribir(tester, 'Calle', 'Reforma');
    await escribir(tester, 'Núm. exterior', '10');
    await escribir(tester, 'Colonia', 'Centro');
    await escribir(tester, 'Municipio o alcaldía', 'Cuauhtemoc');
    await escribir(tester, 'Estado', 'CDMX');
    await escribir(tester, 'Código postal', '06000');
    await escribir(tester, 'Ocupación', 'Estudiante');
    await escribir(tester, 'Empresa o escuela', 'Universidad');
    await escribir(tester, 'Ingreso mensual', '10000');
    await siguiente(tester, 'Siguiente');
    expect(paso(tester), 2);
  }

  testWidgets('si el usuario ya existe, corrige el usuario y reintenta sin duplicar al cliente', (tester) async {
    accesoFallaHastaLlamada = 1;
    await abrir(tester);
    await llenarHastaElAcceso(tester);

    await escribir(tester, 'Usuario', 'zayda.v');
    await escribir(tester, 'Contraseña', 'Pagos#2026Seg');
    await escribir(tester, 'Confirma la contraseña', 'Pagos#2026Seg');
    await siguiente(tester, 'Crear cuenta');

    // Falló el acceso: se explica el motivo y que los datos personales ya se guardaron
    expect(find.text('Revisa tus datos'), findsOneWidget);
    expect(find.textContaining('El usuario ya está en uso'), findsOneWidget);
    expect(find.textContaining('Tus datos personales ya se guardaron'), findsOneWidget);
    expect(llamadasCliente, 1);
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();

    await escribir(tester, 'Usuario', 'zayda.vargas');
    await siguiente(tester, 'Crear cuenta');

    // El cliente se creó una sola vez; el acceso se intentó dos veces y la pantalla se cerró
    expect(llamadasCliente, 1);
    expect(llamadasAcceso, 2);
    expect(find.byType(RegistroPantalla), findsNothing);
  });

  testWidgets('si todo sale bien a la primera, crea cliente y acceso una vez cada uno', (tester) async {
    accesoFallaHastaLlamada = 0;
    await abrir(tester);
    await llenarHastaElAcceso(tester);

    await escribir(tester, 'Usuario', 'zayda.v');
    await escribir(tester, 'Contraseña', 'Pagos#2026Seg');
    await escribir(tester, 'Confirma la contraseña', 'Pagos#2026Seg');
    await siguiente(tester, 'Crear cuenta');

    expect(llamadasCliente, 1);
    expect(llamadasAcceso, 1);
    expect(find.byType(RegistroPantalla), findsNothing);
  });
}

