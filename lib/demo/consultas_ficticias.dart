// AMBIENTE DE DEMONSTRAÇÃO: substitui as consultas da BrasilAPI (CNPJ) e do ViaCEP (CEP).
// Nada sai do aparelho: as respostas são inventadas a partir dos próprios números digitados,
// sempre as mesmas para o mesmo número.

class EmpresaFicticia {
  final String razaoSocial, nomeFantasia, cep, endereco, cidade, uf, email, telefone, regime, situacao;
  const EmpresaFicticia({
    required this.razaoSocial,
    required this.nomeFantasia,
    required this.cep,
    required this.endereco,
    required this.cidade,
    required this.uf,
    required this.email,
    required this.telefone,
    required this.regime,
    required this.situacao,
  });
}

class EnderecoFicticio {
  final String endereco, cidade, uf;
  const EnderecoFicticio(this.endereco, this.cidade, this.uf);
}

const _atraso = Duration(milliseconds: 600);

const _nomes = ['Aurora', 'Horizonte', 'Cerrado', 'Ipê', 'Planalto', 'Vértice', 'Prisma', 'Âncora', 'Bússola', 'Farol'];
const _ramos = [
  ('Comércio de Alimentos', 'Alimentos'),
  ('Serviços Médicos', 'Saúde'),
  ('Tecnologia', 'Tech'),
  ('Engenharia', 'Engenharia'),
  ('Transportes', 'Log'),
  ('Consultoria', 'Consultoria'),
  ('Educação', 'Educação'),
  ('Comércio Varejista', 'Varejo'),
];
const _regimes = ['Simples Nacional', 'Simples Nacional', 'Lucro Presumido', 'MEI', 'Lucro Real'];

/// Cidade e UF pela faixa do CEP (só as faixas mais comuns; o resto vira Brasília/DF).
(String, String) _cidadeDoCep(String cep) {
  final p = int.tryParse(cep.substring(0, 2)) ?? 70;
  if (p >= 70 && p <= 73) return ('Brasília', 'DF');
  if (p >= 74 && p <= 76) return ('Goiânia', 'GO');
  if (p <= 9) return ('São Paulo', 'SP');
  if (p >= 20 && p <= 28) return ('Rio de Janeiro', 'RJ');
  if (p >= 30 && p <= 39) return ('Belo Horizonte', 'MG');
  if (p >= 80 && p <= 87) return ('Curitiba', 'PR');
  return ('Brasília', 'DF');
}

Future<EnderecoFicticio?> consultarCepFicticio(String cep) async {
  await Future.delayed(_atraso);
  if (cep.length != 8) return null;
  final (cidade, uf) = _cidadeDoCep(cep);
  final n = int.parse(cep.substring(5));
  return EnderecoFicticio('Rua Simulada ${n % 90 + 1}, Bairro Demonstração', cidade, uf);
}

/// Sempre devolve uma empresa inventada para um CNPJ válido.
Future<EmpresaFicticia> consultarCnpjFicticio(String cnpj) async {
  await Future.delayed(_atraso);
  final semente = cnpj.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) % 1000003);
  final nome = _nomes[semente % _nomes.length];
  final ramo = _ramos[(semente ~/ 10) % _ramos.length];
  final regime = _regimes[(semente ~/ 100) % _regimes.length];
  final cep = '70${(semente % 900 + 100)}${(semente ~/ 7 % 900 + 100)}';
  final (cidade, uf) = _cidadeDoCep(cep);
  final slug = nome.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  return EmpresaFicticia(
    razaoSocial: '$nome ${ramo.$1} Ltda (fictícia)',
    nomeFantasia: '$nome ${ramo.$2}',
    cep: cep,
    endereco: 'Avenida Exemplo, ${semente % 900 + 10}, Sala ${semente % 40 + 101}',
    cidade: cidade,
    uf: uf,
    email: 'contato@$slug.exemplo',
    telefone: '6199${(semente % 900000 + 100000).toString().padLeft(6, '0')}0'.substring(0, 11),
    regime: regime,
    situacao: 'Ativa (simulada)',
  );
}
