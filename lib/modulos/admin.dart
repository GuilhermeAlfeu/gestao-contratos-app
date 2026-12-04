// Administração do protótipo: usuários de demonstração, registro de atividades e configurações.

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/util.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';

// ================================================================ usuários
class TelaUsuarios extends StatelessWidget {
  const TelaUsuarios({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          if (app.dados == null) return const Scaffold();
          final us = [...app.dados!.usuarios]..sort((a, b) => a.nome.compareTo(b.nome));
          return Scaffold(
            appBar: AppBar(title: const Text('Usuários')),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TelaFormUsuario())),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Novo usuário'),
            ),
            body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 96), children: [
              const Text('Usuários fictícios da demonstração. Senha nova ou redefinida obriga a troca no próximo acesso.', style: TextStyle(color: Cores.texto3)),
              const SizedBox(height: 12),
              for (final u in us)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Avatar(u.nome),
                    title: Text(u.nome, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${u.login} · ${u.perfilNome}${u.ultimoAcesso.isEmpty ? '' : ' · último acesso ${dataHora(u.ultimoAcesso)}'}'),
                    trailing: u.ativo ? null : Selo('Inativo', Cores.neutro, Cores.neutroBg),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TelaFormUsuario(usuario: u))),
                  ),
                ),
            ]),
          );
        },
      );
}

class TelaFormUsuario extends StatefulWidget {
  final Usuario? usuario;
  const TelaFormUsuario({super.key, this.usuario});
  @override
  State<TelaFormUsuario> createState() => _TelaFormUsuarioState();
}

class _TelaFormUsuarioState extends State<TelaFormUsuario> {
  late final _nome = TextEditingController(text: widget.usuario?.nome);
  late final _login = TextEditingController(text: widget.usuario?.login);
  late final _email = TextEditingController(text: widget.usuario?.email);
  final _senha = TextEditingController();
  late String _perfil = widget.usuario?.perfil ?? 'usuario';
  late bool _ativo = widget.usuario?.ativo ?? true;
  bool _salvando = false;

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    try {
      await app.salvarUsuario({
        if (widget.usuario != null) 'id': widget.usuario!.id,
        'nome': _nome.text.trim(),
        'login': _login.text.trim(),
        'email': _email.text.trim(),
        'perfil': _perfil,
        'ativo': _ativo,
        'senha': _senha.text,
      });
      if (!mounted) return;
      Navigator.pop(context);
      avisar(context, 'Usuário salvo.');
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.usuario == null ? 'Novo usuário' : 'Editar usuário')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _nome, decoration: const InputDecoration(labelText: 'Nome *')),
          const Espaco(),
          TextField(controller: _login, autocorrect: false, decoration: const InputDecoration(labelText: 'Usuário de acesso *', helperText: 'Letras minúsculas, números, ponto ou hífen')),
          const Espaco(),
          TextField(controller: _email, decoration: const InputDecoration(labelText: 'E-mail (fictício)')),
          const Espaco(),
          Seletor<String>('Perfil', _perfil, perfis.keys.toList(), (v) => setState(() => _perfil = v ?? _perfil), texto: (k) => perfis[k]!),
          const Espaco(),
          Interruptor('Usuário ativo', _ativo, (v) => setState(() => _ativo = v)),
          const Espaco(),
          TextField(
            controller: _senha,
            obscureText: true,
            decoration: InputDecoration(
              labelText: widget.usuario == null ? 'Senha inicial *' : 'Nova senha (deixe em branco para manter)',
              helperText: 'Mínimo de 6 caracteres. O usuário troca no próximo acesso.',
            ),
          ),
        ]),
        bottomNavigationBar: RodapeAcao(BotaoSalvar(salvando: _salvando, onPressed: _salvar)),
      );
}

// ================================================================ atividades
class TelaAtividades extends StatefulWidget {
  const TelaAtividades({super.key});
  @override
  State<TelaAtividades> createState() => _TelaAtividadesState();
}

class _TelaAtividadesState extends State<TelaAtividades> {
  String _busca = '';
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final log = (app.dados?.log ?? const []).where((l) => bate(_busca, ['${l['usuario']}', '${l['acao']}'])).toList();
          return Scaffold(
            appBar: AppBar(title: const Text('Registro de atividades')),
            body: ListView(padding: const EdgeInsets.all(16), children: [
              CampoBusca('Buscar por usuário ou ação…', _busca, (v) => setState(() => _busca = v)),
              const SizedBox(height: 10),
              if (log.isEmpty) const Vazio('Nenhuma atividade.'),
              for (final l in log)
                Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    dense: true,
                    title: Text('${l['acao']}'),
                    subtitle: Text('${dataHora('${l['em']}')} · ${l['usuario']}'),
                  ),
                ),
            ]),
          );
        },
      );
}

// ================================================================ configurações
class TelaConfig extends StatefulWidget {
  const TelaConfig({super.key});
  @override
  State<TelaConfig> createState() => _TelaConfigState();
}

class _TelaConfigState extends State<TelaConfig> {
  late final _empresa = TextEditingController(text: app.config.empresa);
  late final _alerta = TextEditingController(text: '${app.config.diasAlerta}');
  late final _reajuste = TextEditingController(text: '${app.config.diasReajuste}');
  late final _servicos = TextEditingController(text: app.config.servicos.join('\n'));
  bool _salvando = false;

  Future<void> _salvar() async {
    setState(() => _salvando = true);
    try {
      await app.salvarConfig({
        'empresa': _empresa.text.trim(),
        'diasAlerta': int.tryParse(_alerta.text) ?? 0,
        'diasReajuste': int.tryParse(_reajuste.text) ?? 0,
        'servicos': _servicos.text.split('\n'),
      });
      if (!mounted) return;
      Navigator.pop(context);
      avisar(context, 'Configurações salvas.');
    } catch (e) {
      if (mounted) avisar(context, mensagemErro(e), erro: true);
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Configurações')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _empresa, decoration: const InputDecoration(labelText: 'Nome da empresa')),
          const Espaco(),
          TextField(controller: _alerta, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Avisar término e aviso prévio com quantos dias', suffixText: 'dias')),
          const Espaco(),
          TextField(controller: _reajuste, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Avisar reajuste com quantos dias', suffixText: 'dias')),
          const Espaco(),
          TextField(controller: _servicos, maxLines: 8, decoration: const InputDecoration(labelText: 'Serviços (um por linha)')),
        ]),
        bottomNavigationBar: RodapeAcao(BotaoSalvar(salvando: _salvando, onPressed: _salvar)),
      );
}
