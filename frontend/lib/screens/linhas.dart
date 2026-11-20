import 'package:flutter/material.dart';

import '../models/filtros.dart';
import '../models/linhas_data.dart';
import '../repositories/linhas_repository.dart';
import '../widgets/tabela_linhas.dart';
import '../widgets/tela_painel.dart';

class LinhasScreen extends StatelessWidget {
  /// Opcional (útil em testes). Se nulo, usa mock ou API conforme AppConfig.
  final LinhasRepository? repository;
  final ValueNotifier<FiltrosDashboard>? filtros;
  const LinhasScreen({super.key, this.repository, this.filtros});

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? criarLinhasRepository();
    return TelaPainel<LinhasData>(
      titulo: 'Linhas',
      filtros: filtros,
      carregar: repo.carregar,
      intervalo: (d) => (d.dataInicio, d.dataFim),
      info: (d) => d.info,
      linhas: (d) => [for (final l in d.linhas) l.codigo],
      corpo: (d, celular) => TabelaLinhas(linhas: d.linhas, semPaginas: celular),
    );
  }
}
