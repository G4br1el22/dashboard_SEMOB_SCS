import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/filtros.dart';
import '../models/financeiro_data.dart';
import '../repositories/financeiro_repository.dart';
import '../widgets/cartao.dart';
import '../widgets/grafico_serie.dart';
import '../widgets/indicador.dart';
import '../widgets/tela_painel.dart';

/// Os relatórios recebidos trazem as vendas de créditos de transporte.
/// Receita tarifária e custo operacional só aparecem se a API enviar.
class FinanceiroScreen extends StatelessWidget {
  /// Opcional (útil em testes). Se nulo, usa mock ou API conforme AppConfig.
  final FinanceiroRepository? repository;
  final ValueNotifier<FiltrosDashboard>? filtros;
  const FinanceiroScreen({super.key, this.repository, this.filtros});

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? criarFinanceiroRepository();
    return TelaPainel<FinanceiroData>(
      titulo: 'Financeiro',
      filtros: filtros,
      carregar: repo.carregar,
      intervalo: (d) => (d.dataInicio, d.dataFim),
      info: (d) => d.info,
      corpo: _corpo,
    );
  }

  Widget _corpo(FinanceiroData d, bool celular) {
    final dias = d.vendasDiarias.where((v) => v.valor != null).toList();
    final soma = dias.fold<double>(0, (s, v) => s + v.valor!);
    final media = dias.isEmpty ? null : soma / dias.length;
    final maior =
        dias.isEmpty ? null : dias.reduce((a, b) => a.valor! >= b.valor! ? a : b);
    final vendas = d.vendasCreditos?.valor;
    final porPagante = vendas == null || d.pagantes == null || d.pagantes == 0
        ? null
        : vendas / d.pagantes!;
    final dia = DateFormat('dd/MM');

    return GradePainel(
      celular: celular,
      indicadores: [
        if (d.vendasCreditos != null)
          Indicador.kpi(d.vendasCreditos!, Icons.payments_outlined,
              cor: AppColors.vendas),
        Indicador(
          titulo: 'Média de vendas por dia',
          valor: fmtReais(media),
          icone: Icons.calendar_today_outlined,
          cor: AppColors.vendas,
          nota: '${dias.length} dias com dado',
        ),
        Indicador(
          titulo: 'Maior venda em um dia',
          valor: fmtReais(maior?.valor),
          icone: Icons.trending_up,
          cor: AppColors.vendas,
          nota: maior == null ? null : 'em ${dia.format(maior.data)}',
        ),
        Indicador(
          titulo: 'Vendas por passageiro pagante',
          valor: porPagante == null ? '—' : 'R\$ ${fmtDecimal2(porPagante)}',
          icone: Icons.person_outline,
          cor: AppColors.vendas,
          nota: 'vendas ÷ pagantes',
        ),
        if (d.receita.valor != null)
          Indicador.kpi(d.receita, Icons.show_chart, cor: AppColors.positivo),
        if (d.custo.valor != null)
          Indicador.kpi(d.custo, Icons.account_balance_wallet_outlined,
              cor: AppColors.negativo),
      ],
      paineis: [
        Painel(
          GraficoSerie(
            titulo: 'Vendas de créditos por dia',
            rotulos: [for (final v in d.vendasDiarias) dia.format(v.data)],
            series: [
              Serie('Vendas (R\$)', AppColors.vendas,
                  [for (final v in d.vendasDiarias) v.valor]),
            ],
            formatarValor: (v) => 'R\$ ${fmtDecimal2(v)}',
          ),
          flex: 7,
        ),
        if (d.receita.valor == null || d.custo.valor == null)
          Painel(_OutrosDados(celular: celular), flex: 3, alturaCelular: null),
      ],
    );
  }
}

class _OutrosDados extends StatelessWidget {
  final bool celular;
  const _OutrosDados({required this.celular});

  @override
  Widget build(BuildContext context) {
    return Cartao(
      titulo: 'Receita e custo',
      ajustarAoConteudo: celular,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.hourglass_empty, size: 28, color: AppColors.textoSuave),
          SizedBox(height: 10),
          Text(
            'Os relatórios recebidos até agora trazem as vendas de créditos, '
            'mas não a receita tarifária nem o custo da operação.',
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
          SizedBox(height: 10),
          Text(
            'Quando esses dados forem enviados, os indicadores de receita, '
            'custo e resultado aparecem nesta tela.',
            style: TextStyle(
                fontSize: 13.5, height: 1.4, color: AppColors.textoSuave),
          ),
        ],
      ),
    );
  }
}
