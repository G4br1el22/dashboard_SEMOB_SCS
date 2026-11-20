import 'package:flutter/material.dart';

/// Faz o painel caber inteiro na tela, sem rolagem, em qualquer monitor ou TV.
///
/// Em telas largas o layout é sempre montado com 768 de altura e depois
/// ampliado (ou reduzido) para a altura real. Assim, numa TV Full HD tudo fica
/// cerca de 40% maior do que num notebook, mantendo as mesmas proporções.
/// Em celular nada é escalado: o layout vira uma coluna com rolagem normal.
class EscalaTela extends StatelessWidget {
  static const alturaBase = 768.0;

  final Widget child;
  const EscalaTela({super.key, required this.child});

  static bool telaLarga(Size s) => s.width >= 900 && s.width / s.height >= 1.2;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (!telaLarga(mq.size)) return child;
    final fator = mq.size.height / alturaBase;
    final virtual = Size(mq.size.width / fator, alturaBase);
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox(
        width: virtual.width,
        height: virtual.height,
        child: MediaQuery(data: mq.copyWith(size: virtual), child: child),
      ),
    );
  }
}

/// true quando a tela deve usar o layout de celular (coluna com rolagem).
bool ehCelular(BuildContext context) =>
    !EscalaTela.telaLarga(MediaQuery.sizeOf(context));
