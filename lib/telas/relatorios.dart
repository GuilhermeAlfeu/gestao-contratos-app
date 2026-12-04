import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/util.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';
import 'contrato.dart';

class _Linha {
  final String titulo, sub, valor;
  final String? detalhe;
  final int? contratoId;
  final double peso; // 0..1 para a barra
  _Linha(this.titulo, this.sub, this.valor, {this.detalhe, this.contratoId, this.peso = -1});
}

class _Rel {
  final String titulo, descricao;
  final IconData icone;
  final ({List<_Linha> linhas, String total}) Function() gerar;
  _Rel(this.titulo, this.descricao, this.icone, this.gerar);
}

List<_Rel> _relatorios() {
  List<Contrato> ativos() => app.dados!.contratos.where((c) => c.ativo).toList();

  ({List<_Linha> linhas, String total}) agrupar(String Function(Contrato) chave) {
    final g = <String, ({double v, double a, int n, Set<int> cl})>{};
    final at = ativos();
    final total = at.fold<double>(0, (s, c) => s + c.valorMensal);
    for (final c in at) {
      final k = chave(c).isEmpty ? 'Não informado' : chave(c);
      final x = g[k];
      g[k] = (v: (x?.v ?? 0) + c.valorMensal, a: (x?.a ?? 0) + c.valorAnual, n: (x?.n ?? 0) + 1, cl: {...?x?.cl, c.clienteId});
    }
    final ks = g.keys.toList()..sort((a, b) => g[b]!.v.compareTo(g[a]!.v));
    final max = ks.isEmpty ? 1.0 : g[ks.first]!.v;
    return (
      linhas: ks.map((k) {
        final x = g[k]!;
        final pct = total == 0 ? 0 : x.v / total * 100;
        return _Linha(k, '${x.n} contrato(s) · ${x.cl.length} cliente(s) · ${pct.toStringAsFixed(1).replaceAll('.', ',')}%', moeda(x.v),
            detalhe: 'Anual ${moeda(x.a)}', peso: max == 0 ? 0 : x.v / max);
      }).toList(),
      total: '${moeda(total)}/mês',
    );
  }

  ({List<_Linha> linhas, String total}) periodo(bool Function(Contrato) filtro, String Function(Contrato) dataDe, String rotulo) {
    final l = app.dados!.contratos.where(filtro).toList()..sort((a, b) => dataDe(a).compareTo(dataDe(b)));
    return (
      linhas: l.map((c) => _Linha(app.nomeCliente(c), '${c.numero} · ${c.servico}', moeda(c.valorMensal), detalhe: '$rotulo ${data(dataDe(c))}', contratoId: c.id)).toList(),
      total: '${l.length} contrato(s) · ${moeda(l.fold<double>(0, (s, c) => s + c.valorMensal))}/mês',
    );
  }

  final ini = hojeIso(), fim90 = addDias(hojeIso(), 90), ini90 = addDias(hojeIso(), -90);
  bool entre(String d, String a, String b) => d.isNotEmpty && d.compareTo(a) >= 0 && d.compareTo(b) <= 0;

  return [
    _Rel('Carteira de contratos ativos', 'Todos os contratos ativos com valores', Icons.folder_open_outlined, () {
      final at = ativos()..sort((a, b) => semAcento(app.nomeCliente(a)).compareTo(semAcento(app.nomeCliente(b))));
      return (
        linhas: at.map((c) => _Linha(app.nomeCliente(c), '${c.numero} · ${c.servico}', moeda(c.valorMensal), detalhe: c.responsavel, contratoId: c.id)).toList(),
        total: '${at.length} contrato(s) · ${moeda(at.fold<double>(0, (s, c) => s + c.valorMensal))}/mês',
      );
    }),
    _Rel('Honorários por serviço', 'Receita mensal e anual por tipo de serviço', Icons.pie_chart_outline, () => agrupar((c) => c.servico)),
    _Rel('Honorários por responsável', 'Carteira de cada responsável', Icons.badge_outlined, () => agrupar((c) => c.responsavel)),
    _Rel('Ranking de clientes', 'Clientes por valor de honorários', Icons.emoji_events_outlined, () => agrupar(app.nomeCliente)),
    _Rel('Vencimentos (próximos 90 dias)', 'Contratos que terminam no período', Icons.event_busy_outlined,
        () => periodo((c) => c.vigente && entre(c.dataFim, ini, fim90), (c) => c.dataFim, 'Termina em')),
    _Rel('Reajustes (próximos 90 dias)', 'Reajustes previstos no período', Icons.trending_up,
        () => periodo((c) => c.vigente && c.temReajuste && entre(c.proximoReajuste, ini, fim90), (c) => c.proximoReajuste, 'Reajuste em')),
    _Rel('Novos (últimos 90 dias)', 'Contratos iniciados no período', Icons.fiber_new_outlined,
        () => periodo((c) => entre(c.dataInicio, ini90, ini), (c) => c.dataInicio, 'Início em')),
    _Rel('Encerrados (últimos 90 dias)', 'Saídas da carteira', Icons.cancel_outlined,
        () => periodo((c) => c.status == 'Encerrado' && entre(c.dataFim, ini90, ini), (c) => c.dataFim, 'Encerrado em')),
    _Rel('Previsão de 13º honorário', 'Contratos ativos que cobram 13º', Icons.card_giftcard_outlined, () {
      final l = ativos().where((c) => c.decimoTerceiro).toList()..sort((a, b) => semAcento(app.nomeCliente(a)).compareTo(semAcento(app.nomeCliente(b))));
      return (
        linhas: l.map((c) => _Linha(app.nomeCliente(c), '${c.numero} · ${c.servico}', moeda(c.valorMensal), contratoId: c.id)).toList(),
        total: '${l.length} contrato(s) · ${moeda(l.fold<double>(0, (s, c) => s + c.valorMensal))}',
      );
    }),
  ];
}

class RelatoriosTela extends StatelessWidget {
  const RelatoriosTela({super.key});
  @override
  Widget build(BuildContext context) {
    final rels = _relatorios();
    return Scaffold(
      appBar: AppBar(title: const Text('Relatórios')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: rels.length + 1,
        separatorBuilder: (_, i) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          if (i == rels.length) {
            return const Padding(
              padding: EdgeInsets.all(8),
              child: Text('Para exportar para Excel ou imprimir, use o sistema no computador.', textAlign: TextAlign.center, style: TextStyle(color: Cores.texto3, fontSize: 12.5)),
            );
          }
          final r = rels[i];
          return Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: Cores.azulClaro, borderRadius: BorderRadius.circular(10)),
                child: Icon(r.icone, color: Cores.azul),
              ),
              title: Text(r.titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(r.descricao, style: const TextStyle(color: Cores.texto3, fontSize: 12.5)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _TelaRelatorio(i))),
            ),
          );
        },
      ),
    );
  }
}

class _TelaRelatorio extends StatelessWidget {
  final int indice;
  const _TelaRelatorio(this.indice);
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        if (!app.logado) return const Scaffold();
        final r = _relatorios()[indice];
        final g = r.gerar();
        return Scaffold(
          appBar: AppBar(title: Text(r.titulo)),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Cores.navy800, borderRadius: BorderRadius.circular(14)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('POSIÇÃO EM ${data(hojeIso())}', style: const TextStyle(color: Color(0xFF9FB0CF), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .5)),
                const SizedBox(height: 4),
                Text(g.total, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
              ]),
            ),
            const SizedBox(height: 14),
            if (g.linhas.isEmpty) const Card(child: Vazio('Nenhum registro para este relatório.')),
            if (g.linhas.isNotEmpty)
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < g.linhas.length; i++) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      _ItemRel(g.linhas[i]),
                    ],
                  ],
                ),
              ),
          ]),
        );
      },
    );
  }
}

class _ItemRel extends StatelessWidget {
  final _Linha l;
  const _ItemRel(this.l);
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: l.contratoId == null ? null : () => abrirContrato(context, l.contratoId!),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(l.titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5))),
              const SizedBox(width: 10),
              Text(l.valor, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              Expanded(child: Text(l.sub, style: const TextStyle(color: Cores.texto3, fontSize: 12.5))),
              if (l.detalhe != null && l.detalhe!.isNotEmpty) Text(l.detalhe!, style: const TextStyle(color: Cores.texto2, fontSize: 12.5)),
            ]),
            if (l.peso >= 0) ...[
              const SizedBox(height: 7),
              LayoutBuilder(
                builder: (_, c) => Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 8,
                    width: (c.maxWidth * l.peso).clamp(2, c.maxWidth),
                    decoration: const BoxDecoration(color: Cores.azul, borderRadius: BorderRadius.horizontal(right: Radius.circular(4))),
                  ),
                ),
              ),
            ],
          ]),
        ),
      );
}
