import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/escala.dart';
import 'core/sessao.dart';
import 'core/theme.dart';
import 'screens/layout_base.dart';
import 'screens/login.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  await Sessao.instancia.restaurar();
  runApp(const DashboardApp());
}

class DashboardApp extends StatelessWidget {
  const DashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SEMOB · Painel do Transporte',
      debugShowCheckedModeBanner: false,
      theme: temaPainel(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Em tela larga tudo é ampliado para caber sem rolagem (ver EscalaTela).
      builder: (context, child) => EscalaTela(child: child!),
      // Mostra o login enquanto não houver sessão e volta para ele ao sair.
      home: ListenableBuilder(
        listenable: Sessao.instancia,
        builder: (context, _) => Sessao.instancia.logado
            ? const LayoutBase()
            : const LoginScreen(),
      ),
    );
  }
}
