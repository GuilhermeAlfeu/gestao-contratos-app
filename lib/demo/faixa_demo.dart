import 'package:material_ui/material_ui.dart';

/// Faixa fixa no topo de todas as telas: deixa claro que nada aqui é real.
class FaixaDemo extends StatelessWidget {
  final Widget child;
  const FaixaDemo({super.key, required this.child});

  static const texto = 'AMBIENTE DE DEMONSTRAÇÃO · DADOS FICTÍCIOS';

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Column(children: [
      Container(
        width: double.infinity,
        color: const Color(0xFFF5B800),
        padding: EdgeInsets.only(top: mq.padding.top),
        child: const SizedBox(
          height: 22,
          child: Center(
            child: Text(
              texto,
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .6, color: Color(0xFF3D2E00), decoration: TextDecoration.none),
            ),
          ),
        ),
      ),
      Expanded(
        // a faixa já ocupa a área da barra de status
        child: MediaQuery(
          data: mq.copyWith(padding: mq.padding.copyWith(top: 0), viewPadding: mq.viewPadding.copyWith(top: 0)),
          child: child,
        ),
      ),
    ]);
  }
}
