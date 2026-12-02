import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

/// Paleta e estilo de la app: morados con degradado, tarjetas redondeadas y ondas,
/// inspirado en un diseño fintech moderno. Un solo lugar define los colores.
class Tema {
  Tema._();

  static const Color moradoOscuro = Color(0xFF4A25AA);
  static const Color morado = Color(0xFF6C3CE0);
  static const Color moradoClaro = Color(0xFF8A5CF6);
  static const Color rosa = Color(0xFFE0479E);
  static const Color rosaClaro = Color(0xFFF06EB4);
  static const Color fondo = Color(0xFFF7F6FC);
  static const Color verde = Color(0xFF17B978);
  static const Color ambar = Color(0xFFE8A13A);
  static const Color rojo = Color(0xFFE5484D);

  /// Degradado principal de las cabeceras.
  static const LinearGradient degradado = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [moradoOscuro, morado, moradoClaro],
  );

  static const LinearGradient degradadoRosa = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [morado, rosa],
  );

  static ThemeData construir() {
    final base = ColorScheme.fromSeed(seedColor: morado, primary: morado, secondary: rosa);
    return ThemeData(
      useMaterial3: true,
      colorScheme: base,
      scaffoldBackgroundColor: fondo,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        // Morado sólido (no transparente): Material 3 teñía la barra de gris claro y el título blanco no se leía
        backgroundColor: morado,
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
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: morado,
          foregroundColor: Colors.white,
          minimumSize: const Size(88, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: morado,
          side: const BorderSide(color: morado),
          minimumSize: const Size(88, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE3E0F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE3E0F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: morado, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide.none,
      ),
    );
  }

  /// Sombra suave para tarjetas sobre fondo claro.
  static List<BoxShadow> get sombra => [
        BoxShadow(color: morado.withValues(alpha: 0.10), blurRadius: 20, offset: const Offset(0, 8)),
      ];
}
