import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:intl/date_symbol_data_local.dart';

import 'core/app_state.dart';
import 'demo/faixa_demo.dart';
import 'telas/entrada.dart';
import 'telas/inicio.dart';
import 'ui/tema.dart';

final navegador = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  await controleTema.carregar();
  runApp(const GestaoContratosApp());
  app.iniciar();
}

class GestaoContratosApp extends StatelessWidget {
  const GestaoContratosApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: controleTema, builder: (context, _) => _app());

  Widget _app() {
    return MaterialApp(
      title: 'Gestão de Contratos',
      debugShowCheckedModeBanner: false,
      navigatorKey: navegador,
      theme: criarTema(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => FaixaDemo(child: child ?? const SizedBox()),
      home: const Raiz(),
    );
  }
}

/// Decide a tela conforme o estado: abertura, login, troca de senha ou sistema.
class Raiz extends StatefulWidget {
  const Raiz({super.key});
  @override
  State<Raiz> createState() => _RaizState();
}

class _RaizState extends State<Raiz> {
  bool _estavaLogado = false;

  @override
  void initState() {
    super.initState();
    app.addListener(_mudou);
  }

  @override
  void dispose() {
    app.removeListener(_mudou);
    super.dispose();
  }

  void _mudou() {
    // ao sair (ou sessão expirar), fecha as telas abertas por cima
    if (_estavaLogado && !app.logado) navegador.currentState?.popUntil((r) => r.isFirst);
    _estavaLogado = app.logado;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!app.iniciado) return const TelaAbertura();
    if (!app.logado) return const TelaLogin();
    if (app.usuario.trocarSenha) return const TelaSenha(obrigatoria: true);
    return const TelaInicio();
  }
}
