import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/escala.dart';
import '../core/sessao.dart';
import '../core/theme.dart';
import '../repositories/auth_repository.dart';
import '../widgets/marca.dart';

/// Tela de entrada. No navegador pede só usuário e senha; no aplicativo de
/// celular pede também o endereço do servidor, porque ele muda conforme a rede.
class LoginScreen extends StatefulWidget {
  final AuthRepository? repository;
  const LoginScreen({super.key, this.repository});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final AuthRepository _repo = widget.repository ?? criarAuthRepository();
  final _form = GlobalKey<FormState>();
  final _usuario = TextEditingController();
  final _senha = TextEditingController();
  late final _servidor = TextEditingController(text: ApiClient.enderecoBase);

  bool _entrando = false;
  bool _mostrarSenha = false;
  String? _erro;

  @override
  void dispose() {
    _usuario.dispose();
    _senha.dispose();
    _servidor.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_entrando || !_form.currentState!.validate()) return;
    setState(() {
      _entrando = true;
      _erro = null;
    });
    try {
      if (!kIsWeb) {
        var endereco = _servidor.text.trim();
        if (endereco.endsWith('/')) {
          endereco = endereco.substring(0, endereco.length - 1);
        }
        await Sessao.instancia.definirServidor(endereco);
      }
      await _repo.entrar(_usuario.text.trim(), _senha.text);
    } catch (e) {
      if (mounted) setState(() => _erro = '$e');
    } finally {
      if (mounted) setState(() => _entrando = false);
    }
  }

  String? _obrigatorio(String? v) =>
      v == null || v.trim().isEmpty ? 'Preencha este campo' : null;

  @override
  Widget build(BuildContext context) {
    final celular = ehCelular(context);
    final formulario = _formulario();
    return Scaffold(
      backgroundColor: celular ? AppColors.marca : AppColors.fundo,
      body: celular
          ? SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  const SizedBox(height: 24),
                  const Marca(tamanho: 44),
                  const SizedBox(height: 28),
                  formulario,
                ]),
              ),
            )
          : Row(children: [
              const Expanded(flex: 5, child: _Apresentacao()),
              Expanded(
                flex: 4,
                child: Center(child: SizedBox(width: 380, child: formulario)),
              ),
            ]),
    );
  }

  Widget _formulario() {
    InputDecoration campo(String texto, IconData icone, {Widget? sufixo}) =>
        InputDecoration(
          labelText: texto,
          prefixIcon: Icon(icone, size: 20),
          suffixIcon: sufixo,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
        );

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borda),
      ),
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Entrar no painel',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text('Use o usuário cadastrado pela SEMOB.',
                  style: TextStyle(fontSize: 14, color: AppColors.textoSuave)),
              const SizedBox(height: 22),
              if (!kIsWeb) ...[
                TextFormField(
                  controller: _servidor,
                  keyboardType: TextInputType.url,
                  decoration: campo('Endereço do servidor', Icons.dns_outlined)
                      .copyWith(hintText: 'http://192.168.0.10:8765'),
                  validator: (v) => v == null || !v.trim().startsWith('http')
                      ? 'Informe o endereço começando com http'
                      : null,
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: _usuario,
                autofocus: true,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                decoration: campo('Usuário', Icons.person_outline),
                validator: _obrigatorio,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _senha,
                obscureText: !_mostrarSenha,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _entrar(),
                decoration: campo(
                  'Senha',
                  Icons.lock_outline,
                  sufixo: IconButton(
                    tooltip: _mostrarSenha ? 'Esconder senha' : 'Mostrar senha',
                    icon: Icon(
                        _mostrarSenha
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20),
                    onPressed: () =>
                        setState(() => _mostrarSenha = !_mostrarSenha),
                  ),
                ),
                validator: _obrigatorio,
              ),
              if (_erro != null) ...[
                const SizedBox(height: 14),
                Row(children: [
                  const Icon(Icons.error_outline,
                      size: 18, color: AppColors.negativo),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_erro!,
                        style: const TextStyle(
                            fontSize: 13.5, color: AppColors.negativo)),
                  ),
                ]),
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _entrando ? null : _entrar,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.marca,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6)),
                ),
                child: _entrando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Entrar',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lado esquerdo da tela de login em telas largas.
class _Apresentacao extends StatelessWidget {
  const _Apresentacao();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.marca,
      padding: const EdgeInsets.all(56),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Marca(tamanho: 44),
          Spacer(),
          Text('Painel de Operação\ndo Transporte Coletivo',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 44,
                  height: 1.1,
                  fontWeight: FontWeight.w800)),
          SizedBox(height: 18),
          SizedBox(
            width: 520,
            child: Text(
              'Quilometragem, viagens, passageiros e vendas de créditos '
              'do transporte municipal, por dia, semana ou mês.',
              style: TextStyle(
                  color: Color(0xFFC9D6EA), fontSize: 18, height: 1.4),
            ),
          ),
          Spacer(),
          Text('Secretaria Municipal de Mobilidade Urbana · São Caetano do Sul',
              style: TextStyle(color: Color(0xFF9FB3D1), fontSize: 14)),
        ],
      ),
    );
  }
}
