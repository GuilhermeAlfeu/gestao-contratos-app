// Modelos espelham o banco do servidor (dados\banco.json).

String _s(dynamic v) => v == null ? '' : v.toString();
double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int? _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');
List<dynamic> _l(dynamic v) => v is List ? v : (v == null ? const [] : [v]);

const statusContrato = ['Ativo', 'Em negociação', 'Suspenso', 'Encerrado'];
const indicesReajuste = ['IPCA', 'IGP-M', 'INPC', 'Salário mínimo', 'Percentual fixo', 'Sem reajuste'];
const regimes = ['Simples Nacional', 'Lucro Presumido', 'Lucro Real', 'MEI', 'Imune / Isenta', 'Pessoa Física', 'Outro'];
const ufs = ['AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS', 'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO'];
const perfis = {'admin': 'Administrador', 'usuario': 'Operador', 'leitura': 'Somente consulta'};

class Usuario {
  final int id;
  final String nome, login, email, perfil, ultimoAcesso;
  final bool ativo, trocarSenha;
  Usuario.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']) ?? 0,
        nome = _s(j['nome']),
        login = _s(j['login']),
        email = _s(j['email']),
        perfil = _s(j['perfil']),
        ultimoAcesso = _s(j['ultimoAcesso']),
        ativo = j['ativo'] == true,
        trocarSenha = j['trocarSenha'] == true;
  bool get podeEditar => perfil != 'leitura';
  bool get admin => perfil == 'admin';
  String get perfilNome => perfis[perfil] ?? perfil;
}

class Cliente {
  int id;
  String razaoSocial, nomeFantasia, documento, tipoPessoa, regime, inscricao, contato, email, telefone, cep, endereco, cidade, uf, observacoes;
  bool ativo;

  Cliente({
    this.id = 0,
    this.razaoSocial = '',
    this.nomeFantasia = '',
    this.documento = '',
    this.tipoPessoa = 'PJ',
    this.regime = 'Simples Nacional',
    this.inscricao = '',
    this.contato = '',
    this.email = '',
    this.telefone = '',
    this.cep = '',
    this.endereco = '',
    this.cidade = '',
    this.uf = '',
    this.observacoes = '',
    this.ativo = true,
  });

  Cliente.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']) ?? 0,
        razaoSocial = _s(j['razaoSocial']),
        nomeFantasia = _s(j['nomeFantasia']),
        documento = _s(j['documento']),
        tipoPessoa = j['tipoPessoa'] == 'PF' ? 'PF' : 'PJ',
        regime = _s(j['regime']),
        inscricao = _s(j['inscricao']),
        contato = _s(j['contato']),
        email = _s(j['email']),
        telefone = _s(j['telefone']),
        cep = _s(j['cep']),
        endereco = _s(j['endereco']),
        cidade = _s(j['cidade']),
        uf = _s(j['uf']),
        observacoes = _s(j['observacoes']),
        ativo = j['ativo'] != false;

  Map<String, dynamic> toJson() => {
        if (id > 0) 'id': id,
        'razaoSocial': razaoSocial,
        'nomeFantasia': nomeFantasia,
        'documento': documento,
        'tipoPessoa': tipoPessoa,
        'regime': regime,
        'inscricao': inscricao,
        'contato': contato,
        'email': email,
        'telefone': telefone,
        'cep': cep,
        'endereco': endereco,
        'cidade': cidade,
        'uf': uf,
        'observacoes': observacoes,
        'ativo': ativo,
      };

  Cliente copia() => Cliente.fromJson(toJson()..['id'] = id);
}

class Evento {
  final String em, por, texto;
  Evento.fromJson(Map<String, dynamic> j)
      : em = _s(j['em']),
        por = _s(j['por']),
        texto = _s(j['texto']);
}

class Contrato {
  int id;
  String numero, servico, objeto, dataInicio, dataFim, indiceReajuste, proximoReajuste, status, responsavel, localDocumento, observacoes;
  String criadoEm, criadoPor, atualizadoEm, atualizadoPor;
  int clienteId;
  int? avisoPrevioDias, diaVencimento;
  double valorMensal;
  bool renovacaoAutomatica, decimoTerceiro;
  List<Evento> historico;

  Contrato({
    this.id = 0,
    this.numero = '',
    this.clienteId = 0,
    this.servico = '',
    this.objeto = '',
    this.dataInicio = '',
    this.dataFim = '',
    this.renovacaoAutomatica = true,
    this.avisoPrevioDias = 30,
    this.valorMensal = 0,
    this.diaVencimento = 10,
    this.decimoTerceiro = false,
    this.indiceReajuste = 'IPCA',
    this.proximoReajuste = '',
    this.status = 'Ativo',
    this.responsavel = '',
    this.localDocumento = '',
    this.observacoes = '',
    this.criadoEm = '',
    this.criadoPor = '',
    this.atualizadoEm = '',
    this.atualizadoPor = '',
    List<Evento>? historico,
  }) : historico = historico ?? [];

  Contrato.fromJson(Map<String, dynamic> j)
      : id = _i(j['id']) ?? 0,
        numero = _s(j['numero']),
        clienteId = _i(j['clienteId']) ?? 0,
        servico = _s(j['servico']),
        objeto = _s(j['objeto']),
        dataInicio = _s(j['dataInicio']),
        dataFim = _s(j['dataFim']),
        renovacaoAutomatica = j['renovacaoAutomatica'] == true,
        avisoPrevioDias = _i(j['avisoPrevioDias']),
        valorMensal = _d(j['valorMensal']),
        diaVencimento = _i(j['diaVencimento']),
        decimoTerceiro = j['decimoTerceiro'] == true,
        indiceReajuste = _s(j['indiceReajuste']),
        proximoReajuste = _s(j['proximoReajuste']),
        status = j['status'] == null ? 'Ativo' : _s(j['status']),
        responsavel = _s(j['responsavel']),
        localDocumento = _s(j['localDocumento']),
        observacoes = _s(j['observacoes']),
        criadoEm = _s(j['criadoEm']),
        criadoPor = _s(j['criadoPor']),
        atualizadoEm = _s(j['atualizadoEm']),
        atualizadoPor = _s(j['atualizadoPor']),
        historico = _l(j['historico']).whereType<Map<String, dynamic>>().map(Evento.fromJson).toList();

  Map<String, dynamic> toJson() => {
        if (id > 0) 'id': id,
        'numero': numero,
        'clienteId': clienteId,
        'servico': servico,
        'objeto': objeto,
        'dataInicio': dataInicio,
        'dataFim': dataFim,
        'renovacaoAutomatica': renovacaoAutomatica,
        'avisoPrevioDias': avisoPrevioDias,
        'valorMensal': valorMensal,
        'diaVencimento': diaVencimento,
        'decimoTerceiro': decimoTerceiro,
        'indiceReajuste': indiceReajuste,
        'proximoReajuste': proximoReajuste,
        'status': status,
        'responsavel': responsavel,
        'localDocumento': localDocumento,
        'observacoes': observacoes,
      };

  Contrato copia() => Contrato.fromJson({...toJson(), 'id': id, 'criadoEm': criadoEm, 'criadoPor': criadoPor});

  bool get ativo => status == 'Ativo';
  bool get vigente => status != 'Encerrado';
  bool get temReajuste => indiceReajuste != 'Sem reajuste';
  double get valorAnual => valorMensal * 12 + (decimoTerceiro ? valorMensal : 0);
}

class Config {
  final String empresa;
  final int diasAlerta, diasReajuste;
  final List<String> servicos;
  Config.fromJson(Map<String, dynamic> j)
      : empresa = _s(j['empresa']),
        diasAlerta = _i(j['diasAlerta']) ?? 60,
        diasReajuste = _i(j['diasReajuste']) ?? 30,
        servicos = _l(j['servicos']).map(_s).where((e) => e.isNotEmpty).toList();
}

class Servidor {
  final String endereco, versao, computador;
  final List<String> ips;
  Servidor.fromJson(Map<String, dynamic> j)
      : endereco = _s(j['endereco']),
        versao = _s(j['versao']),
        computador = _s(j['computador']),
        ips = _l(j['ips']).map(_s).toList();
}

class Dados {
  final Usuario usuario;
  final List<Cliente> clientes;
  final List<Contrato> contratos;
  final List<Usuario> usuarios;
  final Config config;
  final Servidor servidor;

  /// Registros dos demais módulos, por coleção (mapas simples: cada módulo define seus campos).
  final Map<String, List<Map<String, dynamic>>> modulos;

  /// Registro de atividades (só vem preenchido para administradores).
  final List<Map<String, dynamic>> log;

  Dados.fromJson(Map<String, dynamic> j)
      : usuario = Usuario.fromJson(j['usuario'] as Map<String, dynamic>),
        clientes = _l(j['clientes']).whereType<Map<String, dynamic>>().map(Cliente.fromJson).toList(),
        contratos = _l(j['contratos']).whereType<Map<String, dynamic>>().map(Contrato.fromJson).toList(),
        usuarios = _l(j['usuarios']).whereType<Map<String, dynamic>>().map(Usuario.fromJson).toList(),
        config = Config.fromJson((j['config'] as Map<String, dynamic>?) ?? const {}),
        servidor = Servidor.fromJson((j['servidor'] as Map<String, dynamic>?) ?? const {}),
        modulos = {
          for (final e in ((j['modulos'] as Map<String, dynamic>?) ?? const {}).entries) e.key: _l(e.value).whereType<Map<String, dynamic>>().toList(),
        },
        log = _l(j['log']).whereType<Map<String, dynamic>>().toList();
}

enum Gravidade { perigo, aviso }

enum CatAlerta { termino, avisoPrevio, reajuste }

class Alerta {
  final CatAlerta cat;
  final Gravidade grav;
  final int dias;
  final String data, texto;
  final Contrato contrato;
  Alerta(this.cat, this.grav, this.dias, this.data, this.texto, this.contrato);
}
