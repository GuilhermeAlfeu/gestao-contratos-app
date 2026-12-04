import 'package:material_ui/material_ui.dart';

import '../demo/dados_exemplo.dart';
import '../core/app_state.dart';
import '../ui/tema.dart';
import '../ui/widgets.dart';

class Logo extends StatelessWidget {
  final double tamanho;
  const Logo({super.key, this.tamanho = 64});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(tamanho * .22),
        child: Image.asset('assets/logo.png', width: tamanho, height: tamanho),
      );
}

class TelaAbertura extends StatelessWidget {
  const TelaAbertura({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Cores.navy900,
        body: Center(child: Logo(tamanho: 96)),
      );
}

/// Topo azul-marinho das telas de entrada.
class _TopoMarca extends StatelessWidget {
  final String titulo, sub;
  const _TopoMarca(this.titulo, this.sub);
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF2A4A8F), Cores.navy800, Cores.navy900], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 36, 24, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Logo(tamanho: 60),
          const SizedBox(height: 20),
          Text(titulo, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(sub, style: const TextStyle(color: Color(0xFFB5C3DD), fontSize: 14.5, height: 1.4)),
        ]),
      );
}

// ================================================================ login
class TelaLogin extends StatefulWidget {
  const TelaLogin({super.key});
  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  late final _u = TextEditingController(text: app.usuarioLembrado);
  final _s = TextEditingController();
  late bool _lembrar = app.usuarioLembrado.isNotEmpty;
  bool _ver = false, _entrando = false;
  String? _erro;

  Future<void> _entrar() async {
    if (_u.text.trim().isEmpty || _s.text.isEmpty) return setState(() => _erro = 'Informe usuário e senha.');
    setState(() {
      _entrando = true;
      _erro = null;
    });
    try {
      await app.entrar(_u.text.trim().toLowerCase(), _s.text, _lembrar);
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = mensagemErro(e);
          _s.clear();
        });
      }
    } finally {
      if (mounted) setState(() => _entrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(children: [
          const _TopoMarca('Gestão de Contratos', 'Contelb Contabilidade e Auditoria'),
          Padding(
            padding: const EdgeInsets.all(24),
            child: AutofillGroup(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Entrar', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Use seu usuário e senha do sistema.', style: TextStyle(color: Cores.texto3)),
                const SizedBox(height: 20),
                if (_erro != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Cores.perigoBg, borderRadius: BorderRadius.circular(10)),
                    child: Text(_erro!, style: const TextStyle(color: Cores.perigo)),
                  ),
                TextField(
                  controller: _u,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Usuário', prefixIcon: Icon(Icons.person_outline)),
                ),
                const Espaco(),
                TextField(
                  controller: _s,
                  obscureText: !_ver,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _entrar(),
                  decoration: InputDecoration(
                    labelText: 'Senha',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => _ver = !_ver)),
                  ),
                ),
                CheckboxListTile(
                  value: _lembrar,
                  onChanged: (v) => setState(() => _lembrar = v ?? false),
                  title: const Text('Lembrar meu usuário'),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
                const SizedBox(height: 6),
                BotaoSalvar(salvando: _entrando, onPressed: _entrar, texto: 'Entrar'),
                const SizedBox(height: 24),
                const Text('Esqueceu a senha? Peça ao administrador para redefini-la.', textAlign: TextAlign.center, style: TextStyle(color: Cores.texto3, fontSize: 13)),
                const SizedBox(height: 16),
                _UsuariosDemo(onEscolher: (login) {
                  setState(() {
                    _u.text = login;
                    _s.text = senhaDemo;
                    _erro = null;
                  });
                }),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Usuários fictícios do ambiente de demonstração (toque para preencher).
class _UsuariosDemo extends StatelessWidget {
  final void Function(String login) onEscolher;
  const _UsuariosDemo({required this.onEscolher});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Cores.avisoBg, borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Usuários de demonstração', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF6B4500))),
          const SizedBox(height: 2),
          const Text('Senha de todos: $senhaDemo. Toque para preencher.', style: TextStyle(color: Color(0xFF6B4500), fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in usuariosDemo.entries)
              ActionChip(label: Text('${e.key} · ${e.value}'), onPressed: () => onEscolher(e.key)),
          ]),
        ]),
      );
}

// ================================================================ senha
class TelaSenha extends StatefulWidget {
  final bool obrigatoria;
  const TelaSenha({super.key, this.obrigatoria = false});
  @override
  State<TelaSenha> createState() => _TelaSenhaState();
}

class _TelaSenhaState extends State<TelaSenha> {
  final _atual = TextEditingController(), _nova = TextEditingController(), _nova2 = TextEditingController();
  bool _salvando = false;
  String? _erro;

  Future<void> _salvar() async {
    String? e;
    if (_atual.text.isEmpty) {
      e = 'Informe a senha atual.';
    } else if (_nova.text.length < 6) {
      e = 'A nova senha deve ter pelo menos 6 caracteres.';
    } else if (_nova.text != _nova2.text) {
      e = 'As senhas novas não conferem.';
    }
    if (e != null) return setState(() => _erro = e);
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await app.trocarSenha(_atual.text, _nova.text);
      if (!mounted) return;
      avisar(context, 'Senha alterada com sucesso.');
      if (!widget.obrigatoria) Navigator.pop(context);
    } catch (x) {
      if (mounted) setState(() => _erro = mensagemErro(x));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.obrigatoria ? 'Crie uma nova senha' : 'Alterar minha senha'),
        automaticallyImplyLeading: !widget.obrigatoria,
        actions: [if (widget.obrigatoria) TextButton(onPressed: app.sair, child: const Text('Sair'))],
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        if (widget.obrigatoria)
          Container(
            margin: const EdgeInsets.only(bottom: 18),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Cores.avisoBg, borderRadius: BorderRadius.circular(10)),
            child: const Text('Por segurança, troque a senha provisória antes de continuar.', style: TextStyle(color: Color(0xFF6B4500))),
          ),
        if (_erro != null)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Cores.perigoBg, borderRadius: BorderRadius.circular(10)),
            child: Text(_erro!, style: const TextStyle(color: Cores.perigo)),
          ),
        TextField(controller: _atual, obscureText: true, decoration: const InputDecoration(labelText: 'Senha atual')),
        const Espaco(),
        TextField(controller: _nova, obscureText: true, decoration: const InputDecoration(labelText: 'Nova senha', helperText: 'Mínimo de 6 caracteres. Evite datas e nomes.')),
        const Espaco(),
        TextField(controller: _nova2, obscureText: true, decoration: const InputDecoration(labelText: 'Repita a nova senha'), onSubmitted: (_) => _salvar()),
        const SizedBox(height: 24),
        BotaoSalvar(salvando: _salvando, onPressed: _salvar, texto: 'Salvar nova senha'),
      ]),
    );
  }
}
