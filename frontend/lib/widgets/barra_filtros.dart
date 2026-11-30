import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/filtros.dart';

/// Título da tela e os filtros: período, comparação, dias úteis e linha.
/// Em tela larga fica tudo em uma faixa só; no celular os filtros descem.
class BarraFiltros extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final int anoReferencia;
  final FiltrosDashboard filtros;
  final bool celular;

  /// Códigos das linhas para o seletor. Vazio esconde o filtro de linha.
  final List<String> linhas;

  /// Observações sobre os dados, mostradas ao passar o mouse no ícone "i".
  final List<String> avisos;

  final ValueChanged<Periodo> onPeriodo;
  final ValueChanged<Comparacao> onComparacao;
  final ValueChanged<bool> onDiasUteis;
  final ValueChanged<String?> onLinha;

  const BarraFiltros({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.anoReferencia,
    required this.filtros,
    required this.celular,
    required this.linhas,
    required this.avisos,
    required this.onPeriodo,
    required this.onComparacao,
    required this.onDiasUteis,
    required this.onLinha,
  });

  @override
  Widget build(BuildContext context) {
    final cabecalho = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(subtitulo.isEmpty ? ' ' : subtitulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                const TextStyle(fontSize: 13.5, color: AppColors.textoSuave)),
      ],
    );

    final periodo = _Periodos(atual: filtros.periodo, onChanged: onPeriodo);
    final opcoes = <Widget>[
      _Comparacao(
          atual: filtros.comparacao, ano: anoReferencia, onChanged: onComparacao),
      _Botao(
        icone: filtros.apenasDiasUteis
            ? Icons.check_box
            : Icons.check_box_outline_blank,
        texto: 'Seg a sex',
        ativo: filtros.apenasDiasUteis,
        onTap: () => onDiasUteis(!filtros.apenasDiasUteis),
      ),
      if (linhas.isNotEmpty || filtros.linha != null)
        _Linha(atual: filtros.linha, linhas: linhas, onChanged: onLinha),
      if (avisos.isNotEmpty)
        Tooltip(
          message: avisos.join('\n'),
          child: const Padding(
            padding: EdgeInsets.all(6),
            child: Icon(Icons.info_outline,
                size: 20, color: AppColors.textoSuave),
          ),
        ),
    ];

    if (celular) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cabecalho,
          const SizedBox(height: 12),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: periodo),
          const SizedBox(height: 8),
          Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: opcoes),
        ],
      );
    }
    // Se a janela for estreita, os filtros encolhem um pouco em vez de
    // empurrar o título para fora da tela.
    return SizedBox(
      height: 52,
      child: Row(children: [
        Expanded(flex: 3, child: cabecalho),
        const SizedBox(width: 16),
        Flexible(
          flex: 7,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              periodo,
              for (final o in opcoes) ...[const SizedBox(width: 10), o],
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Botão baixo, branco, com borda. Mesmo visual para todos os filtros.
class _Botao extends StatelessWidget {
  final IconData icone;
  final String texto;
  final bool ativo;
  final bool seta;
  final VoidCallback? onTap;
  const _Botao({
    required this.icone,
    required this.texto,
    this.ativo = false,
    this.seta = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cor = ativo ? AppColors.destaque : AppColors.texto;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: ativo ? AppColors.destaque : AppColors.borda),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icone, size: 17, color: cor),
            const SizedBox(width: 6),
            Text(texto,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: cor)),
            if (seta) Icon(Icons.arrow_drop_down, size: 18, color: cor),
          ]),
        ),
      ),
    );
  }
}

class _Periodos extends StatelessWidget {
  final Periodo atual;
  final ValueChanged<Periodo> onChanged;
  const _Periodos({required this.atual, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.borda),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final p in Periodo.values)
          InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () => onChanged(p),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: p == atual ? AppColors.marca : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                p.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p == atual ? Colors.white : AppColors.textoSuave,
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _Comparacao extends StatelessWidget {
  final Comparacao atual;
  final int ano;
  final ValueChanged<Comparacao> onChanged;
  const _Comparacao(
      {required this.atual, required this.ano, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Comparacao>(
      tooltip: 'Comparar com',
      position: PopupMenuPosition.under,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final c in Comparacao.values)
          PopupMenuItem(
            value: c,
            height: 38,
            child: Text(c.rotulo(ano),
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight:
                        c == atual ? FontWeight.w700 : FontWeight.w400)),
          ),
      ],
      child: _Botao(
        icone: Icons.compare_arrows,
        texto: atual.rotulo(ano),
        ativo: atual != Comparacao.nenhuma,
        seta: true,
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  final String? atual;
  final List<String> linhas;
  final ValueChanged<String?> onChanged;
  const _Linha(
      {required this.atual, required this.linhas, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Filtrar por linha',
      position: PopupMenuPosition.under,
      constraints: const BoxConstraints(maxHeight: 420, minWidth: 160),
      // String vazia representa "todas", porque o menu ignora valor nulo.
      onSelected: (v) => onChanged(v.isEmpty ? null : v),
      itemBuilder: (_) => [
        const PopupMenuItem(
            value: '', height: 36, child: Text('Todas as linhas')),
        for (final l in linhas)
          PopupMenuItem(
            value: l,
            height: 36,
            child: Text('Linha $l',
                style: TextStyle(
                    fontWeight:
                        l == atual ? FontWeight.w700 : FontWeight.w400)),
          ),
      ],
      child: _Botao(
        icone: Icons.alt_route,
        texto: atual == null ? 'Todas as linhas' : 'Linha $atual',
        ativo: atual != null,
        seta: true,
      ),
    );
  }
}
