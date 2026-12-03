import 'dart:math' as math;

import 'package:flutter/material.dart';

final temaOscuro = ValueNotifier<bool>(false);

/// Colores de CrediAPP. Cambian solos entre claro y oscuro, así ninguna pantalla
/// se queda con colores de más (texto oscuro sobre fondo oscuro, fichas blancas, etc.).
class CrediColors {
  static bool get _o => temaOscuro.value;

  // Marca
  static Color get vino =>
      _o ? const Color(0xFFF0678F) : const Color(0xFF98193F);
  static Color get vinoBoton =>
      _o ? const Color(0xFFC72D5B) : const Color(0xFF98193F);
  static Color get vinoSuave =>
      _o ? const Color(0xFF7A3047) : const Color(0xFFE2B3C1);
  static Color get rosaSuave =>
      _o ? const Color(0xFF2F1B25) : const Color(0xFFF9E8EE);

  // Fondos y superficies
  static Color get fondo =>
      _o ? const Color(0xFF0E1117) : const Color(0xFFF4F6FA);
  static Color get superficie =>
      _o ? const Color(0xFF171C26) : const Color(0xFFFFFFFF);
  static Color get superficieAlt =>
      _o ? const Color(0xFF212838) : const Color(0xFFECEFF5);
  static Color get vinoOscuro =>
      _o ? const Color(0xFF232C40) : const Color(0xFF0F172A);
  static Color get borde =>
      _o ? const Color(0xFF2B3345) : const Color(0xFFE2E6EE);

  // Texto
  static Color get texto =>
      _o ? const Color(0xFFE8ECF4) : const Color(0xFF0F172A);
  static Color get muted =>
      _o ? const Color(0xFF9AA5BA) : const Color(0xFF586275);

  // Estados: verde = al día, rojo = vencido, ámbar = pendiente, azul = informativo
  static Color get verde =>
      _o ? const Color(0xFF3DDC97) : const Color(0xFF047857);
  static Color get verdeSuave =>
      _o ? const Color(0xFF133324) : const Color(0xFFDFF5EA);
  static Color get rojo =>
      _o ? const Color(0xFFFF6B6B) : const Color(0xFFC0261B);
  static Color get rojoSuave =>
      _o ? const Color(0xFF3B1B1F) : const Color(0xFFFCE7E5);
  static Color get ambar =>
      _o ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
  static Color get ambarSuave =>
      _o ? const Color(0xFF3A2D10) : const Color(0xFFFEF1D6);
  static Color get azul =>
      _o ? const Color(0xFF8AB4FF) : const Color(0xFF1D4ED8);
  static Color get azulSuave =>
      _o ? const Color(0xFF172544) : const Color(0xFFE3ECFF);
  static Color get whatsapp =>
      _o ? const Color(0xFF3DDBB8) : const Color(0xFF0F7F70);
}

/// Vuelve a pintar toda la app. Se usa al cambiar entre modo claro y oscuro.
void reconstruirTodo() {
  void visitar(Element elemento) {
    elemento.markNeedsBuild();
    elemento.visitChildren(visitar);
  }

  WidgetsBinding.instance.addPostFrameCallback((_) {
    WidgetsBinding.instance.rootElement?.visitChildren(visitar);
  });
}

/// Cambia el modo y repinta. Devuelve cuando ya quedó listo.
void cambiarModoOscuro(bool oscuro) {
  temaOscuro.value = oscuro;
  reconstruirTodo();
}

const _fuente = 'Inter';

ThemeData crediTheme({Brightness brillo = Brightness.light}) {
  final oscuro = brillo == Brightness.dark;
  // Los colores salen de CrediColors, que mira temaOscuro. Para armar un tema
  // distinto al actual (MaterialApp arma los dos) se fijan aquí a mano.
  final fondo = oscuro ? const Color(0xFF0E1117) : const Color(0xFFF4F6FA);
  final superficie = oscuro ? const Color(0xFF171C26) : Colors.white;
  final superficieAlt = oscuro
      ? const Color(0xFF212838)
      : const Color(0xFFECEFF5);
  final texto = oscuro ? const Color(0xFFE8ECF4) : const Color(0xFF0F172A);
  final muted = oscuro ? const Color(0xFF9AA5BA) : const Color(0xFF586275);
  final borde = oscuro ? const Color(0xFF2B3345) : const Color(0xFFE2E6EE);
  final primario = oscuro ? const Color(0xFFF0678F) : const Color(0xFF98193F);
  final boton = oscuro ? const Color(0xFFC72D5B) : const Color(0xFF98193F);
  final rosa = oscuro ? const Color(0xFF2F1B25) : const Color(0xFFF9E8EE);
  final rojo = oscuro ? const Color(0xFFFF6B6B) : const Color(0xFFC0261B);

  OutlineInputBorder borde0(Color c, [double ancho = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c, width: ancho),
  );

  final esquema =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF98193F),
        brightness: brillo,
      ).copyWith(
        primary: primario,
        onPrimary: oscuro ? const Color(0xFF1B0A11) : Colors.white,
        surface: superficie,
        onSurface: texto,
        onSurfaceVariant: muted,
        outline: borde,
        outlineVariant: borde,
        error: rojo,
        secondaryContainer: rosa,
        onSecondaryContainer: primario,
        surfaceContainerHighest: superficieAlt,
      );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brillo,
    colorScheme: esquema,
  );
  final textos = base.textTheme
      .apply(fontFamily: _fuente, bodyColor: texto, displayColor: texto)
      .copyWith(
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontFamily: _fuente,
          fontWeight: FontWeight.w700,
          color: texto,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontFamily: _fuente,
          fontWeight: FontWeight.w600,
          color: texto,
        ),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(
          fontFamily: _fuente,
          height: 1.35,
          color: texto,
        ),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(
          fontFamily: _fuente,
          height: 1.35,
          color: texto,
        ),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brillo,
    fontFamily: _fuente,
    colorScheme: esquema,
    textTheme: textos,
    scaffoldBackgroundColor: fondo,
    canvasColor: superficie,
    dividerColor: borde,
    dividerTheme: DividerThemeData(color: borde, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: fondo,
      foregroundColor: texto,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: _fuente,
        color: texto,
        fontWeight: FontWeight.w700,
        fontSize: 18,
        letterSpacing: -0.2,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      indicatorColor: rosa,
      iconTheme: WidgetStateProperty.resolveWith((estados) {
        final activo = estados.contains(WidgetState.selected);
        return IconThemeData(color: activo ? primario : muted);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((estados) {
        final activo = estados.contains(WidgetState.selected);
        return TextStyle(
          fontFamily: _fuente,
          fontSize: 12,
          fontWeight: activo ? FontWeight.w700 : FontWeight.w500,
          color: activo ? primario : muted,
        );
      }),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: superficie,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: oscuro
          ? const Color(0xFF2A3246)
          : const Color(0xFF1E293B),
      contentTextStyle: const TextStyle(
        fontFamily: _fuente,
        color: Colors.white,
        fontWeight: FontWeight.w500,
      ),
      actionTextColor: oscuro
          ? const Color(0xFFFFB3C6)
          : const Color(0xFFFFC2D2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: boton,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: boton,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(
          fontFamily: _fuente,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: texto,
        side: BorderSide(color: borde),
        textStyle: const TextStyle(
          fontFamily: _fuente,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primario,
        textStyle: const TextStyle(
          fontFamily: _fuente,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? boton : superficie,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? Colors.white : texto,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: borde)),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: _fuente, fontWeight: FontWeight.w600),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: superficie,
      selectedColor: boton,
      side: BorderSide(color: borde),
      labelStyle: TextStyle(
        fontFamily: _fuente,
        color: texto,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (e) => e.contains(WidgetState.selected) ? Colors.white : muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (e) => e.contains(WidgetState.selected) ? boton : superficieAlt,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: primario),
    listTileTheme: ListTileThemeData(iconColor: muted, textColor: texto),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: superficie,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: TextStyle(
        color: muted.withValues(alpha: 0.75),
        fontWeight: FontWeight.w400,
      ),
      labelStyle: TextStyle(color: muted),
      errorStyle: TextStyle(color: rojo, fontWeight: FontWeight.w500),
      border: borde0(borde),
      enabledBorder: borde0(borde),
      disabledBorder: borde0(borde),
      focusedBorder: borde0(primario, 1.6),
      errorBorder: borde0(rojo),
      focusedErrorBorder: borde0(rojo, 1.6),
    ),
  );
}

/// Cuadrícula de tarjetas que se adapta al aparato: el alto de cada celda
/// crece con el tamaño de letra (así el texto no se corta ni se desborda) y en
/// pantallas anchas (tablet, escritorio) pasa de 2 a 4 columnas.
class CuadriculaAdaptable extends StatelessWidget {
  const CuadriculaAdaptable({
    super.key,
    required this.proporcion,
    required this.children,
    this.altoMinimo = 0,
    this.espacio = 10,
  });

  /// Ancho entre alto de la celda en un celular normal.
  final double proporcion;
  final List<Widget> children;

  /// Alto mínimo (sin contar la letra agrandada) para pantallas angostas,
  /// donde el texto se parte en más líneas.
  final double altoMinimo;
  final double espacio;

  @override
  Widget build(BuildContext context) {
    final escala = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(16) / 16,
    );
    return LayoutBuilder(
      builder: (context, caja) {
        final disponible = caja.maxWidth.isFinite ? caja.maxWidth : 390.0;
        final columnas = disponible >= 720 ? 4 : 2;
        final ancho = (disponible - espacio * (columnas - 1)) / columnas;
        final alto = math.max(ancho / proporcion, altoMinimo) * escala;
        return GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columnas,
            mainAxisSpacing: espacio,
            crossAxisSpacing: espacio,
            mainAxisExtent: alto,
          ),
          children: children,
        );
      },
    );
  }
}
