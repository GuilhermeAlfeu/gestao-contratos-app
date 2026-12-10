import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Paleta escolhida na compilação: `--dart-define=TEMA=web` usa as cores do sistema web
/// (azul-marinho com azul vivo); sem a opção, fica a paleta original do app.
const temaWeb = String.fromEnvironment('TEMA') == 'web';

/// Cor no tema claro (original ou web) e no tema escuro.
Color _cor(int claro, int claroWeb, int escuro) => Color(Cores.escuro ? escuro : (temaWeb ? claroWeb : claro));

/// Cores da identidade Gestão de Contratos / Contelb, com variação clara e escura.
/// O tema atual fica em [Cores.escuro], trocado por [ControleTema].
class Cores {
  static bool escuro = false;

  static Color get navy900 => _cor(0xFF0F1F3D, 0xFF0B2149, 0xFF0A1528);
  static Color get navy800 => _cor(0xFF152A52, 0xFF13306A, 0xFF112244);
  static Color get navy700 => _cor(0xFF2A4A8F, 0xFF1D4A9E, 0xFF1B3870); // início dos degradês escuros
  static Color get azul => _cor(0xFF2F5BD3, 0xFF1F5FD1, temaWeb ? 0xFF5B8DEF : 0xFF6E93F0);
  static Color get azulEscuro => _cor(0xFF2448AD, 0xFF123D8A, 0xFF9DB8F7);
  static Color get azulClaro => _cor(0xFFE8EEFC, 0xFFE8EFFF, 0xFF1E2D4F);
  static Color get fundo => _cor(0xFFF3F5F9, 0xFFF2F6FC, 0xFF0D1422);
  static Color get superficie => _cor(0xFFFFFFFF, 0xFFFFFFFF, 0xFF151F31); // cartões, listas e barras
  static Color get borda => _cor(0xFFE1E6EF, 0xFFDBE4F0, 0xFF26324A);
  static Color get bordaForte => _cor(0xFFC9D1DF, 0xFFC9D1DF, 0xFF3A4864); // campos e botões contornados
  static Color get texto => _cor(0xFF1A2333, 0xFF0F1E36, 0xFFE6ECF5);
  static Color get texto2 => _cor(0xFF4A5568, 0xFF4C5D78, 0xFFAAB6CA);
  static Color get texto3 => _cor(0xFF7A8699, 0xFF8392AA, 0xFF7C89A1);
  static Color get ok => _cor(0xFF1A7F4B, 0xFF15803D, 0xFF4ADE80);
  static Color get okBg => _cor(0xFFE6F5EC, 0xFFE3F6E9, 0xFF143322);
  static Color get aviso => _cor(0xFF9A6200, 0xFFA16207, 0xFFF59E0B);
  static Color get avisoBg => _cor(0xFFFDF3DC, 0xFFFDF3D7, 0xFF3A2C0B);
  static Color get avisoTexto => _cor(0xFF6B4500, 0xFF6B4500, 0xFFFCD34D);
  static Color get perigo => _cor(0xFFB42318, 0xFFB91C1C, 0xFFF87171);
  static Color get perigoBg => _cor(0xFFFDECEA, 0xFFFDE5E5, 0xFF3D1717);
  static Color get perigoTexto => _cor(0xFF8A1C13, 0xFF8A1C13, 0xFFFCA5A5);
  static Color get neutro => _cor(0xFF5B6576, 0xFF52606B, 0xFFA3AEC2);
  static Color get neutroBg => _cor(0xFFEEF1F5, 0xFFEEF1F3, 0xFF222C3E);
  static Color get destaque => _cor(0xFFFFE8A3, 0xFFFFE8A3, 0xFF5C4A12); // trechos marcados nos modelos
}

/// Liga e desliga o tema escuro e guarda a escolha no aparelho.
/// Na primeira abertura segue o tema do sistema operacional.
class ControleTema extends ChangeNotifier {
  static const _chave = 'tema_escuro';

  Future<void> carregar() async {
    final prefs = await SharedPreferences.getInstance();
    final salvo = prefs.getBool(_chave);
    Cores.escuro = salvo ?? WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    notifyListeners();
  }

  bool get escuro => Cores.escuro;

  Future<void> definir(bool escuro) async {
    if (escuro == Cores.escuro) return;
    Cores.escuro = escuro;
    notifyListeners();
    // As cores são lidas direto de [Cores]: reconstrói todas as telas abertas, sem perder o estado.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void reconstruir(Element e) {
        e.markNeedsBuild();
        e.visitChildren(reconstruir);
      }

      WidgetsBinding.instance.rootElement?.visitChildren(reconstruir);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chave, escuro);
  }
}

final controleTema = ControleTema();

ThemeData criarTema() {
  final esquema = ColorScheme.fromSeed(
    seedColor: Cores.azul,
    brightness: Cores.escuro ? Brightness.dark : Brightness.light,
    primary: Cores.azul,
    onPrimary: Colors.white,
    surface: Cores.superficie,
    onSurface: Cores.texto,
    error: Cores.perigo,
  );
  final borda = OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Cores.bordaForte));
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Cores.fundo,
    appBarTheme: AppBarTheme(
      backgroundColor: temaWeb ? Cores.navy900 : Cores.superficie,
      foregroundColor: temaWeb ? Colors.white : Cores.texto,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: temaWeb ? Colors.white : Cores.texto),
    ),
    cardTheme: CardThemeData(
      color: Cores.superficie,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(temaWeb ? 10 : 14), side: BorderSide(color: Cores.borda)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Cores.superficie,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: borda,
      enabledBorder: borda,
      focusedBorder: borda.copyWith(borderSide: BorderSide(color: Cores.azul, width: 2)),
      labelStyle: TextStyle(color: Cores.texto2),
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
        side: BorderSide(color: Cores.bordaForte),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Cores.superficie,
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
      backgroundColor: Cores.superficie,
      selectedColor: Cores.azulClaro,
      side: BorderSide(color: Cores.borda),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Cores.texto2),
      showCheckmark: false,
    ),
    dividerTheme: DividerThemeData(color: Cores.borda, space: 1, thickness: 1),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: Cores.navy900),
  );
}
