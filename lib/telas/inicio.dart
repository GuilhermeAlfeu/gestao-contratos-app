import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/util.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';
import '../modulos/menu.dart';
import 'cliente.dart';
import 'contrato.dart';
import 'entrada.dart';

class TelaInicio extends StatefulWidget {
  const TelaInicio({super.key});
  @override
  State<TelaInicio> createState() => _TelaInicioState();
}

class _TelaInicioState extends State<TelaInicio> with WidgetsBindingObserver {
  int _aba = 0;
  Timer? _timer;
  final _filtroContratos = FiltroContratos();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 90), (_) => _atualizar());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _atualizar();
  }

  Future<void> _atualizar() async {
    try {
      await app.carregar();
    } catch (_) {}
  }

  void irPara(int aba, {String? situacao, bool? comAlerta}) {
    if (situacao != null) _filtroContratos.situacao = situacao;
    if (comAlerta != null) _filtroContratos.comAlerta = comAlerta;
    setState(() => _aba = aba);
  }

  // reconstrói as abas sempre que os dados mudam (inclusive por colegas)
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _montar(context));

  Widget _montar(BuildContext context) {
    if (!app.logado) return const SizedBox();
    final nAlertas = app.todosAlertas().length;
    // ignore: prefer_const_constructors
    final telas = <Widget>[PainelTela(irPara: irPara), ContratosTela(filtro: _filtroContratos), ClientesTela(), PrazosTela(), TelaMenu()];
    return Scaffold(
      body: IndexedStack(index: _aba, children: telas),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _aba,
        onDestinationSelected: (i) => setState(() => _aba = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Painel'),
          const NavigationDestination(icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description), label: 'Contratos'),
          const NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Clientes'),
          NavigationDestination(
            icon: Badge(isLabelVisible: nAlertas > 0, label: Text('$nAlertas'), child: const Icon(Icons.event_outlined)),
            selectedIcon: Badge(isLabelVisible: nAlertas > 0, label: Text('$nAlertas'), child: const Icon(Icons.event)),
            label: 'Prazos',
          ),
          const NavigationDestination(icon: Icon(Icons.apps_outlined), selectedIcon: Icon(Icons.apps), label: 'Menu'),
        ],
      ),
    );
  }
}

Future<void> _puxarAtualizar(BuildContext context) async {
  try {
    await app.carregar();
  } catch (e) {
    if (context.mounted) avisar(context, mensagemErro(e), erro: true);
  }
}

// ================================================================ PAINEL
class PainelTela extends StatelessWidget {
  final void Function(int aba, {String? situacao, bool? comAlerta}) irPara;
  const PainelTela({super.key, required this.irPara});

  @override
  Widget build(BuildContext context) {
    final d = app.dados!;
    final ativos = d.contratos.where((c) => c.ativo).toList();
    final receita = ativos.fold<double>(0, (a, c) => a + c.valorMensal);
    final anual = ativos.fold<double>(0, (a, c) => a + c.valorAnual);
    final nClientes = ativos.map((c) => c.clienteId).toSet().length;
    final al = app.todosAlertas();
    final ctVenc = al.where((a) => a.cat != CatAlerta.reajuste).map((a) => a.contrato.id).toSet().length;
    final ctReaj = al.where((a) => a.cat == CatAlerta.reajuste).map((a) => a.contrato.id).toSet().length;
    final emNeg = d.contratos.where((c) => c.status == 'Em negociação').length;

    final porServ = <String, ({double v, int n})>{};
    for (final c in ativos) {
      final k = c.servico.isEmpty ? 'Não informado' : c.servico;
      final x = porServ[k];
      porServ[k] = (v: (x?.v ?? 0) + c.valorMensal, n: (x?.n ?? 0) + 1);
    }
    final servs = porServ.keys.toList()..sort((a, b) => porServ[b]!.v.compareTo(porServ[a]!.v));
    final maxS = servs.isEmpty ? 0.0 : porServ[servs.first]!.v;
    final primeiroNome = app.usuario.nome.split(' ').first;

    return RefreshIndicator(
      onRefresh: () => _puxarAtualizar(context),
      child: ListView(padding: EdgeInsets.zero, children: [
        Container(
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF2A4A8F), Cores.navy800, Cores.navy900], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 18, 20, 26),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Logo(tamanho: 36),
              const SizedBox(width: 10),
              Expanded(child: Text(d.config.empresa, style: const TextStyle(color: Color(0xFFB5C3DD), fontSize: 13), overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 18),
            Text('Olá, $primeiroNome', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            const Text('HONORÁRIOS MENSAIS', style: TextStyle(color: Color(0xFF9FB0CF), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .6)),
            Text(moeda(receita), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -.5)),
            Text('Previsão anual ${moeda(anual)}', style: const TextStyle(color: Color(0xFFB5C3DD), fontSize: 13)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                _Kpi('Contratos ativos', '${ativos.length}', '$emNeg em negociação', Icons.description_outlined, Cores.azul, Cores.azulClaro, () => irPara(1, situacao: 'Ativo', comAlerta: false)),
                _Kpi('Clientes atendidos', '$nClientes', 'Média ${moeda(nClientes == 0 ? 0 : receita / nClientes)}', Icons.groups_outlined, Cores.azul, Cores.azulClaro, () => irPara(2)),
                _Kpi('Vencimentos', '$ctVenc', 'em até ${d.config.diasAlerta} dias', Icons.event_outlined, ctVenc > 0 ? Cores.aviso : Cores.ok, ctVenc > 0 ? Cores.avisoBg : Cores.okBg, () => irPara(3)),
                _Kpi('Reajustes', '$ctReaj', 'atrasados ou em ${d.config.diasReajuste} dias', Icons.trending_up, ctReaj > 0 ? Cores.perigo : Cores.ok, ctReaj > 0 ? Cores.perigoBg : Cores.okBg, () => irPara(3)),
              ],
            ),
            const SizedBox(height: 16),
            Secao(
              'Requer atenção',
              al.isEmpty
                  ? [const Vazio('Tudo em dia. Nenhum prazo pendente.', icone: Icons.check_circle_outline)]
                  : al.take(6).map((a) => _LinhaAlerta(a)).toList(),
              acao: al.isEmpty ? null : TextButton(onPressed: () => irPara(3), child: const Text('Ver todos')),
              padding: const EdgeInsets.only(bottom: 6),
            ),
            const SizedBox(height: 16),
            Secao(
              'Honorários por serviço',
              servs.isEmpty
                  ? [const Vazio('Cadastre contratos ativos para ver a distribuição.')]
                  : servs.map((k) {
                      final x = porServ[k]!;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Row(children: [
                            Expanded(child: Text(k, style: const TextStyle(color: Cores.texto2, fontSize: 14), overflow: TextOverflow.ellipsis)),
                            Text(moeda(x.v), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
                          ]),
                          const SizedBox(height: 5),
                          Row(children: [
                            Expanded(
                              child: LayoutBuilder(
                                builder: (_, c) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    height: 10,
                                    width: maxS == 0 ? 2 : (c.maxWidth * x.v / maxS).clamp(2, c.maxWidth),
                                    decoration: const BoxDecoration(color: Cores.azul, borderRadius: BorderRadius.horizontal(right: Radius.circular(4))),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(width: 82, child: Text('${x.n} contrato${x.n > 1 ? 's' : ''}', textAlign: TextAlign.right, style: const TextStyle(color: Cores.texto3, fontSize: 12))),
                          ]),
                        ]),
                      );
                    }).toList(),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Kpi extends StatelessWidget {
  final String rotulo, valor, detalhe;
  final IconData icone;
  final Color cor, fundo;
  final VoidCallback aoTocar;
  const _Kpi(this.rotulo, this.valor, this.detalhe, this.icone, this.cor, this.fundo, this.aoTocar);
  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(8)),
                  child: Icon(icone, size: 17, color: cor),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(rotulo, style: const TextStyle(fontSize: 12.5, color: Cores.texto2, fontWeight: FontWeight.w600), maxLines: 2)),
              ]),
              const Spacer(),
              Text(valor, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              Text(detalhe, style: const TextStyle(fontSize: 11.5, color: Cores.texto3), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ),
      );
}

class _LinhaAlerta extends StatelessWidget {
  final Alerta a;
  const _LinhaAlerta(this.a);
  @override
  Widget build(BuildContext context) => ListTile(
        onTap: () => abrirContrato(context, a.contrato.id),
        leading: SizedBox(width: 74, child: Center(child: Selo.alerta(a.grav, prazoCurto(a.dias)))),
        title: Text(app.nomeCliente(a.contrato), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${a.contrato.numero} · ${a.texto}', style: const TextStyle(fontSize: 12.5, color: Cores.texto3), maxLines: 2),
        trailing: const Icon(Icons.chevron_right, color: Cores.texto3),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      );
}

// ================================================================ CONTRATOS
class FiltroContratos {
  String busca = '';
  String situacao = 'Vigentes';
  bool comAlerta = false;
}

class ContratosTela extends StatefulWidget {
  final FiltroContratos filtro;
  const ContratosTela({super.key, required this.filtro});
  @override
  State<ContratosTela> createState() => _ContratosTelaState();
}

class _ContratosTelaState extends State<ContratosTela> {
  static const _situacoes = ['Vigentes', 'Ativo', 'Em negociação', 'Suspenso', 'Encerrado', 'Todos'];

  @override
  Widget build(BuildContext context) {
    final f = widget.filtro;
    final lista = app.dados!.contratos.where((c) {
      if (f.situacao == 'Vigentes' && !c.vigente) return false;
      if (f.situacao != 'Vigentes' && f.situacao != 'Todos' && c.status != f.situacao) return false;
      if (f.comAlerta && app.alertas(c).isEmpty) return false;
      final cl = app.cliente(c.clienteId);
      return bate(f.busca, [c.numero, cl?.razaoSocial, cl?.nomeFantasia, cl?.documento, c.servico, c.objeto, c.responsavel]);
    }).toList()
      ..sort((a, b) => semAcento(app.nomeCliente(a)).compareTo(semAcento(app.nomeCliente(b))));
    final total = lista.fold<double>(0, (a, c) => a + c.valorMensal);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contratos'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: CampoBusca('Cliente, CNPJ, número…', f.busca, (t) => setState(() => f.busca = t))),
            SizedBox(
              height: 48,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), children: [
                FilterChip(
                  avatar: Icon(Icons.warning_amber_rounded, size: 16, color: f.comAlerta ? Cores.aviso : Cores.texto3),
                  label: const Text('Com alerta'),
                  selected: f.comAlerta,
                  onSelected: (v) => setState(() => f.comAlerta = v),
                ),
                const SizedBox(width: 8),
                ..._situacoes.map((s) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(label: Text(s), selected: f.situacao == s, onSelected: (_) => setState(() => f.situacao = s)),
                    )),
              ]),
            ),
          ]),
        ),
      ),
      floatingActionButton: app.usuario.podeEditar
          ? FloatingActionButton.extended(onPressed: () => novoContrato(context), icon: const Icon(Icons.add), label: const Text('Novo contrato'))
          : null,
      body: RefreshIndicator(
        onRefresh: () => _puxarAtualizar(context),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          itemCount: lista.length + 1,
          separatorBuilder: (_, i) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            if (i == 0) {
              return Text('${lista.length} contrato(s) · ${moeda(total)}/mês', style: const TextStyle(color: Cores.texto3, fontSize: 13));
            }
            return CartaoContrato(lista[i - 1]);
          },
        ),
      ),
    );
  }
}

class CartaoContrato extends StatelessWidget {
  final Contrato c;
  final bool mostrarCliente;
  const CartaoContrato(this.c, {super.key, this.mostrarCliente = true});
  @override
  Widget build(BuildContext context) {
    final al = app.alertas(c);
    final pior = al.any((a) => a.grav == Gravidade.perigo) ? Gravidade.perigo : Gravidade.aviso;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => abrirContrato(context, c.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(mostrarCliente ? app.nomeCliente(c) : (c.servico.isEmpty ? c.numero : c.servico),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5), maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 10),
              Text(moeda(c.valorMensal), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
            ]),
            const SizedBox(height: 3),
            Text([c.numero, if (mostrarCliente && c.servico.isNotEmpty) c.servico, if (c.responsavel.isNotEmpty) c.responsavel].join(' · '),
                style: const TextStyle(color: Cores.texto3, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 10),
            Row(children: [
              Selo.status(c.status),
              if (al.isNotEmpty) ...[const SizedBox(width: 6), Selo.alerta(pior, '${al.length} alerta${al.length > 1 ? 's' : ''}')],
              const Spacer(),
              Text(c.dataFim.isEmpty ? 'Prazo indeterminado' : 'Até ${data(c.dataFim)}', style: const TextStyle(color: Cores.texto2, fontSize: 12.5)),
            ]),
          ]),
        ),
      ),
    );
  }
}

// ================================================================ CLIENTES
class ClientesTela extends StatefulWidget {
  const ClientesTela({super.key});
  @override
  State<ClientesTela> createState() => _ClientesTelaState();
}

class _ClientesTelaState extends State<ClientesTela> {
  String _busca = '', _sit = 'Ativos';

  @override
  Widget build(BuildContext context) {
    final lista = app.dados!.clientes.where((c) {
      if (_sit == 'Ativos' && !c.ativo) return false;
      if (_sit == 'Inativos' && c.ativo) return false;
      return bate(_busca, [c.razaoSocial, c.nomeFantasia, c.documento, c.contato, c.email, c.cidade]);
    }).toList()
      ..sort((a, b) => semAcento(a.razaoSocial).compareTo(semAcento(b.razaoSocial)));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clientes'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: CampoBusca('Nome, CNPJ, contato, cidade…', _busca, (t) => setState(() => _busca = t))),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                children: ['Ativos', 'Inativos', 'Todos']
                    .map((s) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(s), selected: _sit == s, onSelected: (_) => setState(() => _sit = s))))
                    .toList(),
              ),
            ),
          ]),
        ),
      ),
      floatingActionButton: app.usuario.podeEditar
          ? FloatingActionButton.extended(onPressed: () => novoCliente(context), icon: const Icon(Icons.person_add_alt), label: const Text('Novo cliente'))
          : null,
      body: RefreshIndicator(
        onRefresh: () => _puxarAtualizar(context),
        child: lista.isEmpty
            ? ListView(children: [Vazio(app.dados!.clientes.isEmpty ? 'Nenhum cliente cadastrado ainda.' : 'Nenhum cliente encontrado.')])
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
                itemCount: lista.length,
                separatorBuilder: (_, i) => const Divider(indent: 72),
                itemBuilder: (_, i) {
                  final c = lista[i];
                  final at = app.contratosDoCliente(c.id).where((x) => x.ativo).toList();
                  final v = at.fold<double>(0, (a, x) => a + x.valorMensal);
                  return ListTile(
                    tileColor: Colors.white,
                    onTap: () => abrirCliente(context, c.id),
                    leading: Avatar(c.razaoSocial),
                    title: Text(c.razaoSocial, style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text([fmtDoc(c.documento), if (c.cidade.isNotEmpty) c.cidade].where((e) => e.isNotEmpty).join(' · '),
                        style: const TextStyle(color: Cores.texto3, fontSize: 12.5)),
                    trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(moeda(v), style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${at.length} ativo(s)', style: const TextStyle(color: Cores.texto3, fontSize: 12)),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}

// ================================================================ PRAZOS
class PrazosTela extends StatefulWidget {
  const PrazosTela({super.key});
  @override
  State<PrazosTela> createState() => _PrazosTelaState();
}

class _PrazosTelaState extends State<PrazosTela> {
  int _h = 90;

  @override
  Widget build(BuildContext context) {
    final al = app.todosAlertas(horizonte: _h);
    Widget grupo(String titulo, String sub, List<CatAlerta> cats) {
      final l = al.where((a) => cats.contains(a.cat)).toList();
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Secao(
          titulo,
          [
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Text(sub, style: const TextStyle(color: Cores.texto3, fontSize: 12.5))),
            if (l.isEmpty) const Vazio('Nada pendente neste período.', icone: Icons.check_circle_outline),
            ...l.map((a) => ListTile(
                  onTap: () => abrirContrato(context, a.contrato.id),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: SizedBox(width: 74, child: Center(child: Selo.alerta(a.dias < 0 || a.dias <= 15 ? Gravidade.perigo : Gravidade.aviso, prazoCurto(a.dias)))),
                  title: Text(app.nomeCliente(a.contrato), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${data(a.data)} · ${a.contrato.numero} · ${moeda(a.contrato.valorMensal)}/mês', style: const TextStyle(fontSize: 12.5, color: Cores.texto3)),
                  trailing: const Icon(Icons.chevron_right, color: Cores.texto3),
                )),
          ],
          acao: Padding(padding: const EdgeInsets.only(right: 8), child: Text('${l.length}', style: const TextStyle(fontWeight: FontWeight.w800, color: Cores.texto2))),
          padding: const EdgeInsets.only(bottom: 6),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vencimentos e reajustes'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              children: [30, 60, 90, 180, 365]
                  .map((n) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text('$n dias'), selected: _h == n, onSelected: (_) => setState(() => _h = n))))
                  .toList(),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => _puxarAtualizar(context),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          grupo('Término de vigência', 'Contratos vigentes que terminam no período. Atrasados sempre aparecem.', [CatAlerta.termino]),
          grupo('Prazo de aviso prévio', 'Último dia para comunicar a não renovação.', [CatAlerta.avisoPrevio]),
          grupo('Reajustes', 'Reajustes previstos ou atrasados.', [CatAlerta.reajuste]),
        ]),
      ),
    );
  }
}
