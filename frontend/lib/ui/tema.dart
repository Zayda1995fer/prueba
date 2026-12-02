import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

/// Paleta y estilo de la app: fondo lavanda crema, encabezados en violeta oscuro, tarjetas claras con
/// borde fino, botones oscuros en píldora y un patrón decorativo suave. Un solo lugar define los colores.
class Tema {
  Tema._();

  /// Violeta muy oscuro: encabezados, botones principales y texto de énfasis.
  static const Color oscuro = Color(0xFF2A1458);
  static const Color oscuro2 = Color(0xFF3B1E7A);
  /// Violeta de acento: íconos, enlaces y pasos activos.
  static const Color morado = Color(0xFF6C3CE0);
  static const Color moradoClaro = Color(0xFF9B7BF0);
  static const Color moradoOscuro = oscuro;
  static const Color rosa = Color(0xFFE0479E);

  /// Fondo de las pantallas (lavanda crema) y de las tarjetas (un tono más claro).
  static const Color fondo = Color(0xFFE9DFF7);
  static const Color tarjeta = Color(0xFFF6F2FC);
  static const Color borde = Color(0x592A1458);
  static const Color bordeSuave = Color(0x262A1458);

  static const Color verde = Color(0xFF17B978);
  static const Color ambar = Color(0xFFE8A13A);
  static const Color rojo = Color(0xFFE5484D);

  /// Encabezados: violeta oscuro casi plano (un leve cambio de tono da profundidad).
  static const LinearGradient degradado = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [oscuro, oscuro2],
  );

  /// Tarjeta destacada (saldo).
  static const LinearGradient degradadoRosa = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [oscuro, morado],
  );

  /// Tarjeta del diseño: fondo claro con borde fino violeta y esquinas redondeadas.
  static BoxDecoration decoracionTarjeta({Color? color, double radio = 16}) => BoxDecoration(
        color: color ?? tarjeta,
        borderRadius: BorderRadius.circular(radio),
        border: Border.all(color: borde),
      );

  /// Ya no se usan sombras (el diseño es plano con bordes); se deja vacía por compatibilidad.
  static List<BoxShadow> get sombra => const [];

  static ThemeData construir() {
    final base = ColorScheme.fromSeed(seedColor: morado, primary: morado, secondary: rosa, surface: tarjeta);
    return ThemeData(
      useMaterial3: true,
      colorScheme: base,
      scaffoldBackgroundColor: fondo,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        // Sólido y oscuro (no transparente): Material 3 teñía la barra de gris y el título blanco no se leía
        backgroundColor: oscuro,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        iconTheme: IconThemeData(color: Colors.white),
        actionsIconTheme: IconThemeData(color: Colors.white),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: tarjeta,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borde),
        ),
      ),
      // minimumSize con ancho FINITO: un ancho infinito rompe el botón dentro de una Row (no se dibuja)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: oscuro,
          foregroundColor: Colors.white,
          disabledBackgroundColor: oscuro.withValues(alpha: 0.25),
          minimumSize: const Size(88, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: oscuro,
          side: const BorderSide(color: oscuro, width: 1.2),
          minimumSize: const Size(88, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: oscuro2)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tarjeta,
        labelStyle: TextStyle(color: oscuro.withValues(alpha: 0.7)),
        prefixIconColor: oscuro2,
        suffixIconColor: oscuro2,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borde),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: oscuro, width: 1.8),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tarjeta,
        selectedColor: oscuro,
        labelStyle: const TextStyle(color: oscuro),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borde),
        ),
        side: const BorderSide(color: borde),
      ),
      dividerTheme: const DividerThemeData(color: bordeSuave, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: tarjeta,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: oscuro,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
