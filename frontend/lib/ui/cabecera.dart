import 'package:flutter/material.dart';

import 'tema.dart';

/// Fondo de pantalla: color lavanda con un patrón de "monedas" muy tenue (nada tapa el contenido).
class FondoApp extends StatelessWidget {
  const FondoApp({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      // Material (no ColoredBox): así los ListTile y los toques de los hijos pintan bien sobre este fondo
      color: Tema.fondo,
      child: Stack(fit: StackFit.expand, children: [
        const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: PatronFondo()))),
        child,
      ]),
    );
  }
}

/// Monedas decorativas repartidas por la pantalla (posiciones fijas, relativas al tamaño).
class PatronFondo extends CustomPainter {
  const PatronFondo({this.color = Tema.oscuro, this.opacidad = 0.07});
  final Color color;
  final double opacidad;

  // (x, y, radio) como fracción del ancho/alto; el radio se escala con el ancho
  static const _monedas = <(double, double, double)>[
    (0.06, 0.22, 34),
    (0.95, 0.30, 26),
    (0.88, 0.58, 40),
    (0.04, 0.66, 28),
    (0.50, 0.93, 30),
    (0.97, 0.90, 24),
    (0.12, 0.96, 22),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final trazo = Paint()
      ..color = color.withValues(alpha: opacidad)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final relleno = Paint()..color = color.withValues(alpha: opacidad);
    final escala = (size.width / 400).clamp(0.8, 1.6);
    for (final (x, y, r) in _monedas) {
      final centro = Offset(size.width * x, size.height * y);
      final radio = r * escala;
      canvas.drawCircle(centro, radio, trazo);
      canvas.drawCircle(centro, radio * 0.62, trazo);
      canvas.drawCircle(centro, radio * 0.18, relleno);
    }
  }

  @override
  bool shouldRepaint(covariant PatronFondo old) => old.color != color || old.opacidad != opacidad;
}

/// Encabezado violeta oscuro con el borde inferior cortado en diagonal. Se usa arriba del login y de "Mi cuenta".
class FondoDiagonal extends StatelessWidget {
  const FondoDiagonal({super.key, this.altura = 240, this.hijo});
  final double altura;

  /// Contenido sobre el encabezado (logo, avatar, nombre...).
  final Widget? hijo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: altura,
      width: double.infinity,
      child: ClipPath(
        clipper: _CorteDiagonal(),
        child: Stack(children: [
          Container(decoration: const BoxDecoration(gradient: Tema.degradado)),
          const Positioned.fill(
            child: CustomPaint(painter: PatronFondo(color: Colors.white, opacidad: 0.08)),
          ),
          if (hijo != null) Positioned.fill(child: hijo!),
        ]),
      ),
    );
  }
}

class _CorteDiagonal extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height * 0.72)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// AppBar oscura para las pantallas de detalle (con botón de regresar). Título blanco y en negritas.
AppBar appBarOscura(String titulo, {List<Widget>? acciones}) => AppBar(
      title: Text(titulo),
      actions: acciones,
      // Violeta oscuro sólido: el título blanco siempre se distingue
      backgroundColor: Tema.oscuro,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    );

/// Título de sección ("Populares", "Todos los servicios"...) con acción opcional a la derecha.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key, this.accion});
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: Text(texto,
            style: const TextStyle(color: Tema.oscuro, fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      ?accion,
    ]);
  }
}

/// Tarjeta del diseño: fondo claro, borde fino violeta y esquinas redondeadas. Si recibe [alTocar] reacciona al toque.
class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.alTocar, this.color});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? alTocar;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: Tema.decoracionTarjeta(color: color),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(onTap: alTocar, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}
