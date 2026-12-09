import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/erros.dart';
import '../core/repositorio.dart';
import '../core/util.dart';
import 'dados_exemplo.dart';
import 'dados_modulos.dart';

/// AMBIENTE DE DEMONSTRAÇÃO: todos os dados são fictícios e ficam só neste aparelho
/// (SharedPreferences). Nenhuma chamada de rede.
///
/// Reproduz as regras do servidor do escritório (servidor.ps1) para que as telas
/// se comportem como no sistema de verdade.
class RepositorioFicticio implements Repositorio {
  /// Atraso simulado em cada operação, para as telas mostrarem "Salvando…".
  final Duration atraso;
  final DateTime Function() _relogio;

  RepositorioFicticio({this.atraso = const Duration(milliseconds: 250), DateTime Function()? relogio}) : _relogio = relogio ?? DateTime.now;

  static const _kBanco = 'demo_banco_v2', _kBancoAntigo = 'demo_banco', _kSessao = 'demo_sessao', _kUsuario = 'demo_usuario_lembrado';

  static const _campos = {
    'clientes': ['razaoSocial', 'nomeFantasia', 'documento', 'tipoPessoa', 'regime', 'inscricao', 'contato', 'email', 'telefone', 'cep', 'endereco', 'cidade', 'uf', 'ativo', 'observacoes'],
    'contratos': ['numero', 'clienteId', 'servico', 'objeto', 'dataInicio', 'dataFim', 'renovacaoAutomatica', 'avisoPrevioDias', 'valorMensal', 'diaVencimento', 'decimoTerceiro', 'indiceReajuste', 'proximoReajuste', 'status', 'responsavel', 'localDocumento', 'observacoes'],
  };

  late SharedPreferences _prefs;
  late Map<String, dynamic> _db;
  int? _sessao;
  String _lembrado = '';
  final _tentativas = <String, ({int qtd, DateTime ate})>{};

  // ---------------------------------------------------------------- base
  @override
  Future<void> iniciar() async {
    _prefs = await SharedPreferences.getInstance();
    // Descarta a base salva por versões anteriores da demonstração.
    if (_prefs.containsKey(_kBancoAntigo)) await _prefs.remove(_kBancoAntigo);
    final salvo = _prefs.getString(_kBanco);
    Map<String, dynamic>? db;
    if (salvo != null) {
      try {
        db = jsonDecode(salvo) as Map<String, dynamic>;
      } catch (_) {}
    }
    if (db == null) {
      _db = criarBancoExemplo(_hoje());
      await _gravar();
    } else {
      _db = db;
      if (_db['modulos'] == null) {
        // dados salvos antes dos módulos existirem: acrescenta os exemplos deles
        _db['modulos'] = criarModulosExemplo(_hoje());
        await _gravar();
      }
    }
    _sessao = _prefs.getInt(_kSessao);
    if (_sessao != null && _usuarioPorId(_sessao!)?['ativo'] != true) _sessao = null;
    _lembrado = _prefs.getString(_kUsuario) ?? '';
  }

  DateTime _hoje() {
    final n = _relogio();
    return DateTime(n.year, n.month, n.day);
  }

  String _agora() {
    final n = _relogio();
    String p(int v) => v.toString().padLeft(2, '0');
    return '${isoDe(n)} ${p(n.hour)}:${p(n.minute)}:${p(n.second)}';
  }

  Future<void> _esperar() => atraso == Duration.zero ? Future.value() : Future.delayed(atraso);

  Future<void> _gravar() => _prefs.setString(_kBanco, jsonEncode(_db));

  List<Map<String, dynamic>> _lista(String col) => (_db[col] as List).cast<Map<String, dynamic>>();

  Map<String, dynamic>? _usuarioPorId(int id) {
    for (final u in _lista('usuarios')) {
      if (u['id'] == id) return u;
    }
    return null;
  }

  Map<String, dynamic> _usuarioAtual() {
    final u = _sessao == null ? null : _usuarioPorId(_sessao!);
    if (u == null || u['ativo'] != true) {
      _sessao = null;
      _prefs.remove(_kSessao);
      throw SessaoExpirada();
    }
    return u;
  }

  static Map<String, dynamic> _publico(Map<String, dynamic> u) => Map.of(u)..remove('senha');

  static dynamic _copia(dynamic x) => jsonDecode(jsonEncode(x));

  static String _t(dynamic v) => v == null ? '' : '$v'.trim();

  void _registrar(String usuario, String acao) {
    final log = _lista('log');
    log.add({'em': _agora(), 'usuario': usuario, 'acao': acao});
    if (log.length > 3000) log.removeRange(0, log.length - 3000);
  }

  // ---------------------------------------------------------------- sessão
  @override
  bool get temSessao => _sessao != null;

  @override
  String get usuarioLembrado => _lembrado;

  @override
  Future<void> lembrarUsuario(String login) async {
    _lembrado = login;
    await _prefs.setString(_kUsuario, login);
  }

  @override
  Future<void> entrar(String login, String senha) async {
    await _esperar();
    login = login.trim().toLowerCase();
    final t = _tentativas[login];
    if (t != null && t.qtd >= 5 && t.ate.isAfter(_relogio())) {
      throw ApiErro('Muitas tentativas. Aguarde 5 minutos e tente de novo.', 429);
    }
    Map<String, dynamic>? x;
    for (final u in _lista('usuarios')) {
      if (u['login'] == login) x = u;
    }
    if (x == null || x['senha'] != senha) {
      final anterior = (t == null || t.ate.isBefore(_relogio())) ? 0 : t.qtd;
      _tentativas[login] = (qtd: anterior + 1, ate: _relogio().add(const Duration(minutes: 5)));
      throw ApiErro('Usuário ou senha incorretos.', 401);
    }
    if (x['ativo'] != true) throw ApiErro('Este usuário está desativado. Fale com o administrador.', 403);
    _tentativas.remove(login);
    x['ultimoAcesso'] = _agora();
    _registrar(_t(x['nome']), 'Entrou no sistema (demonstração)');
    _sessao = x['id'] as int;
    await _prefs.setInt(_kSessao, _sessao!);
    await _gravar();
  }

  @override
  Future<void> sair() async {
    _sessao = null;
    await _prefs.remove(_kSessao);
  }

  @override
  Future<Map<String, dynamic>> dados() async {
    final u = _usuarioAtual();
    return _copia({
      'usuario': _publico(u),
      'clientes': _db['clientes'],
      'contratos': _db['contratos'],
      'usuarios': _lista('usuarios').map(_publico).toList(),
      'config': _db['config'],
      'modulos': _db['modulos'] ?? const {},
      'log': u['perfil'] == 'admin' ? _lista('log').reversed.take(500).toList() : const [],
      'servidor': {'endereco': 'Dados locais', 'versao': 'demonstração', 'computador': 'Este aparelho', 'ips': <String>[]},
    }) as Map<String, dynamic>;
  }

  @override
  Future<void> trocarSenha(String atual, String nova) async {
    await _esperar();
    final u = _usuarioAtual();
    if (u['senha'] != atual) throw ApiErro('A senha atual está incorreta.', 400);
    if (nova.length < 6) throw ApiErro('A nova senha deve ter pelo menos 6 caracteres.', 400);
    if (nova == atual) throw ApiErro('A nova senha deve ser diferente da atual.', 400);
    u['senha'] = nova;
    u['trocarSenha'] = false;
    _registrar(_t(u['nome']), 'Alterou a própria senha');
    await _gravar();
  }

  // ---------------------------------------------------------------- cadastros
  @override
  Future<Map<String, dynamic>> salvar(String col, Map<String, dynamic> d) async {
    await _esperar();
    final u = _usuarioAtual();
    if (!_campos.containsKey(col)) throw ApiErro('Cadastro desconhecido: $col', 404);
    if (u['perfil'] == 'leitura') throw ApiErro('Seu perfil é somente consulta.', 403);
    final id = (d['id'] is num) ? (d['id'] as num).toInt() : int.tryParse('${d['id']}') ?? 0;
    final agora = _agora(), nome = _t(u['nome']);

    // validações
    if (col == 'clientes') {
      if (_t(d['razaoSocial']).isEmpty) throw ApiErro('Informe o nome / razão social do cliente.', 400);
      final doc = soDig(_t(d['documento']));
      if (doc.isNotEmpty) {
        for (final c in _lista('clientes')) {
          if (c['id'] != id && soDig(_t(c['documento'])) == doc) {
            throw ApiErro('Já existe um cliente com este CPF/CNPJ: ${c['razaoSocial']}.', 409);
          }
        }
      }
    } else {
      final cid = (d['clienteId'] is num) ? (d['clienteId'] as num).toInt() : int.tryParse('${d['clienteId']}');
      if (!_lista('clientes').any((c) => c['id'] == cid)) throw ApiErro('Selecione o cliente do contrato.', 400);
      if (_t(d['dataInicio']).isEmpty) throw ApiErro('Informe a data de início do contrato.', 400);
      final numero = _t(d['numero']);
      if (numero.isNotEmpty && _lista('contratos').any((c) => c['id'] != id && _t(c['numero']) == numero)) {
        throw ApiErro('Já existe um contrato com o número $numero.', 409);
      }
    }

    Map<String, dynamic> item;
    Map<String, dynamic>? antigo;
    final novo = id <= 0;
    if (novo) {
      final seq = _db['seq'] as Map<String, dynamic>;
      seq[col] = (seq[col] as int) + 1;
      item = {'id': seq[col], 'criadoEm': agora, 'criadoPor': nome};
    } else {
      final achado = _lista(col).where((x) => x['id'] == id);
      if (achado.isEmpty) throw ApiErro('Registro não encontrado. Atualize a tela.', 404);
      item = achado.first;
      antigo = _copia(item) as Map<String, dynamic>;
    }

    for (final c in _campos[col]!) {
      if (d.containsKey(c)) item[c] = d[c];
    }
    item['atualizadoEm'] = agora;
    item['atualizadoPor'] = nome;

    if (col == 'contratos') {
      if (_t(item['numero']).isEmpty) {
        final ano = _hoje().year;
        var n = 1 + _lista('contratos').where((c) => _t(c['numero']).startsWith('CT-$ano-')).length;
        String cand;
        do {
          cand = 'CT-$ano-${(n++).toString().padLeft(4, '0')}';
        } while (_lista('contratos').any((c) => c['numero'] == cand));
        item['numero'] = cand;
      }
      final eventos = <String>[];
      if (_t(d['_evento']).isNotEmpty) {
        eventos.add(_t(d['_evento']));
      } else if (novo) {
        eventos.add('Contrato cadastrado');
      } else {
        double v(dynamic x) => x is num ? x.toDouble() : double.tryParse('$x') ?? 0;
        if (v(antigo!['valorMensal']) != v(item['valorMensal'])) {
          eventos.add('Valor mensal alterado de R\$ ${numBR(v(antigo['valorMensal']))} para R\$ ${numBR(v(item['valorMensal']))}');
        }
        if (_t(antigo['status']) != _t(item['status'])) eventos.add("Situação alterada de '${antigo['status']}' para '${item['status']}'");
        if (_t(antigo['dataFim']) != _t(item['dataFim'])) eventos.add('Término alterado para ${_t(item['dataFim'])}');
        if (eventos.isEmpty) eventos.add('Dados do contrato atualizados');
      }
      // o histórico é do repositório: o que vier do cliente é ignorado
      final hist = ((antigo?['historico'] as List?) ?? const []).toList();
      for (final e in eventos) {
        hist.add({'em': agora, 'por': nome, 'texto': e});
      }
      item['historico'] = hist;
    }

    if (novo) _lista(col).add(item);
    final rotulo = col == 'clientes' ? "cliente '${item['razaoSocial']}'" : 'contrato ${item['numero']}';
    _registrar(nome, '${novo ? 'Cadastrou' : 'Alterou'} $rotulo');
    await _gravar();
    return _copia(item) as Map<String, dynamic>;
  }

  @override
  Future<void> excluir(String col, int id) async {
    await _esperar();
    final u = _usuarioAtual();
    if (!_campos.containsKey(col)) throw ApiErro('Cadastro desconhecido: $col', 404);
    if (u['perfil'] == 'leitura') throw ApiErro('Seu perfil é somente consulta.', 403);
    final achado = _lista(col).where((x) => x['id'] == id);
    if (achado.isEmpty) throw ApiErro('Registro não encontrado.', 404);
    final item = achado.first;
    String rotulo;
    if (col == 'clientes') {
      final qtd = _lista('contratos').where((c) => c['clienteId'] == id).length;
      if (qtd > 0) {
        throw ApiErro('Este cliente tem $qtd contrato(s). Exclua ou transfira os contratos antes, ou marque o cliente como inativo.', 409);
      }
      rotulo = "cliente '${item['razaoSocial']}'";
    } else {
      if (u['perfil'] != 'admin') throw ApiErro("Somente administradores podem excluir contratos. Use a situação 'Encerrado'.", 403);
      rotulo = 'contrato ${item['numero']}';
    }
    _lista(col).removeWhere((x) => x['id'] == id);
    _registrar(_t(u['nome']), 'Excluiu $rotulo');
    await _gravar();
  }

  // ---------------------------------------------------------------- demais módulos
  static int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  List<Map<String, dynamic>> _registros(String col) {
    final mods = (_db['modulos'] ??= <String, dynamic>{}) as Map<String, dynamic>;
    return ((mods[col] ??= <dynamic>[]) as List).cast<Map<String, dynamic>>();
  }

  static const _reservados = {'id', 'historico', 'criadoEm', 'criadoPor', 'atualizadoEm', 'atualizadoPor'};

  @override
  Future<Map<String, dynamic>> salvarRegistro(String col, Map<String, dynamic> d) async {
    await _esperar();
    final u = _usuarioAtual();
    if (u['perfil'] == 'leitura') throw ApiErro('Seu perfil é somente consulta.', 403);
    if (!RegExp(r'^[a-z_]+$').hasMatch(col)) throw ApiErro('Módulo desconhecido: $col', 404);
    final id = _int(d['id']), agora = _agora(), nome = _t(u['nome']);
    final lista = _registros(col);
    final novo = id <= 0;
    Map<String, dynamic> item;
    Map<String, dynamic>? antigo;
    if (novo) {
      final seq = _db['seq'] as Map<String, dynamic>;
      final atual = (seq[col] as int?) ?? lista.fold<int>(0, (m, x) => _int(x['id']) > m ? _int(x['id']) : m);
      seq[col] = atual + 1;
      item = {'id': atual + 1, 'criadoEm': agora, 'criadoPor': nome, 'historico': <dynamic>[]};
    } else {
      final achado = lista.where((x) => x['id'] == id);
      if (achado.isEmpty) throw ApiErro('Registro não encontrado. Atualize a tela.', 404);
      item = achado.first;
      antigo = _copia(item) as Map<String, dynamic>;
    }
    d.forEach((k, v) {
      if (!k.startsWith('_') && !_reservados.contains(k)) item[k] = v;
    });
    item['atualizadoEm'] = agora;
    item['atualizadoPor'] = nome;
    var evento = _t(d['_evento']);
    if (evento.isEmpty) {
      if (novo) {
        evento = 'Registro criado';
      } else if (_t(antigo!['situacao']) != _t(item['situacao'])) {
        evento = "Situação alterada de '${antigo['situacao']}' para '${item['situacao']}'";
      } else {
        evento = 'Dados atualizados';
      }
    }
    ((item['historico'] ??= <dynamic>[]) as List).add({'em': agora, 'por': nome, 'texto': evento});
    if (novo) lista.add(item);
    final rotulo = _t(d['_rotulo']).isEmpty ? col : _t(d['_rotulo']);
    _registrar(nome, '$rotulo #${item['id']}: $evento');
    await _gravar();
    return _copia(item) as Map<String, dynamic>;
  }

  @override
  Future<void> excluirRegistro(String col, int id) async {
    await _esperar();
    final u = _usuarioAtual();
    if (u['perfil'] == 'leitura') throw ApiErro('Seu perfil é somente consulta.', 403);
    final lista = _registros(col);
    if (!lista.any((x) => x['id'] == id)) throw ApiErro('Registro não encontrado.', 404);
    lista.removeWhere((x) => x['id'] == id);
    _registrar(_t(u['nome']), 'Excluiu $col #$id');
    await _gravar();
  }

  // ---------------------------------------------------------------- administração
  Map<String, dynamic> _admin() {
    final u = _usuarioAtual();
    if (u['perfil'] != 'admin') throw ApiErro('Somente administradores.', 403);
    return u;
  }

  @override
  Future<void> salvarConfig(Map<String, dynamic> c) async {
    await _esperar();
    final u = _admin();
    final cfg = _db['config'] as Map<String, dynamic>;
    final da = _int(c['diasAlerta']), dr = _int(c['diasReajuste']);
    if (da < 1 || da > 365 || dr < 1 || dr > 365) throw ApiErro('Os prazos de alerta devem ficar entre 1 e 365 dias.', 400);
    final servicos = ((c['servicos'] as List?) ?? const []).map(_t).where((e) => e.isNotEmpty).toSet().toList();
    if (servicos.isEmpty) throw ApiErro('Informe pelo menos um serviço.', 400);
    if (_t(c['empresa']).isNotEmpty) cfg['empresa'] = _t(c['empresa']);
    cfg['diasAlerta'] = da;
    cfg['diasReajuste'] = dr;
    cfg['servicos'] = servicos;
    _registrar(_t(u['nome']), 'Alterou as configurações');
    await _gravar();
  }

  @override
  Future<Map<String, dynamic>> salvarUsuario(Map<String, dynamic> d) async {
    await _esperar();
    final u = _admin();
    final id = _int(d['id']);
    final login = _t(d['login']).toLowerCase(), nome = _t(d['nome']), perfil = _t(d['perfil']);
    final senha = '${d['senha'] ?? ''}';
    final ativo = d['ativo'] != false;
    if (nome.isEmpty || login.isEmpty) throw ApiErro('Informe o nome e o usuário de acesso.', 400);
    if (!RegExp(r'^[a-z0-9._-]{3,30}$').hasMatch(login)) {
      throw ApiErro('O usuário deve ter de 3 a 30 letras minúsculas, números, ponto, hífen ou sublinhado (sem espaços e sem acentos).', 400);
    }
    if (!const ['admin', 'usuario', 'leitura'].contains(perfil)) throw ApiErro('Perfil inválido.', 400);
    final usuarios = _lista('usuarios');
    if (usuarios.any((x) => x['id'] != id && x['login'] == login)) throw ApiErro("Já existe um usuário '$login'.", 409);
    Map<String, dynamic> x;
    if (id > 0) {
      final achado = usuarios.where((e) => e['id'] == id);
      if (achado.isEmpty) throw ApiErro('Usuário não encontrado.', 404);
      x = achado.first;
      if (x['id'] == u['id'] && (!ativo || perfil != 'admin')) {
        throw ApiErro('Você não pode desativar nem tirar o perfil de administrador do seu próprio usuário.', 400);
      }
      if (x['perfil'] == 'admin' && (perfil != 'admin' || !ativo) && !usuarios.any((e) => e['id'] != x['id'] && e['perfil'] == 'admin' && e['ativo'] == true)) {
        throw ApiErro('É preciso manter pelo menos um administrador ativo.', 400);
      }
    } else {
      if (senha.length < 6) throw ApiErro('A senha inicial deve ter pelo menos 6 caracteres.', 400);
      final seq = _db['seq'] as Map<String, dynamic>;
      seq['usuarios'] = (seq['usuarios'] as int) + 1;
      x = {'id': seq['usuarios'], 'criadoEm': _agora(), 'ultimoAcesso': ''};
      usuarios.add(x);
    }
    x['nome'] = nome;
    x['login'] = login;
    x['email'] = _t(d['email']);
    x['perfil'] = perfil;
    x['ativo'] = ativo;
    if (senha.isNotEmpty) {
      if (senha.length < 6) throw ApiErro('A senha deve ter pelo menos 6 caracteres.', 400);
      x['senha'] = senha;
      x['trocarSenha'] = true;
    }
    x['trocarSenha'] ??= false;
    _registrar(_t(u['nome']), "${id == 0 ? 'Cadastrou' : 'Alterou'} o usuário '$login'${senha.isNotEmpty && id > 0 ? ' (senha redefinida)' : ''}");
    await _gravar();
    return _publico(x);
  }

  @override
  Future<void> restaurarExemplo() async {
    await _esperar();
    _db = criarBancoExemplo(_hoje());
    _sessao = null;
    _tentativas.clear();
    await _prefs.remove(_kSessao);
    await _gravar();
  }
}
