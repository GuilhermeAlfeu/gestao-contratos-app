// Abre todas as telas de todos os módulos (lista, cada registro e o formulário) para pegar erros de exibição.

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gestao_contratos/core/app_state.dart';
import 'package:gestao_contratos/demo/dados_exemplo.dart';
import 'package:gestao_contratos/modulos/admin.dart';
import 'package:gestao_contratos/modulos/conciliacao.dart';
import 'package:gestao_contratos/modulos/definicoes.dart';
import 'package:gestao_contratos/modulos/dn.dart';
import 'package:gestao_contratos/modulos/menu.dart';
import 'package:gestao_contratos/modulos/modelos.dart';
import 'package:gestao_contratos/modulos/modulo.dart';
import 'package:gestao_contratos/ui/tema.dart';

Widget _app(Widget tela) => MaterialApp(
      theme: criarTema(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      home: tela,
    );

final _modulos = [
  modPastas, modMovimentacoes, modEmpresas, modAssinaturas, modAgenda, modAntigos, modNovos, modAditivos,
  modCobranca, modRescisao, modPropostas, ...modulosDn, modSuporte,
];

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('todas as telas abrem sem erro', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      await app.iniciar();
      await app.entrar('admin', senhaDemo, false);
    });

    Future<void> abrir(Widget w, String nome) async {
      await t.pumpWidget(_app(w));
      await t.pump();
      expect(t.takeException(), isNull, reason: nome);
    }

    await abrir(const TelaMenu(), 'menu');
    await abrir(const TelaModelos(), 'modelos');
    for (final m in modelosContrato) {
      await abrir(TelaGerador(m, empresa: 'Alfa Alimentos'), 'gerador ${m.nome}');
    }
    await abrir(const TelaConciliacao(), 'conciliação');
    await abrir(const TelaDn(), 'D&N');
    await abrir(const TelaUsuarios(), 'usuários');
    await abrir(const TelaFormUsuario(), 'novo usuário');
    await abrir(const TelaAtividades(), 'atividades');
    await abrir(const TelaConfig(), 'configurações');

    var registros = 0;
    for (final m in _modulos) {
      await abrir(TelaModulo(m), 'lista ${m.titulo}');
      await abrir(TelaFormRegistro(m), 'novo em ${m.titulo}');
      for (final r in m.itens) {
        await abrir(TelaRegistro(m, r['id'] as int), '${m.titulo} #${r['id']}');
        await abrir(TelaFormRegistro(m, registro: r), 'editar ${m.titulo} #${r['id']}');
        registros++;
      }
    }
    expect(registros, greaterThan(100));
    await t.pumpWidget(const SizedBox());
  });

  // ---------------------------------------------------------------- ações (toca nos botões de verdade)
  testWidgets('ações de todos os módulos', (t) async {
    t.view.physicalSize = const Size(390 * 3, 1400 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    if (!app.logado) {
      await t.runAsync(() => app.entrar('admin', senhaDemo, false));
    }

    /// Abre o registro, toca no botão da ação, preenche/confirma diálogos e devolve o registro atualizado.
    Future<Map<String, dynamic>?> acao(Modulo m, bool Function(Map<String, dynamic>) qual, String botao, {String? texto, List<String> confirmar = const []}) async {
      final r = m.itens.firstWhere(qual, orElse: () => throw StateError('${m.titulo}: nenhum registro para "$botao"'));
      await t.pumpWidget(_app(TelaRegistro(m, r['id'] as int)));
      await t.pumpAndSettle();
      await t.tap(find.text(botao));
      await t.pumpAndSettle();
      if (texto != null) {
        await t.enterText(find.byType(TextField).last, texto);
        await t.tap(find.text('Confirmar'));
        await t.pumpAndSettle();
      }
      for (final c in confirmar) {
        await t.tap(find.text(c).last);
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull, reason: '${m.titulo}: $botao');
      return app.registro(m.colecao, r['id'] as int);
    }

    String ultimo(Map<String, dynamic>? r) => '${((r!['historico'] as List).last as Map)['texto']}';
    final hoje = hojeIsoTeste();

    // Assinaturas
    var r = await acao(modAssinaturas, (x) => x['situacao'] == 'Aguardando', 'Simular assinatura final');
    expect([r!['situacao'], r['assinadoEm']], ['Assinado', hoje]);
    r = await acao(modAssinaturas, (x) => x['id'] == r!['id'], 'Salvar PDF na pasta');
    expect(r!['naPasta'], isTrue);
    r = await acao(modAssinaturas, (x) => x['situacao'] == 'Aguardando', 'Simular recusa');
    expect(r!['situacao'], 'Recusado');

    // Cobrança: 1 → 2, 3 → 4 (com parcelas), pagamento
    r = await acao(modCobranca, (x) => x['situacao'] == '1. Cobrança', 'Próximo passo', confirmar: ['Emitir']);
    expect([r!['situacao'], r['dataSuspensao']], ['2. Suspensão', hoje]);
    r = await acao(modCobranca, (x) => x['situacao'] == '3. Notificação extrajudicial', 'Próximo passo', texto: '4');
    expect([r!['situacao'], r['parcelas']], ['4. Termo de acordo', 4]);
    expect(ultimo(r), contains('4 parcelas de R\$'));
    r = await acao(modCobranca, (x) => x['id'] == r!['id'], 'Registrar pagamento', confirmar: ['Registrar pagamento']);
    expect([r!['situacao'], r['debito']], ['Quitado', 0.0]);

    // Propostas: enviar, aceitar, gerar contrato pelo modelo
    final novosAntes = app.registros('contratos_novos').length;
    r = await acao(modPropostas, (x) => x['situacao'] == 'Emitida', 'Enviar ao cliente');
    expect(r!['situacao'], 'Enviada');
    r = await acao(modPropostas, (x) => x['id'] == r!['id'], 'Aceita');
    expect(r!['situacao'], 'Aceita');
    r = await acao(modPropostas, (x) => x['id'] == r!['id'], 'Gerar contrato', confirmar: ['Gerar contrato (simulado)']);
    expect(app.registros('contratos_novos').length, novosAntes + 1);
    expect(ultimo(r), 'Contrato gerado a partir desta proposta');
    r = await acao(modPropostas, (x) => x['situacao'] == 'Enviada', 'Recusada', texto: 'Preço');
    expect(ultimo(r), 'Cliente recusou a proposta: Preço');

    // Rescisão e aditivos
    r = await acao(modRescisao, (x) => x['situacao'] == 'Em aviso prévio', 'Fazer distrato');
    expect([r!['situacao'], r['tipo']], ['Com distrato', 'Distrato']);
    final assinAntes = app.registros('assinaturas').length;
    r = await acao(modAditivos, (x) => x['situacao'] == 'Pendente', 'Gerar termo');
    expect(r!['situacao'], 'Gerado');
    expect('${r['arquivo']}', startsWith('Termo aditivo'));
    r = await acao(modAditivos, (x) => x['id'] == r!['id'], 'Enviar para assinatura');
    expect(r!['situacao'], 'Enviado p/ assinatura');
    expect(app.registros('assinaturas').length, assinAntes + 1);
    r = await acao(modNovos, (x) => x['situacao'] == 'Gerado', 'Enviar para assinatura');
    expect(r!['situacao'], 'Enviado p/ assinatura');

    // Pastas
    r = await acao(modPastas, (x) => x['classificacao'] == 'Revisar', 'Não é nossa');
    expect(r!['classificacao'], 'Não é nossa');
    final movAntes = app.registros('movimentacoes').length;
    r = await acao(modPastas, (x) => x['local'] == 'Encerrados' && x['classificacao'] == 'Restaurar', 'Restaurar para Ativos');
    expect([r!['local'], r['classificacao']], ['Ativos', 'Nossa']);
    expect(app.registros('movimentacoes').length, movAntes + 1);

    // D&N: ocorrência descontada no fechamento, fechar, pagar, aprovar, nota, suporte
    final oc = modOcorrencias.itens.firstWhere((x) => x['situacao'] == 'Aberta' && (x['desconto'] as num) > 0);
    final fecAntes = app.registros('dn_fechamentos').firstWhere((f) => f['motorista'] == oc['motorista'] && f['situacao'] == 'Aberto');
    r = await acao(modOcorrencias, (x) => x['id'] == oc['id'], 'Descontar no fechamento');
    expect(r!['situacao'], 'Descontada');
    final fec = app.registro('dn_fechamentos', fecAntes['id'] as int)!;
    expect(fec['descontos'], closeTo((fecAntes['descontos'] as num) + (oc['desconto'] as num), .001));
    expect(fec['liquido'], closeTo((fec['valorBruto'] as num) - (fec['descontos'] as num), .001));
    r = await acao(modFechamentos, (x) => x['id'] == fec['id'], 'Fechar quinzena');
    expect(r!['situacao'], 'Fechado');
    r = await acao(modFechamentos, (x) => x['id'] == fec['id'], 'Pagar via Pix (simulado)', confirmar: ['Simular pagamento']);
    expect([r!['situacao'], r['pagoEm']], ['Pago', hoje]);
    r = await acao(modAbastecimentos, (x) => x['situacao'] == 'Lançado', 'Aprovar');
    expect(r!['situacao'], 'Aprovado');
    r = await acao(modNotas, (x) => x['situacao'] == 'Pendente', 'Registrar recebimento', texto: 'NF 9999');
    expect([r!['situacao'], r['numero']], ['Recebida', 'NF 9999']);
    r = await acao(modSuporte, (x) => x['situacao'] == 'Aberto', 'Responder', texto: 'Já corrigimos.');
    expect([r!['situacao'], ultimo(r)], ['Respondido', 'Resposta: Já corrigimos.']);
    r = await acao(modSuporte, (x) => x['id'] == r!['id'], 'Marcar resolvido');
    expect(r!['situacao'], 'Resolvido');

    // Cadastro genérico e exclusão
    final agAntes = app.registros('agenda').length;
    await t.pumpWidget(_app(TelaFormRegistro(modAgenda)));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'Nome completo *'), 'Contato Criado no Teste');
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(app.registros('agenda').length, agAntes + 1);
    final novo = app.registros('agenda').firstWhere((x) => x['nome'] == 'Contato Criado no Teste');
    await t.pumpWidget(_app(TelaRegistro(modAgenda, novo['id'] as int)));
    await t.pumpAndSettle();
    await t.tap(find.byType(PopupMenuButton<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Excluir'));
    await t.pumpAndSettle();
    await t.tap(find.text('Excluir').last);
    await t.pumpAndSettle();
    expect(app.registro('agenda', novo['id'] as int), isNull);

    // Obrigatório vazio não salva
    await t.pumpWidget(_app(TelaFormRegistro(modAgenda)));
    await t.pumpAndSettle();
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(find.text('Preencha: Nome completo.'), findsOneWidget);

    // Usuários e configurações
    final usAntes = app.dados!.usuarios.length;
    await t.pumpWidget(_app(const TelaFormUsuario()));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'Nome *'), 'Gil Teste');
    await t.enterText(find.widgetWithText(TextField, 'Usuário de acesso *'), 'gil');
    await t.enterText(find.widgetWithText(TextField, 'Senha inicial *'), 'abc123');
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(app.dados!.usuarios.length, usAntes + 1);
    await t.pumpWidget(_app(const TelaConfig()));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, 'Avisar término e aviso prévio com quantos dias'), '90');
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(app.config.diasAlerta, 90);
    expect(app.dados!.log.first['acao'], 'Alterou as configurações');

    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
  });
}

String hojeIsoTeste() {
  final n = DateTime.now();
  return '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
}
