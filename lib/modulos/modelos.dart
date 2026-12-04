// Modelos de Contrato (simulado): preenche um modelo de texto e mostra a prévia.
// Nenhum arquivo .docx/.pdf é criado: o texto gerado fica salvo em "Contratos Novos".

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/util.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';
import 'modulo.dart';

class ModeloContrato {
  final String nome, descricao, texto;
  final List<(String, String)> campos; // (código, rótulo)
  const ModeloContrato(this.nome, this.descricao, this.campos, this.texto);
}

const _cabecalho = '(DOCUMENTO FICTÍCIO — AMBIENTE DE DEMONSTRAÇÃO, SEM VALOR LEGAL)';

const modelosContrato = [
  ModeloContrato(
    'Contrato contábil',
    'Prestação de serviços contábeis, com honorários mensais, reajuste anual e aviso prévio.',
    [('RAZAO_SOCIAL', 'Razão social / nome'), ('DOCUMENTO', 'CNPJ / CPF'), ('ENDERECO', 'Endereço'), ('SERVICOS', 'Serviços'), ('VALOR', 'Honorários mensais (R\$)'),
      ('DIA_VENCIMENTO', 'Dia do vencimento'), ('INDICE', 'Índice de reajuste'), ('INICIO', 'Início (dd/mm/aaaa)'), ('PRAZO', 'Prazo (meses)'), ('AVISO', 'Aviso prévio (dias)')],
    'CONTRATO DE PRESTAÇÃO DE SERVIÇOS CONTÁBEIS\n$_cabecalho\n\n'
        'CONTRATANTE: {{RAZAO_SOCIAL}}, inscrita sob o nº {{DOCUMENTO}}, com endereço em {{ENDERECO}}.\n'
        'CONTRATADA: CONTELB CONTABILIDADE E AUDITORIA (dados fictícios de demonstração).\n\n'
        'CLÁUSULA 1ª – DO OBJETO: a CONTRATADA prestará à CONTRATANTE os serviços de {{SERVICOS}}.\n\n'
        'CLÁUSULA 2ª – DOS HONORÁRIOS: R\$ {{VALOR}} ({{VALOR_EXTENSO}}) por mês, com vencimento todo dia {{DIA_VENCIMENTO}}.\n\n'
        'CLÁUSULA 3ª – DO REAJUSTE: os honorários serão reajustados a cada 12 meses pelo índice {{INDICE}}.\n\n'
        'CLÁUSULA 4ª – DA VIGÊNCIA: este contrato vigora a partir de {{INICIO}}, pelo prazo de {{PRAZO}} meses, renovando-se automaticamente.\n\n'
        'CLÁUSULA 5ª – DA RESCISÃO: qualquer das partes poderá rescindir este contrato mediante aviso prévio de {{AVISO}} dias.\n\n'
        'Brasília/DF, {{DATA_EXTENSO}}.\n\n'
        '______________________________          ______________________________\n'
        'CONTRATANTE                                         CONTRATADA',
  ),
  ModeloContrato(
    'Locação de endereço fiscal',
    'Cessão de endereço fiscal e de correspondência, com valor mensal fixo.',
    [('RAZAO_SOCIAL', 'Razão social / nome'), ('DOCUMENTO', 'CNPJ / CPF'), ('ENDERECO_FISCAL', 'Endereço fiscal cedido'), ('VALOR', 'Valor mensal (R\$)'),
      ('DIA_VENCIMENTO', 'Dia do vencimento'), ('INICIO', 'Início (dd/mm/aaaa)'), ('PRAZO', 'Prazo (meses)')],
    'CONTRATO DE LOCAÇÃO DE ENDEREÇO FISCAL\n$_cabecalho\n\n'
        'LOCATÁRIA: {{RAZAO_SOCIAL}}, inscrita sob o nº {{DOCUMENTO}}.\n'
        'LOCADORA: CONTELB CONTABILIDADE E AUDITORIA (dados fictícios de demonstração).\n\n'
        'CLÁUSULA 1ª – DO OBJETO: cessão do endereço {{ENDERECO_FISCAL}} para fins fiscais e recebimento de correspondências.\n\n'
        'CLÁUSULA 2ª – DO VALOR: R\$ {{VALOR}} ({{VALOR_EXTENSO}}) por mês, com vencimento todo dia {{DIA_VENCIMENTO}}.\n\n'
        'CLÁUSULA 3ª – DO PRAZO: {{PRAZO}} meses a partir de {{INICIO}}.\n\n'
        'Brasília/DF, {{DATA_EXTENSO}}.\n\n'
        '______________________________          ______________________________\n'
        'LOCATÁRIA                                           LOCADORA',
  ),
];

// ---------------------------------------------------------------- valor por extenso
const _un = ['', 'um', 'dois', 'três', 'quatro', 'cinco', 'seis', 'sete', 'oito', 'nove', 'dez', 'onze', 'doze', 'treze', 'quatorze', 'quinze', 'dezesseis', 'dezessete', 'dezoito', 'dezenove'];
const _dez = ['', '', 'vinte', 'trinta', 'quarenta', 'cinquenta', 'sessenta', 'setenta', 'oitenta', 'noventa'];
const _cen = ['', 'cento', 'duzentos', 'trezentos', 'quatrocentos', 'quinhentos', 'seiscentos', 'setecentos', 'oitocentos', 'novecentos'];

String _ate999(int n) {
  if (n == 0) return '';
  if (n == 100) return 'cem';
  final p = <String>[];
  if (n >= 100) p.add(_cen[n ~/ 100]);
  final r = n % 100;
  if (r > 0 && r < 20) {
    p.add(_un[r]);
  } else if (r >= 20) {
    p.add(_dez[r ~/ 10]);
    if (r % 10 > 0) p.add(_un[r % 10]);
  }
  return p.join(' e ');
}

String _inteiroPorExtenso(int n) {
  if (n == 0) return 'zero';
  final milhoes = n ~/ 1000000, milhares = (n % 1000000) ~/ 1000, resto = n % 1000;
  final p = <String>[];
  if (milhoes > 0) p.add('${_ate999(milhoes)} ${milhoes == 1 ? 'milhão' : 'milhões'}');
  if (milhares > 0) p.add(milhares == 1 ? 'mil' : '${_ate999(milhares)} mil');
  if (resto > 0) p.add(_ate999(resto));
  if (p.length == 1) return p.first;
  final ultimo = p.removeLast();
  return '${p.join(', ')}${resto > 0 && (resto < 100 || resto % 100 == 0) ? ' e ' : ', '}$ultimo';
}

String valorPorExtenso(double v) {
  final reais = v.floor(), cent = ((v - reais) * 100).round();
  final partes = <String>[];
  if (reais > 0) partes.add('${_inteiroPorExtenso(reais)} ${reais == 1 ? 'real' : (reais % 1000000 == 0 ? 'de reais' : 'reais')}');
  if (cent > 0) partes.add('${_inteiroPorExtenso(cent)} ${cent == 1 ? 'centavo' : 'centavos'}');
  return partes.isEmpty ? 'zero reais' : partes.join(' e ');
}

String dataPorExtenso(DateTime d) {
  const meses = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];
  return '${d.day} de ${meses[d.month - 1]} de ${d.year}';
}

// ================================================================ telas
class TelaModelos extends StatelessWidget {
  const TelaModelos({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Modelos de Contrato')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Gere contratos novos a partir dos modelos. A prévia mostra o texto final; o resultado fica em "Contratos Novos". Nenhum arquivo é criado.',
              style: TextStyle(color: Cores.texto3, height: 1.4)),
          const SizedBox(height: 12),
          for (final mod in modelosContrato)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.description_outlined, color: Cores.azul),
                    const SizedBox(width: 10),
                    Expanded(child: Text(mod.nome, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                  ]),
                  const SizedBox(height: 6),
                  Text(mod.descricao, style: const TextStyle(color: Cores.texto2)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (podeEditarDados)
                      FilledButton.icon(onPressed: () => abrirGerador(context, mod), icon: const Icon(Icons.edit_document, size: 18), label: const Text('Gerar contrato')),
                    OutlinedButton.icon(onPressed: () => _verModelo(context, mod), icon: const Icon(Icons.visibility_outlined, size: 18), label: const Text('Ver modelo')),
                  ]),
                ]),
              ),
            ),
        ]),
      );

  void _verModelo(BuildContext context, ModeloContrato m) => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(m.nome),
          content: SingleChildScrollView(child: Text(m.texto, style: const TextStyle(fontSize: 13, height: 1.45))),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Fechar'))],
        ),
      );
}

/// Abre o gerador. [aoGerar] recebe o registro criado em "Contratos Novos".
Future<void> abrirGerador(BuildContext context, ModeloContrato modelo, {String empresa = '', String substitui = '', double valor = 0, Future<void> Function(Map<String, dynamic>)? aoGerar}) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => TelaGerador(modelo, empresa: empresa, substitui: substitui, valor: valor, aoGerar: aoGerar)));

class TelaGerador extends StatefulWidget {
  final ModeloContrato modelo;
  final String empresa, substitui;
  final double valor;
  final Future<void> Function(Map<String, dynamic>)? aoGerar;
  const TelaGerador(this.modelo, {super.key, this.empresa = '', this.substitui = '', this.valor = 0, this.aoGerar});
  @override
  State<TelaGerador> createState() => _TelaGeradorState();
}

class _TelaGeradorState extends State<TelaGerador> {
  final _c = <String, TextEditingController>{};
  Cliente? _cliente;
  bool _cadastrarContrato = true, _salvando = false;

  @override
  void initState() {
    super.initState();
    for (final (cod, _) in widget.modelo.campos) {
      _c[cod] = TextEditingController()..addListener(() => setState(() {}));
    }
    _c['SERVICOS']?.text = 'contabilidade, escrita fiscal e departamento pessoal';
    _c['DIA_VENCIMENTO']?.text = '10';
    _c['INDICE']?.text = 'IPCA';
    _c['INICIO']?.text = data(hojeIso());
    _c['PRAZO']?.text = '12';
    _c['AVISO']?.text = '30';
    _c['ENDERECO_FISCAL']?.text = 'Endereço fiscal simulado, Sala 101, Brasília/DF';
    if (widget.valor > 0) _c['VALOR']?.text = numBR(widget.valor);
    if (widget.empresa.isNotEmpty) _escolher(widget.empresa);
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _escolher(String nome) {
    Cliente? cl;
    for (final c in app.dados!.clientes) {
      if (c.nomeFantasia == nome || c.razaoSocial == nome) cl = c;
    }
    _cliente = cl;
    _c['RAZAO_SOCIAL']!.text = cl?.razaoSocial ?? nome;
    if (cl != null) {
      _c['DOCUMENTO']!.text = fmtDoc(cl.documento);
      _c['ENDERECO']?.text = [cl.endereco, cl.cidade, cl.uf].where((e) => e.isNotEmpty).join(', ');
      final ativos = app.contratosDoCliente(cl.id).where((c) => c.vigente).toList();
      if (_c['VALOR']!.text.isEmpty && ativos.isNotEmpty) _c['VALOR']!.text = numBR(ativos.first.valorMensal);
    }
  }

  Map<String, String> get _valores {
    final v = {for (final e in _c.entries) e.key: e.value.text.trim()};
    final n = lerMoeda(v['VALOR'] ?? '');
    v['VALOR'] = n > 0 ? numBR(n) : '';
    v['VALOR_EXTENSO'] = n > 0 ? valorPorExtenso(n) : '';
    v['DATA_EXTENSO'] = dataPorExtenso(hoje());
    return v;
  }

  List<String> get _faltando => [
        for (final (cod, rot) in widget.modelo.campos)
          if ((_valores[cod] ?? '').isEmpty) rot,
      ];

  String get _texto {
    final v = _valores;
    return widget.modelo.texto.replaceAllMapped(RegExp(r'\{\{(\w+)\}\}'), (m) => (v[m[1]] ?? '').isEmpty ? '[${m[1]}]' : v[m[1]]!);
  }

  /// Prévia: preenchidos em azul, faltando em amarelo.
  List<InlineSpan> get _previa {
    final v = _valores, spans = <InlineSpan>[];
    var i = 0;
    for (final m in RegExp(r'\{\{(\w+)\}\}').allMatches(widget.modelo.texto)) {
      spans.add(TextSpan(text: widget.modelo.texto.substring(i, m.start)));
      final x = v[m[1]] ?? '';
      spans.add(x.isEmpty
          ? TextSpan(text: ' ${m[1]} ', style: const TextStyle(backgroundColor: Color(0xFFFFE8A3), fontWeight: FontWeight.w700))
          : TextSpan(text: x, style: const TextStyle(color: Cores.azulEscuro, fontWeight: FontWeight.w600)));
      i = m.end;
    }
    spans.add(TextSpan(text: widget.modelo.texto.substring(i)));
    return spans;
  }

  Future<void> _gerar() async {
    if (_faltando.isNotEmpty) return avisar(context, 'Falta preencher: ${_faltando.join(', ')}.', erro: true);
    final v = _valores;
    final contabil = widget.modelo.nome == 'Contrato contábil';
    setState(() => _salvando = true);
    try {
      final empresa = _cliente == null ? v['RAZAO_SOCIAL']! : (_cliente!.nomeFantasia.isNotEmpty ? _cliente!.nomeFantasia : _cliente!.razaoSocial);
      final r = await app.salvarRegistro(
        'contratos_novos',
        {
          'empresa': empresa,
          'modelo': widget.modelo.nome,
          'arquivo': '${widget.modelo.nome} - $empresa ${hoje().year}.docx (simulado)',
          'valor': lerMoeda(v['VALOR']!),
          'substituiu': widget.substitui,
          'situacao': 'Gerado',
          'texto': _texto,
        },
        evento: 'Contrato gerado no modelo "${widget.modelo.nome}" (simulado, nenhum arquivo criado)',
        rotulo: 'Contratos Novos',
      );
      if (contabil && _cadastrarContrato && _cliente != null) {
        final inicio = dataDe(v['INICIO']!.split('/').reversed.join('-'));
        final ini = inicio == null ? hojeIso() : isoDe(inicio);
        final prazo = int.tryParse(v['PRAZO']!) ?? 12;
        await app.salvarContrato({
          'clienteId': _cliente!.id,
          'servico': 'Contabilidade',
          'objeto': 'Prestação de serviços de ${v['SERVICOS']} (gerado pelo modelo, fictício).',
          'dataInicio': ini,
          'dataFim': addMeses(ini, prazo),
          'renovacaoAutomatica': true,
          'avisoPrevioDias': int.tryParse(v['AVISO']!) ?? 30,
          'valorMensal': lerMoeda(v['VALOR']!),
          'diaVencimento': int.tryParse(v['DIA_VENCIMENTO']!) ?? 10,
          'decimoTerceiro': false,
          'indiceReajuste': indicesReajuste.contains(v['INDICE']) ? v['INDICE'] : 'IPCA',
          'proximoReajuste': addMeses(ini, 12),
          'status': 'Ativo',
          'responsavel': app.usuario.nome,
          'localDocumento': '${r['arquivo']}',
          'observacoes': widget.substitui.isEmpty ? '' : 'Substitui: ${widget.substitui}',
          '_evento': 'Contrato cadastrado a partir do modelo "${widget.modelo.nome}"',
        });
      }
      await widget.aoGerar?.call(r);
      if (!mounted) return;
      Navigator.pop(context);
      avisar(context, 'Contrato gerado (simulado). Veja em "Contratos Novos".');
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mod = widget.modelo;
    final nomes = <String>{for (final c in app.dados!.clientes) c.nomeFantasia.isNotEmpty ? c.nomeFantasia : c.razaoSocial}.toList()..sort();
    final falta = _faltando;
    return Scaffold(
      appBar: AppBar(title: Text('Gerar: ${mod.nome}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (widget.substitui.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Cores.azulClaro, borderRadius: BorderRadius.circular(10)),
            child: Text('Substitui o contrato antigo: ${widget.substitui}', style: const TextStyle(color: Cores.azulEscuro)),
          ),
        Autocomplete<String>(
          initialValue: TextEditingValue(text: widget.empresa),
          optionsBuilder: (t) => nomes.where((n) => bate(t.text, [n])),
          onSelected: (n) => setState(() => _escolher(n)),
          fieldViewBuilder: (context, ctrl, foco, _) => TextField(
            controller: ctrl,
            focusNode: foco,
            decoration: const InputDecoration(labelText: 'Buscar cliente (preenche razão social e documento)', prefixIcon: Icon(Icons.search)),
          ),
        ),
        const Espaco(),
        for (final (cod, rot) in mod.campos) ...[
          TextField(controller: _c[cod], decoration: InputDecoration(labelText: rot)),
          const SizedBox(height: 10),
        ],
        if (mod.nome == 'Contrato contábil')
          CheckboxListTile(
            value: _cadastrarContrato && _cliente != null,
            onChanged: _cliente == null ? null : (x) => setState(() => _cadastrarContrato = x ?? false),
            title: const Text('Cadastrar também na lista de Contratos'),
            subtitle: Text(_cliente == null ? 'Escolha um cliente cadastrado para habilitar.' : 'Cria o contrato com vigência, valor e reajuste deste documento.'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
          ),
        const SizedBox(height: 8),
        Row(children: [
          const Text('PRÉVIA', style: TextStyle(color: Cores.azul, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
          const Spacer(),
          if (falta.isNotEmpty) Selo('Faltam ${falta.length}', Cores.aviso, Cores.avisoBg) else Selo('Completo', Cores.ok, Cores.okBg),
        ]),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: Cores.borda)),
          child: Text.rich(TextSpan(children: _previa), style: const TextStyle(fontSize: 12.5, height: 1.5, color: Cores.texto)),
        ),
      ]),
      bottomNavigationBar: RodapeAcao(BotaoSalvar(salvando: _salvando, onPressed: _gerar, texto: 'Gerar contrato (simulado)')),
    );
  }
}
