import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/filtros.dart';
import '../models/frota_viagens_data.dart';
import '../repositories/frota_viagens_repository.dart';
import '../widgets/grafico_serie.dart';
import '../widgets/indicador.dart';
import '../widgets/ranking_linhas.dart';
import '../widgets/tela_painel.dart';

class FrotaViagensScreen extends StatelessWidget {
  /// Opcional (útil em testes). Se nulo, usa mock ou API conforme AppConfig.
  final FrotaViagensRepository? repository;
  final ValueNotifier<FiltrosDashboard>? filtros;
  const FrotaViagensScreen({super.key, this.repository, this.filtros});

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? criarFrotaViagensRepository();
    return TelaPainel<FrotaViagensData>(
      titulo: 'Frota e viagens',
      filtros: filtros,
      carregar: repo.carregar,
      intervalo: (d) => (d.dataInicio, d.dataFim),
      info: (d) => d.info,
      linhas: (d) => [for (final l in d.linhas) l.codigo],
      corpo: _corpo,
    );
  }

  Widget _corpo(FrotaViagensData d, bool celular) {
    final km = d.quilometragem.valor;
    final viagens = d.viagens.valor;
    final kmPorViagem =
        km == null || viagens == null || viagens == 0 ? null : km / viagens;

    return GradePainel(
      celular: celular,
      indicadores: [
        Indicador.kpi(d.viagens, Icons.directions_bus_outlined,
            cor: AppColors.viagens),
        Indicador.kpi(d.quilometragem, Icons.speed),
        Indicador(
          titulo: 'Média por viagem',
          valor: kmPorViagem == null ? '—' : '${fmtDecimal(kmPorViagem)} km',
          icone: Icons.straighten,
          nota: 'quilômetros ÷ viagens',
        ),
        Indicador(
          titulo: 'Veículos em operação',
          valor: fmtInt(d.frota.emOperacao),
          icone: Icons.commute,
          nota: 'pico em um dia do período',
        ),
      ],
      paineis: [
        Painel(
          GraficoSerie(
            titulo: 'Viagens realizadas por dia',
            rotulos: [for (final p in d.serie) p.rotulo],
            series: [
              Serie('Viagens', AppColors.viagens,
                  [for (final p in d.serie) p.viagens]),
            ],
          ),
          flex: 5,
        ),
        Painel(RankingLinhas(linhas: d.linhas), flex: 3),
        Painel(RankingLinhas(linhas: d.linhas, porKm: true), flex: 3),
      ],
    );
  }
}
