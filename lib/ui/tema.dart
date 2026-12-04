import 'package:material_ui/material_ui.dart';

/// Cores da identidade Gestão de Contratos / Contelb (as mesmas do sistema no computador).
class Cores {
  static const navy900 = Color(0xFF0F1F3D);
  static const navy800 = Color(0xFF152A52);
  static const azul = Color(0xFF2F5BD3);
  static const azulEscuro = Color(0xFF2448AD);
  static const azulClaro = Color(0xFFE8EEFC);
  static const fundo = Color(0xFFF3F5F9);
  static const borda = Color(0xFFE1E6EF);
  static const texto = Color(0xFF1A2333);
  static const texto2 = Color(0xFF4A5568);
  static const texto3 = Color(0xFF7A8699);
  static const ok = Color(0xFF1A7F4B), okBg = Color(0xFFE6F5EC);
  static const aviso = Color(0xFF9A6200), avisoBg = Color(0xFFFDF3DC);
  static const perigo = Color(0xFFB42318), perigoBg = Color(0xFFFDECEA);
  static const neutro = Color(0xFF5B6576), neutroBg = Color(0xFFEEF1F5);
}

ThemeData criarTema() {
  final esquema = ColorScheme.fromSeed(
    seedColor: Cores.azul,
    primary: Cores.azul,
    onPrimary: Colors.white,
    surface: Colors.white,
    error: Cores.perigo,
  );
  final borda = OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFC9D1DF)));
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Cores.fundo,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Cores.texto,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Cores.texto),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Cores.borda)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: borda,
      enabledBorder: borda,
      focusedBorder: borda.copyWith(borderSide: const BorderSide(color: Cores.azul, width: 2)),
      labelStyle: const TextStyle(color: Cores.texto2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: const BorderSide(color: Color(0xFFC9D1DF)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Cores.azulClaro,
      height: 66,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? Cores.azul : Cores.texto2,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? Cores.azul : Cores.texto2)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: Cores.azulClaro,
      side: const BorderSide(color: Cores.borda),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Cores.texto2),
      showCheckmark: false,
    ),
    dividerTheme: const DividerThemeData(color: Cores.borda, space: 1, thickness: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: Cores.navy900),
  );
}
