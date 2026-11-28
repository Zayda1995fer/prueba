import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_excepcion.dart';
import '../core/formato.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../servicios/servicios_api.dart';
import '../ui/ondas.dart';
import '../ui/tema.dart';
import '../widgets/comunes.dart';

/// "Mi cuenta": saldo total con el estilo de tarjeta del diseño, cuentas y cierre de sesión.
class CuentaPantalla extends StatefulWidget {
  const CuentaPantalla({super.key});

  @override
  State<CuentaPantalla> createState() => _CuentaPantallaState();
}

class _CuentaPantallaState extends State<CuentaPantalla> {
  late Future<List<Cuenta>> _cuentas;

  @override
  void initState() {
    super.initState();
    _recargar();
  }

  void _recargar() => _cuentas = CuentasServicio(context.read<SesionEstado>().api).activas();

  @override
  Widget build(BuildContext context) {
    final estado = context.read<SesionEstado>();
    final sesion = estado.sesion!;
    final nombre = sesion.nombre.isEmpty ? sesion.usuario : sesion.nombre;

    return Stack(children: [
      const FondoOndas(altura: 300),
      SafeArea(
        child: FutureBuilder<List<Cuenta>>(
          future: _cuentas,
          builder: (context, snap) {
            final cuentas = snap.data ?? [];
            final total = cuentas.fold<double>(0, (a, c) => a + c.saldo);
            return RefreshIndicator(
              onRefresh: () async => setState(_recargar),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Mi cuenta',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Text(nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
                        style: const TextStyle(color: Tema.morado, fontWeight: FontWeight.bold)),
                  ),
                ]),
                const SizedBox(height: 20),
                _TarjetaSaldo(nombre: nombre, usuario: sesion.usuario, total: total, cargando: !snap.hasData),
                const SizedBox(height: 24),
                Text('Mis cuentas', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (snap.connectionState != ConnectionState.done)
                  const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator())
                else if (snap.hasError)
                  VistaError(
                      error: snap.error is ApiExcepcion ? snap.error as ApiExcepcion : const ApiExcepcion(0, 'Error'),
                      alReintentar: () => setState(_recargar))
                else
                  for (final c in cuentas)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        decoration: BoxDecoration(
                            color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: Tema.sombra),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                                gradient: Tema.degradado, borderRadius: BorderRadius.circular(12)),
                            child: const Icon(Icons.account_balance_wallet, color: Colors.white),
                          ),
                          title: Text('Cuenta ${c.terminacion}'),
                          subtitle: Text(c.estatus),
                          trailing: Text(Formato.moneda(c.saldo),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Tema.moradoOscuro)),
                        ),
                      ),
                    ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => setState(_recargar),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Actualizar saldo'),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Tema.rojo, side: const BorderSide(color: Tema.rojo)),
                  onPressed: () async {
                    final salir = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        title: const Text('Cerrar sesión'),
                        content: const Text('¿Quieres salir de tu cuenta en este dispositivo?'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Salir')),
                        ],
                      ),
                    );
                    if (salir == true) await estado.cerrarSesion();
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Cerrar sesión'),
                ),
              ]),
            );
          },
        ),
      ),
    ]);
  }
}

class _TarjetaSaldo extends StatelessWidget {
  const _TarjetaSaldo({required this.nombre, required this.usuario, required this.total, required this.cargando});
  final String nombre;
  final String usuario;
  final double total;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: Tema.degradadoRosa,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Tema.morado.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        const Text('Saldo total', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        cargando
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: SizedBox(
                    height: 28, width: 28, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
            : Text(Formato.moneda(total),
                style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
          child: Text(nombre, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}
