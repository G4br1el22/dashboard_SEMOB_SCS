import 'package:intl/intl.dart';

import '../models/filtros.dart';

final _int = NumberFormat('#,##0', 'pt_BR');
final _dec = NumberFormat('#,##0.0', 'pt_BR');

String fmtInt(num? v) => v == null ? '—' : _int.format(v);

/// 58300 -> "58,3 mil"
String fmtMil(num? v) => v == null ? '—' : '${_dec.format(v / 1000)} mil';

/// Eixo: 3000 -> "3 mil", 1500 -> "1,5 mil", 2000000 -> "2 mi"
String fmtEixo(num v) {
  if (v == 0) return '0';
  if (v >= 1000000) {
    final x = v / 1000000;
    return '${x == x.roundToDouble() ? x.round() : _dec.format(x)} mi';
  }
  if (v >= 1000) {
    final x = v / 1000;
    return '${x == x.roundToDouble() ? x.round() : _dec.format(x)} mil';
  }
  return fmtInt(v);
}

String fmtPct(double? v) => v == null ? '—' : '${_dec.format(v)}%';

/// Subtítulo do cabeçalho conforme o período exibido.
String fmtSubtitulo(DateTime inicio, DateTime fim, Periodo periodo) {
  if (inicio == fim) {
    final dia = DateFormat('EEEE', 'pt_BR').format(inicio).split('-').first;
    final cap = dia[0].toUpperCase() + dia.substring(1);
    final data = DateFormat("d 'de' MMMM 'de' y", 'pt_BR').format(inicio);
    return '$cap, $data';
  }
  final f = DateFormat('dd/MM/yyyy');
  final sufixo = switch (periodo) {
    Periodo.semana => ' · últimos 7 dias',
    Periodo.quinzena => ' · últimos 15 dias',
    Periodo.mes => ' · últimos 30 dias',
    _ => '',
  };
  return '${f.format(inicio)} a ${f.format(fim)}$sufixo';
}

/// Escolhe um intervalo "redondo" de forma que o eixo Y tenha até 5 divisões.
double intervaloEixo(double maxValor) {
  const passos = [
    1,
    2,
    5,
    10,
    20,
    50,
    100,
    200,
    500,
    1000,
    2000,
    3000,
    5000,
    10000,
    20000,
    25000,
    50000,
    100000,
    200000,
    500000,
    1000000
  ];
  for (final p in passos) {
    if (maxValor / p <= 5) return p.toDouble();
  }
  return 1000000;
}

/// 6.2 -> "6,2"
String fmtDecimal(num? v) => v == null ? '—' : _dec.format(v);

final _dec2 = NumberFormat('#,##0.00', 'pt_BR');

/// 5.0568 -> "5,06"
String fmtDecimal2(num? v) => v == null ? '—' : _dec2.format(v);

/// Tempo decorrido em texto: "agora mesmo", "há 6 min", "há 2 h", "há 3 d".
String fmtHa(DateTime t) {
  final m = DateTime.now().difference(t).inMinutes;
  if (m < 1) return 'agora mesmo';
  if (m < 60) return 'há $m min';
  final h = m ~/ 60;
  if (h < 24) return 'há $h h';
  return 'há ${h ~/ 24} d';
}

/// Quilometragem para os cartões: sem casas decimais acima de mil.
String fmtKm(num? v) =>
    v == null ? '—' : '${v.abs() >= 1000 ? fmtInt(v) : fmtDecimal(v)} km';

/// Valor em reais para os cartões: centavos só aparecem abaixo de mil.
String fmtReais(num? v) =>
    v == null ? '—' : 'R\$ ${v.abs() >= 1000 ? fmtInt(v) : fmtDecimal2(v)}';

/// "08/09/2026"
String fmtData(DateTime d) => DateFormat('dd/MM/yyyy').format(d);
