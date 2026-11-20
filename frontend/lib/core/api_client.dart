import 'package:dio/dio.dart';

import 'config.dart';
import 'sessao.dart';

/// Cliente HTTP único do app. Envia o token em toda requisição e encerra
/// a sessão quando a API responde que ele não vale mais.
class ApiClient {
  ApiClient._();

  static final Dio dio = _criar();

  static Dio _criar() {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        headers: {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (opcoes, handler) {
        final sessao = Sessao.instancia;
        if (sessao.servidor.isNotEmpty) opcoes.baseUrl = sessao.servidor;
        if (sessao.token != null) {
          opcoes.headers['Authorization'] = 'Bearer ${sessao.token}';
        }
        handler.next(opcoes);
      },
      onError: (erro, handler) {
        final ehLogin = erro.requestOptions.path.endsWith('/auth/login');
        if (erro.response?.statusCode == 401 && !ehLogin) {
          Sessao.instancia.sair();
        }
        handler.next(erro);
      },
    ));
    return dio;
  }

  /// Endereço base em uso (o da tela de login tem prioridade).
  static String get enderecoBase => Sessao.instancia.servidor.isNotEmpty
      ? Sessao.instancia.servidor
      : AppConfig.apiBaseUrl;
}
