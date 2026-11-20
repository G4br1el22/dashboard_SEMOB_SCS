import 'dart:async';

import 'package:flutter/material.dart';

import '../core/escala.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/filtros.dart';
import '../models/json_values.dart';
import 'barra_filtros.dart';
import 'cartao.dart';

/// Moldura comum das telas: título, filtros, carregamento, erro com
/// "tentar novamente" e atualização automática a cada 5 minutos.
///
/// Em tela larga o [corpo] recebe a altura que sobra e precisa caber nela
/// (nada rola). No celular o [corpo] fica dentro de uma coluna com rolagem.
class TelaPainel<T> extends StatefulWidget {
  final String titulo;

  /// Filtros compartilhados entre as telas. Se nulo, a tela cria os seus.
  final ValueNotifier<FiltrosDashboard>? filtros;
  final Future<T> Function(FiltrosDashboard filtros) carregar;
  final (DateTime, DateTime) Function(T dados) intervalo;
  final DatasetInfo Function(T dados)? info;

  /// Linhas disponíveis para o filtro. Se nulo, a tela não filtra por linha.
  final List<String> Function(T dados)? linhas;
  final Widget Function(T dados, bool celular) corpo;

  const TelaPainel({
    super.key,
    required this.titulo,
    this.filtros,
    required this.carregar,
    required this.intervalo,
    this.info,
    this.linhas,
    required this.corpo,
  });

  @override
  State<TelaPainel<T>> createState() => _TelaPainelState<T>();
}

class _TelaPainelState<T> extends State<TelaPainel<T>> {
  late final ValueNotifier<FiltrosDashboard> _filtros =
      widget.filtros ?? ValueNotifier(const FiltrosDashboard());

  T? _dados;
  Object? _erro;
  bool _carregando = true;
  int _requisicao = 0; // evita que uma resposta antiga sobrescreva a mais nova
  Timer? _timer;

  /// Linhas vistas na última consulta sem filtro. É compartilhada entre as
  /// telas para o seletor continuar completo depois que uma linha é escolhida.
  static List<String> _linhas = const [];

  @override
  void initState() {
    super.initState();
    _filtros.addListener(_carregar);
    _carregar();
    _timer = Timer.periodic(
        const Duration(minutes: 5), (_) => _carregar(silencioso: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _filtros.removeListener(_carregar);
    if (widget.filtros == null) _filtros.dispose();
    super.dispose();
  }

  /// Telas sem filtro de linha ignoram a linha escolhida em outra tela.
  FiltrosDashboard get _filtrosDaTela => widget.linhas == null
      ? _filtros.value.copyWith(limparLinha: true)
      : _filtros.value;

  Future<void> _carregar({bool silencioso = false}) async {
    final id = ++_requisicao;
    if (!silencioso) {
      setState(() {
        _carregando = true;
        _erro = null;
      });
    }
    try {
      final d = await widget.carregar(_filtrosDaTela);
      if (!mounted || id != _requisicao) return;
      setState(() {
        _dados = d;
        _erro = null;
        _carregando = false;
        if (widget.linhas != null && _filtros.value.linha == null) {
          final vistas = widget.linhas!(d);
          if (vistas.isNotEmpty) _linhas = vistas;
        }
      });
    } catch (e) {
      if (!mounted || id != _requisicao) return;
      if (silencioso && _dados != null) return; // mantém o que já está na tela
      setState(() {
        _erro = e;
        _dados = null;
        _carregando = false;
      });
    }
  }

  void _aplicar(FiltrosDashboard novos) => _filtros.value = novos;

  Future<void> _escolherPeriodo(Periodo p) async {
    final f = _filtros.value;
    if (p != Periodo.datas) {
      _aplicar(f.copyWith(periodo: p));
      return;
    }
    final hoje = DateTime.now();
    DateTimeRange? atual = f.intervalo;
    final d = _dados;
    if (atual == null && d != null) {
      final (ini, fim) = widget.intervalo(d);
      atual = DateTimeRange(start: ini, end: fim);
    }
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(hoje.year, hoje.month, hoje.day),
      initialDateRange: atual,
      locale: const Locale('pt', 'BR'),
      helpText: 'Selecione o período',
      saveText: 'Aplicar',
    );
    if (r == null) return;
    _aplicar(f.copyWith(periodo: Periodo.datas, intervalo: r));
  }

  @override
  Widget build(BuildContext context) {
    final celular = ehCelular(context);
    final f = _filtros.value;
    final d = _dados;
    var subtitulo = '';
    var ano = DateTime.now().year;
    DatasetInfo? info;
    if (d != null) {
      final (ini, fim) = widget.intervalo(d);
      subtitulo = fmtSubtitulo(ini, fim, f.periodo);
      ano = fim.year;
      info = widget.info?.call(d);
    }

    final barra = BarraFiltros(
      titulo: widget.titulo,
      subtitulo: subtitulo,
      anoReferencia: ano,
      filtros: _filtrosDaTela,
      celular: celular,
      linhas: widget.linhas == null ? const [] : _linhas,
      avisos: info?.avisos ?? const [],
      onPeriodo: _escolherPeriodo,
      onComparacao: (c) => _aplicar(f.copyWith(comparacao: c)),
      onDiasUteis: (v) => _aplicar(f.copyWith(apenasDiasUteis: v)),
      onLinha: (v) => _aplicar(f.copyWith(linha: v, limparLinha: v == null)),
    );
    final progresso = SizedBox(
      height: 3,
      child: _carregando ? const LinearProgressIndicator(minHeight: 3) : null,
    );

    if (celular) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            barra,
            const SizedBox(height: 8),
            progresso,
            const SizedBox(height: 8),
            if (d == null || info?.semDados == true)
              SizedBox(height: 260, child: _estado(d, info))
            else
              widget.corpo(d, true),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          barra,
          const SizedBox(height: 4),
          progresso,
          const SizedBox(height: 8),
          Expanded(
            child: d == null || info?.semDados == true
                ? _estado(d, info)
                : widget.corpo(d, false),
          ),
        ],
      ),
    );
  }

  /// O que aparece no lugar do conteúdo: erro, carregando ou período vazio.
  Widget _estado(T? d, DatasetInfo? info) {
    if (_erro != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined,
                size: 40, color: AppColors.textoSuave),
            const SizedBox(height: 10),
            Text('$_erro',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textoSuave)),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _carregar,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    if (d == null) return const Center(child: CircularProgressIndicator());
    return const SemDados();
  }
}

/// Distribui os blocos de uma tela: indicadores em cima e painéis embaixo.
///
/// Tela larga: uma faixa de indicadores com altura fixa e, abaixo, os painéis
/// lado a lado ocupando o resto. Celular: indicadores em duas colunas e os
/// painéis empilhados, cada um com a altura informada.
class GradePainel extends StatelessWidget {
  final bool celular;
  final List<Widget> indicadores;
  final List<Painel> paineis;
  const GradePainel({
    super.key,
    required this.celular,
    required this.indicadores,
    required this.paineis,
  });

  @override
  Widget build(BuildContext context) {
    const gap = 14.0;
    if (celular) {
      return LayoutBuilder(builder: (context, c) {
        final colunas = c.maxWidth >= 420 ? 2 : 1;
        final largura = (c.maxWidth - gap * (colunas - 1)) / colunas;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(spacing: gap, runSpacing: gap, children: [
              for (final i in indicadores)
                SizedBox(width: largura, height: 132, child: i),
            ]),
            for (final p in paineis) ...[
              const SizedBox(height: gap),
              if (p.alturaCelular == null)
                p.child
              else
                SizedBox(height: p.alturaCelular, child: p.child),
            ],
          ],
        );
      });
    }
    return Column(
      children: [
        SizedBox(
          height: 164,
          child: Row(children: [
            for (var i = 0; i < indicadores.length; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              Expanded(child: indicadores[i]),
            ],
          ]),
        ),
        const SizedBox(height: gap),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < paineis.length; i++) ...[
                if (i > 0) const SizedBox(width: gap),
                Expanded(flex: paineis[i].flex, child: paineis[i].child),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class Painel {
  /// Proporção de largura em tela larga.
  final int flex;

  /// Altura no celular. null = o bloco define a própria altura.
  final double? alturaCelular;
  final Widget child;
  const Painel(this.child, {this.flex = 1, this.alturaCelular = 320});
}
