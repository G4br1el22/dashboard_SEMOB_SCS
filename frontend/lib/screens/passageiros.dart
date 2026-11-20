import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/chart_data.dart';
import '../models/filtros.dart';
import '../repositories/passageiros_repository.dart';
import '../widgets/cartao.dart';
import '../widgets/grafico_rosca.dart';
import '../widgets/grafico_serie.dart';
import '../widgets/indicador.dart';
import '../widgets/tela_painel.dart';

class PassageirosScreen extends StatelessWidget {
  /// Opcional (útil em testes). Se nulo, usa mock ou API conforme AppConfig.
  final PassageirosRepository? repository;
  final ValueNotifier<FiltrosDashboard>? filtros;
  const PassageirosScreen({super.key, this.repository, this.filtros});

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? criarPassageirosRepository();
    return TelaPainel<PassageirosData>(
      titulo: 'Passageiros',
      filtros: filtros,
      carregar: repo.carregar,
      intervalo: (d) => (d.dataInicio, d.dataFim),
      info: (d) => d.info,
      corpo: _corpo,
    );
  }

  Widget _corpo(PassageirosData d, bool celular) {
    final total = d.total;
    final gratuidade = total == null || total == 0
        ? null
        : d.naoPagantes.valor! / total * 100;

    return GradePainel(
      celular: celular,
      indicadores: [
        Indicador(
          titulo: 'Total de passageiros',
          valor: fmtInt(total),
          icone: Icons.groups_outlined,
          cor: AppColors.marca,
          nota: 'pagantes + não pagantes',
        ),
        Indicador.kpi(d.pagantes, Icons.people_outline),
        Indicador.kpi(d.naoPagantes, Icons.card_membership_outlined,
            cor: AppColors.naoPagantes),
        Indicador(
          titulo: 'Gratuidades',
          valor: fmtPct(gratuidade),
          icone: Icons.percent,
          cor: AppColors.naoPagantes,
          nota: 'do total de passageiros',
        ),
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
        Painel(_Resumo(serie: d.serie), flex: 3, alturaCelular: 300),
      ],
    );
  }
}

/// Média por dia e os dias de maior e menor movimento do período.
class _Resumo extends StatelessWidget {
  final List<PontoDemanda> serie;
  const _Resumo({required this.serie});

  @override
  Widget build(BuildContext context) {
    final dias = serie.where((p) => p.total != null).toList();
    if (dias.isEmpty) {
      return const Cartao(titulo: 'Movimento no período', child: SemDados());
    }
    final soma = dias.fold<double>(0, (s, p) => s + p.total!);
    final maior = dias.reduce((a, b) => a.total! >= b.total! ? a : b);
    final menor = dias.reduce((a, b) => a.total! <= b.total! ? a : b);

    Widget item(String titulo, String valor, String detalhe) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(titulo, style: rotulo),
              const SizedBox(height: 2),
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  child: Text(valor, style: numero(size: 34)),
                ),
              ),
              Text(detalhe,
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.textoSuave)),
            ],
          ),
        );

    return Cartao(
      titulo: 'Movimento no período',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        item('Média por dia', fmtInt(soma / dias.length),
            '${dias.length} dias com dado'),
        const Divider(height: 18),
        item('Dia de maior movimento', fmtInt(maior.total), maior.rotulo),
        const Divider(height: 18),
        item('Dia de menor movimento', fmtInt(menor.total), menor.rotulo),
      ]),
    );
  }
}
