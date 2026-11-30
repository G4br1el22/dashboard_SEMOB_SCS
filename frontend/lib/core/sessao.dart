import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guarda quem está logado. O token fica salvo no aparelho para a TV
/// não pedir a senha de novo toda vez que a página é recarregada.
class Sessao extends ChangeNotifier {
  Sessao._();
  static final Sessao instancia = Sessao._();

  String? token;
  String usuario = '';
  String nome = '';
  String perfil = '';

  /// Endereço da API escolhido na tela de login (usado no aplicativo de celular).
  String servidor = '';

  /// false até terminar de ler o que estava salvo no aparelho.
  bool pronta = false;

  bool get logado => token != null;

  String get iniciais {
    final partes = nome.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes.first[0] + partes.last[0]).toUpperCase();
  }

  Future<void> restaurar() async {
    final p = await SharedPreferences.getInstance();
    servidor = p.getString('servidor') ?? '';
    final salvo = p.getString('token');
    final expira = DateTime.tryParse(p.getString('expira_em') ?? '');
    if (salvo != null && expira != null && expira.isAfter(DateTime.now())) {
      token = salvo;
      usuario = p.getString('usuario') ?? '';
      nome = p.getString('nome') ?? '';
      perfil = p.getString('perfil') ?? '';
    }
    pronta = true;
    notifyListeners();
  }

  /// Recebe a resposta de POST /api/auth/login.
  Future<void> abrir(Map<String, dynamic> j) async {
    token = j['token'] as String;
    usuario = j['usuario'] as String;
    nome = j['nome'] as String;
    perfil = j['perfil'] as String;
    final p = await SharedPreferences.getInstance();
    await p.setString('token', token!);
    await p.setString('expira_em', j['expira_em'] as String);
    await p.setString('usuario', usuario);
    await p.setString('nome', nome);
    await p.setString('perfil', perfil);
    notifyListeners();
  }

  Future<void> definirServidor(String url) async {
    servidor = url;
    final p = await SharedPreferences.getInstance();
    await p.setString('servidor', url);
  }

  Future<void> sair() async {
    if (token == null) return;
    token = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('expira_em');
    notifyListeners();
  }
}
