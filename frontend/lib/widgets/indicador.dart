import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/kpi_model.dart';

/// Cartão de indicador: rótulo em cima, número bem grande no meio e, embaixo,
/// a variação em relação ao período comparado e a tendência dos últimos dias.
class Indicador extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icone;
  final Color cor;

  /// Variação percentual; null esconde o selo.
  final double? variacao;
  final bool altaEhBoa;
  final List<double> tendencia;

  /// Texto pequeno no rodapé do cartão (ex.: "máximo diário no período").
  final String? nota;

  const Indicador({
    super.key,
    required this.titulo,
    required this.valor,
    required this.icone,
    this.cor = AppColors.destaque,
    this.variacao,
    this.altaEhBoa = true,
    this.tendencia = const [],
    this.nota,
  });

  /// Monta o cartão a partir de um indicador que veio da API.
  factory Indicador.kpi(KpiModel k, IconData icone,
      {Color cor = AppColors.destaque, String? nota}) {
    final texto = switch (k.formato) {
      KpiFormato.inteiro => fmtInt(k.valor),
      KpiFormato.km => fmtKm(k.valor),
      KpiFormato.moeda => fmtReais(k.valor),
    };
    return Indicador(
      titulo: k.titulo,
      valor: texto,
      icone: icone,
      cor: cor,
      variacao: k.variacaoPercentual,
      altaEhBoa: k.altaEhBoa,
      tendencia: k.sparkline,
      nota: k.valor == null
          ? 'sem dados no período'
          : k.parcial
              ? 'período com dias sem dado'
              : nota,
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = variacao;
    final subiu = (v ?? 0) >= 0;
    final corVariacao =
        subiu == altaEhBoa ? AppColors.positivo : AppColors.negativo;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borda),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icone, size: 18, color: cor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textoSuave)),
            ),
          ]),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: FittedBox(
                fit: BoxFit.contain,
                alignment: Alignment.centerLeft,
                child: Text(valor, style: numero(size: 60)),
              ),
            ),
          ),
          SizedBox(
            height: 24,
            child: Row(
              children: [
                if (v != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: corVariacao.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${subiu ? '▲' : '▼'} ${fmtDecimal(v.abs())}%',
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: corVariacao),
                    ),
                  )
                else if (nota != null)
                  Expanded(
                    child: Text(nota!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textoSuave)),
                  ),
                if (v != null || nota == null) const Spacer(),
                if (tendencia.length > 1)
                  SizedBox(
                      width: 84, child: _Tendencia(valores: tendencia, cor: cor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tendencia extends StatelessWidget {
  final List<double> valores;
  final Color cor;
  const _Tendencia({required this.valores, required this.cor});

  @override
  Widget build(BuildContext context) {
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < valores.length; i++)
                FlSpot(i.toDouble(), valores[i])
            ],
            color: cor,
            barWidth: 2,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }
}
