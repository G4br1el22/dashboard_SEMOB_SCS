import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/config.dart';
import '../core/sessao.dart';
import 'api_helpers.dart';
import 'passageiros_repository.dart' show RepositorioException;

/// Situação da base de dados mostrada na barra superior.
class StatusFonte {
  final bool demonstracao;
  final DateTime? ultimaData;
  const StatusFonte({required this.demonstracao, this.ultimaData});
}

abstract class AuthRepository {
  Future<void> entrar(String usuario, String senha);
  Future<StatusFonte> status();
}

AuthRepository criarAuthRepository() =>
    AppConfig.usarMock ? MockAuthRepository() : ApiAuthRepository();

/// POST /api/auth/login e GET /api/status
class ApiAuthRepository implements AuthRepository {
  final Dio _dio;
  ApiAuthRepository({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  @override
  Future<void> entrar(String usuario, String senha) async {
    final json = await apiPostJson(
        _dio, '/api/auth/login', {'usuario': usuario, 'senha': senha});
    await Sessao.instancia.abrir(json);
  }

  @override
  Future<StatusFonte> status() async {
    final json = await apiGetJson(_dio, '/api/status', const {});
    return StatusFonte(
      demonstracao: json['fonte'] == 'demo',
      ultimaData: DateTime.tryParse('${json['ultima_data_disponivel']}'),
    );
  }
}

/// Usado com --dart-define=USE_MOCK=true, sem servidor: aceita demo / demo.
class MockAuthRepository implements AuthRepository {
  @override
  Future<void> entrar(String usuario, String senha) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (usuario.trim().toLowerCase() != 'demo' || senha != 'demo') {
      throw RepositorioException('Usuário ou senha incorretos.');
    }
    await Sessao.instancia.abrir({
      'token': 'mock',
      'usuario': 'demo',
      'nome': 'Usuário de demonstração',
      'perfil': 'consulta',
      'expira_em':
          DateTime.now().add(const Duration(hours: 8)).toIso8601String(),
    });
  }

  @override
  Future<StatusFonte> status() async =>
      const StatusFonte(demonstracao: true, ultimaData: null);
}
