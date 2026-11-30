import '../models/filtros.dart';
import '../core/config.dart';
import '../models/relatorios_data.dart';
import 'api_relatorios_repository.dart';
import 'mock_relatorios_repository.dart';

abstract class RelatoriosRepository {
  Future<RelatoriosData> carregar(
      [FiltrosDashboard filtros = const FiltrosDashboard()]);

  /// Pede ao back para gerar um relatório e devolve o documento criado.
  Future<RelatorioGerado> gerar(String tipoId,
      [FiltrosDashboard filtros = const FiltrosDashboard()]);

  /// Pede à API um link temporário para baixar o documento.
  /// null = sem download (modo mock).
  Future<Uri?> linkDownload(RelatorioGerado relatorio);
}

/// Escolhe mock ou API conforme --dart-define=USE_MOCK (padrão: mock).
RelatoriosRepository criarRelatoriosRepository() =>
    AppConfig.usarMock ? MockRelatoriosRepository() : ApiRelatoriosRepository();
