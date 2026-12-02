import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_excepcion.dart';
import '../core/formato.dart';
import '../estado/sesion_estado.dart';
import '../modelos/modelos.dart';
import '../servicios/servicios_api.dart';
import '../ui/cabecera.dart';
import '../ui/tema.dart';
import '../widgets/comunes.dart';

/// "Mi cuenta": encabezado diagonal con avatar, saldo total, cuentas y opciones de sesión.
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

  Future<void> _confirmarSalida(SesionEstado estado) async {
    final salir = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Quieres salir de tu cuenta en este dispositivo?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Salir')),
        ],
      ),
    );
    if (salir == true) await estado.cerrarSesion();
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.read<SesionEstado>();
    final sesion = estado.sesion!;
    final nombre = sesion.nombre.isEmpty ? sesion.usuario : sesion.nombre;

    return FondoApp(
      child: FutureBuilder<List<Cuenta>>(
        future: _cuentas,
        builder: (context, snap) {
          final cuentas = snap.data ?? [];
          final total = cuentas.fold<double>(0, (a, c) => a + c.saldo);
          return RefreshIndicator(
            color: Tema.oscuro,
            onRefresh: () async => setState(_recargar),
            child: ListView(padding: EdgeInsets.zero, children: [
              FondoDiagonal(
                altura: 270,
                hijo: SafeArea(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(
                      width: 88,
                      height: 88,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Tema.tarjeta,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: Text(nombre.isEmpty ? '?' : nombre[0].toUpperCase(),
                          style: const TextStyle(color: Tema.oscuro, fontSize: 38, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 10),
                    Text(nombre,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                      child: Text('@${sesion.usuario}', style: const TextStyle(color: Colors.white)),
                    ),
                    const SizedBox(height: 22),
                  ]),
                ),
              ),
              ContenidoCentrado(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    _TarjetaSaldo(total: total, cargando: !snap.hasData && !snap.hasError),
                    const SizedBox(height: 22),
                    const TituloSeccion('Mis cuentas'),
                    const SizedBox(height: 10),
                    if (snap.connectionState != ConnectionState.done)
                      const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator(color: Tema.oscuro))
                    else if (snap.hasError)
                      VistaError(
                          error: snap.error is ApiExcepcion ? snap.error as ApiExcepcion : const ApiExcepcion(0, 'Error'),
                          alReintentar: () => setState(_recargar))
                    else
                      for (final c in cuentas)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Tarjeta(
                            padding: const EdgeInsets.all(12),
                            child: Row(children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                    color: Tema.oscuro, borderRadius: BorderRadius.circular(12)),
                                child: const Icon(Icons.account_balance_wallet, color: Colors.white),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('Cuenta ${c.terminacion}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Tema.oscuro)),
                                  Text(c.estatus, style: const TextStyle(fontSize: 12)),
                                ]),
                              ),
                              Text(Formato.moneda(c.saldo),
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Tema.oscuro)),
                            ]),
                          ),
                        ),
                    const SizedBox(height: 14),
                    const TituloSeccion('Opciones'),
                    const SizedBox(height: 10),
                    Tarjeta(
                      padding: EdgeInsets.zero,
                      child: Column(children: [
                        _FilaOpcion(
                            icono: Icons.refresh, texto: 'Actualizar saldo', alTocar: () => setState(_recargar)),
                        const Divider(),
                        _FilaOpcion(
                            icono: Icons.logout,
                            texto: 'Cerrar sesión',
                            color: Tema.rojo,
                            alTocar: () => _confirmarSalida(estado)),
                      ]),
                    ),
                  ]),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}

class _FilaOpcion extends StatelessWidget {
  const _FilaOpcion({required this.icono, required this.texto, required this.alTocar, this.color = Tema.oscuro});
  final IconData icono;
  final String texto;
  final VoidCallback alTocar;
  final Color color;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Icon(icono, color: color),
            const SizedBox(width: 14),
            Expanded(child: Text(texto, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
            Icon(Icons.chevron_right, color: color.withValues(alpha: 0.6)),
          ]),
        ),
      );
}

class _TarjetaSaldo extends StatelessWidget {
  const _TarjetaSaldo({required this.total, required this.cargando});
  final double total;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(gradient: Tema.degradadoRosa, borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Saldo total', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 4),
            cargando
                ? const SizedBox(
                    height: 26, width: 26, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text(Formato.moneda(total),
                    style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
          ]),
        ),
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: const Icon(Icons.savings_outlined, color: Colors.white, size: 28),
        ),
      ]),
    );
  }
}
