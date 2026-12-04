// AMBIENTE DE DEMONSTRAÇÃO: empresas, pessoas, contratos e valores INVENTADOS.
// CPFs e CNPJs são gerados apenas para passar na validação de dígitos; e-mails usam o
// domínio ".exemplo", que não existe. As datas são relativas ao dia em que os dados
// são criados, para que sempre haja alertas de prazo para testar.

import '../core/util.dart';
import 'dados_modulos.dart';

/// Senha de todos os usuários de demonstração.
const senhaDemo = 'demo123';

/// Usuários de demonstração (login → descrição), mostrados na tela de entrada.
const usuariosDemo = {
  'admin': 'Administrador',
  'operador': 'Operador',
  'consulta': 'Somente consulta',
  'novo': '1º acesso (pede troca de senha)',
};

const servicosPadrao = [
  'Contabilidade',
  'Escrita Fiscal',
  'Departamento Pessoal',
  'Auditoria',
  'Consultoria',
  'Abertura / Legalização',
  'Imposto de Renda PF',
  'BPO Financeiro',
  'Outros',
];

String _dv(String base, List<int> pesos) {
  var s = 0;
  for (var i = 0; i < pesos.length; i++) {
    s += int.parse(base[i]) * pesos[i];
  }
  final r = s % 11;
  return r < 2 ? '0' : '${11 - r}';
}

/// CNPJ fictício com dígitos verificadores válidos (base de 12 dígitos).
String cnpjFicticio(String base12) {
  final d1 = _dv(base12, const [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);
  final d2 = _dv(base12 + d1, const [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);
  return base12 + d1 + d2;
}

/// CPF fictício com dígitos verificadores válidos (base de 9 dígitos).
String cpfFicticio(String base9) {
  String dv(String b, int peso) {
    var s = 0;
    for (var i = 0; i < b.length; i++) {
      s += int.parse(b[i]) * (peso - i);
    }
    final r = (s * 10) % 11;
    return r == 10 ? '0' : '$r';
  }

  final d1 = dv(base9, 10);
  return base9 + d1 + dv(base9 + d1, 11);
}

Map<String, dynamic> criarBancoExemplo(DateTime hoje) {
  final h = isoDe(hoje);
  String dia(int n) => addDias(h, n);
  String mes(int n, [int dias = 0]) => addDias(addMeses(h, n), dias);
  String ts(String iso, [String hora = '09:30:00']) => '$iso $hora';

  // ------------------------------------------------------------ usuários
  final usuarios = <Map<String, dynamic>>[
    _usuario(1, 'Ana Ribeiro', 'admin', 'admin', ts(dia(-1), '08:12:00'), criado: ts(mes(-30))),
    _usuario(2, 'Bruno Carvalho', 'operador', 'usuario', ts(dia(-2), '14:40:00'), criado: ts(mes(-20))),
    _usuario(3, 'Carla Mendes', 'consulta', 'leitura', ts(dia(-7), '10:05:00'), criado: ts(mes(-12))),
    _usuario(4, 'Diego Nunes', 'novo', 'usuario', '', criado: ts(dia(-1)), trocarSenha: true),
    _usuario(5, 'Elisa Prado', 'elisa', 'usuario', ts(mes(-8)), criado: ts(mes(-24)), ativo: false),
  ];
  const resp = ['Ana Ribeiro', 'Bruno Carvalho', 'Carla Mendes'];

  // ------------------------------------------------------------ clientes
  var cid = 0;
  Map<String, dynamic> cli(String razao, String fantasia, String doc, String regime, String contato, String fone, String cidade, String uf,
      {bool ativo = true, String obs = ''}) {
    cid++;
    final pf = doc.length == 11;
    final slug = semAcento(fantasia).replaceAll(RegExp(r'[^a-z0-9]+'), '');
    return {
      'id': cid,
      'razaoSocial': razao,
      'nomeFantasia': fantasia,
      'documento': doc,
      'tipoPessoa': pf ? 'PF' : 'PJ',
      'regime': regime,
      'inscricao': pf ? '' : '07.${(cid * 137 % 900 + 100)}.${(cid * 311 % 900 + 100)}/001-${cid % 10}${(cid * 3) % 10}',
      'contato': contato,
      'email': 'contato@$slug.exemplo',
      'telefone': fone,
      'cep': '70${(cid * 4513 % 900 + 100)}${(cid * 7 % 90 + 10)}0',
      'endereco': 'Rua Fictícia ${cid * 11}, Sala ${100 + cid}',
      'cidade': cidade,
      'uf': uf,
      'ativo': ativo,
      'observacoes': obs.isEmpty ? 'Empresa fictícia (demonstração).' : obs,
      'criadoEm': ts(mes(-30 + cid)),
      'criadoPor': resp[cid % 3],
      'atualizadoEm': ts(mes(-30 + cid)),
      'atualizadoPor': resp[cid % 3],
    };
  }

  final clientes = [
    cli('Alfa Distribuidora de Alimentos Ltda', 'Alfa Alimentos', cnpjFicticio('900000010001'), 'Lucro Presumido', 'Marcos Alfa', '61990000101', 'Brasília', 'DF'),
    cli('Beta Engenharia e Construções Ltda', 'Beta Engenharia', cnpjFicticio('900000020001'), 'Lucro Real', 'Paula Beta', '61990000202', 'Brasília', 'DF'),
    cli('Clínica Gama Saúde Integrada Ltda', 'Clínica Gama', cnpjFicticio('900000030001'), 'Simples Nacional', 'Dr. Renato Gama', '61990000303', 'Taguatinga', 'DF'),
    cli('Delta Tecnologia da Informação Ltda', 'Delta TI', cnpjFicticio('900000040001'), 'Simples Nacional', 'Lucas Delta', '61990000404', 'Águas Claras', 'DF'),
    cli('Épsilon Comércio de Roupas Ltda', 'Loja Épsilon', cnpjFicticio('900000050001'), 'Simples Nacional', 'Fernanda Épsilon', '62990000505', 'Goiânia', 'GO'),
    cli('Zeta Transportes e Logística Ltda', 'Zeta Log', cnpjFicticio('900000060001'), 'Lucro Presumido', 'Rogério Zeta', '61990000606', 'Gama', 'DF'),
    cli('Eta Restaurante e Eventos Ltda', 'Eta Bistrô', cnpjFicticio('900000070001'), 'Simples Nacional', 'Juliana Eta', '61990000707', 'Brasília', 'DF'),
    cli('Teta Consultoria Empresarial Ltda', 'Teta Consultoria', cnpjFicticio('900000080001'), 'Lucro Presumido', 'Otávio Teta', '61990000808', 'Brasília', 'DF'),
    cli('Iota Farmácia de Manipulação Ltda', 'Farmácia Iota', cnpjFicticio('900000090001'), 'Simples Nacional', 'Beatriz Iota', '61990000909', 'Sobradinho', 'DF'),
    cli('Kapa Administradora de Imóveis Ltda', 'Kapa Imóveis', cnpjFicticio('900000100001'), 'Lucro Presumido', 'Henrique Kapa', '61990001010', 'Brasília', 'DF'),
    cli('Associação Cultural Lambda', 'Instituto Lambda', cnpjFicticio('900000110001'), 'Imune / Isenta', 'Sônia Lambda', '61990001111', 'Brasília', 'DF'),
    cli('Mu Serviços de Limpeza (MEI)', 'Mu Limpeza', cnpjFicticio('900000120001'), 'MEI', 'Mauro Mu', '61990001212', 'Ceilândia', 'DF'),
    cli('João Exemplo da Silva', 'João Exemplo', cpfFicticio('900000013'), 'Pessoa Física', 'João Exemplo', '61990001313', 'Brasília', 'DF'),
    cli('Maria Fictícia Oliveira', 'Maria Fictícia', cpfFicticio('900000014'), 'Pessoa Física', 'Maria Fictícia', '61990001414', 'Guará', 'DF'),
    cli('Ômega Indústria de Embalagens Ltda', 'Ômega Embalagens', cnpjFicticio('900000150001'), 'Lucro Real', 'Sérgio Ômega', '61990001515', 'Luziânia', 'GO',
        ativo: false, obs: 'Empresa fictícia (demonstração). Ex-cliente: contrato encerrado.'),
  ];

  // ------------------------------------------------------------ contratos
  var id = 0;
  final porAno = <int, int>{};
  Map<String, dynamic> ct({
    required int cliente,
    required String servico,
    required double valor,
    required String inicio,
    String fim = '',
    bool renovAuto = true,
    int aviso = 30,
    int venc = 10,
    bool decimo = false,
    String indice = 'IPCA',
    String reajuste = '',
    String status = 'Ativo',
    int responsavel = 0,
    String objeto = '',
    String obs = '',
    List<List<String>> eventos = const [],
  }) {
    id++;
    final ano = dataDe(inicio)!.year;
    porAno[ano] = (porAno[ano] ?? 0) + 1;
    final numero = 'CT-$ano-${porAno[ano].toString().padLeft(4, '0')}';
    final quem = resp[responsavel];
    final hist = [
      {'em': ts(inicio, '10:00:00'), 'por': quem, 'texto': 'Contrato cadastrado'},
      for (final e in eventos) {'em': ts(e[0], '15:20:00'), 'por': e.length > 2 ? e[2] : quem, 'texto': e[1]},
    ];
    final ultimo = hist.last;
    return {
      'id': id,
      'numero': numero,
      'clienteId': cliente,
      'servico': servico,
      'objeto': objeto.isEmpty ? 'Prestação de serviços de ${servico.toLowerCase()} (contrato fictício).' : objeto,
      'dataInicio': inicio,
      'dataFim': fim,
      'renovacaoAutomatica': renovAuto,
      'avisoPrevioDias': aviso,
      'valorMensal': valor,
      'diaVencimento': venc,
      'decimoTerceiro': decimo,
      'indiceReajuste': indice,
      'proximoReajuste': indice == 'Sem reajuste' ? '' : reajuste,
      'status': status,
      'responsavel': quem,
      'localDocumento': 'Arquivo simulado: Contratos/${clientes[cliente - 1]['nomeFantasia']}/$numero.pdf',
      'observacoes': obs,
      'historico': hist,
      'criadoEm': ts(inicio, '10:00:00'),
      'criadoPor': quem,
      'atualizadoEm': ultimo['em'],
      'atualizadoPor': ultimo['por'],
    };
  }

  final contratos = [
    // termina em 10 dias (perigo), aviso prévio já passou
    ct(cliente: 1, servico: 'Contabilidade', valor: 4725, inicio: mes(-24, 10), fim: dia(10), decimo: true, reajuste: mes(0, 10), responsavel: 0, eventos: [
      [mes(-12, 10), 'Reajuste aplicado (IPCA 5,00%): R\$ 4.500,00 → R\$ 4.725,00. Próximo reajuste em ${data(mes(0, 10))}'],
      [mes(-1), 'Cliente pediu proposta de renovação com inclusão de DP'],
    ]),
    ct(cliente: 1, servico: 'Departamento Pessoal', valor: 1800, inicio: mes(-10), fim: mes(14), reajuste: mes(2), responsavel: 1),
    // reajuste atrasado
    ct(cliente: 2, servico: 'Contabilidade', valor: 9800, inicio: mes(-36), fim: mes(5), aviso: 60, decimo: true, indice: 'IGP-M', reajuste: dia(-12), responsavel: 0, eventos: [
      [mes(-24), 'Reajuste aplicado (IGP-M 4,20%): R\$ 9.050,00 → R\$ 9.430,10. Próximo reajuste em ${data(mes(-12))}'],
      [mes(-12), 'Reajuste aplicado (IGP-M 3,92%): R\$ 9.430,10 → R\$ 9.800,00. Próximo reajuste em ${data(dia(-12))}'],
    ]),
    ct(cliente: 2, servico: 'Auditoria', valor: 15000, inicio: mes(-4), fim: mes(8), renovAuto: false, aviso: 0, indice: 'Sem reajuste', responsavel: 0,
        objeto: 'Auditoria das demonstrações contábeis do exercício (contrato fictício).'),
    // aviso prévio em 8 dias (fim em 38 dias, aviso 30)
    ct(cliente: 3, servico: 'Contabilidade', valor: 2900, inicio: mes(-11, -22), fim: dia(38), renovAuto: false, reajuste: dia(38), responsavel: 1),
    ct(cliente: 3, servico: 'Escrita Fiscal', valor: 950, inicio: mes(-11, -22), fim: dia(38), renovAuto: false, indice: 'INPC', reajuste: dia(38), responsavel: 1),
    // reajuste em 20 dias
    ct(cliente: 4, servico: 'Contabilidade', valor: 2400, inicio: mes(-23, 20), fim: mes(13, 20), reajuste: dia(20), responsavel: 2),
    // em negociação (reajuste ignorado)
    ct(cliente: 5, servico: 'Contabilidade', valor: 1650, inicio: mes(-30), fim: dia(52), status: 'Em negociação', reajuste: dia(-5), responsavel: 1, eventos: [
      [dia(-9), "Situação alterada de 'Ativo' para 'Em negociação'"],
      [dia(-9), 'Cliente pediu desconto de 10% para renovar'],
    ]),
    // vencido com renovação automática (perigo: registre a renovação)
    ct(cliente: 6, servico: 'Contabilidade', valor: 6200, inicio: mes(-24, -3), fim: dia(-3), decimo: true, indice: 'IGP-M', reajuste: mes(9), responsavel: 0),
    ct(cliente: 6, servico: 'BPO Financeiro', valor: 3500, inicio: mes(-6), fim: mes(18), indice: 'Percentual fixo', reajuste: mes(6), responsavel: 1),
    // indeterminado
    ct(cliente: 7, servico: 'Contabilidade', valor: 1450, inicio: mes(-40), aviso: 30, reajuste: mes(4), responsavel: 2,
        obs: 'Prazo indeterminado: rescisão com 30 dias de aviso.'),
    ct(cliente: 8, servico: 'Consultoria', valor: 5200, inicio: mes(-2), fim: mes(10), renovAuto: false, aviso: 15, indice: 'Sem reajuste', responsavel: 0),
    // suspenso
    ct(cliente: 9, servico: 'Contabilidade', valor: 2100, inicio: mes(-18), fim: mes(6), status: 'Suspenso', reajuste: mes(6), responsavel: 1, eventos: [
      [mes(-1), "Situação alterada de 'Ativo' para 'Suspenso'"],
      [mes(-1), 'Suspenso por inadimplência (3 mensalidades fictícias em aberto)'],
    ]),
    // termina em 45 dias (aviso)
    ct(cliente: 10, servico: 'Contabilidade', valor: 3800, inicio: mes(-12, 45), fim: dia(45), aviso: 0, reajuste: dia(45), responsavel: 2),
    ct(cliente: 11, servico: 'Contabilidade', valor: 1200, inicio: mes(-15), fim: mes(9), indice: 'Salário mínimo', reajuste: mes(1, 17), responsavel: 2),
    ct(cliente: 12, servico: 'Escrita Fiscal', valor: 180, inicio: mes(-5), indice: 'Sem reajuste', venc: 5, responsavel: 1),
    ct(cliente: 13, servico: 'Imposto de Renda PF', valor: 120, inicio: mes(-7), fim: mes(5), renovAuto: false, aviso: 0, indice: 'Sem reajuste', venc: 20, responsavel: 2,
        obs: 'Valor parcelado da declaração anual (fictício).'),
    ct(cliente: 14, servico: 'Imposto de Renda PF', valor: 95, inicio: mes(-3), fim: mes(9), renovAuto: false, aviso: 0, indice: 'Sem reajuste', venc: 20, responsavel: 1),
    // encerrados
    ct(cliente: 15, servico: 'Contabilidade', valor: 7300, inicio: mes(-48), fim: mes(-2), status: 'Encerrado', indice: 'IGP-M', reajuste: mes(-2), responsavel: 0, eventos: [
      [mes(-2), 'Contrato encerrado em ${data(mes(-2))}: Encerramento da empresa cliente'],
    ]),
    ct(cliente: 7, servico: 'Departamento Pessoal', valor: 600, inicio: mes(-20), fim: mes(-5), status: 'Encerrado', reajuste: mes(-8), responsavel: 2, eventos: [
      [mes(-5), 'Contrato encerrado em ${data(mes(-5))}: Rescisão a pedido do cliente. DP passou a ser feito internamente'],
    ]),
    // iniciado neste mês
    ct(cliente: 4, servico: 'Abertura / Legalização', valor: 1500, inicio: dia(-6), fim: mes(3), renovAuto: false, aviso: 0, indice: 'Sem reajuste', responsavel: 1,
        objeto: 'Abertura de filial fictícia em Goiânia (contrato fictício).'),
  ];

  // ------------------------------------------------------------ registro de atividades
  final log = <Map<String, dynamic>>[
    for (final c in contratos) {'em': c['criadoEm'], 'usuario': c['criadoPor'], 'acao': 'Cadastrou contrato ${c['numero']}'},
    {'em': ts(dia(-1), '08:12:00'), 'usuario': 'Ana Ribeiro', 'acao': 'Entrou no sistema (demonstração)'},
  ]..sort((a, b) => '${a['em']}'.compareTo('${b['em']}'));

  return {
    'versao': 1,
    'demonstracao': true,
    'seq': {'clientes': clientes.length, 'contratos': contratos.length, 'usuarios': usuarios.length},
    'config': {
      'empresa': 'Contelb Contabilidade e Auditoria (demonstração)',
      'diasAlerta': 60,
      'diasReajuste': 30,
      'servicos': servicosPadrao,
    },
    'usuarios': usuarios,
    'clientes': clientes,
    'contratos': contratos,
    'log': log,
    'modulos': criarModulosExemplo(hoje),
  };
}

Map<String, dynamic> _usuario(int id, String nome, String login, String perfil, String ultimoAcesso,
        {required String criado, bool trocarSenha = false, bool ativo = true}) =>
    {
      'id': id,
      'nome': nome,
      'login': login,
      'email': '$login@contelb-demo.exemplo',
      'perfil': perfil,
      'ativo': ativo,
      // só demonstração: senha em texto, sem valor real
      'senha': senhaDemo,
      'trocarSenha': trocarSenha,
      'ultimoAcesso': ultimoAcesso,
      'criadoEm': criado,
    };
