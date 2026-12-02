import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado/sesion_estado.dart';
import '../ui/tema.dart';
import 'catalogo_pantalla.dart';
import 'cuenta_pantalla.dart';
import 'historial_pantalla.dart';

/// Contenedor principal: barra inferior en celular, barra lateral en pantallas anchas (web).
class InicioPantalla extends StatefulWidget {
  const InicioPantalla({super.key});

  @override
  State<InicioPantalla> createState() => _InicioPantallaState();
}

class _InicioPantallaState extends State<InicioPantalla> {
  int _seccion = 0;
  final _historial = GlobalKey<HistorialPantallaState>();

  static const _destinos = [
    (Icons.grid_view_outlined, Icons.grid_view_rounded, 'Servicios'),
    (Icons.receipt_long_outlined, Icons.receipt_long, 'Historial'),
    (Icons.person_outline, Icons.person, 'Mi cuenta'),
  ];

  void _ir(int i) {
    setState(() => _seccion = i);
    if (i == 1) _historial.currentState?.cargar();
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width >= 800;
    final cuerpo = IndexedStack(index: _seccion, children: [
      const CatalogoPantalla(),
      HistorialPantalla(key: _historial),
      const CuentaPantalla(),
    ]);
    return Scaffold(
      body: ancho
          ? Row(children: [
              _BarraLateral(seccion: _seccion, alElegir: _ir, destinos: _destinos),
              Expanded(child: cuerpo),
            ])
          : cuerpo,
      bottomNavigationBar: ancho
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: Tema.tarjeta,
                border: Border(top: BorderSide(color: Tema.borde)),
              ),
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  backgroundColor: Tema.tarjeta,
                  surfaceTintColor: Colors.transparent,
                  indicatorColor: Tema.oscuro,
                  labelTextStyle: WidgetStateProperty.resolveWith((estados) => TextStyle(
                      fontSize: 12,
                      fontWeight: estados.contains(WidgetState.selected) ? FontWeight.bold : FontWeight.w500,
                      color: Tema.oscuro)),
                ),
                child: NavigationBar(
                  selectedIndex: _seccion,
                  onDestinationSelected: _ir,
                  height: 68,
                  destinations: [
                    for (final d in _destinos)
                      NavigationDestination(
                          icon: Icon(d.$1, color: Tema.oscuro2),
                          selectedIcon: Icon(d.$2, color: Colors.white),
                          label: d.$3),
                  ],
                ),
              ),
            ),
    );
  }
}

class _BarraLateral extends StatelessWidget {
  const _BarraLateral({required this.seccion, required this.alElegir, required this.destinos});
  final int seccion;
  final ValueChanged<int> alElegir;
  final List<(IconData, IconData, String)> destinos;

  @override
  Widget build(BuildContext context) {
    final usuario = context.read<SesionEstado>().sesion;
    return Container(
      width: 220,
      decoration: const BoxDecoration(gradient: Tema.degradado),
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Row(children: [
              Icon(Icons.bolt_rounded, color: Colors.white, size: 28),
              SizedBox(width: 8),
              Text('Pagos', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            ]),
          ),
          if (usuario != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Text('Hola, ${usuario.nombre.isEmpty ? usuario.usuario : usuario.nombre.split(' ').first}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ),
          const SizedBox(height: 8),
          for (var i = 0; i < destinos.length; i++)
            _ItemLateral(
                icono: seccion == i ? destinos[i].$2 : destinos[i].$1,
                texto: destinos[i].$3,
                activo: seccion == i,
                alTocar: () => alElegir(i)),
          const Spacer(),
        ]),
      ),
    );
  }
}

class _ItemLateral extends StatelessWidget {
  const _ItemLateral({required this.icono, required this.texto, required this.activo, required this.alTocar});
  final IconData icono;
  final String texto;
  final bool activo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Material(
        color: activo ? Colors.white.withValues(alpha: 0.18) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(icono, color: Colors.white, size: 22),
              const SizedBox(width: 12),
              Text(texto,
                  style: TextStyle(color: Colors.white, fontWeight: activo ? FontWeight.bold : FontWeight.normal)),
            ]),
          ),
        ),
      ),
    );
  }
}
