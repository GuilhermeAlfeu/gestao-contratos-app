// AMBIENTE DE DEMONSTRAÇÃO: dados INVENTADOS dos módulos (pastas, assinaturas, documentos,
// cobrança, conciliação bancária, D&N Express…). Nada aqui corresponde a arquivos, bancos ou
// sistemas reais. As datas são relativas ao dia em que os dados são criados.

import '../core/util.dart';
import 'dados_exemplo.dart' show cnpjFicticio, cpfFicticio;

/// Empresas dos dados de exemplo (mesma ordem dos clientes fictícios).
const _emp = [
  'Alfa Alimentos', 'Beta Engenharia', 'Clínica Gama', 'Delta TI', 'Loja Épsilon', 'Zeta Log', 'Eta Bistrô', 'Teta Consultoria',
  'Farmácia Iota', 'Kapa Imóveis', 'Instituto Lambda', 'Mu Limpeza', 'João Exemplo', 'Maria Fictícia', 'Ômega Embalagens',
];

Map<String, List<Map<String, dynamic>>> criarModulosExemplo(DateTime hoje) {
  final h = isoDe(hoje);
  String dia(int n) => addDias(h, n);
  String mes(int n, [int d = 0]) => addDias(addMeses(h, n), d);
  String ts(String iso, [String hora = '10:15:00']) => '$iso $hora';
  const quem = ['Ana Ribeiro', 'Bruno Carvalho', 'Carla Mendes'];

  /// Cria registros com id, autor e histórico.
  List<Map<String, dynamic>> lista(List<Map<String, dynamic>> itens, String Function(Map<String, dynamic>) criadoEm) {
    var id = 0;
    return [
      for (final x in itens)
        () {
          id++;
          final em = criadoEm(x);
          final por = quem[id % 2];
          final eventos = (x.remove('_eventos') as List?) ?? const [];
          final hist = <Map<String, dynamic>>[
            {'em': em, 'por': por, 'texto': x.remove('_criado') ?? 'Registro criado'},
            for (final e in eventos.cast<List>()) {'em': ts('${e[0]}', '16:05:00'), 'por': por, 'texto': '${e[1]}'},
          ];
          return <String, dynamic>{
            'id': id,
            ...x,
            'historico': hist,
            'criadoEm': em,
            'criadoPor': por,
            'atualizadoEm': hist.last['em'],
            'atualizadoPor': por,
          };
        }(),
    ];
  }

  // ------------------------------------------------------------ PASTAS (arquivos simulados)
  final arquivos = <Map<String, dynamic>>[];
  void arq(String nome, String pasta, String empresa, String data, String classificacao, {String local = 'Ativos', int kb = 0, String motivo = ''}) => arquivos.add({
        'nome': nome,
        'pasta': pasta,
        'empresa': empresa,
        'dataArquivo': data,
        'tamanhoKb': kb == 0 ? 180 + (nome.length * 37) % 900 : kb,
        'classificacao': classificacao,
        'local': local,
        'motivo': motivo,
        '_criado': 'Arquivo encontrado na análise (simulada)',
      });
  for (var i = 0; i < 12; i++) {
    final grupo = i < 6 ? 'Clientes A-F' : 'Clientes G-M';
    arq('Contrato ${_emp[i]} ${hoje.year - 1 - i % 4}.pdf', grupo, _emp[i], mes(-14 - i * 3), 'Nossa', motivo: 'CNPJ do contratante lido no documento (100%)');
  }
  arq('Contrato João Exemplo 2023.pdf', 'Pessoas Físicas', 'João Exemplo', mes(-30), 'Nossa', motivo: 'CPF do contratante lido no documento');
  arq('Contrato Maria Fictícia.pdf', 'Pessoas Físicas', 'Maria Fictícia', mes(-6), 'Nossa', motivo: 'Nome do contratante no documento (92%)');
  arq('Contrato Ômega Embalagens 2019.pdf', 'Clientes M-Z', 'Ômega Embalagens', mes(-60), 'Encerrada no Contask', motivo: 'Empresa BAIXADA no Contask (simulado)');
  arq('Aditivo Ômega 2021.pdf', 'Clientes M-Z', 'Ômega Embalagens', mes(-40), 'Encerrada no Contask', motivo: 'Empresa BAIXADA no Contask (simulado)');
  arq('Contrato Sigma Comércio 2017.pdf', 'Clientes M-Z', 'Sigma Comércio', mes(-90), 'Não é nossa', motivo: 'Empresa não existe na carteira (simulado)');
  arq('Digitalização 0034.pdf', 'Clientes M-Z', '', mes(-22), 'Revisar', motivo: 'Documento sem texto legível; identificar manualmente');
  arq('Contrato assinado - cópia.pdf', 'Clientes A-F', 'Delta TI?', mes(-11), 'Revisar', motivo: 'Nome parecido com Delta TI (68%)');
  arq('Modelo contrato contábil 2021.docx', 'Modelos', '', mes(-55), 'Modelo', motivo: 'Arquivo de modelo');
  arq('Modelo locação endereço fiscal.docx', 'Modelos', '', mes(-48), 'Modelo', motivo: 'Arquivo de modelo');
  arq('Contrato Loja Épsilon 2018.pdf', 'Clientes A-F', 'Loja Épsilon', mes(-80), 'Restaurar', local: 'Encerrados', motivo: 'Está em Encerrados, mas a empresa voltou a ser ATIVA');
  arq('Contrato Rho Tech 2020.pdf', 'Clientes M-Z', 'Rho Tech', mes(-70), 'Encerrada no Contask', local: 'Encerrados', motivo: 'Já movido para Encerrados');

  final movimentacoes = <Map<String, dynamic>>[
    {'acao': 'Encerrar', 'arquivo': 'Contrato Rho Tech 2020.pdf', 'arquivoId': arquivos.length, 'empresa': 'Rho Tech', 'de': 'Ativos/Clientes M-Z', 'para': 'Encerrados/Clientes M-Z', 'situacao': 'Concluída', '_criado': 'Arquivo movido para Contratos Encerrados'},
    {'acao': 'Encerrar', 'arquivo': 'Contrato Loja Épsilon 2018.pdf', 'arquivoId': arquivos.length - 1, 'empresa': 'Loja Épsilon', 'de': 'Ativos/Clientes A-F', 'para': 'Encerrados/Clientes A-F', 'situacao': 'Concluída', '_criado': 'Arquivo movido para Contratos Encerrados'},
  ];

  // ------------------------------------------------------------ EMPRESAS (carteira simulada do Contask)
  const statusEmp = ['ATIVA', 'ATIVA', 'ATIVA', 'ATIVA', 'SUSPENSA', 'ATIVA', 'ATIVA', 'ATIVA', 'SUSPENSA', 'ATIVA', 'ATIVA', 'ATIVA', 'ATIVA', 'ATIVA', 'BAIXADA'];
  final empresas = <Map<String, dynamic>>[
    for (var i = 0; i < _emp.length; i++)
      {
        'codigo': '${1001 + i}',
        'nome': _emp[i],
        'documento': i == 12 || i == 13 ? cpfFicticio('9000000${i + 1}') : cnpjFicticio('9000${(i + 1).toString().padLeft(4, '0')}0001'),
        'situacao': statusEmp[i],
        'responsavel': quem[i % 3],
        'encerradaEm': statusEmp[i] == 'BAIXADA' ? mes(-2) : '',
        'contratosNaPasta': i == 14 ? 2 : 1,
      },
    {'codigo': '1016', 'nome': 'Sigma Serviços', 'documento': cnpjFicticio('900000160001'), 'situacao': 'DISTRATO', 'responsavel': quem[0], 'encerradaEm': mes(-9), 'contratosNaPasta': 0},
    {'codigo': '1017', 'nome': 'Pi Agronegócios', 'documento': cnpjFicticio('900000170001'), 'situacao': 'ATIVA', 'responsavel': quem[1], 'encerradaEm': '', 'contratosNaPasta': 0},
    {'codigo': '1018', 'nome': 'Rho Tech', 'documento': cnpjFicticio('900000180001'), 'situacao': 'BAIXADA', 'responsavel': quem[2], 'encerradaEm': mes(-14), 'contratosNaPasta': 1},
  ];

  // ------------------------------------------------------------ ASSINATURAS (Autentique simulado)
  final assinaturas = <Map<String, dynamic>>[
    {'documento': 'Contrato Delta TI - Abertura de filial.pdf', 'empresa': 'Delta TI', 'situacao': 'Assinado', 'enviadoEm': dia(-6), 'assinadoEm': dia(-5), 'signatarios': 'Lucas Delta ✔ · Contelb ✔', 'naPasta': false},
    {'documento': 'Contrato Teta Consultoria.pdf', 'empresa': 'Teta Consultoria', 'situacao': 'Assinado', 'enviadoEm': mes(-2), 'assinadoEm': mes(-2, 3), 'signatarios': 'Otávio Teta ✔ · Contelb ✔', 'naPasta': true},
    {'documento': 'Termo aditivo Alfa Alimentos.pdf', 'empresa': 'Alfa Alimentos', 'situacao': 'Parcial', 'enviadoEm': dia(-4), 'assinadoEm': '', 'signatarios': 'Contelb ✔ · Marcos Alfa ⏳', 'naPasta': false},
    {'documento': 'Contrato Zeta Log - BPO.pdf', 'empresa': 'Zeta Log', 'situacao': 'Aguardando', 'enviadoEm': dia(-2), 'assinadoEm': '', 'signatarios': 'Rogério Zeta ⏳ · Contelb ⏳', 'naPasta': false},
    {'documento': 'Proposta Pi Agronegócios.pdf', 'empresa': 'Pi Agronegócios', 'situacao': 'Aguardando', 'enviadoEm': dia(-9), 'assinadoEm': '', 'signatarios': 'Responsável Pi ⏳', 'naPasta': false},
    {'documento': 'Distrato Ômega Embalagens.pdf', 'empresa': 'Ômega Embalagens', 'situacao': 'Assinado', 'enviadoEm': mes(-2, -5), 'assinadoEm': mes(-2, -3), 'signatarios': 'Sérgio Ômega ✔ · Contelb ✔', 'naPasta': true},
    {'documento': 'Contrato Sigma Serviços.pdf', 'empresa': 'Sigma Serviços', 'situacao': 'Recusado', 'enviadoEm': mes(-10), 'assinadoEm': '', 'signatarios': 'Sigma ✖ (recusou)', 'naPasta': false},
    {'documento': 'Contrato Kapa Imóveis.pdf', 'empresa': 'Kapa Imóveis', 'situacao': 'Assinado', 'enviadoEm': mes(-12, 40), 'assinadoEm': mes(-12, 41), 'signatarios': 'Henrique Kapa ✔ · Contelb ✔', 'naPasta': false},
  ];

  // ------------------------------------------------------------ AGENDA
  final agenda = <Map<String, dynamic>>[
    for (var i = 0; i < 10; i++)
      {
        'nome': const ['Marcos Alfa', 'Paula Beta', 'Dr. Renato Gama', 'Lucas Delta', 'Fernanda Épsilon', 'Rogério Zeta', 'Juliana Eta', 'Otávio Teta', 'Beatriz Iota', 'Henrique Kapa'][i],
        'empresa': _emp[i],
        'email': 'contato${i + 1}@pessoa.exemplo',
        'telefone': '619900${(i + 1).toString().padLeft(2, '0')}${(i + 1).toString().padLeft(2, '0')}0',
        'endereco': 'Rua Fictícia ${(i + 1) * 11}, Brasília/DF',
        'origem': i < 7 ? 'Gestão' : 'Manual',
      },
    {'nome': 'Paulo Motorista', 'empresa': 'D&N Express', 'email': 'paulo@dn.exemplo', 'telefone': '61990009001', 'endereco': 'Gama/DF', 'origem': 'D&N'},
  ];

  // ------------------------------------------------------------ DOCUMENTOS
  final antigos = <Map<String, dynamic>>[
    for (var i = 0; i < 9; i++)
      {
        'arquivo': 'Contrato ${_emp[i]} ${hoje.year - 6 + i % 4}.pdf',
        'empresa': _emp[i],
        'dataArquivo': mes(-80 + i * 7),
        'situacao': i == 3 || i == 7 ? 'Já tem contrato novo' : 'Sem contrato novo',
      },
  ];
  final novos = <Map<String, dynamic>>[
    {'empresa': 'Delta TI', 'modelo': 'Contrato contábil', 'arquivo': 'Contrato Delta TI ${hoje.year}.docx', 'valor': 2400.0, 'substituiu': 'Contrato Delta TI ${hoje.year - 3}.pdf', 'situacao': 'Assinado', '_criado': 'Contrato gerado no modelo novo (simulado)'},
    {'empresa': 'Teta Consultoria', 'modelo': 'Contrato contábil', 'arquivo': 'Contrato Teta Consultoria ${hoje.year}.docx', 'valor': 5200.0, 'substituiu': 'Contrato Teta Consultoria ${hoje.year - 5}.pdf', 'situacao': 'Assinado', '_criado': 'Contrato gerado no modelo novo (simulado)'},
    {'empresa': 'Instituto Lambda', 'modelo': 'Locação de endereço fiscal', 'arquivo': 'Locação Instituto Lambda.docx', 'valor': 350.0, 'substituiu': '', 'situacao': 'Gerado', '_criado': 'Contrato gerado no modelo novo (simulado)'},
  ];
  final aditivos = <Map<String, dynamic>>[
    for (var i = 0; i < 6; i++)
      {
        'empresa': _emp[i],
        'contratoAntigo': 'Contrato ${_emp[i]} ${hoje.year - 6 + i % 4}.pdf',
        'dataContrato': mes(-80 + i * 7),
        'situacao': const ['Assinado', 'Gerado', 'Pendente', 'Pendente', 'Pendente', 'Gerado'][i],
        'arquivo': i == 0 || i == 1 || i == 5 ? 'Termo aditivo ${_emp[i]}.docx' : '',
      },
  ];
  final cobrancas = <Map<String, dynamic>>[
    {'empresa': 'Farmácia Iota', 'debito': 6300.0, 'mesesAtraso': 3, 'situacao': '2. Suspensão', 'dataCobranca': mes(-1, -10), 'dataSuspensao': mes(-1), 'dataNotificacao': '', 'dataAcordo': '', 'parcelas': 0,
      '_eventos': [[mes(-1), 'Notificação de suspensão emitida (simulada)']], '_criado': 'Cobrança emitida (simulada)'},
    {'empresa': 'Loja Épsilon', 'debito': 1650.0, 'mesesAtraso': 1, 'situacao': '1. Cobrança', 'dataCobranca': dia(-8), 'dataSuspensao': '', 'dataNotificacao': '', 'dataAcordo': '', 'parcelas': 0, '_criado': 'Cobrança emitida (simulada)'},
    {'empresa': 'Mu Limpeza', 'debito': 540.0, 'mesesAtraso': 3, 'situacao': '3. Notificação extrajudicial', 'dataCobranca': mes(-3), 'dataSuspensao': mes(-2), 'dataNotificacao': dia(-20), 'dataAcordo': '', 'parcelas': 0,
      '_eventos': [[mes(-2), 'Notificação de suspensão emitida (simulada)'], [dia(-20), 'Notificação extrajudicial emitida (simulada), prazo de 15 dias']], '_criado': 'Cobrança emitida (simulada)'},
    {'empresa': 'Eta Bistrô', 'debito': 2900.0, 'mesesAtraso': 2, 'situacao': '4. Termo de acordo', 'dataCobranca': mes(-4), 'dataSuspensao': mes(-3), 'dataNotificacao': mes(-2), 'dataAcordo': mes(-1), 'parcelas': 4,
      '_eventos': [[mes(-1), 'Termo de acordo assinado (simulado): 4 parcelas de R\$ 725,00']], '_criado': 'Cobrança emitida (simulada)'},
    {'empresa': 'Zeta Log', 'debito': 0.0, 'mesesAtraso': 0, 'situacao': 'Quitado', 'dataCobranca': mes(-5), 'dataSuspensao': '', 'dataNotificacao': '', 'dataAcordo': '', 'parcelas': 0,
      '_eventos': [[mes(-5, 6), 'Pagamento registrado: débito quitado (simulado)']], '_criado': 'Cobrança emitida (simulada)'},
  ];
  final rescisoes = <Map<String, dynamic>>[
    {'empresa': 'Ômega Embalagens', 'tipo': 'Distrato', 'dataNotificacao': mes(-3), 'dataEncerramento': mes(-2), 'motivo': 'Encerramento da empresa cliente', 'situacao': 'Com distrato'},
    {'empresa': 'Eta Bistrô', 'tipo': 'Notificação de rescisão', 'dataNotificacao': mes(-6), 'dataEncerramento': mes(-5), 'motivo': 'DP passou a ser feito internamente', 'situacao': 'Encerrado sem distrato'},
    {'empresa': 'Farmácia Iota', 'tipo': 'Notificação de rescisão', 'dataNotificacao': dia(-10), 'dataEncerramento': dia(20), 'motivo': 'Inadimplência', 'situacao': 'Em aviso prévio'},
  ];
  final propostas = <Map<String, dynamic>>[
    {'numero': 'P-${hoje.year}-001', 'tipo': 'Auditoria', 'empresa': 'Beta Engenharia', 'valor': 15000.0, 'validade': mes(-3), 'situacao': 'Aceita'},
    {'numero': 'P-${hoje.year}-002', 'tipo': 'Lucro Presumido mensal', 'empresa': 'Pi Agronegócios', 'valor': 3900.0, 'validade': dia(12), 'situacao': 'Enviada'},
    {'numero': 'P-${hoje.year}-003', 'tipo': 'Simples Nacional mensal', 'empresa': 'Padaria Exemplo (prospect)', 'valor': 980.0, 'validade': dia(25), 'situacao': 'Emitida'},
    {'numero': 'P-${hoje.year}-004', 'tipo': 'Diagnóstico Fiscal', 'empresa': 'Sigma Serviços', 'valor': 4500.0, 'validade': mes(-1), 'situacao': 'Recusada'},
  ];

  // ------------------------------------------------------------ CONCILIAÇÃO BANCÁRIA (lançamentos simulados)
  const historicos = [
    ('Recebimento honorários Alfa Alimentos', 4725.0), ('Recebimento honorários Beta Engenharia', 9800.0), ('Pagamento aluguel sala', -3200.0),
    ('Recebimento honorários Delta TI', 2400.0), ('Tarifa bancária', -42.9), ('Pagamento energia elétrica', -611.35), ('Recebimento honorários Teta', 5200.0),
    ('Pagamento software contábil', -1290.0), ('Recebimento honorários Kapa Imóveis', 3800.0), ('Pagamento internet', -249.9), ('Recebimento honorários Zeta Log', 6200.0),
  ];
  final razao = <Map<String, dynamic>>[], extrato = <Map<String, dynamic>>[];
  for (var i = 0; i < historicos.length; i++) {
    final (txt, v) = historicos[i];
    final d = dia(-25 + i * 2);
    razao.add({'data': d, 'descricao': txt, 'valor': v, 'conciliadoCom': 0, 'situacao': 'Pendente'});
    // o banco às vezes compensa 1–2 dias depois; dois lançamentos só existem de um lado
    if (i != 6) extrato.add({'data': addDias(d, i % 3), 'descricao': txt.toUpperCase().replaceAll('RECEBIMENTO HONORÁRIOS', 'PIX RECEBIDO').replaceAll('PAGAMENTO', 'PAG'), 'valor': v, 'conciliadoCom': 0, 'situacao': 'Pendente'});
  }
  razao.add({'data': dia(-3), 'descricao': 'Recebimento honorários Instituto Lambda', 'valor': 1200.0, 'conciliadoCom': 0, 'situacao': 'Pendente'});
  extrato.add({'data': dia(-4), 'descricao': 'DEPÓSITO NÃO IDENTIFICADO', 'valor': 350.0, 'conciliadoCom': 0, 'situacao': 'Pendente'});

  // ------------------------------------------------------------ D&N EXPRESS (frota simulada)
  const mot = [('Paulo Motorista', 'Fiorino', 'TST1A11'), ('Rita Entregas', 'Saveiro', 'TST2B22'), ('Caio Rotas', 'Moto CG 160', 'TST3C33'), ('Lia Logística', 'HR', 'TST4D44')];
  final motoristas = <Map<String, dynamic>>[
    for (var i = 0; i < mot.length; i++)
      {'nome': mot[i].$1, 'documento': cpfFicticio('91000000${i + 1}'), 'telefone': '6199000900${i + 1}', 'veiculo': mot[i].$2, 'placa': mot[i].$3, 'pix': 'chave-pix-ficticia-${i + 1}', 'situacao': i == 3 ? 'Afastado' : 'Ativo'},
  ];
  final abastecimentos = <Map<String, dynamic>>[
    for (var i = 0; i < 10; i++)
      {'data': dia(-20 + i * 2), 'motorista': mot[i % 3].$1, 'placa': mot[i % 3].$3, 'litros': 20.0 + i * 3, 'valor': (20.0 + i * 3) * 6.19, 'posto': i.isEven ? 'Posto Exemplo Norte' : 'Posto Fictício Sul', 'situacao': i < 7 ? 'Aprovado' : 'Lançado'},
  ];
  final ocorrencias = <Map<String, dynamic>>[
    {'data': dia(-12), 'motorista': 'Rita Entregas', 'tipo': 'Avaria', 'descricao': 'Retrovisor quebrado na manobra (simulado)', 'desconto': 180.0, 'situacao': 'Descontada'},
    {'data': dia(-5), 'motorista': 'Caio Rotas', 'tipo': 'Atraso', 'descricao': 'Entrega fora da janela combinada', 'desconto': 0.0, 'situacao': 'Aberta'},
    {'data': dia(-2), 'motorista': 'Paulo Motorista', 'tipo': 'Multa', 'descricao': 'Estacionamento proibido (multa fictícia)', 'desconto': 195.23, 'situacao': 'Aberta'},
  ];
  String quinzena(int q) {
    final d = dataDe(mes(q ~/ 2 - 1))!;
    const meses = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];
    return '${q.isEven ? '1ª' : '2ª'} quinzena de ${meses[d.month - 1]}/${d.year}';
  }

  final fechamentos = <Map<String, dynamic>>[
    for (var q = 0; q < 3; q++)
      for (var m = 0; m < 3; m++)
        {
          'periodo': quinzena(q),
          'motorista': mot[m].$1,
          'entregas': 80 + q * 7 + m * 11,
          'valorBruto': (80 + q * 7 + m * 11) * 9.5,
          'descontos': q == 2 && m == 1 ? 180.0 : 0.0,
          'liquido': (80 + q * 7 + m * 11) * 9.5 - (q == 2 && m == 1 ? 180.0 : 0.0),
          'situacao': q == 0 ? 'Pago' : (q == 1 ? 'Fechado' : 'Aberto'),
          'pagoEm': q == 0 ? mes(-1, 5) : '',
        },
  ];
  final notas = <Map<String, dynamic>>[
    for (var m = 0; m < 3; m++) {'numero': 'NF ${2100 + m}', 'motorista': mot[m].$1, 'competencia': quinzena(0), 'valor': (80 + m * 11) * 9.5, 'situacao': 'Recebida'},
    {'numero': '—', 'motorista': mot[0].$1, 'competencia': quinzena(1), 'valor': 87 * 9.5, 'situacao': 'Pendente'},
  ];
  final suporte = <Map<String, dynamic>>[
    {'numero': 101, 'assunto': 'Não consigo ver meu demonstrativo', 'de': 'Paulo Motorista', 'mensagem': 'Quando abro o fechamento aparece em branco.', 'situacao': 'Aberto'},
    {'numero': 102, 'assunto': 'Abastecimento lançado em dobro', 'de': 'Rita Entregas', 'mensagem': 'O abastecimento do dia aparece duas vezes.', 'situacao': 'Respondido',
      '_eventos': [[dia(-1), 'Resposta: verificamos e removemos o lançamento duplicado.']]},
    {'numero': 103, 'assunto': 'Troca da chave Pix', 'de': 'Caio Rotas', 'mensagem': 'Quero trocar a chave Pix para o celular.', 'situacao': 'Resolvido',
      '_eventos': [[dia(-6), 'Resposta: chave alterada (simulado).'], [dia(-6), "Situação alterada de 'Respondido' para 'Resolvido'"]]},
  ];

  String criado(Map<String, dynamic> x, String campo, [String hora = '10:15:00']) {
    final d = '${x[campo] ?? ''}';
    return ts(d.length >= 10 ? d : h, hora);
  }

  return {
    'arquivos': lista(arquivos, (x) => criado(x, 'dataArquivo')),
    'movimentacoes': lista(movimentacoes, (_) => ts(mes(-3))),
    'empresas': lista(empresas, (_) => ts(mes(-24))),
    'assinaturas': lista(assinaturas, (x) => criado(x, 'enviadoEm')),
    'agenda': lista(agenda, (_) => ts(mes(-12))),
    'contratos_antigos': lista(antigos, (x) => criado(x, 'dataArquivo')),
    'contratos_novos': lista(novos, (_) => ts(mes(-2))),
    'aditivos': lista(aditivos, (_) => ts(mes(-4))),
    'cobrancas': lista(cobrancas, (x) => criado(x, 'dataCobranca')),
    'rescisoes': lista(rescisoes, (x) => criado(x, 'dataNotificacao')),
    'propostas': lista(propostas, (_) => ts(mes(-2))),
    'razao': lista(razao, (x) => criado(x, 'data')),
    'extrato': lista(extrato, (x) => criado(x, 'data')),
    'dn_motoristas': lista(motoristas, (_) => ts(mes(-10))),
    'dn_abastecimentos': lista(abastecimentos, (x) => criado(x, 'data')),
    'dn_ocorrencias': lista(ocorrencias, (x) => criado(x, 'data')),
    'dn_fechamentos': lista(fechamentos, (_) => ts(mes(-1))),
    'dn_notas': lista(notas, (_) => ts(mes(-1))),
    'suporte': lista(suporte, (_) => ts(dia(-7))),
  };
}
