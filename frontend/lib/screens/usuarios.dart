import 'package:flutter/material.dart';

import '../core/escala.dart';
import '../core/theme.dart';
import '../repositories/usuarios_repository.dart';
import '../widgets/cartao.dart';

/// Tela do administrador: lista quem pode entrar no painel e permite
/// criar, editar, desativar e trocar a senha de um usuário.
class UsuariosScreen extends StatefulWidget {
  /// Opcional (útil em testes). Se nulo, usa mock ou API conforme AppConfig.
  final UsuariosRepository? repository;
  const UsuariosScreen({super.key, this.repository});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  static const _alturaLinha = 46.0;

  late final UsuariosRepository _repo =
      widget.repository ?? criarUsuariosRepository();
  List<Usuario>? _lista;
  Object? _erro;
  int _pagina = 0;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _erro = null);
    try {
      final lista = await _repo.listar();
      if (mounted) setState(() => _lista = lista);
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = e;
          _lista = null;
        });
      }
    }
  }

  void _aviso(String texto) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
        SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating));

  Future<void> _abrirFormulario([Usuario? usuario]) async {
    final salvou = await showDialog<bool>(
      context: context,
      builder: (_) => _Formulario(repo: _repo, usuario: usuario),
    );
    if (salvou == true) {
      _aviso(usuario == null ? 'Usuário criado.' : 'Usuário atualizado.');
      _carregar();
    }
  }

  Future<void> _alternarAtivo(Usuario u) async {
    try {
      await _repo.atualizar(u.usuario, ativo: !u.ativo);
      _aviso(u.ativo ? '${u.usuario} desativado.' : '${u.usuario} reativado.');
      _carregar();
    } catch (e) {
      _aviso('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final celular = ehCelular(context);
    final cabecalho = Row(children: [
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Usuários',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            SizedBox(height: 2),
            Text('Quem pode entrar no painel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13.5, color: AppColors.textoSuave)),
          ],
        ),
      ),
      FilledButton.icon(
        onPressed: _lista == null ? null : () => _abrirFormulario(),
        icon: const Icon(Icons.person_add_alt, size: 18),
        label: const Text('Novo usuário'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.marca,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
    ]);

    if (celular) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            cabecalho,
            const SizedBox(height: 14),
            if (_lista == null)
              SizedBox(height: 240, child: _estado())
            else
              for (final u in _lista!) ...[
                _cartaoCelular(u),
                const SizedBox(height: 10),
              ],
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 52, child: cabecalho),
          const SizedBox(height: 15),
          Expanded(
            child: Cartao(
              child: _lista == null ? _estado() : _tabela(_lista!),
            ),
          ),
        ],
      ),
    );
  }

  Widget _estado() {
    if (_erro == null) return const Center(child: CircularProgressIndicator());
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off_outlined,
            size: 40, color: AppColors.textoSuave),
        const SizedBox(height: 10),
        Text('$_erro',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textoSuave)),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _carregar,
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Tentar novamente'),
        ),
      ]),
    );
  }

  Widget _perfil(Usuario u) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: u.admin
              ? AppColors.marca.withValues(alpha: 0.1)
              : AppColors.fundo,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(u.admin ? 'Administrador' : 'Consulta',
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: u.admin ? AppColors.marca : AppColors.textoSuave)),
      );

  Widget _situacao(Usuario u) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(u.ativo ? Icons.check_circle : Icons.block,
            size: 16,
            color: u.ativo ? AppColors.positivo : AppColors.textoSuave),
        const SizedBox(width: 6),
        Flexible(
          child: Text(u.ativo ? 'Ativo' : 'Desativado',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13.5,
                  color: u.ativo ? AppColors.texto : AppColors.textoSuave)),
        ),
      ]);

  List<Widget> _acoes(Usuario u) => u.fixo
      ? const [
          Text('definido no servidor',
              style: TextStyle(fontSize: 12.5, color: AppColors.textoSuave)),
        ]
      : [
          TextButton(
              onPressed: () => _abrirFormulario(u), child: const Text('Editar')),
          TextButton(
            onPressed: () => _alternarAtivo(u),
            child: Text(u.ativo ? 'Desativar' : 'Reativar'),
          ),
        ];

  Widget _tabela(List<Usuario> lista) {
    const titulo = TextStyle(
        fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textoSuave);
    return LayoutBuilder(builder: (context, c) {
      final porPagina =
          ((c.maxHeight - 34 - 40) / _alturaLinha).floor().clamp(1, 200);
      final paginas = (lista.length / porPagina).ceil().clamp(1, 9999);
      final pagina = _pagina.clamp(0, paginas - 1);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            height: 34,
            child: Row(children: [
              Expanded(flex: 3, child: Text('Login', style: titulo)),
              Expanded(flex: 5, child: Text('Nome', style: titulo)),
              SizedBox(width: 160, child: Text('Perfil', style: titulo)),
              SizedBox(width: 150, child: Text('Situação', style: titulo)),
              SizedBox(width: 220),
            ]),
          ),
          const Divider(height: 1),
          for (final u in lista.skip(pagina * porPagina).take(porPagina))
            Container(
              height: _alturaLinha,
              decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.fundo))),
              child: Row(children: [
                Expanded(
                  flex: 3,
                  child: Text(u.usuario,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                Expanded(
                  flex: 5,
                  child: Text(u.nome,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14.5)),
                ),
                SizedBox(
                    width: 160,
                    child:
                        Align(alignment: Alignment.centerLeft, child: _perfil(u))),
                SizedBox(width: 150, child: _situacao(u)),
                SizedBox(
                  width: 220,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                        mainAxisSize: MainAxisSize.min, children: _acoes(u)),
                  ),
                ),
              ]),
            ),
          const Spacer(),
          SizedBox(
            height: 40,
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(lista.length == 1 ? '1 usuário' : '${lista.length} usuários',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textoSuave)),
              const SizedBox(width: 8),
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
        ],
      );
    });
  }

  Widget _cartaoCelular(Usuario u) => Cartao(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(u.usuario,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              _perfil(u),
              const SizedBox(width: 6),
            ]),
            const SizedBox(height: 2),
            Text(u.nome,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textoSuave)),
            const SizedBox(height: 4),
            Row(children: [
              Expanded(child: _situacao(u)),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child:
                      Row(mainAxisSize: MainAxisSize.min, children: _acoes(u)),
                ),
              ),
            ]),
          ],
        ),
      );
}

/// Janela de cadastro e edição. Na edição o login não muda e a senha é opcional.
class _Formulario extends StatefulWidget {
  final UsuariosRepository repo;
  final Usuario? usuario;
  const _Formulario({required this.repo, this.usuario});

  @override
  State<_Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<_Formulario> {
  final _form = GlobalKey<FormState>();
  final _login = TextEditingController();
  late final _nome = TextEditingController(text: widget.usuario?.nome);
  final _senha = TextEditingController();
  late String _perfil = widget.usuario?.perfil ?? 'consulta';
  bool _salvando = false;
  String? _erro;

  bool get _novo => widget.usuario == null;

  @override
  void dispose() {
    _login.dispose();
    _nome.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !_form.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      if (_novo) {
        await widget.repo.criar(
            usuario: _login.text.trim(),
            nome: _nome.text.trim(),
            senha: _senha.text,
            perfil: _perfil);
      } else {
        await widget.repo.atualizar(widget.usuario!.usuario,
            nome: _nome.text.trim(),
            perfil: _perfil,
            senha: _senha.text.isEmpty ? null : _senha.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _erro = '$e';
          _salvando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration campo(String texto, {String? ajuda}) => InputDecoration(
          labelText: texto,
          helperText: ajuda,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
        );

    return AlertDialog(
      title: Text(_novo ? 'Novo usuário' : 'Editar ${widget.usuario!.usuario}'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 4),
                if (_novo) ...[
                  TextFormField(
                    controller: _login,
                    autofocus: true,
                    decoration: campo('Login',
                        ajuda: 'Letras, números, ponto, hífen ou sublinhado'),
                    validator: (v) =>
                        RegExp(r'^[a-zA-Z0-9._-]{3,40}$').hasMatch(v ?? '')
                            ? null
                            : 'De 3 a 40 caracteres, sem espaços',
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _nome,
                  decoration: campo('Nome completo'),
                  validator: (v) => (v ?? '').trim().length < 2
                      ? 'Informe o nome'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _senha,
                  obscureText: true,
                  decoration: campo(_novo ? 'Senha' : 'Nova senha',
                      ajuda: _novo
                          ? 'Pelo menos 8 caracteres'
                          : 'Deixe em branco para manter a atual'),
                  validator: (v) {
                    final s = v ?? '';
                    if (!_novo && s.isEmpty) return null;
                    return s.length < 8 ? 'Pelo menos 8 caracteres' : null;
                  },
                ),
                const SizedBox(height: 16),
                const Text('Perfil', style: rotulo),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'consulta', label: Text('Consulta')),
                    ButtonSegment(value: 'admin', label: Text('Administrador')),
                  ],
                  selected: {_perfil},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _perfil = s.first),
                ),
                const SizedBox(height: 6),
                Text(
                    _perfil == 'admin'
                        ? 'Vê o painel e gerencia os usuários.'
                        : 'Vê o painel e gera relatórios.',
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textoSuave)),
                if (_erro != null) ...[
                  const SizedBox(height: 12),
                  Text(_erro!,
                      style: const TextStyle(
                          fontSize: 13.5, color: AppColors.negativo)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _salvando ? null : _salvar,
          style: FilledButton.styleFrom(backgroundColor: AppColors.marca),
          child: Text(_salvando ? 'Salvando…' : 'Salvar'),
        ),
      ],
    );
  }
}
