import 'package:flutter_test/flutter_test.dart';

import 'package:gestao_contratos/core/util.dart';
import 'package:gestao_contratos/demo/consultas_ficticias.dart';
import 'package:gestao_contratos/demo/dados_exemplo.dart';

void main() {
  test('consulta de CNPJ é simulada, estável e marcada como fictícia', () async {
    final cnpj = cnpjFicticio('123456780001');
    final a = await consultarCnpjFicticio(cnpj), b = await consultarCnpjFicticio(cnpj);
    expect(a.razaoSocial, b.razaoSocial);
    expect(a.razaoSocial, contains('(fictícia)'));
    expect(a.email, endsWith('.exemplo'));
    expect(soDig(a.telefone).length, 11);
    expect(soDig(a.cep).length, 8);
  });

  test('consulta de CEP é simulada', () async {
    final e = await consultarCepFicticio('74000123');
    expect(e!.cidade, 'Goiânia');
    expect(e.uf, 'GO');
    expect(await consultarCepFicticio('123'), isNull);
  });
}
