import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gestao_contratos/core/app_state.dart';
import 'package:gestao_contratos/core/erros.dart';
import 'package:gestao_contratos/core/models.dart';
import 'package:gestao_contratos/core/util.dart';
import 'package:gestao_contratos/demo/dados_exemplo.dart';
import 'package:gestao_contratos/demo/repositorio_ficticio.dart';

Future<RepositorioFicticio> novoRepo() async {
  final r = RepositorioFicticio(atraso: Duration.zero);
  await r.iniciar();
  return r;
}

Matcher erroCom(int status) => isA<ApiErro>().having((e) => e.status, 'status', status);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('dados de exemplo', () {
    test('CPFs e CNPJs fictícios passam na validação', () {
      final db = criarBancoExemplo(hoje());
      for (final c in (db['clientes'] as List).cast<Map<String, dynamic>>()) {
        final doc = c['documento'] as String;
        expect(doc.length == 11 ? cpfValido(doc) : cnpjValido(doc), isTrue, reason: '${c['razaoSocial']} $doc');
      }
    });

    test('números de contrato são únicos e há alertas de todos os tipos', () async {
      final app = AppState(RepositorioFicticio(atraso: Duration.zero));
      await app.iniciar();
      await app.entrar('admin', senhaDemo, false);
      final nums = app.dados!.contratos.map((c) => c.numero).toList();
      expect(nums.toSet().length, nums.length);
      final cats = app.todosAlertas().map((a) => a.cat).toSet();
      expect(cats, containsAll(CatAlerta.values));
      expect(app.todosAlertas().any((a) => a.grav == Gravidade.perigo), isTrue);
    });
  });

  group('sessão', () {
    test('login correto, errado e usuário inativo', () async {
      final r = await novoRepo();
      await expectLater(r.entrar('admin', 'errada'), throwsA(erroCom(401)));
      await expectLater(r.entrar('elisa', senhaDemo), throwsA(erroCom(403)));
      await r.entrar('ADMIN', senhaDemo);
      expect(r.temSessao, isTrue);
      expect((await r.dados())['usuario']['login'], 'admin');
      expect((await r.dados())['usuario'].containsKey('senha'), isFalse);
    });

    test('bloqueia após 5 tentativas erradas', () async {
      final r = await novoRepo();
      for (var i = 0; i < 5; i++) {
        await expectLater(r.entrar('operador', 'x'), throwsA(erroCom(401)));
      }
      await expectLater(r.entrar('operador', senhaDemo), throwsA(erroCom(429)));
    });

    test('troca de senha obrigatória e regras', () async {
      final r = await novoRepo();
      await r.entrar('novo', senhaDemo);
      expect((await r.dados())['usuario']['trocarSenha'], isTrue);
      await expectLater(r.trocarSenha('x', 'abcdef'), throwsA(erroCom(400)));
      await expectLater(r.trocarSenha(senhaDemo, '123'), throwsA(erroCom(400)));
      await expectLater(r.trocarSenha(senhaDemo, senhaDemo), throwsA(erroCom(400)));
      await r.trocarSenha(senhaDemo, 'nova-senha');
      expect((await r.dados())['usuario']['trocarSenha'], isFalse);
      await r.sair();
      await r.entrar('novo', 'nova-senha');
    });

    test('dados e sessão persistem entre aberturas do app', () async {
      final r = await novoRepo();
      await r.entrar('admin', senhaDemo);
      await r.salvar('clientes', {'razaoSocial': 'Persistida Ltda'});
      final r2 = await novoRepo();
      expect(r2.temSessao, isTrue);
      expect((await r2.dados())['clientes'].any((c) => c['razaoSocial'] == 'Persistida Ltda'), isTrue);
    });
  });

  group('contratos', () {
    test('numeração automática, histórico e _evento', () async {
      final r = await novoRepo();
      await r.entrar('operador', senhaDemo);
      final c = await r.salvar('contratos', {'clienteId': 1, 'servico': 'Consultoria', 'dataInicio': hojeIso(), 'valorMensal': 1000, 'status': 'Ativo'});
      expect(c['numero'], matches(RegExp('^CT-${hoje().year}-\\d{4}\$')));
      expect((c['historico'] as List).single['texto'], 'Contrato cadastrado');
      expect(c['criadoPor'], 'Bruno Carvalho');

      final alt = await r.salvar('contratos', {...c, 'valorMensal': 1100, 'status': 'Suspenso', 'historico': []});
      final textos = (alt['historico'] as List).map((e) => e['texto']).toList();
      expect(textos.length, 3, reason: 'o histórico enviado pelo app é ignorado');
      expect(textos[1], 'Valor mensal alterado de R\$ 1.000,00 para R\$ 1.100,00');
      expect(textos[2], "Situação alterada de 'Ativo' para 'Suspenso'");

      final ev = await r.salvar('contratos', {...alt, '_evento': 'Reajuste aplicado (teste)'});
      expect((ev['historico'] as List).last['texto'], 'Reajuste aplicado (teste)');
      expect(ev.containsKey('_evento'), isFalse);
    });

    test('validações e duplicidades', () async {
      final r = await novoRepo();
      await r.entrar('admin', senhaDemo);
      await expectLater(r.salvar('contratos', {'clienteId': 999, 'dataInicio': hojeIso()}), throwsA(erroCom(400)));
      await expectLater(r.salvar('contratos', {'clienteId': 1}), throwsA(erroCom(400)));
      final existente = (await r.dados())['contratos'][0]['numero'];
      await expectLater(r.salvar('contratos', {'clienteId': 1, 'dataInicio': hojeIso(), 'numero': existente}), throwsA(erroCom(409)));
      final doc = (await r.dados())['clientes'][0]['documento'];
      await expectLater(r.salvar('clientes', {'razaoSocial': 'Outra', 'documento': fmtDoc(doc)}), throwsA(erroCom(409)));
      await expectLater(r.salvar('clientes', {'razaoSocial': ' '}), throwsA(erroCom(400)));
    });

    test('permissões de perfil', () async {
      final r = await novoRepo();
      await r.entrar('consulta', senhaDemo);
      await expectLater(r.salvar('clientes', {'razaoSocial': 'X'}), throwsA(erroCom(403)));
      await r.sair();
      await r.entrar('operador', senhaDemo);
      await expectLater(r.excluir('contratos', 1), throwsA(erroCom(403)));
      await expectLater(r.excluir('clientes', 1), throwsA(erroCom(409)), reason: 'cliente com contratos');
      await r.sair();
      await r.entrar('admin', senhaDemo);
      await r.excluir('contratos', 1);
      expect((await r.dados())['contratos'].any((c) => c['id'] == 1), isFalse);
    });

    test('sem sessão → SessaoExpirada', () async {
      final r = await novoRepo();
      await expectLater(r.dados(), throwsA(isA<SessaoExpirada>()));
    });

    test('restaurar volta aos dados de exemplo e encerra a sessão', () async {
      final r = await novoRepo();
      await r.entrar('admin', senhaDemo);
      final antes = (await r.dados())['contratos'].length;
      await r.salvar('contratos', {'clienteId': 1, 'dataInicio': hojeIso()});
      await r.restaurarExemplo();
      expect(r.temSessao, isFalse);
      await r.entrar('admin', senhaDemo);
      expect((await r.dados())['contratos'].length, antes);
    });
  });
}
