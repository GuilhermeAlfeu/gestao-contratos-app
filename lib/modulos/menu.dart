// Menu do aplicativo, agrupado como no sistema do escritório.

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../telas/entrada.dart';
import '../telas/relatorios.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';
import 'admin.dart';
import 'conciliacao.dart';
import 'definicoes.dart';
import 'modelos.dart';
import 'modulo.dart';

class _Item {
  final IconData icone;
  final String titulo, sub;
  final int pendentes;
  final void Function(BuildContext) abrir;
  const _Item(this.icone, this.titulo, this.sub, this.abrir, {this.pendentes = 0});
}

_Item _mod(Modulo m, {String? sub}) =>
    _Item(m.icone, m.titulo, sub ?? '${app.registros(m.colecao).length} registro(s)', m.abrir, pendentes: m.pendentes?.call(app.registros(m.colecao)) ?? 0);

_Item _tela(IconData i, String t, String s, Widget Function() tela, {int pendentes = 0}) =>
    _Item(i, t, s, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => tela())), pendentes: pendentes);

class TelaMenu extends StatelessWidget {
  const TelaMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final u = app.usuario, d = app.dados!;
    final pendConc = app.registros('razao').where((x) => (x['conciliadoCom'] ?? 0) == 0).length + app.registros('extrato').where((x) => (x['conciliadoCom'] ?? 0) == 0).length;
    final grupos = <(String, List<_Item>)>[
      (gVisao, [_mod(modPastas), _mod(modEmpresas), _mod(modAssinaturas), _mod(modMovimentacoes), _mod(modAgenda)]),
      (gDocs, [
        _tela(Icons.description_outlined, 'Modelos de Contrato', 'Gerar contrato a partir do modelo', () => const TelaModelos()),
        _mod(modAntigos),
        _mod(modNovos),
        _mod(modAditivos),
        _mod(modCobranca),
        _mod(modRescisao),
        _mod(modPropostas),
      ]),
      (gFin, [_tela(Icons.account_balance_outlined, 'Conciliação bancária', 'Razão × extrato (simulado)', () => const TelaConciliacao(), pendentes: pendConc)]),
      ('Gestão', [_tela(Icons.bar_chart, 'Relatórios', 'Carteira, serviços, responsáveis, 13º…', () => const RelatoriosTela())]),
      ('Sistema', [
        if (u.admin) _tela(Icons.manage_accounts_outlined, 'Usuários', '${d.usuarios.length} usuário(s) de demonstração', () => const TelaUsuarios()),
        if (u.admin) _tela(Icons.receipt_long_outlined, 'Registro de atividades', 'Quem fez o quê e quando', () => const TelaAtividades()),
        if (u.admin) _tela(Icons.tune, 'Configurações', 'Prazos de alerta e serviços', () => const TelaConfig()),
        _tela(Icons.key_outlined, 'Alterar minha senha', '', () => const TelaSenha()),
      ]),
    ];

    Widget item(_Item i) => ListTile(
          tileColor: Cores.superficie,
          leading: Icon(i.icone, color: Cores.azul),
          title: Text(i.titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: i.sub.isEmpty ? null : Text(i.sub, style: TextStyle(color: Cores.texto3, fontSize: 12.5)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (i.pendentes > 0) Badge(label: Text('${i.pendentes}'), backgroundColor: Cores.aviso),
            Icon(Icons.chevron_right, color: Cores.texto3),
          ]),
          onTap: () => i.abrir(context),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Menu')),
      body: ListView(children: [
        Container(
          color: Cores.superficie,
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            Avatar(u.nome, tamanho: 54),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(u.nome, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                Text('${u.login} · ${u.perfilNome}', style: TextStyle(color: Cores.texto3)),
              ]),
            ),
          ]),
        ),
        for (final (titulo, itens) in grupos)
          if (itens.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
              child: Text(titulo.toUpperCase(), style: TextStyle(color: Cores.azul, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
            ),
            for (var k = 0; k < itens.length; k++) ...[item(itens[k]), if (k < itens.length - 1) const Divider(indent: 56)],
          ],
        const SizedBox(height: 18),
        SwitchListTile(
          tileColor: Cores.superficie,
          secondary: Icon(Icons.dark_mode_outlined, color: Cores.texto2),
          title: const Text('Tema escuro', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('Fica salvo neste aparelho', style: TextStyle(color: Cores.texto3, fontSize: 12.5)),
          value: controleTema.escuro,
          onChanged: controleTema.definir,
        ),
        const Divider(indent: 56),
        ListTile(
          tileColor: Cores.superficie,
          leading: Icon(Icons.restart_alt, color: Cores.texto2),
          title: const Text('Restaurar dados de exemplo', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('Ambiente de demonstração · dados fictícios neste aparelho', style: TextStyle(color: Cores.texto3, fontSize: 12.5)),
          onTap: () async {
            final ok = await confirmar(context, 'Restaurar dados de exemplo',
                'Todas as alterações feitas nesta demonstração serão apagadas e os dados fictícios voltarão ao estado inicial. Você será desconectado. Continuar?',
                ok: 'Restaurar', perigo: true);
            if (ok) await app.restaurarExemplo();
          },
        ),
        const Divider(indent: 56),
        ListTile(
          tileColor: Cores.superficie,
          leading: Icon(Icons.info_outline, color: Cores.texto2),
          title: const Text('Sobre', style: TextStyle(fontWeight: FontWeight.w600)),
          onTap: () => showAboutDialog(
            context: context,
            applicationName: 'Gestão de Contratos',
            applicationVersion: 'Protótipo 1.0.0 · Ambiente de demonstração',
            applicationIcon: const Logo(tamanho: 48),
            children: [
              Text(d.config.empresa),
              const SizedBox(height: 8),
              Text('Todos os dados, empresas, pessoas, valores e operações deste aplicativo são fictícios. Nada é enviado para fora do aparelho.',
                  style: TextStyle(color: Cores.texto3)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ListTile(
          tileColor: Cores.superficie,
          leading: Icon(Icons.logout, color: Cores.perigo),
          title: Text('Sair', style: TextStyle(fontWeight: FontWeight.w600, color: Cores.perigo)),
          onTap: () async {
            if (await confirmar(context, 'Sair', 'Deseja sair do aplicativo?', ok: 'Sair')) await app.sair();
          },
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}
