import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import 'cartao.dart';

/// Uma série do gráfico. Valor null significa "sem dado naquele dia".
class Serie {
  final String nome;
  final Color cor;
  final List<double?> valores;
  const Serie(this.nome, this.cor, this.valores);
}

/// Gráfico por dia. Até 45 dias usa barras (mais fácil de ler de longe);
/// em períodos maiores vira linha, porque as barras ficariam finas demais.
class GraficoSerie extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final List<String> rotulos;
  final List<Serie> series;
  final String Function(double) formatarValor;

  const GraficoSerie({
    super.key,
    required this.titulo,
    this.subtitulo,
    required this.rotulos,
    required this.series,
    this.formatarValor = _inteiro,
  });

  static String _inteiro(double v) => fmtInt(v);

  static const _eixo = TextStyle(fontSize: 11.5, color: AppColors.textoSuave);

  @override
  Widget build(BuildContext context) {
    final todos = series.expand((s) => s.valores).whereType<double>().toList();
    final maior = todos.fold<double>(0, max);
    final passo = intervaloEixo(maior);
    final topo = max(passo, (maior / passo).ceil() * passo);
    final n = rotulos.length;

    return Cartao(
      titulo: titulo,
      subtitulo: subtitulo,
      acao: Wrap(spacing: 14, children: [
        for (final s in series) _Legenda(cor: s.cor, texto: s.nome),
      ]),
      child: todos.isEmpty
          ? const SemDados()
          : n > 45
              ? LineChart(_linhas(topo, passo, n))
              : BarChart(_barras(topo, passo, n)),
    );
  }

  FlTitlesData _titulos(double passo, int n) => FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 50,
            interval: passo,
            getTitlesWidget: (v, _) => Text(fmtEixo(v), style: _eixo),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 26,
            interval: 1,
            getTitlesWidget: (v, _) {
              final i = v.round();
              final salto = max(1, (n / 10).ceil());
              if ((v - i).abs() > .01 || i < 0 || i >= n || i % salto != 0) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(rotulos[i], style: _eixo),
              );
            },
          ),
        ),
      );

  FlGridData _grade(double passo) => FlGridData(
        drawVerticalLine: false,
        horizontalInterval: passo,
        getDrawingHorizontalLine: (_) =>
            const FlLine(color: AppColors.borda, strokeWidth: 1),
      );

  BarChartData _barras(double topo, double passo, int n) {
    final largura = (n <= 7 ? 22.0 : n <= 15 ? 12.0 : 6.0) /
        (series.length > 1 ? 1.3 : 1);
    return BarChartData(
      maxY: topo,
      alignment: BarChartAlignment.spaceAround,
      borderData: FlBorderData(show: false),
      gridData: _grade(passo),
      titlesData: _titulos(passo, n),
      barTouchData: BarTouchData(
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (_) => AppColors.marca,
          getTooltipItem: (grupo, _, barra, indice) => BarTooltipItem(
            '${rotulos[grupo.x]} · ${series[indice].nome}\n${formatarValor(barra.toY)}',
            const TextStyle(color: Colors.white, fontSize: 12),
          ),
        ),
      ),
      barGroups: [
        for (var i = 0; i < n; i++)
          BarChartGroupData(
            x: i,
            barsSpace: 3,
            barRods: [
              for (final s in series)
                BarChartRodData(
                  toY: s.valores[i] ?? 0,
                  color: s.valores[i] == null ? Colors.transparent : s.cor,
                  width: largura,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(2)),
                ),
            ],
          ),
      ],
    );
  }

  LineChartData _linhas(double topo, double passo, int n) => LineChartData(
        minX: 0,
        maxX: (n - 1).toDouble(),
        minY: 0,
        maxY: topo,
        borderData: FlBorderData(show: false),
        gridData: _grade(passo),
        titlesData: _titulos(passo, n),
        lineBarsData: [
          for (final s in series)
            LineChartBarData(
              spots: [
                for (var i = 0; i < n; i++)
                  s.valores[i] == null
                      ? FlSpot.nullSpot
                      : FlSpot(i.toDouble(), s.valores[i]!)
              ],
              color: s.cor,
              barWidth: 2.2,
              dotData: const FlDotData(show: false),
            ),
        ],
      );
}

class _Legenda extends StatelessWidget {
  final Color cor;
  final String texto;
  const _Legenda({required this.cor, required this.texto});

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
                color: cor, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(texto,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
      ]);
}
