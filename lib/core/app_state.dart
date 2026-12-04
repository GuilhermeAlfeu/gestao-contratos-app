import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../demo/repositorio_ficticio.dart';
import 'erros.dart';
import 'models.dart';
import 'repositorio.dart';
import 'util.dart';

/// Estado único do aplicativo: sessão, dados e regras de alerta.
class AppState extends ChangeNotifier {
  /// AMBIENTE DE DEMONSTRAÇÃO: só dados fictícios locais.
  final Repositorio repo;
  AppState([Repositorio? repo]) : repo = repo ?? RepositorioFicticio();

  bool iniciado = false;
  Dados? dados;
  String _assinatura = '';

  bool get logado => dados != null && repo.temSessao;
  Usuario get usuario => dados!.usuario;
  Config get config => dados!.config;
  String get usuarioLembrado => repo.usuarioLembrado;

  Future<void> iniciar() async {
    await repo.iniciar();
    if (repo.temSessao) {
      try {
        await carregar();
      } catch (_) {
        // sessão inválida: mostra o login
      }
    }
    iniciado = true;
    notifyListeners();
  }

  Future<void> entrar(String usuario, String senha, bool lembrar) async {
    await repo.entrar(usuario, senha);
    await repo.lembrarUsuario(lembrar ? usuario : '');
    await carregar();
  }

  Future<void> sair() async {
    await repo.sair();
    dados = null;
    _assinatura = '';
    notifyListeners();
  }

  /// Recarrega os dados. Retorna true se algo mudou.
  Future<bool> carregar() async {
    try {
      final j = await repo.dados();
      final ass = jsonEncode(j);
      final mudou = ass != _assinatura;
      _assinatura = ass;
      dados = Dados.fromJson(j);
      if (mudou) notifyListeners();
      return mudou;
    } on SessaoExpirada {
      await repo.sair();
      dados = null;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> trocarSenha(String atual, String nova) async {
    await repo.trocarSenha(atual, nova);
    await carregar();
    notifyListeners();
  }

  Future<Contrato> salvarContrato(Map<String, dynamic> d) async {
    final r = await repo.salvar('contratos', d);
    await carregar();
    return contrato(Contrato.fromJson(r).id)!;
  }

  Future<Cliente> salvarCliente(Cliente c) async {
    final r = await repo.salvar('clientes', c.toJson());
    await carregar();
    return cliente(Cliente.fromJson(r).id)!;
  }

  Future<void> excluir(String colecao, int id) async {
    await repo.excluir(colecao, id);
    await carregar();
  }

  // ---------------------------------------------------------------- demais módulos
  List<Map<String, dynamic>> registros(String colecao) => dados?.modulos[colecao] ?? const [];

  Map<String, dynamic>? registro(String colecao, int id) {
    for (final r in registros(colecao)) {
      if (r['id'] == id) return r;
    }
    return null;
  }

  Future<Map<String, dynamic>> salvarRegistro(String colecao, Map<String, dynamic> d, {String? evento, String? rotulo}) async {
    final r = await repo.salvarRegistro(colecao, {...d, '_evento': ?evento, '_rotulo': ?rotulo});
    await carregar();
    return r;
  }

  Future<void> excluirRegistro(String colecao, int id) async {
    await repo.excluirRegistro(colecao, id);
    await carregar();
  }

  Future<void> salvarConfig(Map<String, dynamic> c) async {
    await repo.salvarConfig(c);
    await carregar();
  }

  Future<void> salvarUsuario(Map<String, dynamic> u) async {
    await repo.salvarUsuario(u);
    await carregar();
  }

  /// Volta aos dados de exemplo e encerra a sessão.
  Future<void> restaurarExemplo() async {
    await repo.restaurarExemplo();
    dados = null;
    _assinatura = '';
    notifyListeners();
  }

  // ---------------------------------------------------------------- consultas
  Cliente? cliente(int id) {
    for (final c in dados!.clientes) {
      if (c.id == id) return c;
    }
    return null;
  }

  Contrato? contrato(int id) {
    for (final c in dados!.contratos) {
      if (c.id == id) return c;
    }
    return null;
  }

  String nomeCliente(Contrato c) => cliente(c.clienteId)?.razaoSocial ?? '(cliente removido)';
  List<Contrato> contratosDoCliente(int id) => dados!.contratos.where((c) => c.clienteId == id).toList();

  List<String> get servicos {
    final l = [...config.servicos];
    for (final c in dados!.contratos) {
      if (c.servico.isNotEmpty && !l.contains(c.servico)) l.add(c.servico);
    }
    return l;
  }

  List<String> get responsaveis {
    final s = <String>{};
    for (final c in dados!.contratos) {
      if (c.responsavel.isNotEmpty) s.add(c.responsavel);
    }
    for (final u in dados!.usuarios) {
      if (u.ativo) s.add(u.nome);
    }
    return s.toList()..sort();
  }

  /// Mesmas regras do sistema no computador.
  List<Alerta> alertas(Contrato ct, {int? limite, int? limiteReajuste}) {
    final r = <Alerta>[];
    if (!ct.vigente) return r;
    final lim = limite ?? config.diasAlerta, limR = limiteReajuste ?? config.diasReajuste;
    final dFim = dias(ct.dataFim);
    if (dFim != null) {
      if (dFim < 0) {
        r.add(Alerta(CatAlerta.termino, Gravidade.perigo, dFim, ct.dataFim,
            ct.renovacaoAutomatica ? 'Vigência encerrada ${prazoTxt(dFim)}: registre a renovação' : 'Contrato vencido ${prazoTxt(dFim)}', ct));
      } else if (dFim <= lim) {
        r.add(Alerta(CatAlerta.termino, dFim <= 15 ? Gravidade.perigo : Gravidade.aviso, dFim, ct.dataFim,
            'Término da vigência ${prazoTxt(dFim)}${ct.renovacaoAutomatica ? ' (renovação automática)' : ''}', ct));
      }
      final aviso = ct.avisoPrevioDias ?? 0;
      if (aviso > 0 && dFim >= 0) {
        final limite = addDias(ct.dataFim, -aviso);
        final da = dias(limite)!;
        if (da >= 0 && da <= lim) {
          r.add(Alerta(CatAlerta.avisoPrevio, da <= 10 ? Gravidade.perigo : Gravidade.aviso, da, limite,
              'Prazo do aviso prévio ($aviso dias) ${prazoTxt(da)}', ct));
        }
      }
    }
    final dr = dias(ct.proximoReajuste);
    if (dr != null && ct.temReajuste && ct.status != 'Em negociação') {
      final idx = ct.indiceReajuste.isEmpty ? 'índice não definido' : ct.indiceReajuste;
      if (dr < 0) {
        r.add(Alerta(CatAlerta.reajuste, Gravidade.perigo, dr, ct.proximoReajuste, 'Reajuste atrasado ($idx), previsto ${prazoTxt(dr)}', ct));
      } else if (dr <= limR) {
        r.add(Alerta(CatAlerta.reajuste, Gravidade.aviso, dr, ct.proximoReajuste, 'Reajuste ${prazoTxt(dr)} ($idx)', ct));
      }
    }
    return r;
  }

  List<Alerta> todosAlertas({int? horizonte}) {
    final r = <Alerta>[];
    for (final c in dados!.contratos) {
      r.addAll(alertas(c, limite: horizonte, limiteReajuste: horizonte));
    }
    r.sort((a, b) => a.dias.compareTo(b.dias));
    return r;
  }
}

final app = AppState();
