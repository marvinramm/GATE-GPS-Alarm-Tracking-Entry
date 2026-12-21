import 'package:material_ui/material_ui.dart';

/// Colours of GATE (same palette as the former web interface).
class GateColors {
  GateColors._();

  static const bg = Color(0xFF0D1117);
  static const card = Color(0xFF161B22);
  static const line = Color(0xFF272E38);
  static const fg = Color(0xFFE6EDF3);
  static const dim = Color(0xFF8B949E);
  static const ok = Color(0xFF3FB950);
  static const warn = Color(0xFFD29922);
  static const bad = Color(0xFFF85149);
  static const accent = Color(0xFF58A6FF);
}

ThemeData buildGateTheme() {
  final scheme = const ColorScheme.dark(
    primary: GateColors.accent,
    onPrimary: GateColors.bg,
    secondary: GateColors.accent,
    onSecondary: GateColors.bg,
    surface: GateColors.card,
    onSurface: GateColors.fg,
    error: GateColors.bad,
    onError: GateColors.bg,
    outline: GateColors.line,
    outlineVariant: GateColors.line,
    surfaceContainerHighest: GateColors.card,
  );
  const border = OutlineInputBorder(
    borderSide: BorderSide(color: GateColors.line),
    borderRadius: BorderRadius.all(Radius.circular(8)),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: GateColors.bg,
    canvasColor: GateColors.bg,
    dividerColor: GateColors.line,
    appBarTheme: const AppBarTheme(
      backgroundColor: GateColors.bg,
      foregroundColor: GateColors.fg,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: const CardThemeData(
      color: GateColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: GateColors.line),
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: GateColors.card,
      indicatorColor: GateColors.line,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: GateColors.accent),
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      labelStyle: TextStyle(color: GateColors.dim),
      helperStyle: TextStyle(color: GateColors.dim),
      isDense: true,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: GateColors.line,
      contentTextStyle: TextStyle(color: GateColors.fg),
      behavior: SnackBarBehavior.floating,
    ),
    textTheme: const TextTheme().apply(
      bodyColor: GateColors.fg,
      displayColor: GateColors.fg,
    ),
  );
}
