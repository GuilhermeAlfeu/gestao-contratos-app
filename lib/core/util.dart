import 'package:intl/intl.dart';

final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
final _num2 = NumberFormat('#,##0.00', 'pt_BR');
final _dataFmt = DateFormat('dd/MM/yyyy');

String moeda(num? v) => _moeda.format(v ?? 0);
String numBR(num? v) => _num2.format(v ?? 0);

/// Lê "1.234,56", "1234.56" ou "R$ 1.234,56".
double lerMoeda(String t) {
  var s = t.replaceAll(RegExp(r'[^\d,.\-]'), '');
  if (s.contains(',')) s = s.replaceAll('.', '').replaceAll(',', '.');
  final n = double.tryParse(s);
  return n == null ? 0 : (n * 100).roundToDouble() / 100;
}

DateTime hoje() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

String _p2(int n) => n.toString().padLeft(2, '0');
String isoDe(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_p2(d.month)}-${_p2(d.day)}';
String hojeIso() => isoDe(hoje());

DateTime? dataDe(String? iso) {
  if (iso == null || iso.length < 10) return null;
  final p = iso.substring(0, 10).split('-');
  if (p.length != 3) return null;
  final a = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
  if (a == null || m == null || d == null) return null;
  return DateTime(a, m, d);
}

String data(String? iso) {
  final d = dataDe(iso);
  return d == null ? '' : _dataFmt.format(d);
}

String dataHora(String? s) {
  if (s == null || s.isEmpty) return '';
  final p = s.split(' ');
  return data(p[0]) + (p.length > 1 && p[1].length >= 5 ? ' ${p[1].substring(0, 5)}' : '');
}

/// Dias entre hoje e a data (negativo = passou).
int? dias(String? iso) {
  final d = dataDe(iso);
  if (d == null) return null;
  final h = hoje();
  return DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(h.year, h.month, h.day)).inDays;
}

String addMeses(String? iso, int n) {
  final d = dataDe(iso) ?? hoje();
  final alvo = DateTime(d.year, d.month + n, 1);
  final ultimo = DateTime(alvo.year, alvo.month + 1, 0).day;
  return isoDe(DateTime(alvo.year, alvo.month, d.day > ultimo ? ultimo : d.day));
}

String addDias(String iso, int n) {
  final d = dataDe(iso)!;
  return isoDe(DateTime(d.year, d.month, d.day + n));
}

String prazoTxt(int n) {
  if (n == 0) return 'hoje';
  if (n == 1) return 'amanhã';
  if (n == -1) return 'ontem';
  return n > 0 ? 'em $n dias' : 'há ${-n} dias';
}

String prazoCurto(int n) => n < 0 ? 'Atrasado' : n == 0 ? 'Hoje' : n == 1 ? 'Amanhã' : '$n dias';

const _de = 'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ';
const _para = 'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN';
String semAcento(String? t) {
  final b = StringBuffer();
  for (final r in (t ?? '').runes) {
    final c = String.fromCharCode(r);
    final i = _de.indexOf(c);
    b.write(i >= 0 ? _para[i] : c);
  }
  return b.toString().toLowerCase();
}

String soDig(String? t) => (t ?? '').replaceAll(RegExp(r'\D'), '');

/// Busca por várias palavras (sem acento) ou por números (CPF/CNPJ/telefone).
bool bate(String busca, List<String?> campos) {
  final b = semAcento(busca).trim();
  if (b.isEmpty) return true;
  final alvo = semAcento(campos.whereType<String>().join(' '));
  if (b.split(RegExp(r'\s+')).every(alvo.contains)) return true;
  final dig = soDig(b);
  return dig.length >= 3 && soDig(campos.whereType<String>().join(' ')).contains(dig);
}

String fmtDoc(String? t) {
  final d = soDig(t);
  if (d.length == 11) return '${d.substring(0, 3)}.${d.substring(3, 6)}.${d.substring(6, 9)}-${d.substring(9)}';
  if (d.length == 14) return '${d.substring(0, 2)}.${d.substring(2, 5)}.${d.substring(5, 8)}/${d.substring(8, 12)}-${d.substring(12)}';
  return t ?? '';
}

String fmtFone(String? t) {
  final d = soDig(t);
  if (d.length == 11) return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
  if (d.length == 10) return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
  return t ?? '';
}

String fmtCep(String? t) {
  final d = soDig(t);
  return d.length == 8 ? '${d.substring(0, 5)}-${d.substring(5)}' : (t ?? '');
}

bool cpfValido(String? c) {
  final d = soDig(c);
  if (d.length != 11 || RegExp(r'^(\d)\1+$').hasMatch(d)) return false;
  for (var t = 9; t < 11; t++) {
    var s = 0;
    for (var i = 0; i < t; i++) {
      s += int.parse(d[i]) * (t + 1 - i);
    }
    if (((s * 10) % 11) % 10 != int.parse(d[t])) return false;
  }
  return true;
}

bool cnpjValido(String? c) {
  final d = soDig(c);
  if (d.length != 14 || RegExp(r'^(\d)\1+$').hasMatch(d)) return false;
  int calc(int n) {
    var s = 0, p = n - 7;
    for (var i = 0; i < n; i++) {
      s += int.parse(d[i]) * p--;
      if (p < 2) p = 9;
    }
    final r = s % 11;
    return r < 2 ? 0 : 11 - r;
  }

  return calc(12) == int.parse(d[12]) && calc(13) == int.parse(d[13]);
}

String iniciais(String? n) {
  // ignora palavras que não começam com letra, como "(fictícia)"
  final p = (n ?? '?').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty && RegExp(r'^[A-Za-zÀ-ÿ]').hasMatch(e)).toList();
  if (p.isEmpty) return '?';
  return (p.first[0] + (p.length > 1 ? p.last[0] : '')).toUpperCase();
}
