// D&N Express (fictícia): painel de frota e pagamentos com atalhos para os sub-módulos.

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/util.dart';
import '../ui/tema.dart';
import 'definicoes.dart';
import 'modulo.dart';

double _n(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

class TelaDn extends StatelessWidget {
  const TelaDn({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: app, builder: (context, _) => _montar(context));

  Widget _montar(BuildContext context) {
    if (app.dados == null) return const Scaffold();
    final mot = app.registros('dn_motoristas'), fec = app.registros('dn_fechamentos'), ab = app.registros('dn_abastecimentos');
    final abertos = fec.where((f) => f['situacao'] == 'Aberto');
    return Scaffold(
      appBar: AppBar(title: const Text('D&N Express · Frota')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Painel da transportadora D&N Express (empresa e dados fictícios): motoristas, abastecimentos, ocorrências, fechamento e pagamentos simulados.',
            style: TextStyle(color: Cores.texto3, height: 1.4)),
        const SizedBox(height: 12),
        Resumo([
          ('Motoristas ativos', '${mot.where((m) => m['situacao'] == 'Ativo').length}'),
          ('Entregas em aberto', '${abertos.fold<int>(0, (a, f) => a + ((f['entregas'] as num?)?.toInt() ?? 0))}'),
          ('A pagar', moeda(fec.where((f) => f['situacao'] == 'Fechado').fold<double>(0, (a, f) => a + _n(f['liquido'])))),
          ('Combustível (30 dias)', moeda(ab.where((x) => (dias('${x['data']}') ?? -99) >= -30).fold<double>(0, (a, x) => a + _n(x['valor'])))),
        ]),
        const SizedBox(height: 12),
        for (final m in modulosDn)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(m.icone, color: Cores.azul),
              title: Text(m.titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${app.registros(m.colecao).length} registro(s)'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if ((m.pendentes?.call(app.registros(m.colecao)) ?? 0) > 0)
                  Badge(label: Text('${m.pendentes!(app.registros(m.colecao))}'), backgroundColor: Cores.aviso),
                const Icon(Icons.chevron_right, color: Cores.texto3),
              ]),
              onTap: () => m.abrir(context),
            ),
          ),
      ]),
    );
  }
}
