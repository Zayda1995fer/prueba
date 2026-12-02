import 'package:flutter_test/flutter_test.dart';
import 'package:gestopago_app/config/configuracion.dart';
import 'package:gestopago_app/core/api_cliente.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('el tiempo de espera cubre lo que tarda en despertar el backend gratis de Render (~50 s)', () {
    expect(Configuracion.tiempoEspera.inSeconds, greaterThanOrEqualTo(60));
    expect(Configuracion.tiempoEsperaPago.inSeconds, greaterThanOrEqualTo(75));
  });

  test('sin API_URL la app usa el backend de producción, no localhost', () {
    expect(Configuracion.apiUrl, Configuracion.backendProduccion);
    expect(Configuracion.apiUrl, startsWith('https://'));
  });

  test('despertar() pide algo público y liviano al backend', () async {
    final rutas = <String>[];
    final api = ApiCliente(
      baseUrl: 'http://prueba.test',
      cliente: MockClient((p) async {
        rutas.add('${p.method} ${p.url.path}');
        return http.Response('[]', 200);
      }),
    );

    await api.despertar();

    expect(rutas, ['GET /nacionalidades']);
  });

  test('despertar() nunca lanza excepción aunque el backend no responda', () async {
    final api = ApiCliente(
      baseUrl: 'http://prueba.test',
      cliente: MockClient((p) async => throw http.ClientException('sin red')),
    );

    await expectLater(api.despertar(), completes);
  });

  test('una petición lenta (backend despertando) espera y recibe la respuesta', () async {
    final api = ApiCliente(
      baseUrl: 'http://prueba.test',
      cliente: MockClient((p) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{"ok":true}', 200);
      }),
    );

    final r = await api.get('/lento') as Map<String, dynamic>;

    expect(r['ok'], isTrue);
  });
}
