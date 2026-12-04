// Conciliação bancária (simulada): razão contábil × extrato bancário, com lançamentos FICTÍCIOS.
// Não lê extratos reais nem acessa bancos.

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/util.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';
import 'modulo.dart';

const _colRazao = 'razao', _colExtrato = 'extrato';

double _n(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int _id(dynamic v) => v is num ? v.toInt() : 0;

/// Pares (razão, extrato) com o mesmo valor e datas até [tolerancia] dias de distância.
List<(Map<String, dynamic>, Map<String, dynamic>)> paresAutomaticos(List<Map<String, dynamic>> razao, List<Map<String, dynamic>> extrato, int tolerancia) {
  final usados = <int>{}, pares = <(Map<String, dynamic>, Map<String, dynamic>)>[];
  for (final r in razao.where((x) => _id(x['conciliadoCom']) == 0)) {
    Map<String, dynamic>? melhor;
    var dist = 1 << 30;
    for (final e in extrato.where((x) => _id(x['conciliadoCom']) == 0 && !usados.contains(x['id']))) {
      if ((_n(e['valor']) - _n(r['valor'])).abs() > 0.004) continue;
      final d = (dias('${e['data']}')! - dias('${r['data']}')!).abs();
      if (d <= tolerancia && d < dist) {
        dist = d;
        melhor = e;
      }
    }
    if (melhor != null) {
      usados.add(melhor['id'] as int);
      pares.add((r, melhor));
    }
  }
  return pares;
}

class TelaConciliacao extends StatefulWidget {
  const TelaConciliacao({super.key});
  @override
  State<TelaConciliacao> createState() => _TelaConciliacaoState();
}

class _TelaConciliacaoState extends State<TelaConciliacao> {
  int _tolerancia = 3;
  bool _soPendentes = true, _ocupado = false;
  int? _selRazao, _selExtrato;

  Future<void> _conciliar(Map<String, dynamic> r, Map<String, dynamic> e, {bool auto = false}) async {
    final como = auto ? 'automaticamente' : 'manualmente';
    await app.salvarRegistro(_colRazao, {...r, 'conciliadoCom': e['id'], 'situacao': 'Conciliado'}, evento: 'Conciliado $como com o extrato #${e['id']}', rotulo: 'Conciliação');
    await app.salvarRegistro(_colExtrato, {...e, 'conciliadoCom': r['id'], 'situacao': 'Conciliado'}, evento: 'Conciliado $como com o razão #${r['id']}', rotulo: 'Conciliação');
  }

  Future<void> _executar(Future<void> Function() f) async {
    setState(() => _ocupado = true);
    try {
      await f();
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _automatico() => _executar(() async {
        final pares = paresAutomaticos(app.registros(_colRazao), app.registros(_colExtrato), _tolerancia);
        for (final (r, e) in pares) {
          await _conciliar(r, e, auto: true);
        }
        if (mounted) avisar(context, pares.isEmpty ? 'Nenhum par novo encontrado.' : '${pares.length} par(es) conciliado(s).');
      });

  Future<void> _tocar(String col, Map<String, dynamic> x) async {
    if (!podeEditarDados) return;
    if (_id(x['conciliadoCom']) != 0) {
      final outroCol = col == _colRazao ? _colExtrato : _colRazao;
      final outro = app.registro(outroCol, _id(x['conciliadoCom']));
      if (!await confirmar(context, 'Desfazer conciliação', 'Separar este lançamento do par conciliado?', ok: 'Desfazer')) return;
      await _executar(() async {
        await app.salvarRegistro(col, {...x, 'conciliadoCom': 0, 'situacao': 'Pendente'}, evento: 'Conciliação desfeita', rotulo: 'Conciliação');
        if (outro != null) await app.salvarRegistro(outroCol, {...outro, 'conciliadoCom': 0, 'situacao': 'Pendente'}, evento: 'Conciliação desfeita', rotulo: 'Conciliação');
      });
      return;
    }
    setState(() {
      if (col == _colRazao) {
        _selRazao = _selRazao == x['id'] ? null : x['id'] as int;
      } else {
        _selExtrato = _selExtrato == x['id'] ? null : x['id'] as int;
      }
    });
    if (_selRazao != null && _selExtrato != null) {
      final r = app.registro(_colRazao, _selRazao!)!, e = app.registro(_colExtrato, _selExtrato!)!;
      final dif = _n(r['valor']) - _n(e['valor']);
      if (dif.abs() > 0.004 && !await confirmar(context, 'Valores diferentes', 'Razão ${moeda(_n(r['valor']))} × extrato ${moeda(_n(e['valor']))} (diferença de ${moeda(dif.abs())}). Conciliar mesmo assim?', ok: 'Conciliar')) {
        return;
      }
      await _executar(() => _conciliar(r, e));
      setState(() => _selRazao = _selExtrato = null);
    }
  }

  Future<void> _novoExtrato() => _executar(() async {
        // gera 3 lançamentos fictícios novos no extrato (e 2 no razão), para testar a conciliação
        final rnd = Random();
        final v1 = (rnd.nextInt(5000) + 300).toDouble(), v2 = -(rnd.nextInt(900) + 50).toDouble();
        final d = hojeIso();
        await app.salvarRegistro(_colRazao, {'data': d, 'descricao': 'Recebimento honorários (simulado)', 'valor': v1, 'conciliadoCom': 0, 'situacao': 'Pendente'}, rotulo: 'Conciliação');
        await app.salvarRegistro(_colRazao, {'data': d, 'descricao': 'Pagamento fornecedor (simulado)', 'valor': v2, 'conciliadoCom': 0, 'situacao': 'Pendente'}, rotulo: 'Conciliação');
        await app.salvarRegistro(_colExtrato, {'data': addDias(d, 1), 'descricao': 'PIX RECEBIDO (SIMULADO)', 'valor': v1, 'conciliadoCom': 0, 'situacao': 'Pendente'}, rotulo: 'Conciliação');
        await app.salvarRegistro(_colExtrato, {'data': d, 'descricao': 'PAG FORNECEDOR (SIMULADO)', 'valor': v2, 'conciliadoCom': 0, 'situacao': 'Pendente'}, rotulo: 'Conciliação');
        await app.salvarRegistro(_colExtrato, {'data': d, 'descricao': 'TARIFA PACOTE (SIMULADO)', 'valor': -19.9, 'conciliadoCom': 0, 'situacao': 'Pendente'}, rotulo: 'Conciliação');
        if (mounted) avisar(context, 'Extrato simulado importado: 3 lançamentos no banco e 2 no razão.');
      });

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _montar(context));

  Widget _lista(String titulo, String col, List<Map<String, dynamic>> itens, int? sel) {
    final ver = itens.where((x) => !_soPendentes || _id(x['conciliadoCom']) == 0).toList()..sort((a, b) => '${a['data']}'.compareTo('${b['data']}'));
    return Secao('$titulo (${itens.where((x) => _id(x['conciliadoCom']) == 0).length} pendentes)', [
      if (ver.isEmpty) const Text('Nada pendente.', style: TextStyle(color: Cores.texto3)),
      for (final x in ver)
        InkWell(
          onTap: _ocupado ? null : () => _tocar(col, x),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: sel == x['id'] ? Cores.azulClaro : null,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: sel == x['id'] ? Cores.azul : Colors.transparent),
            ),
            child: Row(children: [
              Icon(_id(x['conciliadoCom']) != 0 ? Icons.link : Icons.radio_button_unchecked, size: 18, color: _id(x['conciliadoCom']) != 0 ? Cores.ok : Cores.texto3),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${x['descricao']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(data('${x['data']}'), style: const TextStyle(color: Cores.texto3, fontSize: 12)),
                ]),
              ),
              Text(moeda(_n(x['valor'])), style: TextStyle(fontWeight: FontWeight.w700, color: _n(x['valor']) < 0 ? Cores.perigo : Cores.ok)),
            ]),
          ),
        ),
    ]);
  }

  Widget _montar(BuildContext context) {
    if (app.dados == null) return const Scaffold();
    final razao = app.registros(_colRazao), extrato = app.registros(_colExtrato);
    double soma(List<Map<String, dynamic>> l) => l.where((x) => _id(x['conciliadoCom']) == 0).fold(0, (a, x) => a + _n(x['valor']));
    final sugeridos = paresAutomaticos(razao, extrato, _tolerancia).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Conciliação bancária')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Razão contábil × extrato bancário, com lançamentos fictícios. Toque num lançamento de cada lado para conciliar manualmente; '
            'toque num conciliado para desfazer.', style: TextStyle(color: Cores.texto3, height: 1.4)),
        const SizedBox(height: 12),
        Resumo([
          ('Pendentes razão', '${razao.where((x) => _id(x['conciliadoCom']) == 0).length}'),
          ('Pendentes extrato', '${extrato.where((x) => _id(x['conciliadoCom']) == 0).length}'),
          ('Diferença pendente', moeda(soma(razao) - soma(extrato))),
        ], botoes: [
          if (podeEditarDados)
            FilledButton.icon(
              onPressed: _ocupado ? null : _automatico,
              icon: const Icon(Icons.auto_fix_high, size: 18),
              label: Text('Conciliar automático ($sugeridos)'),
            ),
          if (podeEditarDados)
            OutlinedButton.icon(onPressed: _ocupado ? null : _novoExtrato, icon: const Icon(Icons.upload_file, size: 18), label: const Text('Importar extrato (simulado)')),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            const Text('Tolerância:'),
            const SizedBox(width: 8),
            DropdownButton<int>(
              value: _tolerancia,
              items: const [0, 1, 2, 3, 5, 7].map((d) => DropdownMenuItem(value: d, child: Text(d == 0 ? 'mesmo dia' : '$d dia(s)'))).toList(),
              onChanged: (v) => setState(() => _tolerancia = v ?? 3),
            ),
          ]),
          FilterChip(label: const Text('Só pendentes'), selected: _soPendentes, onSelected: (v) => setState(() => _soPendentes = v)),
        ]),
        if (_ocupado) const LinearProgressIndicator(),
        const SizedBox(height: 8),
        _lista('Razão contábil', _colRazao, razao, _selRazao),
        const SizedBox(height: 12),
        _lista('Extrato bancário', _colExtrato, extrato, _selExtrato),
      ]),
    );
  }
}
