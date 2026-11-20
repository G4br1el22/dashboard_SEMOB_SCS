import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import 'cartao.dart';

/// Rosca com a divisão entre passageiros pagantes e não pagantes.
class GraficoRosca extends StatelessWidget {
  final num? pagantes;
  final num? naoPagantes;
  const GraficoRosca(
      {super.key, required this.pagantes, required this.naoPagantes});

  @override
  Widget build(BuildContext context) {
    final total = (pagantes ?? 0) + (naoPagantes ?? 0);
    final temDados = pagantes != null && naoPagantes != null && total > 0;

    return Cartao(
      titulo: 'Pagantes x gratuidades',
      child: !temDados
          ? const SemDados()
          : Column(
              children: [
                Expanded(
                  child: LayoutBuilder(builder: (context, c) {
                    final lado = min(c.maxWidth, c.maxHeight);
                    return Center(
                      child: SizedBox(
                        width: lado,
                        height: lado,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            PieChart(PieChartData(
                              startDegreeOffset: -90,
                              sectionsSpace: 2,
                              centerSpaceRadius: lado * 0.33,
                              pieTouchData: PieTouchData(enabled: false),
                              sections: [
                                PieChartSectionData(
                                  value: pagantes!.toDouble(),
                                  color: AppColors.pagantes,
                                  radius: lado * 0.13,
                                  showTitle: false,
                                ),
                                PieChartSectionData(
                                  value: naoPagantes!.toDouble(),
                                  color: AppColors.naoPagantes,
                                  radius: lado * 0.13,
                                  showTitle: false,
                                ),
                              ],
                            )),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(fmtInt(total),
                                    style: numero(size: lado * 0.13)),
                                Text('passageiros',
                                    style: TextStyle(
                                        fontSize: max(11, lado * 0.055),
                                        color: AppColors.textoSuave)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                _Parte(
                    cor: AppColors.pagantes,
                    nome: 'Pagantes',
                    valor: pagantes!,
                    total: total),
                const SizedBox(height: 6),
                _Parte(
                    cor: AppColors.naoPagantes,
                    nome: 'Não pagantes',
                    valor: naoPagantes!,
                    total: total),
              ],
            ),
    );
  }
}

class _Parte extends StatelessWidget {
  final Color cor;
  final String nome;
  final num valor;
  final num total;
  const _Parte(
      {required this.cor,
      required this.nome,
      required this.valor,
      required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
          width: 10,
          height: 10,
          decoration:
              BoxDecoration(color: cor, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 8),
      Expanded(
          child: Text(nome,
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
      Text(fmtInt(valor), style: numero(size: 15)),
      const SizedBox(width: 8),
      SizedBox(
        width: 48,
        child: Text(fmtPct(valor / total * 100),
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 13, color: AppColors.textoSuave)),
      ),
    ]);
  }
}
