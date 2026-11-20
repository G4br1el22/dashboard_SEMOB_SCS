import 'dart:async';

import 'package:flutter/material.dart';

import '../core/escala.dart';
import '../core/format.dart';
import '../core/sessao.dart';
import '../core/theme.dart';
import '../models/filtros.dart';
import '../repositories/auth_repository.dart';
import '../widgets/marca.dart';
import 'financeiro.dart';
import 'frota_viagens.dart';
import 'linhas.dart';
import 'passageiros.dart';
import 'relatorios.dart';
import 'usuarios.dart';
import 'visao_geral.dart';

class _Aba {
  final String nome;
  final String curto;
  final IconData icone;
  const _Aba(this.nome, this.curto, this.icone);
}

const _abas = [
  _Aba('Visão geral', 'Geral', Icons.dashboard_outlined),
  _Aba('Frota e viagens', 'Frota', Icons.directions_bus_outlined),
  _Aba('Passageiros', 'Passag.', Icons.people_outline),
  _Aba('Financeiro', 'Financ.', Icons.payments_outlined),
  _Aba('Linhas', 'Linhas', Icons.alt_route),
  _Aba('Relatórios', 'Relat.', Icons.description_outlined),
];

/// Aba extra, mostrada só para quem tem perfil de administrador.
const _abaUsuarios = _Aba('Usuários', 'Usuários', Icons.manage_accounts_outlined);

/// Estrutura do painel depois do login: barra superior com as abas (ou menu
/// inferior no celular) e a tela escolhida embaixo.
class LayoutBase extends StatefulWidget {
  const LayoutBase({super.key});

  @override
  State<LayoutBase> createState() => _LayoutBaseState();
}

class _LayoutBaseState extends State<LayoutBase> {
  /// Os filtros valem para todas as abas; a tela abre mostrando a última semana.
  final _filtros =
      ValueNotifier(const FiltrosDashboard(periodo: Periodo.semana));
  final _auth = criarAuthRepository();
  late final Future<StatusFonte> _status = _auth.status();

  int _indice = 0;

  /// Modo apresentação: troca de aba sozinho, para deixar o painel numa TV.
  Timer? _rodizio;

  @override
  void dispose() {
    _rodizio?.cancel();
    _filtros.dispose();
    super.dispose();
  }

  void _alternarRodizio() => setState(() {
        if (_rodizio != null) {
          _rodizio!.cancel();
          _rodizio = null;
          return;
        }
        // Passa pelas cinco abas de indicadores; Relatórios fica de fora.
        _rodizio = Timer.periodic(const Duration(seconds: 20),
            (_) => setState(() => _indice = (_indice + 1) % 5));
      });

  Widget _tela() => switch (_indice) {
        0 => VisaoGeralScreen(filtros: _filtros),
        1 => FrotaViagensScreen(filtros: _filtros),
        2 => PassageirosScreen(filtros: _filtros),
        3 => FinanceiroScreen(filtros: _filtros),
        4 => LinhasScreen(filtros: _filtros),
        5 => RelatoriosScreen(filtros: _filtros),
        _ => const UsuariosScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final abas = [..._abas, if (Sessao.instancia.perfil == 'admin') _abaUsuarios];
    final tela = KeyedSubtree(key: ValueKey(_indice), child: _tela());
    if (ehCelular(context)) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.marca,
          title: const Marca(tamanho: 30),
          actions: [
            IconButton(
              tooltip: 'Sair',
              color: Colors.white,
              icon: const Icon(Icons.logout),
              onPressed: Sessao.instancia.sair,
            ),
          ],
        ),
        body: tela,
        bottomNavigationBar: NavigationBar(
          height: 64,
          selectedIndex: _indice,
          onDestinationSelected: (i) => setState(() => _indice = i),
          labelTextStyle: const WidgetStatePropertyAll(
              TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          destinations: [
            for (final a in abas)
              NavigationDestination(icon: Icon(a.icone), label: a.curto),
          ],
        ),
      );
    }
    return Scaffold(
      body: Column(children: [
        _BarraTopo(
          abas: abas,
          indice: _indice,
          onAba: (i) => setState(() => _indice = i),
          status: _status,
          rodizio: _rodizio != null,
          onRodizio: _alternarRodizio,
        ),
        Expanded(child: tela),
      ]),
    );
  }
}

class _BarraTopo extends StatelessWidget {
  final List<_Aba> abas;
  final int indice;
  final ValueChanged<int> onAba;
  final Future<StatusFonte> status;
  final bool rodizio;
  final VoidCallback onRodizio;
  const _BarraTopo({
    required this.abas,
    required this.indice,
    required this.onAba,
    required this.status,
    required this.rodizio,
    required this.onRodizio,
  });

  @override
  Widget build(BuildContext context) {
    final sessao = Sessao.instancia;
    return Container(
      height: 58,
      color: AppColors.marca,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(children: [
        const Marca(),
        const SizedBox(width: 24),
        // As abas encolhem em janelas estreitas para a barra nunca estourar.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < abas.length; i++)
                _BotaoAba(
                    aba: abas[i], ativa: i == indice, onTap: () => onAba(i)),
            ]),
          ),
        ),
        const SizedBox(width: 12),
        FutureBuilder<StatusFonte>(
          future: status,
          builder: (context, s) {
            final d = s.data;
            if (d == null) return const SizedBox.shrink();
            return Row(mainAxisSize: MainAxisSize.min, children: [
              if (d.demonstracao)
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppColors.naoPagantes,
                      borderRadius: BorderRadius.circular(4)),
                  child: const Text('DEMONSTRAÇÃO',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5)),
                ),
              if (d.ultimaData != null)
                Text('Dados até ${fmtData(d.ultimaData!)}',
                    style: const TextStyle(
                        color: Color(0xFFB9C9E2), fontSize: 13)),
            ]);
          },
        ),
        const SizedBox(width: 10),
        IconButton(
          tooltip: rodizio
              ? 'Parar a troca automática de telas'
              : 'Modo apresentação: trocar de tela a cada 20 segundos',
          color: rodizio ? AppColors.naoPagantes : Colors.white,
          icon: Icon(rodizio ? Icons.pause_circle_outline : Icons.slideshow),
          onPressed: onRodizio,
        ),
        PopupMenuButton<String>(
          tooltip: 'Conta',
          position: PopupMenuPosition.under,
          onSelected: (_) => sessao.sair(),
          itemBuilder: (_) => [
            PopupMenuItem(
              enabled: false,
              height: 40,
              child: Text('${sessao.nome}\n${sessao.usuario}',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textoSuave)),
            ),
            const PopupMenuItem(
              value: 'sair',
              height: 40,
              child: Row(children: [
                Icon(Icons.logout, size: 18),
                SizedBox(width: 10),
                Text('Sair'),
              ]),
            ),
          ],
          child: Padding(
            padding: const EdgeInsets.only(left: 6),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.marcaClara,
              child: Text(sessao.iniciais,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ]),
    );
  }
}

class _BotaoAba extends StatelessWidget {
  final _Aba aba;
  final bool ativa;
  final VoidCallback onTap;
  const _BotaoAba({required this.aba, required this.ativa, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cor = ativa ? Colors.white : const Color(0xFFB9C9E2);
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
                width: 3, color: ativa ? Colors.white : Colors.transparent),
          ),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(aba.icone, size: 19, color: cor),
          const SizedBox(width: 8),
          Text(aba.nome,
              style: TextStyle(
                  color: cor,
                  fontSize: 14.5,
                  fontWeight: ativa ? FontWeight.w700 : FontWeight.w500)),
        ]),
      ),
    );
  }
}
