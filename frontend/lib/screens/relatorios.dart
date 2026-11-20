import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../models/filtros.dart';
import '../models/relatorios_data.dart';
import '../repositories/relatorios_repository.dart';
import '../widgets/cartao.dart';
import '../widgets/tela_painel.dart';

/// Gera relatórios em PDF e XLSX com o mesmo período escolhido nos filtros.
class RelatoriosScreen extends StatefulWidget {
  /// Opcional (útil em testes). Se nulo, usa mock ou API conforme AppConfig.
  final RelatoriosRepository? repository;
  final ValueNotifier<FiltrosDashboard>? filtros;
  const RelatoriosScreen({super.key, this.repository, this.filtros});

  @override
  State<RelatoriosScreen> createState() => _RelatoriosScreenState();
}

class _RelatoriosScreenState extends State<RelatoriosScreen> {
  late final RelatoriosRepository _repo =
      widget.repository ?? criarRelatoriosRepository();
  FiltrosDashboard _filtros = const FiltrosDashboard();

  @override
  Widget build(BuildContext context) {
    return TelaPainel<RelatoriosData>(
      titulo: 'Relatórios',
      filtros: widget.filtros,
      carregar: (f) {
        _filtros = f;
        return _repo.carregar(f);
      },
      intervalo: (d) =>
          (d.dataInicio ?? DateTime.now(), d.dataFim ?? DateTime.now()),
      linhas: (d) => const [],
      corpo: (d, celular) => _Corpo(
          dados: d, repo: _repo, filtros: () => _filtros, celular: celular),
    );
  }
}

IconData _iconeFormato(FormatoRelatorio f) => f == FormatoRelatorio.pdf
    ? Icons.picture_as_pdf_outlined
    : Icons.table_chart_outlined;

class _Corpo extends StatefulWidget {
  final RelatoriosData dados;
  final RelatoriosRepository repo;
  final FiltrosDashboard Function() filtros;
  final bool celular;
  const _Corpo({
    required this.dados,
    required this.repo,
    required this.filtros,
    required this.celular,
  });

  @override
  State<_Corpo> createState() => _CorpoState();
}

class _CorpoState extends State<_Corpo> {
  late List<RelatorioGerado> _recentes = List.of(widget.dados.recentes);
  final Set<String> _gerando = {};

  @override
  void didUpdateWidget(covariant _Corpo old) {
    super.didUpdateWidget(old);
    if (!identical(old.dados, widget.dados)) {
      _recentes = List.of(widget.dados.recentes);
    }
  }

  void _aviso(String texto, {SnackBarAction? acao}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(texto),
          action: acao,
          behavior: SnackBarBehavior.floating));
  }

  Future<void> _gerar(RelatorioTipo t) async {
    setState(() => _gerando.add(t.id));
    try {
      final r = await widget.repo.gerar(t.id, widget.filtros());
      if (!mounted) return;
      setState(() => _recentes.insert(0, r));
      _aviso('"${t.titulo}" gerado.',
          acao: SnackBarAction(label: 'Baixar', onPressed: () => _baixar(r)));
    } catch (e) {
      if (mounted) _aviso('Não foi possível gerar o relatório: $e');
    } finally {
      if (mounted) setState(() => _gerando.remove(t.id));
    }
  }

  Future<void> _baixar(RelatorioGerado r) async {
    try {
      final uri = await widget.repo.linkDownload(r);
      if (!mounted) return;
      if (uri == null) {
        _aviso('Sem servidor: o download de "${r.titulo}" não está disponível.');
        return;
      }
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) _aviso('Não foi possível abrir o download.');
    } catch (e) {
      if (mounted) _aviso('Não foi possível baixar o relatório: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tipos = [
      for (final t in widget.dados.tipos)
        _CartaoTipo(
            tipo: t,
            gerando: _gerando.contains(t.id),
            onGerar: () => _gerar(t)),
    ];
    if (widget.celular) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final t in tipos) ...[
            SizedBox(height: 190, child: t),
            const SizedBox(height: 14),
          ],
          _Recentes(recentes: _recentes, onBaixar: _baixar, celular: true),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 4,
          child: Column(children: [
            for (var i = 0; i < tipos.length; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              Expanded(child: tipos[i]),
            ],
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 6,
          child: _Recentes(
              recentes: _recentes, onBaixar: _baixar, celular: false),
        ),
      ],
    );
  }
}

class _CartaoTipo extends StatelessWidget {
  final RelatorioTipo tipo;
  final bool gerando;
  final VoidCallback onGerar;
  const _CartaoTipo(
      {required this.tipo, required this.gerando, required this.onGerar});

  @override
  Widget build(BuildContext context) {
    return Cartao(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(_iconeFormato(tipo.formato),
                size: 30, color: AppColors.destaque),
            const SizedBox(width: 12),
            Expanded(
              child: Text(tipo.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w700)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: AppColors.fundo,
                  borderRadius: BorderRadius.circular(4)),
              child: Text(tipo.formato.rotulo,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: Text(tipo.descricao,
                overflow: TextOverflow.fade,
                style: const TextStyle(
                    fontSize: 14.5, height: 1.35, color: AppColors.textoSuave)),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: gerando ? null : onGerar,
              icon: gerando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.add, size: 18),
              label: Text(gerando ? 'Gerando…' : 'Gerar com o período atual'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.marca,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lista dos arquivos já gerados. Em tela larga mostra os que cabem na
/// altura e pagina o restante.
class _Recentes extends StatefulWidget {
  final List<RelatorioGerado> recentes;
  final ValueChanged<RelatorioGerado> onBaixar;
  final bool celular;
  const _Recentes(
      {required this.recentes, required this.onBaixar, required this.celular});

  @override
  State<_Recentes> createState() => _RecentesState();
}

class _RecentesState extends State<_Recentes> {
  static const _altura = 52.0;
  int _pagina = 0;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat("dd/MM/yyyy 'às' HH:mm", 'pt_BR');
    final todos = widget.recentes;

    Widget item(RelatorioGerado r) => Container(
          height: _altura,
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.fundo))),
          child: Row(children: [
            Icon(_iconeFormato(r.formato),
                size: 22, color: AppColors.textoSuave),
            const SizedBox(width: 12),
            // No celular a data vai para baixo do título e o botão vira ícone.
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.titulo,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w600)),
                  if (widget.celular)
                    Text(fmt.format(r.geradoEm),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5, color: AppColors.textoSuave)),
                ],
              ),
            ),
            if (widget.celular)
              IconButton(
                tooltip: 'Baixar',
                onPressed: () => widget.onBaixar(r),
                icon: const Icon(Icons.file_download_outlined),
              )
            else ...[
              Text(fmt.format(r.geradoEm),
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textoSuave)),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => widget.onBaixar(r),
                icon: const Icon(Icons.file_download_outlined, size: 16),
                label: const Text('Baixar'),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6)),
                ),
              ),
            ],
          ]),
        );

    if (todos.isEmpty) {
      return Cartao(
        titulo: 'Relatórios gerados',
        ajustarAoConteudo: widget.celular,
        child: widget.celular
            ? const SizedBox(
                height: 90,
                child: SemDados(texto: 'Nenhum relatório gerado ainda.'))
            : const SemDados(texto: 'Nenhum relatório gerado ainda.'),
      );
    }
    if (widget.celular) {
      return Cartao(
        titulo: 'Relatórios gerados',
        ajustarAoConteudo: true,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [for (final r in todos.take(10)) item(r)]),
      );
    }
    return Cartao(
      titulo: 'Relatórios gerados',
      subtitulo: 'Arquivos guardados no servidor do painel',
      child: LayoutBuilder(builder: (context, c) {
        final porPagina = ((c.maxHeight - 40) / _altura).floor().clamp(1, 100);
        final paginas = (todos.length / porPagina).ceil();
        final pagina = _pagina.clamp(0, paginas - 1);
        return Column(children: [
          for (final r in todos.skip(pagina * porPagina).take(porPagina))
            item(r),
          const Spacer(),
          SizedBox(
            height: 40,
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              IconButton(
                tooltip: 'Página anterior',
                onPressed: pagina == 0
                    ? null
                    : () => setState(() => _pagina = pagina - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              Text('${pagina + 1} / $paginas',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
              IconButton(
                tooltip: 'Próxima página',
                onPressed: pagina >= paginas - 1
                    ? null
                    : () => setState(() => _pagina = pagina + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ]),
          ),
        ]);
      }),
    );
  }
}
