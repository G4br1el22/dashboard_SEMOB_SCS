import 'package:dio/dio.dart';

import 'passageiros_repository.dart' show RepositorioException;

/// Faz a chamada e traduz erros de rede em mensagens que podem ir para a tela.
/// Quando a API manda um "detail", é ele que aparece.
Future<Map<String, dynamic>> _chamar(Future<Response> Function() chamada) async {
  try {
    final res = await chamada();
    return res.data as Map<String, dynamic>;
  } on DioException catch (e) {
    final corpo = e.response?.data;
    throw RepositorioException(
      e.response == null
          ? 'Não foi possível conectar ao servidor.'
          : corpo is Map && corpo['detail'] is String
              ? corpo['detail'] as String
              : e.response!.statusCode == 422
                  ? 'Dados inválidos. Confira os campos.'
                  : 'O servidor respondeu com erro (${e.response!.statusCode}).',
    );
  } catch (_) {
    throw RepositorioException('Resposta inesperada do servidor.');
  }
}

Future<Map<String, dynamic>> apiGetJson(
        Dio dio, String path, Map<String, dynamic> query) =>
    _chamar(() => dio.get(path, queryParameters: query));

Future<Map<String, dynamic>> apiPostJson(
        Dio dio, String path, Map<String, dynamic> body) =>
    _chamar(() => dio.post(path, data: body));

Future<Map<String, dynamic>> apiPutJson(
        Dio dio, String path, Map<String, dynamic> body) =>
    _chamar(() => dio.put(path, data: body));
