import '../models/filtros.dart';
import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/relatorios_data.dart';
import 'api_helpers.dart';
import 'relatorios_repository.dart';

/// GET  /api/relatorios                 -> tipos + recentes
/// POST /api/relatorios/gerar           -> gera e devolve o documento
/// GET  /api/relatorios/{id}/link       -> link temporário de download
/// GET  /api/relatorios/{id}/download   -> arquivo (aberto pelo navegador)
/// Formato dos JSONs em API_CONTRATO.md
class ApiRelatoriosRepository implements RelatoriosRepository {
  final Dio _dio;
  ApiRelatoriosRepository({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  @override
  Future<RelatoriosData> carregar(
      [FiltrosDashboard filtros = const FiltrosDashboard()]) async {
    final json = await apiGetJson(_dio, '/api/relatorios', filtros.toQuery());
    return RelatoriosData.fromJson(json);
  }

  @override
  Future<RelatorioGerado> gerar(String tipoId,
      [FiltrosDashboard filtros = const FiltrosDashboard()]) async {
    final json = await apiPostJson(
        _dio, '/api/relatorios/gerar', {'tipo': tipoId, ...filtros.toQuery()});
    return RelatorioGerado.fromJson(json);
  }

  @override
  Future<Uri?> linkDownload(RelatorioGerado r) async {
    final json =
        await apiGetJson(_dio, '/api/relatorios/${r.id}/link', const {});
    return Uri.base.resolve('${ApiClient.enderecoBase}${json['url']}');
  }
}
