import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/visao_geral_data.dart';
import 'cartao.dart';

class _Coluna {
  final String titulo;
  final num? Function(LinhaDesempenho) valor;
  final String Function(num?) texto;
  const _Coluna(this.titulo, this.valor, this.texto);
}

/// Tabela de desempenho por linha. Em tela larga ela não rola: mostra as
/// linhas que cabem na altura e o restante fica nas páginas seguintes.
/// Clicar no título de uma coluna ordena por ela.
class TabelaLinhas extends StatefulWidget {
  final List<LinhaDesempenho> linhas;

  /// true no celular: mostra todas as linhas e deixa a página rolar.
  final bool semPaginas;
  const TabelaLinhas({super.key, required this.linhas, this.semPaginas = false});

  @override
  State<TabelaLinhas> createState() => _TabelaLinhasState();
}

class _TabelaLinhasState extends State<TabelaLinhas> {
  static const _alturaLinha = 38.0;

  int _ordem = 1; // começa por viagens
  bool _decrescente = true;
  int _pagina = 0;

  static num? _kmPorViagem(LinhaDesempenho l) =>
      l.km == null || l.viagens == null || l.viagens == 0
          ? null
          : l.km! / l.viagens!;

  List<_Coluna> get _colunas {
    final temPassageiros = widget.linhas.any((l) => l.pagantes != null);
    return [
      _Coluna('Km rodados', (l) => l.km, (v) => v == null ? '—' : fmtDecimal(v)),
      _Coluna('Viagens', (l) => l.viagens, fmtInt),
      _Coluna('Km por viagem', _kmPorViagem,
          (v) => v == null ? '—' : fmtDecimal(v)),
      if (temPassageiros) ...[
        _Coluna('Pagantes', (l) => l.pagantes, fmtInt),
        _Coluna('Não pagantes', (l) => l.naoPagantes, fmtInt),
      ],
    ];
  }

  @override
  void didUpdateWidget(covariant TabelaLinhas old) {
    super.didUpdateWidget(old);
    if (old.linhas.length != widget.linhas.length) _pagina = 0;
  }

  void _ordenarPor(int i) => setState(() {
        if (_ordem == i) {
          _decrescente = !_decrescente;
        } else {
          _ordem = i;
          _decrescente = true;
        }
        _pagina = 0;
      });

  @override
  Widget build(BuildContext context) {
    final colunas = _colunas;
    final coluna = colunas[_ordem.clamp(0, colunas.length - 1)];
    final ordenadas = [...widget.linhas]..sort((a, b) {
        final x = coluna.valor(a) ?? -1, y = coluna.valor(b) ?? -1;
        return _decrescente ? y.compareTo(x) : x.compareTo(y);
      });
    final totalViagens =
        widget.linhas.fold<num>(0, (s, l) => s + (l.viagens ?? 0));

    Widget montar(int porPagina) {
      final paginas = (ordenadas.length / porPagina).ceil().clamp(1, 9999);
      final pagina = _pagina.clamp(0, paginas - 1);
      final inicio = pagina * porPagina;
      final visiveis = ordenadas.skip(inicio).take(porPagina).toList();
      return Column(
        mainAxisSize: widget.semPaginas ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalho(colunas),
          const Divider(height: 1),
          for (final l in visiveis) _linha(l, colunas, totalViagens),
          if (!widget.semPaginas) ...[
            const Spacer(),
            _rodape(inicio, visiveis.length, ordenadas.length, pagina, paginas),
          ],
        ],
      );
    }

    return Cartao(
      titulo: 'Desempenho por linha',
      subtitulo: '${widget.linhas.length} linhas no período',
      ajustarAoConteudo: widget.semPaginas,
      child: widget.linhas.isEmpty
          ? const SizedBox(height: 80, child: SemDados())
          : widget.semPaginas
              ? montar(ordenadas.length)
              : LayoutBuilder(builder: (context, c) {
                  // Desconta o cabeçalho e o rodapé de paginação.
                  final cabem = ((c.maxHeight - 34 - 40) / _alturaLinha).floor();
                  return montar(cabem.clamp(1, 200));
                }),
    );
  }

  Widget _cabecalho(List<_Coluna> colunas) {
    const estilo = TextStyle(
        fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textoSuave);
    return SizedBox(
      height: 34,
      child: Row(children: [
        const SizedBox(width: 90, child: Text('Linha', style: estilo)),
        for (var i = 0; i < colunas.length; i++)
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: () => _ordenarPor(i),
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                Flexible(
                    child: Text(colunas[i].titulo,
                        overflow: TextOverflow.ellipsis, style: estilo)),
                Icon(
                    _ordem != i
                        ? Icons.unfold_more
                        : _decrescente
                            ? Icons.arrow_downward
                            : Icons.arrow_upward,
                    size: 14,
                    color: _ordem == i
                        ? AppColors.destaque
                        : AppColors.textoSuave),
              ]),
            ),
          ),
        const SizedBox(width: 24),
        const Expanded(
            flex: 3, child: Text('Participação nas viagens', style: estilo)),
      ]),
    );
  }

  Widget _linha(LinhaDesempenho l, List<_Coluna> colunas, num totalViagens) {
    final parte = totalViagens == 0 || l.viagens == null
        ? null
        : l.viagens! / totalViagens;
    return Container(
      height: _alturaLinha,
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.fundo))),
      child: Row(children: [
        SizedBox(
            width: 90,
            child: Text(l.codigo,
                overflow: TextOverflow.ellipsis, style: numero(size: 16))),
        for (final c in colunas)
          Expanded(
            flex: 2,
            child: Text(c.texto(c.valor(l)),
                textAlign: TextAlign.right,
                style: numero(size: 15, weight: FontWeight.w600)),
          ),
        const SizedBox(width: 24),
        Expanded(
          flex: 3,
          child: Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: parte?.toDouble() ?? 0,
                  minHeight: 10,
                  color: AppColors.viagens,
                  backgroundColor: AppColors.fundo,
                ),
              ),
            ),
            SizedBox(
              width: 56,
              child: Text(parte == null ? '—' : fmtPct(parte * 100),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textoSuave)),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _rodape(int inicio, int qtd, int total, int pagina, int paginas) {
    return SizedBox(
      height: 40,
      child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Text('${inicio + 1}–${inicio + qtd} de $total',
            style: const TextStyle(fontSize: 13, color: AppColors.textoSuave)),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Página anterior',
          onPressed: pagina == 0 ? null : () => setState(() => _pagina = pagina - 1),
          icon: const Icon(Icons.chevron_left),
        ),
        Text('${pagina + 1} / $paginas',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        IconButton(
          tooltip: 'Próxima página',
          onPressed: pagina >= paginas - 1
              ? null
              : () => setState(() => _pagina = pagina + 1),
          icon: const Icon(Icons.chevron_right),
        ),
      ]),
    );
  }
}
