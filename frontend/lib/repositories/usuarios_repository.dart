import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/config.dart';
import 'api_helpers.dart';
import 'passageiros_repository.dart' show RepositorioException;

/// Um usuário do painel, como aparece na tela de administração.
class Usuario {
  final String usuario;
  final String nome;
  final String perfil; // "consulta" ou "admin"
  final bool ativo;

  /// true para o administrador inicial, que só muda na configuração do servidor.
  final bool fixo;

  const Usuario({
    required this.usuario,
    required this.nome,
    required this.perfil,
    required this.ativo,
    this.fixo = false,
  });

  bool get admin => perfil == 'admin';

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
        usuario: j['usuario'] as String,
        nome: j['nome'] as String,
        perfil: j['perfil'] as String,
        ativo: j['ativo'] == true,
        fixo: j['fixo'] == true,
      );
}

abstract class UsuariosRepository {
  Future<List<Usuario>> listar();

  Future<void> criar({
    required String usuario,
    required String nome,
    required String senha,
    required String perfil,
  });

  /// Só os campos informados são alterados.
  Future<void> atualizar(String usuario,
      {String? nome, String? senha, String? perfil, bool? ativo});
}

UsuariosRepository criarUsuariosRepository() =>
    AppConfig.usarMock ? MockUsuariosRepository() : ApiUsuariosRepository();

/// GET/POST /api/usuarios e PUT /api/usuarios/{usuario}
class ApiUsuariosRepository implements UsuariosRepository {
  final Dio _dio;
  ApiUsuariosRepository({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  @override
  Future<List<Usuario>> listar() async {
    final json = await apiGetJson(_dio, '/api/usuarios', const {});
    return [for (final u in json['usuarios'] as List) Usuario.fromJson(u)];
  }

  @override
  Future<void> criar({
    required String usuario,
    required String nome,
    required String senha,
    required String perfil,
  }) =>
      apiPostJson(_dio, '/api/usuarios',
          {'usuario': usuario, 'nome': nome, 'senha': senha, 'perfil': perfil});

  @override
  Future<void> atualizar(String usuario,
          {String? nome, String? senha, String? perfil, bool? ativo}) =>
      apiPutJson(_dio, '/api/usuarios/$usuario', {
        if (nome != null) 'nome': nome,
        if (senha != null) 'senha': senha,
        if (perfil != null) 'perfil': perfil,
        if (ativo != null) 'ativo': ativo,
      });
}

/// Lista em memória para desenvolver a tela sem servidor.
class MockUsuariosRepository implements UsuariosRepository {
  final List<Usuario> _lista = [
    const Usuario(
        usuario: 'demo',
        nome: 'Usuário de demonstração',
        perfil: 'admin',
        ativo: true),
  ];

  @override
  Future<List<Usuario>> listar() async => List.of(_lista);

  @override
  Future<void> criar({
    required String usuario,
    required String nome,
    required String senha,
    required String perfil,
  }) async {
    final login = usuario.toLowerCase();
    if (_lista.any((u) => u.usuario == login)) {
      throw RepositorioException('Já existe um usuário com esse login.');
    }
    _lista.add(Usuario(usuario: login, nome: nome, perfil: perfil, ativo: true));
  }

  @override
  Future<void> atualizar(String usuario,
      {String? nome, String? senha, String? perfil, bool? ativo}) async {
    final i = _lista.indexWhere((u) => u.usuario == usuario);
    if (i < 0) throw RepositorioException('Usuário não encontrado.');
    final atual = _lista[i];
    _lista[i] = Usuario(
      usuario: atual.usuario,
      nome: nome ?? atual.nome,
      perfil: perfil ?? atual.perfil,
      ativo: ativo ?? atual.ativo,
    );
  }
}
