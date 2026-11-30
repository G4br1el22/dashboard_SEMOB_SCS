import 'dart:convert';
import 'dart:io';

import 'package:dashboard_transporte/core/escala.dart';
import 'package:dashboard_transporte/core/theme.dart';
import 'package:dashboard_transporte/models/chart_data.dart';
import 'package:dashboard_transporte/models/filtros.dart';
import 'package:dashboard_transporte/models/financeiro_data.dart';
import 'package:dashboard_transporte/models/frota_viagens_data.dart';
import 'package:dashboard_transporte/models/linhas_data.dart';
import 'package:dashboard_transporte/models/relatorios_data.dart';
import 'package:dashboard_transporte/models/visao_geral_data.dart';
import 'package:dashboard_transporte/repositories/auth_repository.dart';
import 'package:dashboard_transporte/repositories/financeiro_repository.dart';
import 'package:dashboard_transporte/repositories/frota_viagens_repository.dart';
import 'package:dashboard_transporte/repositories/linhas_repository.dart';
import 'package:dashboard_transporte/repositories/passageiros_repository.dart';
import 'package:dashboard_transporte/repositories/relatorios_repository.dart';
import 'package:dashboard_transporte/repositories/usuarios_repository.dart';
import 'package:dashboard_transporte/repositories/visao_geral_repository.dart';
import 'package:dashboard_transporte/screens/financeiro.dart';
import 'package:dashboard_transporte/screens/frota_viagens.dart';
import 'package:dashboard_transporte/screens/linhas.dart';
import 'package:dashboard_transporte/screens/login.dart';
import 'package:dashboard_transporte/screens/passageiros.dart';
import 'package:dashboard_transporte/screens/relatorios.dart';
import 'package:dashboard_transporte/screens/usuarios.dart';
import 'package:dashboard_transporte/screens/visao_geral.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> fixture() =>
    jsonDecode(File('test/fixtures/dashboard.json').readAsStringSync());

class VisaoGeralFake implements VisaoGeralRepository {
  final List<FiltrosDashboard> chamadas = [];
  bool falhar = false;
  @override
  Future<VisaoGeralData> carregar(FiltrosDashboard filtros) async {
    chamadas.add(filtros);
    if (falhar) throw Exception('API indisponível');
    return VisaoGeralData.fromJson(fixture());
  }
}

class FinanceiroFake implements FinanceiroRepository {
  @override
  Future<FinanceiroData> carregar(FiltrosDashboard f) async =>
      FinanceiroData.fromJson(fixture());
}

class FrotaFake implements FrotaViagensRepository {
  @override
  Future<FrotaViagensData> carregar(FiltrosDashboard f) async =>
      FrotaViagensData.fromJson(fixture());
}

class PassageirosFake implements PassageirosRepository {
  @override
  Future<PassageirosData> carregar(FiltrosDashboard f) async =>
      PassageirosData.fromJson(fixture());
}

class LinhasFake implements LinhasRepository {
  @override
  Future<LinhasData> carregar(
          [FiltrosDashboard f = const FiltrosDashboard()]) async =>
      LinhasData.fromJson(fixture());
}

class RelatoriosFake implements RelatoriosRepository {
  @override
  Future<RelatoriosData> carregar(
          [FiltrosDashboard f = const FiltrosDashboard()]) async =>
      RelatoriosData(
        sincronizadoEm: null,
        dataInicio: DateTime(2026, 9, 25),
        dataFim: DateTime(2026, 10, 1),
        tipos: const [
          RelatorioTipo(
              id: 'operacional_pdf',
              titulo: 'Resumo operacional',
              descricao: 'Indicadores e série diária.',
              formato: FormatoRelatorio.pdf,
              frequencia: 'Sob demanda'),
        ],
        recentes: [
          for (var i = 0; i < 30; i++)
            RelatorioGerado(
                id: '$i',
                titulo: 'Resumo operacional',
                formato: FormatoRelatorio.pdf,
                geradoEm: DateTime(2026, 10, 1, 8, i)),
        ],
      );

  @override
  Future<RelatorioGerado> gerar(String tipoId,
          [FiltrosDashboard f = const FiltrosDashboard()]) =>
      throw UnimplementedError();

  @override
  Future<Uri?> linkDownload(RelatorioGerado r) async => null;
}

class AuthFake implements AuthRepository {
  final List<(String, String)> tentativas = [];
  @override
  Future<void> entrar(String usuario, String senha) async {
    tentativas.add((usuario, senha));
    if (senha != 'certa') {
      throw RepositorioException('Usuário ou senha incorretos.');
    }
  }

  @override
  Future<StatusFonte> status() async => const StatusFonte(demonstracao: true);
}

class UsuariosFake extends MockUsuariosRepository {
  UsuariosFake() {
    for (var i = 1; i <= 30; i++) {
      criar(usuario: 'fiscal$i', nome: 'Fiscal $i', senha: 'x', perfil: 'consulta');
    }
  }
}

/// Monta a tela do mesmo jeito que o app: com o tema e a escala de TV.
Widget app(Widget tela) => MaterialApp(
      theme: temaPainel(),
      builder: (context, child) => EscalaTela(child: child!),
      home: Scaffold(body: tela),
    );

void tamanhoDaTela(WidgetTester tester, double largura, double altura) {
  tester.view.physicalSize = Size(largura, altura);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

List<Widget> todasAsTelas() => [
      VisaoGeralScreen(repository: VisaoGeralFake()),
      FrotaViagensScreen(repository: FrotaFake()),
      PassageirosScreen(repository: PassageirosFake()),
      FinanceiroScreen(repository: FinanceiroFake()),
      LinhasScreen(repository: LinhasFake()),
      RelatoriosScreen(repository: RelatoriosFake()),
      UsuariosScreen(repository: UsuariosFake()),
    ];

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('modelos aceitam decimal em texto, nulos e indicadores ausentes', () {
    final j = fixture();
    final geral = VisaoGeralData.fromJson(j);
    expect(geral.quilometragem.valor, greaterThan(0));
    expect(geral.custo.valor, isNull);
    expect(geral.viagens.variacaoPercentual, isNull);
    expect(geral.vendasCreditos!.valor, greaterThan(0));
    expect(geral.linhas.first.pontualidade, isNull);
    final financeiro = FinanceiroData.fromJson(j);
    expect(financeiro.resultado, isNull);
    expect(financeiro.cobertura, isNull);
    expect(financeiro.vendasCreditos!.valor, greaterThan(0));
    expect(financeiro.vendasDiarias, hasLength(7));
    expect(FrotaViagensData.fromJson(j).frota.total, isNull);
    expect(PassageirosData.fromJson(j).serie, hasLength(7));
    expect(LinhasData.fromJson(j).linhas, hasLength(3));
  });

  test('filtros viram os parâmetros da consulta', () {
    final f = FiltrosDashboard(
        periodo: Periodo.datas,
        linha: '101',
        intervalo: DateTimeRange(
            start: DateTime(2026, 9, 1), end: DateTime(2026, 9, 3)));
    expect(f.toQuery()['data_inicio'], '2026-09-01');
    expect(f.toQuery()['linha'], '101');
    expect(
        f.copyWith(limparLinha: true).toQuery().containsKey('linha'), isFalse);
  });

  testWidgets('visão geral mostra os indicadores e troca o período',
      (tester) async {
    final repo = VisaoGeralFake();
    await tester.pumpWidget(app(VisaoGeralScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('Quilometragem'), findsOneWidget);
    expect(find.text('Vendas de créditos'), findsOneWidget);
    await tester.tap(find.text('Semana'));
    await tester.pumpAndSettle();
    expect(repo.chamadas.last.periodo, Periodo.semana);
    expect(tester.takeException(), isNull);
  });

  testWidgets('erro da API mostra a mensagem e deixa tentar de novo',
      (tester) async {
    final repo = VisaoGeralFake()..falhar = true;
    await tester.pumpWidget(app(VisaoGeralScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.textContaining('API indisponível'), findsOneWidget);
    repo.falhar = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Quilometragem'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('todas as telas abrem no celular sem estourar a largura',
      (tester) async {
    tamanhoDaTela(tester, 390, 844);
    for (final tela in todasAsTelas()) {
      await tester.pumpWidget(app(tela));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${tela.runtimeType}');
    }
  });

  for (final (nome, largura, altura) in [
    ('notebook', 1366.0, 768.0),
    ('TV Full HD', 1920.0, 1080.0),
    ('monitor 16:10', 1280.0, 800.0),
    ('projetor 4:3', 1024.0, 768.0),
  ]) {
    testWidgets('todas as telas cabem sem rolagem em $nome', (tester) async {
      tamanhoDaTela(tester, largura, altura);
      for (final tela in todasAsTelas()) {
        await tester.pumpWidget(app(tela));
        await tester.pumpAndSettle();
        // Estouro de layout aparece como exceção no teste.
        expect(tester.takeException(), isNull, reason: '${tela.runtimeType}');
        // Em tela larga não pode existir área com rolagem vertical.
        final rolagens = tester
            .widgetList<Scrollable>(find.byType(Scrollable))
            .where((s) => s.axisDirection == AxisDirection.down);
        expect(rolagens, isEmpty, reason: '${tela.runtimeType}');
      }
    });
  }

  testWidgets('administrador cria um usuário pela tela', (tester) async {
    tamanhoDaTela(tester, 1366, 768);
    final repo = MockUsuariosRepository();
    await tester.pumpWidget(app(UsuariosScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('demo'), findsOneWidget);

    await tester.tap(find.text('Novo usuário'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
    await tester.pump();
    expect(find.text('De 3 a 40 caracteres, sem espaços'), findsOneWidget);
    expect(find.text('Pelo menos 8 caracteres'), findsWidgets);

    await tester.enterText(find.widgetWithText(TextFormField, 'Login'), 'ana');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome completo'), 'Ana Souza');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Senha'), 'senha-de-teste');
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('ana'), findsOneWidget);
    expect((await repo.listar()).map((u) => u.usuario), ['demo', 'ana']);

    await tester.tap(find.text('Desativar').last);
    await tester.pumpAndSettle();
    expect(find.text('Desativado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login valida campos vazios e mostra o erro da API',
      (tester) async {
    final auth = AuthFake();
    await tester.pumpWidget(app(LoginScreen(repository: auth)));
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pump();
    expect(find.text('Preencha este campo'), findsNWidgets(2));
    expect(auth.tentativas, isEmpty);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Endereço do servidor'),
        'http://127.0.0.1:8766');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Usuário'), 'ana');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Senha'), 'errada');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(auth.tentativas.single, ('ana', 'errada'));
    expect(find.text('Usuário ou senha incorretos.'), findsOneWidget);
  });
}
