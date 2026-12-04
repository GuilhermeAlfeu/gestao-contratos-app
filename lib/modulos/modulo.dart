// Motor genérico dos módulos do protótipo: cada módulo é só uma definição (campos, situações e
// ações). As telas de lista, detalhe e formulário são as mesmas para todos.

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/util.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';

enum TipoCampo { texto, longo, inteiro, numero, moeda, data, opcao, booleano, empresa, motorista }

class Campo {
  final String chave, rotulo;
  final TipoCampo tipo;
  final List<String> opcoes;
  final bool obrigatorio;

  /// Aparece no formulário (campos calculados ou controlados por ações ficam de fora).
  final bool editavel;
  const Campo(this.chave, this.rotulo, {this.tipo = TipoCampo.texto, this.opcoes = const [], this.obrigatorio = false, this.editavel = true});

  String formatar(dynamic v) {
    if (v == null || '$v'.isEmpty) return '';
    switch (tipo) {
      case TipoCampo.moeda:
        return moeda(v is num ? v : double.tryParse('$v'));
      case TipoCampo.numero:
        return numBR(v is num ? v : double.tryParse('$v'));
      case TipoCampo.data:
        return data('$v');
      case TipoCampo.booleano:
        return v == true ? 'Sim' : 'Não';
      default:
        return '$v';
    }
  }
}

class Acao {
  final String rotulo;
  final IconData icone;
  final bool Function(Map<String, dynamic> r) quando;
  final Future<void> Function(BuildContext context, Map<String, dynamic> r) executar;
  final bool principal;
  const Acao(this.rotulo, this.icone, this.quando, this.executar, {this.principal = false});
}

class Modulo {
  final String colecao, titulo, singular, descricao, grupo;
  final IconData icone;
  final List<Campo> campos;
  final String Function(Map<String, dynamic>) tituloDe;
  final String Function(Map<String, dynamic>) subtituloDe;
  final String? Function(Map<String, dynamic>)? valorDe;
  final String campoSituacao;
  final List<String> situacoes;
  final List<Acao> acoes;
  final bool podeCriar, podeEditar, podeExcluir;
  final int Function(Map<String, dynamic>, Map<String, dynamic>)? ordem;

  /// Quantos itens pedem atenção (contador no menu).
  final int Function(List<Map<String, dynamic>>)? pendentes;

  /// Valores iniciais de um registro novo.
  final Map<String, dynamic> Function()? novoPadrao;

  /// Bloco opcional acima da lista (resumo, botões do módulo).
  final Widget Function(BuildContext context, List<Map<String, dynamic>> itens)? topo;

  const Modulo({
    required this.colecao,
    required this.titulo,
    required this.singular,
    required this.descricao,
    required this.grupo,
    required this.icone,
    required this.campos,
    required this.tituloDe,
    required this.subtituloDe,
    this.valorDe,
    this.campoSituacao = 'situacao',
    this.situacoes = const [],
    this.acoes = const [],
    this.podeCriar = true,
    this.podeEditar = true,
    this.podeExcluir = true,
    this.ordem,
    this.pendentes,
    this.novoPadrao,
    this.topo,
  });

  List<Map<String, dynamic>> get itens {
    final l = [...app.registros(colecao)];
    l.sort(ordem ?? (a, b) => '${b['atualizadoEm']}'.compareTo('${a['atualizadoEm']}'));
    return l;
  }

  /// Altera um registro e grava o texto no histórico.
  Future<void> alterar(BuildContext context, Map<String, dynamic> r, Map<String, dynamic> mudancas, String evento, {String? aviso}) async {
    try {
      await app.salvarRegistro(colecao, {...r, ...mudancas}, evento: evento, rotulo: titulo);
      if (context.mounted) avisar(context, aviso ?? evento);
    } catch (e) {
      if (context.mounted) avisar(context, mensagemErro(e), erro: true);
    }
  }

  Future<void> abrir(BuildContext context) => Navigator.push(context, MaterialPageRoute(builder: (_) => TelaModulo(this)));
}

// ---------------------------------------------------------------- cores das situações
Selo seloSituacao(String s) {
  final t = semAcento(s);
  bool tem(List<String> l) => l.any(t.contains);
  if (tem(['recusad', 'nao e nossa', 'baixada', 'distrato', 'encerrada', '3.', 'atrasad', 'desligado', 'cancelad'])) {
    return Selo(s, Cores.perigo, Cores.perigoBg);
  }
  if (tem(['pendente', 'aguardando', 'parcial', 'revisar', 'aberto', 'aberta', '2.', 'suspens', 'em aviso', 'lancado', 'sem contrato', 'afastado', 'restaurar'])) {
    return Selo(s, Cores.aviso, Cores.avisoBg);
  }
  if (tem(['emitida', 'enviad', 'gerado', 'respondido', '1.', '4.', 'fechado', 'modelo'])) {
    return Selo(s, Cores.azulEscuro, Cores.azulClaro);
  }
  if (tem(['assinado', 'ativ', 'pago', 'quitado', 'aceita', 'concluida', 'resolvido', 'aprovado', 'recebida', 'descontada', 'com distrato', 'nossa', 'ja tem', 'conciliado'])) {
    return Selo(s, Cores.ok, Cores.okBg);
  }
  return Selo(s, Cores.neutro, Cores.neutroBg);
}

// ---------------------------------------------------------------- utilitários das ações
Future<String?> pedirTexto(BuildContext context, String titulo, String rotulo, {String inicial = '', bool obrigatorio = true}) async {
  final c = TextEditingController(text: inicial);
  final r = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(titulo),
      content: TextField(controller: c, autofocus: true, maxLines: 3, minLines: 1, decoration: InputDecoration(labelText: rotulo)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            if (obrigatorio && c.text.trim().isEmpty) return;
            Navigator.pop(d, c.text.trim());
          },
          child: const Text('Confirmar'),
        ),
      ],
    ),
  );
  return r;
}

bool get podeEditarDados => app.dados != null && app.usuario.podeEditar;

String proximoNumero(String colecao, String campo, String prefixo) {
  var maior = 0;
  for (final r in app.registros(colecao)) {
    final s = '${r[campo] ?? ''}';
    if (s.startsWith(prefixo)) maior = (int.tryParse(s.substring(prefixo.length)) ?? 0) > maior ? int.parse(s.substring(prefixo.length)) : maior;
  }
  return '$prefixo${(maior + 1).toString().padLeft(3, '0')}';
}

// ================================================================ LISTA
class TelaModulo extends StatefulWidget {
  final Modulo m;
  const TelaModulo(this.m, {super.key});
  @override
  State<TelaModulo> createState() => _TelaModuloState();
}

class _TelaModuloState extends State<TelaModulo> {
  String _busca = '', _situacao = '';

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _montar(context));

  Widget _montar(BuildContext context) {
    final m = widget.m;
    if (app.dados == null) return const Scaffold();
    final todos = m.itens;
    final presentes = <String>[
      for (final s in m.situacoes)
        if (todos.any((r) => r[m.campoSituacao] == s)) s,
    ];
    final itens = todos.where((r) {
      if (_situacao.isNotEmpty && r[m.campoSituacao] != _situacao) return false;
      return bate(_busca, [m.tituloDe(r), m.subtituloDe(r), ...m.campos.map((c) => '${r[c.chave] ?? ''}')]);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(m.titulo)),
      floatingActionButton: m.podeCriar && podeEditarDados
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TelaFormRegistro(m))),
              icon: const Icon(Icons.add),
              label: Text('Novo ${m.singular.toLowerCase()}'),
            )
          : null,
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
        Text(m.descricao, style: const TextStyle(color: Cores.texto3, height: 1.4)),
        const SizedBox(height: 12),
        if (m.topo != null) ...[m.topo!(context, todos), const SizedBox(height: 12)],
        CampoBusca('Buscar em ${m.titulo.toLowerCase()}…', _busca, (v) => setState(() => _busca = v)),
        if (presentes.length > 1) ...[
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final s in ['', ...presentes])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(s.isEmpty ? 'Todos (${todos.length})' : '$s (${todos.where((r) => r[m.campoSituacao] == s).length})'),
                    selected: _situacao == s,
                    onSelected: (_) => setState(() => _situacao = s),
                  ),
                ),
            ]),
          ),
        ],
        const SizedBox(height: 10),
        if (itens.isEmpty) const Vazio('Nada encontrado.'),
        for (final r in itens) _Cartao(m, r),
      ]),
    );
  }
}

class _Cartao extends StatelessWidget {
  final Modulo m;
  final Map<String, dynamic> r;
  const _Cartao(this.m, this.r);
  @override
  Widget build(BuildContext context) {
    final sit = '${r[m.campoSituacao] ?? ''}';
    final valor = m.valorDe?.call(r);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TelaRegistro(m, r['id'] as int))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.tituloDe(r), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 3),
                Text(m.subtituloDe(r), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Cores.texto3, fontSize: 13)),
                if (sit.isNotEmpty) ...[const SizedBox(height: 7), seloSituacao(sit)],
              ]),
            ),
            if (valor != null && valor.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(valor, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
            const Icon(Icons.chevron_right, color: Cores.texto3),
          ]),
        ),
      ),
    );
  }
}

// ================================================================ DETALHE
class TelaRegistro extends StatelessWidget {
  final Modulo m;
  final int id;
  const TelaRegistro(this.m, this.id, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _montar(context));

  Widget _montar(BuildContext context) {
    final r = app.registro(m.colecao, id);
    if (r == null) {
      return Scaffold(appBar: AppBar(), body: const Vazio('Este registro foi excluído.'));
    }
    final edita = podeEditarDados;
    final acoes = edita ? m.acoes.where((a) => a.quando(r)).toList() : <Acao>[];
    final hist = ((r['historico'] as List?) ?? const []).whereType<Map>().toList().reversed.toList();
    final sit = '${r[m.campoSituacao] ?? ''}';
    return Scaffold(
      appBar: AppBar(
        title: Text(m.singular),
        actions: [
          if (edita && (m.podeEditar || m.podeExcluir))
            PopupMenuButton<String>(
              onSelected: (o) async {
                if (o == 'editar') {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => TelaFormRegistro(m, registro: r)));
                } else if (o == 'excluir') {
                  if (!await confirmar(context, 'Excluir', 'Excluir "${m.tituloDe(r)}"? Esta ação não pode ser desfeita.', ok: 'Excluir', perigo: true)) return;
                  try {
                    await app.excluirRegistro(m.colecao, id);
                    if (context.mounted) {
                      Navigator.pop(context);
                      avisar(context, 'Excluído.');
                    }
                  } catch (e) {
                    if (context.mounted) avisar(context, mensagemErro(e), erro: true);
                  }
                }
              },
              itemBuilder: (_) => [
                if (m.podeEditar) const PopupMenuItem(value: 'editar', child: Text('Editar')),
                if (m.podeExcluir) const PopupMenuItem(value: 'excluir', child: Text('Excluir')),
              ],
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        Cabecalho([
          Text(m.tituloDe(r), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(m.subtituloDe(r), style: const TextStyle(color: Color(0xFFB5C3DD))),
          if (sit.isNotEmpty) ...[const SizedBox(height: 10), seloSituacao(sit)],
        ]),
        if (acoes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in acoes)
                a.principal
                    ? FilledButton.icon(onPressed: () => a.executar(context, r), icon: Icon(a.icone, size: 18), label: Text(a.rotulo))
                    : OutlinedButton.icon(onPressed: () => a.executar(context, r), icon: Icon(a.icone, size: 18), label: Text(a.rotulo)),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Secao('Dados', [
            for (final c in m.campos)
              if (c.chave != m.campoSituacao) Info(c.rotulo, c.formatar(r[c.chave])),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Secao('Histórico (${hist.length})', [
            if (hist.isEmpty) const Text('Sem registros.', style: TextStyle(color: Cores.texto3)),
            for (final e in hist)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${dataHora('${e['em']}')} · ${e['por']}', style: const TextStyle(color: Cores.texto3, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text('${e['texto']}'),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

// ================================================================ FORMULÁRIO
class TelaFormRegistro extends StatefulWidget {
  final Modulo m;
  final Map<String, dynamic>? registro;
  const TelaFormRegistro(this.m, {super.key, this.registro});
  @override
  State<TelaFormRegistro> createState() => _TelaFormRegistroState();
}

class _TelaFormRegistroState extends State<TelaFormRegistro> {
  late final Map<String, dynamic> v = {...?widget.m.novoPadrao?.call(), ...?widget.registro};
  final _ctrl = <String, TextEditingController>{};
  bool _salvando = false;

  TextEditingController _t(String k) => _ctrl.putIfAbsent(k, () => TextEditingController(text: v[k] == null ? '' : '${v[k]}'));

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _empresas() {
    final s = <String>{
      for (final c in app.dados!.clientes) c.nomeFantasia.isNotEmpty ? c.nomeFantasia : c.razaoSocial,
      for (final e in app.registros('empresas')) '${e['nome']}',
    };
    return s.toList()..sort();
  }

  Widget _campo(Campo c) {
    switch (c.tipo) {
      case TipoCampo.data:
        return CampoData(c.rotulo, '${v[c.chave] ?? ''}', (x) => setState(() => v[c.chave] = x), podeLimpar: !c.obrigatorio);
      case TipoCampo.moeda:
        return CampoMoeda(c.rotulo, (v[c.chave] as num?)?.toDouble() ?? 0, (x) => v[c.chave] = x);
      case TipoCampo.opcao:
        return Seletor<String>(c.rotulo, v[c.chave] as String?, c.opcoes, (x) => setState(() => v[c.chave] = x));
      case TipoCampo.booleano:
        return Interruptor(c.rotulo, v[c.chave] == true, (x) => setState(() => v[c.chave] = x));
      case TipoCampo.motorista:
        final nomes = app.registros('dn_motoristas').map((e) => '${e['nome']}').toList();
        return Seletor<String>(c.rotulo, v[c.chave] as String?, nomes, (x) => setState(() => v[c.chave] = x));
      case TipoCampo.empresa:
        return Autocomplete<String>(
          initialValue: TextEditingValue(text: '${v[c.chave] ?? ''}'),
          optionsBuilder: (t) => _empresas().where((e) => bate(t.text, [e])),
          onSelected: (x) => v[c.chave] = x,
          fieldViewBuilder: (context, ctrl, foco, enviar) => TextField(
            controller: ctrl,
            focusNode: foco,
            onChanged: (x) => v[c.chave] = x,
            decoration: InputDecoration(labelText: '${c.rotulo}${c.obrigatorio ? ' *' : ''}', prefixIcon: const Icon(Icons.business_outlined)),
          ),
        );
      default:
        final numerico = c.tipo == TipoCampo.inteiro || c.tipo == TipoCampo.numero;
        return TextField(
          controller: _t(c.chave),
          maxLines: c.tipo == TipoCampo.longo ? 4 : 1,
          keyboardType: numerico ? const TextInputType.numberWithOptions(decimal: true) : null,
          decoration: InputDecoration(labelText: '${c.rotulo}${c.obrigatorio ? ' *' : ''}'),
        );
    }
  }

  Future<void> _salvar() async {
    final m = widget.m;
    for (final c in m.campos.where((c) => c.editavel)) {
      if (!_ctrl.containsKey(c.chave)) continue;
      final t = _ctrl[c.chave]!.text.trim();
      v[c.chave] = switch (c.tipo) {
        TipoCampo.inteiro => int.tryParse(t) ?? 0,
        TipoCampo.numero => double.tryParse(t.replaceAll(',', '.')) ?? 0.0,
        _ => t,
      };
    }
    for (final c in m.campos.where((c) => c.editavel && c.obrigatorio)) {
      if ('${v[c.chave] ?? ''}'.trim().isEmpty) return avisar(context, 'Preencha: ${c.rotulo}.', erro: true);
    }
    setState(() => _salvando = true);
    try {
      await app.salvarRegistro(m.colecao, v, rotulo: m.titulo);
      if (!mounted) return;
      Navigator.pop(context);
      avisar(context, widget.registro == null ? '${m.singular} cadastrado.' : 'Alterações salvas.');
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    return Scaffold(
      appBar: AppBar(title: Text(widget.registro == null ? 'Novo ${m.singular.toLowerCase()}' : 'Editar ${m.singular.toLowerCase()}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final c in m.campos.where((c) => c.editavel)) ...[_campo(c), const Espaco()],
      ]),
      bottomNavigationBar: RodapeAcao(BotaoSalvar(salvando: _salvando, onPressed: _salvar)),
    );
  }
}

/// Resumo em números no topo de um módulo.
class Resumo extends StatelessWidget {
  final List<(String, String)> itens;
  final List<Widget> botoes;
  const Resumo(this.itens, {super.key, this.botoes = const []});
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 22, runSpacing: 10, children: [
              for (final (r, v) in itens)
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(r.toUpperCase(), style: const TextStyle(fontSize: 10.5, letterSpacing: .5, fontWeight: FontWeight.w700, color: Cores.texto3)),
                  const SizedBox(height: 2),
                  Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ]),
            ]),
            if (botoes.isNotEmpty) ...[const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: botoes)],
          ]),
        ),
      );
}
