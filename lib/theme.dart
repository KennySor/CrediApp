import 'package:flutter/material.dart';

final temaOscuro = ValueNotifier<bool>(false);

class CrediColors {
  static const vino = Color(0xFF8E1D3C);
  static const vinoOscuro = Color(0xFF111827);
  static const fondo = Color(0xFFF3F4F8);
  static const texto = Color(0xFF111827);
  static const muted = Color(0xFF6B7280);
  static const verde = Color(0xFF16803C);
  static const verdeSuave = Color(0xFFE7F6EC);
  static const rojoSuave = Color(0xFFFDE8EC);
  static const rosaSuave = Color(0xFFF8E8EC);
}

ThemeData crediTheme({Brightness brillo = Brightness.light}) {
  final oscuro = brillo == Brightness.dark;
  final fondo = oscuro ? const Color(0xFF12141A) : CrediColors.fondo;
  final superficie = oscuro ? const Color(0xFF1C1F27) : Colors.white;
  final texto = oscuro ? const Color(0xFFF3F4F6) : CrediColors.texto;
  return ThemeData(
    useMaterial3: true,
    brightness: brillo,
    scaffoldBackgroundColor: fondo,
    colorScheme: ColorScheme.fromSeed(
      seedColor: CrediColors.vino,
      brightness: brillo,
      primary: CrediColors.vino,
      surface: superficie,
    ),
    fontFamily: 'Roboto',
    appBarTheme: AppBarTheme(
      backgroundColor: fondo,
      foregroundColor: texto,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(color: texto, fontWeight: FontWeight.w800, fontSize: 18),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: superficie,
      indicatorColor: CrediColors.rosaSuave,
      iconTheme: WidgetStateProperty.resolveWith((estados) {
        final activo = estados.contains(WidgetState.selected);
        return IconThemeData(color: activo ? CrediColors.vino : (oscuro ? Colors.white70 : CrediColors.muted));
      }),
      labelTextStyle: WidgetStateProperty.all(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: texto),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: superficie,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontWeight: FontWeight.w400),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CrediColors.vino, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFB42318)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFB42318), width: 1.4),
      ),
    ),
  );
}
