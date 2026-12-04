import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/erros.dart';
import '../core/models.dart';
import '../core/util.dart';
import 'tema.dart';

// ---------------------------------------------------------------- mensagens
void avisar(BuildContext context, String msg, {bool erro = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(erro ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(msg)),
      ]),
      backgroundColor: erro ? Cores.perigo : Cores.navy900,
      duration: Duration(seconds: erro ? 5 : 3),
    ));
}

String mensagemErro(Object e) => e is ApiErro ? e.mensagem : 'Ocorreu um erro: $e';

Future<bool> confirmar(BuildContext context, String titulo, String msg, {String ok = 'Confirmar', bool perigo = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(
          style: perigo ? FilledButton.styleFrom(backgroundColor: Cores.perigo, minimumSize: const Size(0, 40)) : FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r == true;
}

// ---------------------------------------------------------------- selos
class Selo extends StatelessWidget {
  final String texto;
  final Color cor, fundo;
  final IconData? icone;
  const Selo(this.texto, this.cor, this.fundo, {super.key, this.icone});

  factory Selo.status(String s) {
    switch (s) {
      case 'Ativo':
        return Selo(s, Cores.ok, Cores.okBg);
      case 'Em negociação':
        return Selo(s, Cores.azulEscuro, Cores.azulClaro);
      case 'Suspenso':
        return Selo(s, Cores.aviso, Cores.avisoBg);
      default:
        return Selo(s, Cores.neutro, Cores.neutroBg);
    }
  }

  factory Selo.alerta(Gravidade g, String t) =>
      g == Gravidade.perigo ? Selo(t, Cores.perigo, Cores.perigoBg) : Selo(t, Cores.aviso, Cores.avisoBg);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icone != null) ...[Icon(icone!, size: 13, color: cor), const SizedBox(width: 4)],
          Flexible(child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: cor, fontSize: 12, fontWeight: FontWeight.w700))),
        ]),
      );
}

class Avatar extends StatelessWidget {
  final String nome;
  final double tamanho;
  const Avatar(this.nome, {super.key, this.tamanho = 40});
  @override
  Widget build(BuildContext context) => Container(
        width: tamanho,
        height: tamanho,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: Cores.azulClaro, shape: BoxShape.circle),
        child: Text(iniciais(nome), style: TextStyle(color: Cores.azulEscuro, fontWeight: FontWeight.w700, fontSize: tamanho * .36)),
      );
}

// ---------------------------------------------------------------- blocos
class Secao extends StatelessWidget {
  final String titulo;
  final Widget? acao;
  final List<Widget> filhos;
  final EdgeInsets padding;
  const Secao(this.titulo, this.filhos, {super.key, this.acao, this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 16)});
  @override
  Widget build(BuildContext context) => Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
            child: Row(children: [
              Expanded(child: Text(titulo, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700))),
              ?acao,
            ]),
          ),
          Padding(padding: padding, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: filhos)),
        ]),
      );
}

class Vazio extends StatelessWidget {
  final String texto;
  final IconData icone;
  const Vazio(this.texto, {super.key, this.icone = Icons.inbox_outlined});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
        child: Column(children: [
          Icon(icone, size: 42, color: const Color(0xFFC9D1DF)),
          const SizedBox(height: 10),
          Text(texto, textAlign: TextAlign.center, style: const TextStyle(color: Cores.texto3)),
        ]),
      );
}

class Info extends StatelessWidget {
  final String rotulo;
  final String? valor;
  final Widget? filho;
  const Info(this.rotulo, this.valor, {super.key, this.filho});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(rotulo.toUpperCase(), style: const TextStyle(fontSize: 11, letterSpacing: .5, fontWeight: FontWeight.w700, color: Cores.texto3)),
          const SizedBox(height: 3),
          filho ?? Text((valor == null || valor!.isEmpty) ? '—' : valor!, style: const TextStyle(fontSize: 15)),
        ]),
      );
}

class CaixaAlerta extends StatelessWidget {
  final Alerta a;
  const CaixaAlerta(this.a, {super.key});
  @override
  Widget build(BuildContext context) {
    final perigo = a.grav == Gravidade.perigo;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: perigo ? Cores.perigoBg : Cores.avisoBg, borderRadius: BorderRadius.circular(10)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.warning_amber_rounded, size: 20, color: perigo ? Cores.perigo : Cores.aviso),
        const SizedBox(width: 10),
        Expanded(child: Text('${a.texto} (${data(a.data)})', style: TextStyle(color: perigo ? const Color(0xFF8A1C13) : const Color(0xFF6B4500)))),
      ]),
    );
  }
}

/// Faixa colorida do topo das telas de detalhe.
class Cabecalho extends StatelessWidget {
  final List<Widget> filhos;
  const Cabecalho(this.filhos, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Cores.navy800, Cores.navy900], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        child: DefaultTextStyle(
          style: const TextStyle(color: Colors.white),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: filhos),
        ),
      );
}

class Numero extends StatelessWidget {
  final String rotulo, valor;
  const Numero(this.rotulo, this.valor, {super.key});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(rotulo.toUpperCase(), style: const TextStyle(color: Color(0xFF9FB0CF), fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: .5)),
        const SizedBox(height: 2),
        Text(valor, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
      ]);
}

// ---------------------------------------------------------------- campos de formulário
class TituloForm extends StatelessWidget {
  final String texto;
  const TituloForm(this.texto, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(texto.toUpperCase(), style: const TextStyle(color: Cores.azul, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
      );
}

class Espaco extends StatelessWidget {
  const Espaco({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(height: 14);
}

/// Campo de data que abre o calendário.
class CampoData extends StatelessWidget {
  final String rotulo;
  final String valor;
  final ValueChanged<String> aoMudar;
  final bool podeLimpar;
  final String? ajuda;
  final bool habilitado;
  const CampoData(this.rotulo, this.valor, this.aoMudar, {super.key, this.podeLimpar = false, this.ajuda, this.habilitado = true});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: !habilitado
          ? null
          : () async {
              final ini = dataDe(valor) ?? hoje();
              final d = await showDatePicker(
                context: context,
                initialDate: ini,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                locale: const Locale('pt', 'BR'),
              );
              if (d != null) aoMudar(isoDe(d));
            },
      child: InputDecorator(
        isEmpty: valor.isEmpty,
        decoration: InputDecoration(
          labelText: rotulo,
          helperText: ajuda,
          enabled: habilitado,
          suffixIcon: podeLimpar && valor.isNotEmpty && habilitado
              ? IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => aoMudar(''))
              : const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(data(valor), style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}

/// Campo em reais com formatação brasileira.
class CampoMoeda extends StatefulWidget {
  final String rotulo;
  final double valor;
  final ValueChanged<double> aoMudar;
  const CampoMoeda(this.rotulo, this.valor, this.aoMudar, {super.key});
  @override
  State<CampoMoeda> createState() => _CampoMoedaState();
}

class _CampoMoedaState extends State<CampoMoeda> {
  late final TextEditingController _c = TextEditingController(text: widget.valor == 0 ? '' : numBR(widget.valor));
  final _foco = FocusNode();
  @override
  void initState() {
    super.initState();
    _foco.addListener(() {
      if (!_foco.hasFocus && _c.text.trim().isNotEmpty) _c.text = numBR(lerMoeda(_c.text));
    });
  }

  @override
  void didUpdateWidget(CampoMoeda old) {
    super.didUpdateWidget(old);
    if (!_foco.hasFocus && lerMoeda(_c.text) != widget.valor) _c.text = widget.valor == 0 ? '' : numBR(widget.valor);
  }

  @override
  void dispose() {
    _c.dispose();
    _foco.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        focusNode: _foco,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,.]'))],
        decoration: InputDecoration(labelText: widget.rotulo, prefixText: r'R$ ', hintText: '0,00'),
        onChanged: (t) => widget.aoMudar(lerMoeda(t)),
      );
}

class Seletor<T> extends StatelessWidget {
  final String rotulo;
  final T? valor;
  final List<T> opcoes;
  final String Function(T)? texto;
  final ValueChanged<T?> aoMudar;
  const Seletor(this.rotulo, this.valor, this.opcoes, this.aoMudar, {super.key, this.texto});
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
        initialValue: opcoes.contains(valor) ? valor : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: rotulo),
        items: opcoes.map((o) => DropdownMenuItem<T>(value: o, child: Text(texto?.call(o) ?? '$o', overflow: TextOverflow.ellipsis))).toList(),
        onChanged: aoMudar,
      );
}

class Interruptor extends StatelessWidget {
  final String texto;
  final bool valor;
  final ValueChanged<bool> aoMudar;
  const Interruptor(this.texto, this.valor, this.aoMudar, {super.key});
  @override
  Widget build(BuildContext context) => Material(
        // Material (e não Container) para o efeito de toque aparecer sobre o fundo branco
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xFFC9D1DF))),
        child: SwitchListTile(
          value: valor,
          onChanged: aoMudar,
          title: Text(texto, style: const TextStyle(fontSize: 15)),
          dense: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
}

/// Botão de salvar que mostra "Salvando…" enquanto espera o servidor.
class BotaoSalvar extends StatelessWidget {
  final bool salvando;
  final VoidCallback onPressed;
  final String texto;
  final Color? cor;
  const BotaoSalvar({super.key, required this.salvando, required this.onPressed, this.texto = 'Salvar', this.cor});
  @override
  Widget build(BuildContext context) => FilledButton(
        style: cor == null ? null : FilledButton.styleFrom(backgroundColor: cor),
        onPressed: salvando ? null : onPressed,
        child: salvando
            ? const Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                SizedBox(width: 10),
                Text('Salvando…'),
              ])
            : Text(texto),
      );
}

/// Barra inferior fixa com o botão principal da tela.
class RodapeAcao extends StatelessWidget {
  final Widget filho;
  const RodapeAcao(this.filho, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Cores.borda))),
        padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + MediaQuery.of(context).padding.bottom),
        child: filho,
      );
}

class CampoBusca extends StatelessWidget {
  final String dica;
  final String valor;
  final ValueChanged<String> aoMudar;
  const CampoBusca(this.dica, this.valor, this.aoMudar, {super.key});
  @override
  Widget build(BuildContext context) => TextFormField(
        initialValue: valor,
        onChanged: aoMudar,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: dica,
          prefixIcon: const Icon(Icons.search, color: Cores.texto3),
          fillColor: Cores.fundo,
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      );
}
