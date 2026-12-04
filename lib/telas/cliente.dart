import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../demo/consultas_ficticias.dart';
import '../core/models.dart';
import '../core/util.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';
import 'contrato.dart';
import 'inicio.dart';

Future<void> abrirCliente(BuildContext context, int id) => Navigator.push(context, MaterialPageRoute(builder: (_) => TelaCliente(id: id)));

Future<void> novoCliente(BuildContext context) async {
  final cl = await Navigator.push<Cliente>(context, MaterialPageRoute(builder: (_) => const TelaFormCliente()));
  if (cl == null || !context.mounted) return;
  final ok = await confirmar(context, 'Cliente cadastrado', 'Deseja cadastrar agora um contrato para ${cl.razaoSocial}?', ok: 'Cadastrar contrato');
  if (ok && context.mounted) await novoContrato(context, clienteId: cl.id);
}

/// Botões de ligar, WhatsApp e e-mail.
class AcoesContato extends StatelessWidget {
  final Cliente c;
  const AcoesContato(this.c, {super.key});

  /// Demonstração: nada é aberto fora do app; só mostra o que aconteceria.
  void _simular(BuildContext context, IconData icone, String acao, String alvo) => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: Icon(icone, color: Cores.azul),
          title: const Text('Ação simulada'),
          content: Text('No aplicativo real, isto $acao:\n\n$alvo\n\nNo ambiente de demonstração nenhum aplicativo externo é aberto.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Entendi'))],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final fone = soDig(c.telefone);
    final endereco = [c.endereco, c.cidade, c.uf].where((e) => e.isNotEmpty).join(', ');
    final botoes = <Widget>[
      if (fone.isNotEmpty) _Botao(Icons.call_outlined, 'Ligar', () => _simular(context, Icons.call_outlined, 'abriria o discador do celular', fmtFone(fone))),
      if (fone.length >= 10) _Botao(Icons.chat_outlined, 'WhatsApp', () => _simular(context, Icons.chat_outlined, 'abriria uma conversa no WhatsApp com', fmtFone(fone))),
      if (c.email.isNotEmpty) _Botao(Icons.mail_outline, 'E-mail', () => _simular(context, Icons.mail_outline, 'abriria o aplicativo de e-mail para', c.email)),
      if (c.endereco.isNotEmpty || c.cidade.isNotEmpty) _Botao(Icons.place_outlined, 'Mapa', () => _simular(context, Icons.place_outlined, 'abriria o mapa no endereço', endereco)),
    ];
    if (botoes.isEmpty) return const SizedBox();
    return Row(children: botoes.map((b) => Expanded(child: b)).toList());
  }
}

class _Botao extends StatelessWidget {
  final IconData i;
  final String t;
  final VoidCallback f;
  const _Botao(this.i, this.t, this.f);
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(children: [
            Container(width: 44, height: 44, decoration: const BoxDecoration(color: Cores.azulClaro, shape: BoxShape.circle), child: Icon(i, color: Cores.azul, size: 21)),
            const SizedBox(height: 5),
            Text(t, style: const TextStyle(fontSize: 12, color: Cores.texto2, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

// ================================================================ escolher cliente (no contrato)
class EscolherCliente extends StatefulWidget {
  const EscolherCliente({super.key});
  @override
  State<EscolherCliente> createState() => _EscolherClienteState();
}

class _EscolherClienteState extends State<EscolherCliente> {
  String _b = '';
  @override
  Widget build(BuildContext context) {
    final l = app.dados!.clientes.where((c) => c.ativo && bate(_b, [c.razaoSocial, c.nomeFantasia, c.documento])).toList()
      ..sort((a, b) => semAcento(a.razaoSocial).compareTo(semAcento(b.razaoSocial)));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escolher cliente'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: CampoBusca('Nome ou CNPJ', _b, (t) => setState(() => _b = t))),
        ),
      ),
      body: ListView.separated(
        itemCount: l.length,
        separatorBuilder: (_, i) => const Divider(indent: 72),
        itemBuilder: (_, i) => ListTile(
          tileColor: Colors.white,
          leading: Avatar(l[i].razaoSocial),
          title: Text(l[i].razaoSocial),
          subtitle: Text(fmtDoc(l[i].documento)),
          onTap: () => Navigator.pop(context, l[i].id),
        ),
      ),
    );
  }
}

// ================================================================ detalhe
class TelaCliente extends StatelessWidget {
  final int id;
  const TelaCliente({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final c = app.logado ? app.cliente(id) : null;
        if (c == null) return Scaffold(appBar: AppBar(), body: const Vazio('Este cliente não existe mais.'));
        final cts = app.contratosDoCliente(id)..sort((a, b) => a.vigente == b.vigente ? a.numero.compareTo(b.numero) : (a.vigente ? -1 : 1));
        final at = cts.where((x) => x.ativo).toList();
        final ed = app.usuario.podeEditar;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: Cores.navy800,
            foregroundColor: Colors.white,
            titleTextStyle: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
            title: const Text('Cliente'),
            actions: [
              if (ed)
                PopupMenuButton<String>(
                  onSelected: (o) async {
                    if (o == 'editar') {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => TelaFormCliente(cliente: c)));
                    } else if (o == 'excluir') {
                      if (cts.isNotEmpty) {
                        return avisar(context, 'Este cliente tem ${cts.length} contrato(s). Para tirá-lo da lista, edite e desligue "Cliente ativo".', erro: true);
                      }
                      if (!await confirmar(context, 'Excluir cliente', 'Excluir definitivamente ${c.razaoSocial}?', ok: 'Excluir', perigo: true)) return;
                      try {
                        await app.excluir('clientes', c.id);
                        if (context.mounted) {
                          Navigator.pop(context);
                          avisar(context, 'Cliente excluído.');
                        }
                      } catch (e) {
                        if (context.mounted) avisar(context, mensagemErro(e), erro: true);
                      }
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'editar', child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Editar'))),
                    PopupMenuItem(value: 'excluir', child: ListTile(leading: Icon(Icons.delete_outline, color: Cores.perigo), title: Text('Excluir', style: TextStyle(color: Cores.perigo)))),
                  ],
                ),
            ],
          ),
          floatingActionButton: ed
              ? FloatingActionButton.extended(onPressed: () => novoContrato(context, clienteId: c.id), icon: const Icon(Icons.add), label: const Text('Novo contrato'))
              : null,
          body: ListView(padding: EdgeInsets.zero, children: [
            Cabecalho([
              Text(c.razaoSocial, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text([fmtDoc(c.documento), if (c.nomeFantasia.isNotEmpty) c.nomeFantasia].where((e) => e.isNotEmpty).join(' · '), style: const TextStyle(color: Color(0xFFB5C3DD))),
              const SizedBox(height: 10),
              c.ativo ? Selo('Ativo', Cores.ok, Cores.okBg) : Selo('Inativo', Cores.neutro, Cores.neutroBg),
              const SizedBox(height: 18),
              Wrap(spacing: 28, runSpacing: 14, children: [
                Numero('Contratos ativos', '${at.length} de ${cts.length}'),
                Numero('Honorários mensais', moeda(at.fold<double>(0, (a, x) => a + x.valorMensal))),
              ]),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Secao('Contato', [
                  AcoesContato(c),
                  Info('Pessoa de contato', c.contato),
                  Row(children: [Expanded(child: Info('Telefone', fmtFone(c.telefone))), Expanded(child: Info('E-mail', c.email))]),
                  Info('Endereço', [c.endereco, if (c.cidade.isNotEmpty) '${c.cidade}${c.uf.isEmpty ? '' : '/${c.uf}'}', if (c.cep.isNotEmpty) 'CEP ${fmtCep(c.cep)}'].where((e) => e.isNotEmpty).join(' · ')),
                ]),
                const SizedBox(height: 14),
                Secao('Dados fiscais', [
                  Row(children: [Expanded(child: Info('Regime', c.regime)), Expanded(child: Info('Tipo', c.tipoPessoa == 'PF' ? 'Pessoa física' : 'Pessoa jurídica'))]),
                  Info('Inscrição estadual / municipal', c.inscricao),
                  if (c.observacoes.isNotEmpty) Info('Observações', c.observacoes),
                ]),
                const SizedBox(height: 20),
                const Text('Contratos', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                if (cts.isEmpty) const Card(child: Vazio('Este cliente ainda não tem contratos.')),
                ...cts.map((x) => Padding(padding: const EdgeInsets.only(bottom: 10), child: CartaoContrato(x, mostrarCliente: false))),
              ]),
            ),
          ]),
        );
      },
    );
  }
}

// ================================================================ formulário
class TelaFormCliente extends StatefulWidget {
  final Cliente? cliente;
  const TelaFormCliente({super.key, this.cliente});
  @override
  State<TelaFormCliente> createState() => _TelaFormClienteState();
}

class _TelaFormClienteState extends State<TelaFormCliente> {
  late final bool _novo = widget.cliente == null;
  late final Cliente c = widget.cliente?.copia() ?? Cliente();
  final _ctrl = <String, TextEditingController>{};
  bool _salvando = false, _buscando = false;

  TextEditingController _t(String campo, String valor) => _ctrl.putIfAbsent(campo, () => TextEditingController(text: valor));

  @override
  void dispose() {
    for (final x in _ctrl.values) {
      x.dispose();
    }
    super.dispose();
  }

  void _set(String campo, String v) => _ctrl[campo]?.text = v;

  Future<void> _buscarCnpj() async {
    final d = soDig(_ctrl['documento']!.text);
    if (!cnpjValido(d)) return avisar(context, 'Digite um CNPJ válido para buscar.', erro: true);
    setState(() => _buscando = true);
    try {
      // demonstração: consulta simulada, sem internet
      final e = await consultarCnpjFicticio(d);
      if (!mounted) return;
      _set('razaoSocial', e.razaoSocial);
      _set('nomeFantasia', e.nomeFantasia);
      _set('cep', fmtCep(e.cep));
      _set('endereco', e.endereco);
      _set('cidade', e.cidade);
      _set('email', e.email);
      _set('telefone', fmtFone(e.telefone));
      setState(() {
        if (ufs.contains(e.uf)) c.uf = e.uf;
        c.regime = e.regime;
      });
      avisar(context, 'Dados SIMULADOS preenchidos (demonstração, situação: ${e.situacao}).');
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  Future<void> _buscarCep(String t) async {
    final d = soDig(t);
    if (d.length != 8 || _ctrl['endereco']!.text.isNotEmpty) return;
    // demonstração: endereço simulado, sem internet
    final e = await consultarCepFicticio(d);
    if (e == null || !mounted || _ctrl['endereco']!.text.isNotEmpty) return;
    _set('endereco', e.endereco);
    _set('cidade', e.cidade);
    setState(() {
      if (ufs.contains(e.uf)) c.uf = e.uf;
    });
  }

  Future<void> _salvar() async {
    String v(String k) => _ctrl[k]!.text.trim();
    c
      ..razaoSocial = v('razaoSocial')
      ..nomeFantasia = v('nomeFantasia')
      ..documento = soDig(v('documento'))
      ..inscricao = v('inscricao')
      ..contato = v('contato')
      ..telefone = soDig(v('telefone'))
      ..email = v('email')
      ..cep = v('cep')
      ..endereco = v('endereco')
      ..cidade = v('cidade')
      ..observacoes = v('observacoes');
    String? erro;
    if (c.razaoSocial.isEmpty) {
      erro = 'Informe o nome ou razão social.';
    } else if (c.documento.isNotEmpty && c.tipoPessoa == 'PF' && !cpfValido(c.documento)) {
      erro = 'CPF inválido. Confira os números.';
    } else if (c.documento.isNotEmpty && c.tipoPessoa == 'PJ' && !cnpjValido(c.documento)) {
      erro = 'CNPJ inválido. Confira os números.';
    } else if (c.email.isNotEmpty && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(c.email)) {
      erro = 'E-mail inválido.';
    }
    if (erro != null) return avisar(context, erro, erro: true);
    setState(() => _salvando = true);
    try {
      final r = await app.salvarCliente(c);
      if (!mounted) return;
      avisar(context, _novo ? 'Cliente cadastrado.' : 'Cliente atualizado.');
      Navigator.pop(context, r);
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Widget _campo(String campo, String rotulo, String valor, {TextInputType? teclado, int linhas = 1, String? dica, ValueChanged<String>? aoSair, Widget? sufixo}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Focus(
          onFocusChange: (f) {
            if (!f && aoSair != null) aoSair(_ctrl[campo]!.text);
          },
          child: TextField(
            controller: _t(campo, valor),
            keyboardType: teclado,
            maxLines: linhas,
            minLines: 1,
            textCapitalization: teclado == null ? TextCapitalization.words : TextCapitalization.none,
            decoration: InputDecoration(labelText: rotulo, hintText: dica, suffixIcon: sufixo),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pj = c.tipoPessoa == 'PJ';
    return Scaffold(
      appBar: AppBar(title: Text(_novo ? 'Novo cliente' : 'Editar cliente')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
        const TituloForm('Identificação'),
        SegmentedButton<String>(
          segments: const [ButtonSegment(value: 'PJ', label: Text('Pessoa jurídica')), ButtonSegment(value: 'PF', label: Text('Pessoa física'))],
          selected: {c.tipoPessoa},
          onSelectionChanged: (s) => setState(() {
            c.tipoPessoa = s.first;
            if (c.tipoPessoa == 'PF') c.regime = 'Pessoa Física';
          }),
        ),
        const Espaco(),
        _campo('documento', pj ? 'CNPJ' : 'CPF', fmtDoc(c.documento),
            teclado: TextInputType.number,
            aoSair: (t) => _set('documento', fmtDoc(t)),
            sufixo: pj
                ? (_buscando
                    ? const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
                    : TextButton(onPressed: _buscarCnpj, child: const Text('Buscar')))
                : null),
        _campo('razaoSocial', 'Razão social / nome *', c.razaoSocial),
        _campo('nomeFantasia', 'Nome fantasia', c.nomeFantasia),
        Seletor<String>('Regime tributário', c.regime, regimes, (v) => setState(() => c.regime = v ?? '')),
        const Espaco(),
        _campo('inscricao', 'Inscrição estadual / municipal', c.inscricao, teclado: TextInputType.text),
        Interruptor('Cliente ativo', c.ativo, (v) => setState(() => c.ativo = v)),
        const TituloForm('Contato'),
        _campo('contato', 'Pessoa de contato', c.contato),
        _campo('telefone', 'Telefone / WhatsApp', fmtFone(c.telefone), teclado: TextInputType.phone, aoSair: (t) => _set('telefone', fmtFone(t))),
        _campo('email', 'E-mail', c.email, teclado: TextInputType.emailAddress),
        const TituloForm('Endereço'),
        _campo('cep', 'CEP', fmtCep(c.cep), teclado: TextInputType.number, aoSair: (t) {
          _set('cep', fmtCep(t));
          _buscarCep(t);
        }),
        _campo('endereco', 'Endereço', c.endereco, dica: 'Rua, número, complemento, bairro'),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: _campo('cidade', 'Cidade', c.cidade)),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: Seletor<String>('UF', c.uf.isEmpty ? null : c.uf, ufs, (v) => setState(() => c.uf = v ?? ''))),
        ]),
        _campo('observacoes', 'Observações', c.observacoes, teclado: TextInputType.multiline, linhas: 3),
      ]),
      bottomNavigationBar: RodapeAcao(BotaoSalvar(salvando: _salvando, onPressed: _salvar, texto: 'Salvar cliente')),
    );
  }
}
