import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gestao_contratos/core/erros.dart';
import 'package:gestao_contratos/core/util.dart';
import 'package:gestao_contratos/demo/dados_exemplo.dart';
import 'package:gestao_contratos/demo/repositorio_ficticio.dart';
import 'package:gestao_contratos/modulos/conciliacao.dart';
import 'package:gestao_contratos/modulos/modelos.dart';

Future<RepositorioFicticio> entrar(String login) async {
  final r = RepositorioFicticio(atraso: Duration.zero);
  await r.iniciar();
  await r.entrar(login, senhaDemo);
  return r;
}

Matcher erroCom(int status) => isA<ApiErro>().having((e) => e.status, 'status', status);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('todos os módulos têm dados de exemplo com histórico', () async {
    final r = await entrar('admin');
    final mods = (await r.dados())['modulos'] as Map<String, dynamic>;
    for (final col in ['arquivos', 'movimentacoes', 'empresas', 'assinaturas', 'agenda', 'contratos_antigos', 'contratos_novos', 'aditivos', 'cobrancas', 'rescisoes',
      'propostas', 'razao', 'extrato', 'dn_motoristas', 'dn_abastecimentos', 'dn_ocorrencias', 'dn_fechamentos', 'dn_notas', 'suporte']) {
      final l = mods[col] as List;
      expect(l, isNotEmpty, reason: col);
      expect((l.first['historico'] as List), isNotEmpty, reason: col);
      expect(l.map((x) => x['id']).toSet().length, l.length, reason: 'ids únicos em $col');
      expect(l.every((x) => x['historico'] is List), isTrue, reason: 'nenhum campo pode se chamar "historico" em $col');
    }
    expect((mods['razao'] as List).every((x) => x['descricao'] is String), isTrue);
  });

  test('salvarRegistro: criação, troca de situação, _evento e registro de atividades', () async {
    final r = await entrar('operador');
    final novo = await r.salvarRegistro('agenda', {'nome': 'Contato Teste', 'origem': 'Manual', '_rotulo': 'Agenda'});
    expect(novo['id'], greaterThan(0));
    expect((novo['historico'] as List).single['texto'], 'Registro criado');
    expect(novo['criadoPor'], 'Bruno Carvalho');

    final p = ((await r.dados())['modulos']['propostas'] as List).first as Map<String, dynamic>;
    final alt = await r.salvarRegistro('propostas', {...p, 'situacao': 'Recusada', 'historico': []});
    expect((alt['historico'] as List).length, (p['historico'] as List).length + 1, reason: 'histórico enviado é ignorado');
    expect((alt['historico'] as List).last['texto'], "Situação alterada de '${p['situacao']}' para 'Recusada'");

    final ev = await r.salvarRegistro('propostas', {...alt, '_evento': 'Texto do evento'});
    expect((ev['historico'] as List).last['texto'], 'Texto do evento');
    expect(ev.keys.where((k) => k.startsWith('_')), isEmpty);
  });

  test('perfil consulta não altera módulos; admin vê o registro de atividades', () async {
    final c = await entrar('consulta');
    await expectLater(c.salvarRegistro('agenda', {'nome': 'X'}), throwsA(erroCom(403)));
    await expectLater(c.excluirRegistro('agenda', 1), throwsA(erroCom(403)));
    expect((await c.dados())['log'], isEmpty);
    await c.sair();
    await c.entrar('admin', senhaDemo);
    expect((await c.dados())['log'], isNotEmpty);
  });

  test('dados salvos antes dos módulos recebem os exemplos ao abrir', () async {
    final antigo = criarBancoExemplo(hoje())..remove('modulos');
    SharedPreferences.setMockInitialValues({'demo_banco': jsonEncode(antigo)});
    final r = await entrar('admin');
    expect(((await r.dados())['modulos'] as Map)['arquivos'], isNotEmpty);
  });

  test('configurações e usuários seguem as regras do servidor', () async {
    final op = await entrar('operador');
    await expectLater(op.salvarConfig({'diasAlerta': 30, 'diasReajuste': 30, 'servicos': ['A']}), throwsA(erroCom(403)));
    await op.sair();
    final r = RepositorioFicticio(atraso: Duration.zero);
    await r.iniciar();
    await r.entrar('admin', senhaDemo);
    await expectLater(r.salvarConfig({'diasAlerta': 0, 'diasReajuste': 30, 'servicos': ['A']}), throwsA(erroCom(400)));
    await r.salvarConfig({'diasAlerta': 90, 'diasReajuste': 15, 'servicos': ['A', 'B', 'A', '']});
    final cfg = (await r.dados())['config'];
    expect(cfg['diasAlerta'], 90);
    expect(cfg['servicos'], ['A', 'B']);

    await expectLater(r.salvarUsuario({'nome': 'Novo', 'login': 'Com Espaço', 'perfil': 'usuario', 'senha': '123456'}), throwsA(erroCom(400)));
    await expectLater(r.salvarUsuario({'nome': 'Novo', 'login': 'operador', 'perfil': 'usuario', 'senha': '123456'}), throwsA(erroCom(409)));
    await expectLater(r.salvarUsuario({'id': 1, 'nome': 'Ana', 'login': 'admin', 'perfil': 'usuario'}), throwsA(erroCom(400)));
    final u = await r.salvarUsuario({'nome': 'Fábio Teste', 'login': 'fabio', 'perfil': 'leitura', 'senha': 'abcdef'});
    expect(u['trocarSenha'], isTrue);
    expect(u.containsKey('senha'), isFalse);
    await r.sair();
    await r.entrar('fabio', 'abcdef');
  });

  test('conciliação automática respeita valor e tolerância de datas', () {
    Map<String, dynamic> l(int id, String d, double v) => {'id': id, 'data': d, 'valor': v, 'conciliadoCom': 0};
    final h = hojeIso();
    final razao = [l(1, h, 100), l(2, h, 200), l(3, h, 300)];
    final extrato = [l(11, addDias(h, 2), 100), l(12, addDias(h, 5), 200), l(13, h, 301)];
    expect(paresAutomaticos(razao, extrato, 3).map((p) => (p.$1['id'], p.$2['id'])), [(1, 11)]);
    expect(paresAutomaticos(razao, extrato, 7).length, 2);
    expect(paresAutomaticos(razao, extrato, 0), isEmpty);
  });

  test('valor por extenso', () {
    expect(valorPorExtenso(1), 'um real');
    expect(valorPorExtenso(4725), 'quatro mil, setecentos e vinte e cinco reais');
    expect(valorPorExtenso(1100.5), 'mil e cem reais e cinquenta centavos');
    expect(valorPorExtenso(2000000), 'dois milhões de reais');
    expect(valorPorExtenso(0.01), 'um centavo');
  });
}
