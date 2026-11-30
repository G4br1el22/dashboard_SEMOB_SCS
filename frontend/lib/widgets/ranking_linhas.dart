import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/visao_geral_data.dart';
import 'cartao.dart';

/// Lista das linhas com mais viagens (ou mais quilômetros), com uma barra
/// proporcional. Mostra quantas couberem na altura disponível.
class RankingLinhas extends StatelessWidget {
  final List<LinhaDesempenho> linhas;
  final bool porKm;
  const RankingLinhas({super.key, required this.linhas, this.porKm = false});

  num? _valor(LinhaDesempenho l) => porKm ? l.km : l.viagens;

  @override
  Widget build(BuildContext context) {
    final ordenadas = linhas.where((l) => _valor(l) != null).toList()
      ..sort((a, b) => _valor(b)!.compareTo(_valor(a)!));
    final maior = ordenadas.isEmpty ? 0 : _valor(ordenadas.first)!;

    return Cartao(
      titulo: porKm ? 'Linhas com mais quilômetros' : 'Linhas com mais viagens',
      child: ordenadas.isEmpty
          ? const SemDados()
          : LayoutBuilder(builder: (context, c) {
              const altura = 36.0;
              final cabem = c.maxHeight.isFinite
                  ? (c.maxHeight / altura).floor().clamp(1, ordenadas.length)
                  : ordenadas.length.clamp(1, 8);
              return Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final l in ordenadas.take(cabem))
                    SizedBox(
                      height: altura,
                      child: Row(children: [
                        SizedBox(
                          width: 54,
                          child: Text(l.codigo,
                              overflow: TextOverflow.ellipsis,
                              style: numero(size: 16)),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: maior == 0 ? 0 : _valor(l)! / maior,
                              minHeight: 12,
                              color: porKm
                                  ? AppColors.destaque
                                  : AppColors.viagens,
                              backgroundColor: AppColors.fundo,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 78,
                          child: Text(
                              porKm ? fmtKm(_valor(l)) : fmtInt(_valor(l)),
                              textAlign: TextAlign.right,
                              style: numero(size: 16, weight: FontWeight.w700)),
                        ),
                      ]),
                    ),
                ],
              );
            }),
    );
  }
}
