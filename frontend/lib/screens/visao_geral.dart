import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/filtros.dart';
import '../models/visao_geral_data.dart';
import '../repositories/visao_geral_repository.dart';
import '../widgets/grafico_rosca.dart';
import '../widgets/grafico_serie.dart';
import '../widgets/indicador.dart';
import '../widgets/ranking_linhas.dart';
import '../widgets/tela_painel.dart';

/// Primeira tela: os números principais do período e a demanda por dia.
class VisaoGeralScreen extends StatelessWidget {
  /// Opcional (útil em testes). Se nulo, usa mock ou API conforme AppConfig.
  final VisaoGeralRepository? repository;
  final ValueNotifier<FiltrosDashboard>? filtros;
  const VisaoGeralScreen({super.key, this.repository, this.filtros});

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? criarVisaoGeralRepository();
    return TelaPainel<VisaoGeralData>(
      titulo: 'Visão geral da operação',
      filtros: filtros,
      carregar: repo.carregar,
      intervalo: (d) => (d.dataInicio, d.dataFim),
      info: (d) => d.info,
      linhas: (d) => [for (final l in d.linhas) l.codigo],
      corpo: _corpo,
    );
  }

  Widget _corpo(VisaoGeralData d, bool celular) {
    return GradePainel(
      celular: celular,
      indicadores: [
        Indicador.kpi(d.quilometragem, Icons.speed),
        Indicador.kpi(d.viagens, Icons.directions_bus_outlined,
            cor: AppColors.viagens),
        Indicador.kpi(d.pagantes, Icons.people_outline),
        Indicador.kpi(d.naoPagantes, Icons.card_membership_outlined,
            cor: AppColors.naoPagantes),
        if (d.vendasCreditos != null)
          Indicador.kpi(d.vendasCreditos!, Icons.payments_outlined,
              cor: AppColors.vendas),
      ],
      paineis: [
        Painel(
          GraficoSerie(
            titulo: 'Passageiros por dia',
            rotulos: [for (final p in d.serie) p.rotulo],
            series: [
              Serie('Pagantes', AppColors.pagantes,
                  [for (final p in d.serie) p.pagantes]),
              Serie('Não pagantes', AppColors.naoPagantes,
                  [for (final p in d.serie) p.naoPagantes]),
            ],
          ),
          flex: 5,
        ),
        Painel(
          GraficoRosca(
              pagantes: d.pagantes.valor, naoPagantes: d.naoPagantes.valor),
          flex: 3,
          alturaCelular: 380,
        ),
        Painel(RankingLinhas(linhas: d.linhas), flex: 3),
      ],
    );
  }
}
