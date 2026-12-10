import 'package:material_ui/material_ui.dart';

/// Paleta escolhida na compilação: `--dart-define=TEMA=web` usa as cores do sistema web
/// (azul-marinho com azul vivo); sem a opção, fica a paleta original do app.
const temaWeb = String.fromEnvironment('TEMA') == 'web';

/// Cores da identidade Gestão de Contratos / Contelb (as mesmas do sistema no computador).
class Cores {
  static const navy900 = temaWeb ? Color(0xFF0B2149) : Color(0xFF0F1F3D);
  static const navy800 = temaWeb ? Color(0xFF13306A) : Color(0xFF152A52);
  static const navy700 = temaWeb ? Color(0xFF1D4A9E) : Color(0xFF2A4A8F); // início dos degradês escuros
  static const azul = temaWeb ? Color(0xFF1F5FD1) : Color(0xFF2F5BD3);
  static const azulEscuro = temaWeb ? Color(0xFF123D8A) : Color(0xFF2448AD);
  static const azulClaro = temaWeb ? Color(0xFFE8EFFF) : Color(0xFFE8EEFC);
  static const fundo = temaWeb ? Color(0xFFF2F6FC) : Color(0xFFF3F5F9);
  static const borda = temaWeb ? Color(0xFFDBE4F0) : Color(0xFFE1E6EF);
  static const texto = temaWeb ? Color(0xFF0F1E36) : Color(0xFF1A2333);
  static const texto2 = temaWeb ? Color(0xFF4C5D78) : Color(0xFF4A5568);
  static const texto3 = temaWeb ? Color(0xFF8392AA) : Color(0xFF7A8699);
  static const ok = temaWeb ? Color(0xFF15803D) : Color(0xFF1A7F4B), okBg = temaWeb ? Color(0xFFE3F6E9) : Color(0xFFE6F5EC);
  static const aviso = temaWeb ? Color(0xFFA16207) : Color(0xFF9A6200), avisoBg = temaWeb ? Color(0xFFFDF3D7) : Color(0xFFFDF3DC);
  static const perigo = temaWeb ? Color(0xFFB91C1C) : Color(0xFFB42318), perigoBg = temaWeb ? Color(0xFFFDE5E5) : Color(0xFFFDECEA);
  static const neutro = temaWeb ? Color(0xFF52606B) : Color(0xFF5B6576), neutroBg = temaWeb ? Color(0xFFEEF1F3) : Color(0xFFEEF1F5);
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
      backgroundColor: temaWeb ? Cores.navy900 : Colors.white,
      foregroundColor: temaWeb ? Colors.white : Cores.texto,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: temaWeb ? Colors.white : Cores.texto),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(temaWeb ? 10 : 14), side: const BorderSide(color: Cores.borda)),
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
