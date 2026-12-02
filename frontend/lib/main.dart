import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api_cliente.dart';
import 'estado/catalogo_estado.dart';
import 'estado/sesion_estado.dart';
import 'pantallas/inicio_pantalla.dart';
import 'pantallas/login_pantalla.dart';
import 'servicios/servicios_api.dart';
import 'ui/tema.dart';

/// Navegador global: al cerrarse la sesión se cierran las pantallas abiertas encima.
final navegador = GlobalKey<NavigatorState>();

void main() {
  final api = ApiCliente();
  api.despertar(); // sin await: despierta el backend mientras se muestra el login
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => SesionEstado(api)..restaurar()),
      ChangeNotifierProvider(create: (_) => CatalogoEstado(CatalogoServicio(api))),
    ],
    child: const AppPagos(),
  ));
}

class AppPagos extends StatelessWidget {
  const AppPagos({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pago de Servicios',
      navigatorKey: navegador,
      debugShowCheckedModeBanner: false,
      theme: Tema.construir(),
      home: const _Raiz(),
    );
  }
}

/// Muestra el login o la app según haya sesión. Al expirar la sesión vuelve solo al login.
class _Raiz extends StatelessWidget {
  const _Raiz();

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionEstado>();
    if (sesion.cargando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!sesion.autenticado) {
      WidgetsBinding.instance.addPostFrameCallback((_) => navegador.currentState?.popUntil((r) => r.isFirst));
    }
    return sesion.autenticado
        ? const InicioPantalla(key: ValueKey('inicio'))
        : const LoginPantalla(key: ValueKey('login'));
  }
}
