import 'package:flutter/material.dart';

import 'tema.dart';

/// Fondo con degradado morado y una onda blanca abajo, como las cabeceras del diseño.
class FondoOndas extends StatelessWidget {
  const FondoOndas({super.key, this.altura = 240, this.gradiente});
  final double altura;
  final Gradient? gradiente;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: altura,
      width: double.infinity,
      child: Stack(children: [
        Container(decoration: BoxDecoration(gradient: gradiente ?? Tema.degradado)),
        // Dos ondas superpuestas con distinta opacidad dan profundidad
        Positioned.fill(
          child: CustomPaint(painter: _OndaPintor(Colors.white.withValues(alpha: 0.12), 0.72)),
        ),
        Positioned.fill(
          child: CustomPaint(painter: _OndaPintor(Tema.fondo, 0.88)),
        ),
      ]),
    );
  }
}

class _OndaPintor extends CustomPainter {
  _OndaPintor(this.color, this.inicio);
  final Color color;

  /// Altura relativa (0-1) donde empieza la onda.
  final double inicio;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final y = size.height * inicio;
    final camino = Path()
      ..moveTo(0, y)
      ..cubicTo(size.width * 0.25, y - 40, size.width * 0.55, y + 50, size.width * 0.78, y + 8)
      ..cubicTo(size.width * 0.9, y - 20, size.width * 0.97, y - 24, size.width, y - 14)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(camino, p);
  }

  @override
  bool shouldRepaint(covariant _OndaPintor old) => old.color != color || old.inicio != inicio;
}

/// AppBar con el degradado morado, para las pantallas de detalle (con botón de regresar).
AppBar appBarMorada(String titulo, {List<Widget>? acciones}) => AppBar(
      title: Text(titulo),
      actions: acciones,
      // Si el degradado no se pintara, queda el morado sólido y el título blanco siempre se distingue
      backgroundColor: Tema.morado,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      flexibleSpace: Container(decoration: const BoxDecoration(gradient: Tema.degradado)),
    );

/// Cabecera morada con ondas, título y contenido (saldo, etc.). Se usa arriba de cada pantalla.
class CabeceraOndas extends StatelessWidget {
  const CabeceraOndas({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.acciones,
    this.alRegresar,
    this.hijo,
    this.altura = 230,
    this.gradiente,
  });

  final String titulo;
  final Widget? subtitulo;
  final List<Widget>? acciones;
  final VoidCallback? alRegresar;
  final Widget? hijo;
  final double altura;
  final Gradient? gradiente;

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      FondoOndas(altura: altura, gradiente: gradiente),
      SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              if (alRegresar != null)
                IconButton(onPressed: alRegresar, icon: const Icon(Icons.arrow_back, color: Colors.white))
              else
                const SizedBox(width: 12),
              Expanded(
                child: Text(titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
              ),
              if (acciones != null) ...acciones! else const SizedBox(width: 40),
            ]),
            if (hijo != null) ...[const SizedBox(height: 8), hijo!],
          ]),
        ),
      ),
    ]);
  }
}
