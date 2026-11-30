import 'package:flutter/material.dart';

/// Cores do painel. O azul escuro é a cor da marca e fica na barra superior;
/// o restante da tela é claro para dar leitura boa em TV com a sala iluminada.
class AppColors {
  static const fundo = Color(0xFFF1F3F6);
  static const cartao = Colors.white;
  static const borda = Color(0xFFDCE1E8);
  static const marca = Color(0xFF0F2D57);
  static const marcaClara = Color(0xFF1D4E8F);
  static const destaque = Color(0xFF1667C7);
  static const texto = Color(0xFF17212F);
  static const textoSuave = Color(0xFF5B6777);
  static const pagantes = Color(0xFF1667C7);
  static const naoPagantes = Color(0xFFE8912D);
  static const viagens = Color(0xFF0E9384);
  static const vendas = Color(0xFF6B4FBB);
  static const positivo = Color(0xFF12825F);
  static const negativo = Color(0xFFC0392B);
}

ThemeData temaPainel() {
  final esquema = ColorScheme.fromSeed(
    seedColor: AppColors.marca,
    primary: AppColors.destaque,
    surface: AppColors.cartao,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: esquema);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.fundo,
    dividerColor: AppColors.borda,
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.texto,
      displayColor: AppColors.texto,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.white,
    ),
    tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 400)),
  );
}

/// Estilo dos números grandes: peso forte e algarismos com a mesma largura,
/// para o valor não "dançar" quando atualiza.
TextStyle numero({double size = 28, Color? color, FontWeight weight = FontWeight.w800}) =>
    TextStyle(
      fontSize: size,
      height: 1.05,
      fontWeight: weight,
      letterSpacing: -0.5,
      color: color ?? AppColors.texto,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

const rotulo = TextStyle(
    fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textoSuave);
