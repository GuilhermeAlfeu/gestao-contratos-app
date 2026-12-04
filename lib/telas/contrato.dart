import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/util.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';
import 'cliente.dart';

Future<void> abrirContrato(BuildContext context, int id, {int aba = 0}) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => TelaContrato(id: id, abaInicial: aba)));

Future<void> novoContrato(BuildContext context, {int? clienteId}) async {
  if (app.dados!.clientes.isEmpty) {
    final ok = await confirmar(context, 'Cadastre um cliente primeiro', 'Para criar um contrato é preciso ter o cliente cadastrado. Deseja cadastrar agora?', ok: 'Cadastrar cliente');
    if (ok && context.mounted) await novoCliente(context);
    return;
  }
  final ct = await Navigator.push<Contrato>(context, MaterialPageRoute(builder: (_) => TelaFormContrato(clienteId: clienteId)));
  if (ct != null && context.mounted) await abrirContrato(context, ct.id);
}

// ================================================================ detalhe
class TelaContrato extends StatelessWidget {
  final int id;
  final int abaInicial;
  const TelaContrato({super.key, required this.id, this.abaInicial = 0});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final c = app.logado ? app.contrato(id) : null;
        if (c == null) return Scaffold(appBar: AppBar(), body: const Vazio('Este contrato não existe mais.'));
        final cl = app.cliente(c.clienteId);
        final al = app.alertas(c);
        final ed = app.usuario.podeEditar;
        final restante = dias(c.dataFim);
        final hist = c.historico.reversed.toList();

        return DefaultTabController(
          length: 2,
          initialIndex: abaInicial,
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: Cores.navy800,
              foregroundColor: Colors.white,
              titleTextStyle: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
              title: Text(c.numero),
              actions: [
                if (ed)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (o) => _acao(context, o, c),
                    itemBuilder: (_) => [
                      if (c.vigente && c.temReajuste) const PopupMenuItem(value: 'reajuste', child: ListTile(leading: Icon(Icons.trending_up), title: Text('Aplicar reajuste'))),
                      if (c.vigente && c.dataFim.isNotEmpty) const PopupMenuItem(value: 'renovar', child: ListTile(leading: Icon(Icons.autorenew), title: Text('Renovar'))),
                      if (c.vigente) const PopupMenuItem(value: 'encerrar', child: ListTile(leading: Icon(Icons.cancel_outlined), title: Text('Encerrar'))),
                      if (app.usuario.admin)
                        const PopupMenuItem(value: 'excluir', child: ListTile(leading: Icon(Icons.delete_outline, color: Cores.perigo), title: Text('Excluir', style: TextStyle(color: Cores.perigo)))),
                    ],
                  ),
              ],
            ),
            body: NestedScrollView(
              headerSliverBuilder: (_, _) => [
                SliverToBoxAdapter(
                  child: Cabecalho([
                    Text(cl?.razaoSocial ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text([c.servico, if (cl != null && cl.nomeFantasia.isNotEmpty) cl.nomeFantasia].where((e) => e.isNotEmpty).join(' · '),
                        style: const TextStyle(color: Color(0xFFB5C3DD))),
                    const SizedBox(height: 10),
                    Selo.status(c.status),
                    const SizedBox(height: 18),
                    Wrap(spacing: 28, runSpacing: 14, children: [
                      Numero('Valor mensal', moeda(c.valorMensal)),
                      Numero(c.decimoTerceiro ? 'Anual (com 13º)' : 'Valor anual', moeda(c.valorAnual)),
                      Numero('Vigência', c.dataFim.isEmpty ? 'Indeterminada' : (restante! >= 0 ? '$restante dias' : (c.vigente ? 'Vencida' : 'Encerrada'))),
                    ]),
                  ]),
                ),
                SliverPersistentHeader(pinned: true, delegate: _AbasDelegate(hist.length)),
              ],
              body: TabBarView(children: [
                ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), children: [
                  ...al.map(CaixaAlerta.new),
                  if (al.isNotEmpty) const SizedBox(height: 8),
                  Secao('Cliente', [
                    InkWell(
                      onTap: cl == null ? null : () => abrirCliente(context, cl.id),
                      child: Info('Nome', null, filho: Text(cl?.razaoSocial ?? '', style: const TextStyle(fontSize: 15, color: Cores.azul, fontWeight: FontWeight.w600))),
                    ),
                    Info('CPF / CNPJ', fmtDoc(cl?.documento)),
                    Info('Contato', [cl?.contato ?? '', fmtFone(cl?.telefone)].where((e) => e.isNotEmpty).join(' · ')),
                    if (cl != null) Padding(padding: const EdgeInsets.only(top: 8), child: AcoesContato(cl)),
                  ]),
                  const SizedBox(height: 14),
                  Secao('Vigência', [
                    Row(children: [Expanded(child: Info('Início', data(c.dataInicio))), Expanded(child: Info('Término', c.dataFim.isEmpty ? 'Indeterminado' : data(c.dataFim)))]),
                    Row(children: [
                      Expanded(child: Info('Aviso prévio', (c.avisoPrevioDias ?? 0) > 0 ? '${c.avisoPrevioDias} dias' : '')),
                      Expanded(child: Info('Renovação automática', c.renovacaoAutomatica ? 'Sim' : 'Não')),
                    ]),
                    Info('Responsável', c.responsavel),
                  ]),
                  const SizedBox(height: 14),
                  Secao('Honorários e reajuste', [
                    Row(children: [
                      Expanded(child: Info('Vencimento', c.diaVencimento == null ? '' : 'Todo dia ${c.diaVencimento}')),
                      Expanded(child: Info('13º honorário', c.decimoTerceiro ? 'Sim' : 'Não')),
                    ]),
                    Row(children: [
                      Expanded(child: Info('Índice', c.indiceReajuste)),
                      Expanded(child: Info('Próximo reajuste', c.temReajuste ? data(c.proximoReajuste) : '')),
                    ]),
                  ]),
                  if (c.objeto.isNotEmpty || c.localDocumento.isNotEmpty || c.observacoes.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Secao('Detalhes', [
                      if (c.objeto.isNotEmpty) Info('Objeto do contrato', c.objeto),
                      if (c.localDocumento.isNotEmpty) Info('Contrato assinado', c.localDocumento),
                      if (c.observacoes.isNotEmpty) Info('Observações', c.observacoes),
                    ]),
                  ],
                  const SizedBox(height: 14),
                  Text('Cadastrado em ${dataHora(c.criadoEm)} por ${c.criadoPor}\nÚltima alteração em ${dataHora(c.atualizadoEm)} por ${c.atualizadoPor}',
                      style: const TextStyle(color: Cores.texto3, fontSize: 12)),
                ]),
                hist.isEmpty
                    ? const Vazio('Sem histórico.')
                    : ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: hist.length,
                        itemBuilder: (_, i) => _ItemHistorico(hist[i], ultimo: i == hist.length - 1),
                      ),
              ]),
            ),
            bottomNavigationBar: ed
                ? RodapeAcao(Row(children: [
                    if (c.vigente && c.temReajuste) ...[
                      Expanded(child: OutlinedButton.icon(onPressed: () => _acao(context, 'reajuste', c), icon: const Icon(Icons.trending_up), label: const Text('Reajuste'))),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TelaFormContrato(contrato: c))),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar'),
                      ),
                    ),
                  ]))
                : null,
          ),
        );
      },
    );
  }

  Future<void> _acao(BuildContext context, String o, Contrato c) async {
    switch (o) {
      case 'reajuste':
        await abrirFolha(context, FolhaReajuste(c));
      case 'renovar':
        await abrirFolha(context, FolhaRenovar(c));
      case 'encerrar':
        await abrirFolha(context, FolhaEncerrar(c));
      case 'excluir':
        final ok = await confirmar(context, 'Excluir contrato',
            'Excluir definitivamente o contrato ${c.numero}? O histórico também será apagado.\n\nPara manter o registro, prefira "Encerrar".', ok: 'Excluir', perigo: true);
        if (!ok || !context.mounted) return;
        try {
          await app.excluir('contratos', c.id);
          if (context.mounted) {
            Navigator.pop(context);
            avisar(context, 'Contrato excluído.');
          }
        } catch (e) {
          if (context.mounted) avisar(context, mensagemErro(e), erro: true);
        }
    }
  }
}

class _AbasDelegate extends SliverPersistentHeaderDelegate {
  final int nHist;
  _AbasDelegate(this.nHist);
  @override
  double get minExtent => 48;
  @override
  double get maxExtent => 48;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => Material(
        color: Colors.white,
        elevation: overlapsContent ? 1 : 0,
        child: TabBar(tabs: [const Tab(text: 'Resumo'), Tab(text: 'Histórico ($nHist)')]),
      );
  @override
  bool shouldRebuild(_AbasDelegate old) => old.nHist != nHist;
}

class _ItemHistorico extends StatelessWidget {
  final Evento e;
  final bool ultimo;
  const _ItemHistorico(this.e, {this.ultimo = false});
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 20,
            child: Column(children: [
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 11,
                height: 11,
                decoration: BoxDecoration(color: Cores.azul, shape: BoxShape.circle, border: Border.all(color: Cores.azulClaro, width: 3)),
              ),
              if (!ultimo) Expanded(child: Container(width: 1, color: Cores.borda)),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${dataHora(e.em)} · ${e.por}', style: const TextStyle(fontSize: 12, color: Cores.texto3)),
                const SizedBox(height: 2),
                Text(e.texto, style: const TextStyle(fontSize: 14.5)),
              ]),
            ),
          ),
        ]),
      );
}

// ================================================================ folhas de ação
Future<void> abrirFolha(BuildContext context, Widget folha) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom), child: folha),
    );

class _Folha extends StatelessWidget {
  final String titulo, sub;
  final List<Widget> filhos;
  const _Folha(this.titulo, this.sub, this.filhos);
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Cores.borda, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          Text(titulo, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text(sub, style: const TextStyle(color: Cores.texto3)),
          const SizedBox(height: 18),
          ...filhos,
        ]),
      );
}

mixin _Salvamento<T extends StatefulWidget> on State<T> {
  bool salvando = false;
  Future<void> salvar(Contrato copia, String evento, String msg) async {
    setState(() => salvando = true);
    try {
      await app.salvarContrato({...copia.toJson(), '_evento': evento});
      if (!mounted) return;
      Navigator.pop(context);
      avisar(context, msg);
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => salvando = false);
    }
  }
}

class FolhaReajuste extends StatefulWidget {
  final Contrato c;
  const FolhaReajuste(this.c, {super.key});
  @override
  State<FolhaReajuste> createState() => _FolhaReajusteState();
}

class _FolhaReajusteState extends State<FolhaReajuste> with _Salvamento {
  late String _indice = widget.c.temReajuste && widget.c.indiceReajuste.isNotEmpty ? widget.c.indiceReajuste : 'IPCA';
  late double _novo = widget.c.valorMensal;
  late String _proximo = addMeses(widget.c.proximoReajuste.isEmpty ? hojeIso() : widget.c.proximoReajuste, 12);
  final _pct = TextEditingController(), _obs = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final atual = widget.c.valorMensal;
    final p = atual == 0 ? 0 : (_novo / atual - 1) * 100;
    return _Folha('Aplicar reajuste', '${widget.c.numero} · ${app.nomeCliente(widget.c)}', [
      Text('Valor atual: ${moeda(atual)}', style: const TextStyle(fontWeight: FontWeight.w600)),
      const Espaco(),
      Row(children: [
        Expanded(child: Seletor<String>('Índice', _indice, indicesReajuste.where((i) => i != 'Sem reajuste').toList(), (v) => setState(() => _indice = v ?? _indice))),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: _pct,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Percentual', suffixText: '%'),
            onChanged: (t) => setState(() => _novo = ((atual * (1 + lerMoeda(t) / 100)) * 100).roundToDouble() / 100),
          ),
        ),
      ]),
      const Espaco(),
      CampoMoeda('Novo valor mensal', _novo, (v) => setState(() => _novo = v)),
      Padding(
        padding: const EdgeInsets.only(top: 6, left: 4),
        child: Text('Variação de ${p.toStringAsFixed(2).replaceAll('.', ',')}%', style: const TextStyle(color: Cores.texto3, fontSize: 12.5)),
      ),
      const Espaco(),
      CampoData('Próximo reajuste', _proximo, (v) => setState(() => _proximo = v)),
      const Espaco(),
      TextField(controller: _obs, decoration: const InputDecoration(labelText: 'Observação (opcional)', hintText: 'Ex.: IPCA 12 meses, comunicado ao cliente')),
      const SizedBox(height: 20),
      BotaoSalvar(
        salvando: salvando,
        texto: 'Aplicar reajuste',
        onPressed: () {
          if (_novo <= 0) return avisar(context, 'Informe o novo valor.', erro: true);
          if (_proximo.isEmpty) return avisar(context, 'Informe a data do próximo reajuste.', erro: true);
          final copia = widget.c.copia()
            ..valorMensal = _novo
            ..indiceReajuste = _indice
            ..proximoReajuste = _proximo;
          salvar(
              copia,
              'Reajuste aplicado ($_indice ${p.toStringAsFixed(2).replaceAll('.', ',')}%): ${moeda(atual)} → ${moeda(_novo)}. '
              'Próximo reajuste em ${data(_proximo)}${_obs.text.trim().isEmpty ? '' : '. ${_obs.text.trim()}'}',
              'Reajuste aplicado.');
        },
      ),
    ]);
  }
}

class FolhaRenovar extends StatefulWidget {
  final Contrato c;
  const FolhaRenovar(this.c, {super.key});
  @override
  State<FolhaRenovar> createState() => _FolhaRenovarState();
}

class _FolhaRenovarState extends State<FolhaRenovar> with _Salvamento {
  int _meses = 12;
  late String _fim = addMeses(widget.c.dataFim, 12);
  final _obs = TextEditingController();

  @override
  Widget build(BuildContext context) => _Folha('Renovar contrato', '${widget.c.numero} · término atual ${data(widget.c.dataFim)}', [
        Wrap(
          spacing: 8,
          children: [6, 12, 24, 36]
              .map((m) => ChoiceChip(
                    label: Text('$m meses'),
                    selected: _meses == m,
                    onSelected: (_) => setState(() {
                      _meses = m;
                      _fim = addMeses(widget.c.dataFim, m);
                    }),
                  ))
              .toList(),
        ),
        const Espaco(),
        CampoData('Novo término', _fim, (v) => setState(() => _fim = v)),
        const Espaco(),
        TextField(controller: _obs, decoration: const InputDecoration(labelText: 'Observação (opcional)', hintText: 'Ex.: aditivo assinado em …')),
        const SizedBox(height: 20),
        BotaoSalvar(
          salvando: salvando,
          texto: 'Renovar',
          onPressed: () {
            if (_fim.compareTo(widget.c.dataFim) <= 0) return avisar(context, 'O novo término deve ser depois do atual.', erro: true);
            final copia = widget.c.copia()
              ..dataFim = _fim
              ..status = widget.c.status == 'Suspenso' ? 'Suspenso' : 'Ativo';
            salvar(copia, 'Contrato renovado: término alterado de ${data(widget.c.dataFim)} para ${data(_fim)}${_obs.text.trim().isEmpty ? '' : '. ${_obs.text.trim()}'}',
                'Contrato renovado até ${data(_fim)}.');
          },
        ),
      ]);
}

class FolhaEncerrar extends StatefulWidget {
  final Contrato c;
  const FolhaEncerrar(this.c, {super.key});
  @override
  State<FolhaEncerrar> createState() => _FolhaEncerrarState();
}

class _FolhaEncerrarState extends State<FolhaEncerrar> with _Salvamento {
  static const _motivos = ['Rescisão a pedido do cliente', 'Rescisão pela Contelb', 'Fim da vigência sem renovação', 'Encerramento da empresa cliente', 'Substituído por novo contrato', 'Outro'];
  String _data = hojeIso(), _motivo = _motivos.first;
  final _obs = TextEditingController();

  @override
  Widget build(BuildContext context) => _Folha('Encerrar contrato', '${widget.c.numero} · ${app.nomeCliente(widget.c)}', [
        CampoData('Data de encerramento', _data, (v) => setState(() => _data = v)),
        const Espaco(),
        Seletor<String>('Motivo', _motivo, _motivos, (v) => setState(() => _motivo = v ?? _motivo)),
        const Espaco(),
        TextField(controller: _obs, maxLines: 2, decoration: const InputDecoration(labelText: 'Detalhes (opcional)')),
        const SizedBox(height: 20),
        BotaoSalvar(
          salvando: salvando,
          texto: 'Encerrar contrato',
          cor: Cores.perigo,
          onPressed: () {
            final copia = widget.c.copia()
              ..status = 'Encerrado'
              ..dataFim = _data;
            salvar(copia, 'Contrato encerrado em ${data(_data)}: $_motivo${_obs.text.trim().isEmpty ? '' : '. ${_obs.text.trim()}'}', 'Contrato encerrado.');
          },
        ),
      ]);
}

// ================================================================ formulário
class TelaFormContrato extends StatefulWidget {
  final Contrato? contrato;
  final int? clienteId;
  const TelaFormContrato({super.key, this.contrato, this.clienteId});
  @override
  State<TelaFormContrato> createState() => _TelaFormContratoState();
}

class _TelaFormContratoState extends State<TelaFormContrato> {
  late final bool _novo = widget.contrato == null;
  late final Contrato c = widget.contrato?.copia() ??
      (Contrato(
        clienteId: widget.clienteId ?? 0,
        dataInicio: hojeIso(),
        proximoReajuste: addMeses(hojeIso(), 12),
        servico: app.servicos.isEmpty ? '' : app.servicos.first,
        responsavel: app.usuario.nome,
      ));
  bool _salvando = false;

  Future<void> _escolherCliente() async {
    final id = await Navigator.push<int>(context, MaterialPageRoute(builder: (_) => const EscolherCliente()));
    if (id != null) setState(() => c.clienteId = id);
  }

  Future<void> _salvar() async {
    String? erro;
    if (app.cliente(c.clienteId) == null) {
      erro = 'Selecione o cliente.';
    } else if (c.dataInicio.isEmpty) {
      erro = 'Informe a data de início.';
    } else if (c.dataFim.isNotEmpty && c.dataFim.compareTo(c.dataInicio) < 0) {
      erro = 'O término deve ser depois do início.';
    } else if (c.diaVencimento != null && (c.diaVencimento! < 1 || c.diaVencimento! > 31)) {
      erro = 'O dia de vencimento deve ser entre 1 e 31.';
    }
    if (erro != null) return avisar(context, erro, erro: true);
    if (!c.temReajuste) c.proximoReajuste = '';
    setState(() => _salvando = true);
    try {
      final r = await app.salvarContrato(c.toJson());
      if (!mounted) return;
      avisar(context, _novo ? 'Contrato cadastrado.' : 'Contrato atualizado.');
      Navigator.pop(context, r);
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cl = app.cliente(c.clienteId);
    final servs = app.servicos;
    if (c.servico.isNotEmpty && !servs.contains(c.servico)) servs.add(c.servico);
    return Scaffold(
      appBar: AppBar(title: Text(_novo ? 'Novo contrato' : 'Editar ${c.numero}')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
        const TituloForm('Identificação'),
        InkWell(
          onTap: _escolherCliente,
          borderRadius: BorderRadius.circular(10),
          child: InputDecorator(
            isEmpty: cl == null,
            decoration: const InputDecoration(labelText: 'Cliente *', suffixIcon: Icon(Icons.search)),
            child: cl == null
                ? const SizedBox(height: 20)
                : Text(cl.razaoSocial, style: const TextStyle(fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        const Espaco(),
        TextFormField(
          initialValue: c.numero,
          decoration: const InputDecoration(labelText: 'Número do contrato', hintText: 'Gerado automaticamente'),
          onChanged: (t) => c.numero = t.trim(),
        ),
        const Espaco(),
        Seletor<String>('Serviço', c.servico, servs, (v) => setState(() => c.servico = v ?? '')),
        const Espaco(),
        Autocomplete<String>(
          initialValue: TextEditingValue(text: c.responsavel),
          optionsBuilder: (v) => app.responsaveis.where((r) => semAcento(r).contains(semAcento(v.text))),
          onSelected: (v) => c.responsavel = v,
          fieldViewBuilder: (context, ctrl, foco, enviar) => TextField(
            controller: ctrl,
            focusNode: foco,
            decoration: const InputDecoration(labelText: 'Responsável'),
            onChanged: (t) => c.responsavel = t.trim(),
          ),
        ),
        const Espaco(),
        TextFormField(
          initialValue: c.objeto,
          maxLines: 3,
          minLines: 2,
          decoration: const InputDecoration(labelText: 'Objeto do contrato', hintText: 'Descrição resumida dos serviços'),
          onChanged: (t) => c.objeto = t.trim(),
        ),
        const TituloForm('Vigência'),
        Row(children: [
          Expanded(
            child: CampoData('Início *', c.dataInicio, (v) => setState(() {
                  c.dataInicio = v;
                  if (_novo) c.proximoReajuste = addMeses(v, 12);
                })),
          ),
          const SizedBox(width: 12),
          Expanded(child: CampoData('Término', c.dataFim, (v) => setState(() => c.dataFim = v), podeLimpar: true, ajuda: 'Vazio = indeterminado')),
        ]),
        const Espaco(),
        Row(children: [
          Expanded(
            child: TextFormField(
              initialValue: c.avisoPrevioDias?.toString() ?? '',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Aviso prévio', suffixText: 'dias'),
              onChanged: (t) => c.avisoPrevioDias = int.tryParse(t),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Seletor<String>('Situação', c.status, statusContrato, (v) => setState(() => c.status = v ?? c.status))),
        ]),
        const Espaco(),
        Interruptor('Renovação automática', c.renovacaoAutomatica, (v) => setState(() => c.renovacaoAutomatica = v)),
        const TituloForm('Honorários'),
        CampoMoeda('Valor mensal', c.valorMensal, (v) => c.valorMensal = v),
        const Espaco(),
        Row(children: [
          Expanded(
            child: TextFormField(
              initialValue: c.diaVencimento?.toString() ?? '',
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Dia de vencimento'),
              onChanged: (t) => c.diaVencimento = int.tryParse(t),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Interruptor('13º', c.decimoTerceiro, (v) => setState(() => c.decimoTerceiro = v))),
        ]),
        const TituloForm('Reajuste'),
        Row(children: [
          Expanded(child: Seletor<String>('Índice', c.indiceReajuste, indicesReajuste, (v) => setState(() => c.indiceReajuste = v ?? c.indiceReajuste))),
          const SizedBox(width: 12),
          Expanded(child: CampoData('Próximo reajuste', c.temReajuste ? c.proximoReajuste : '', (v) => setState(() => c.proximoReajuste = v), habilitado: c.temReajuste)),
        ]),
        const TituloForm('Documentação'),
        TextFormField(
          initialValue: c.localDocumento,
          decoration: const InputDecoration(labelText: 'Onde está o contrato assinado', hintText: 'Ex.: Contratos/Cliente/CT-2026-0001.pdf (simulado)'),
          onChanged: (t) => c.localDocumento = t.trim(),
        ),
        const Espaco(),
        TextFormField(initialValue: c.observacoes, maxLines: 3, minLines: 2, decoration: const InputDecoration(labelText: 'Observações'), onChanged: (t) => c.observacoes = t.trim()),
      ]),
      bottomNavigationBar: RodapeAcao(BotaoSalvar(salvando: _salvando, onPressed: _salvar, texto: 'Salvar contrato')),
    );
  }
}
