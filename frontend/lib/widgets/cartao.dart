import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Caixa branca usada em todos os blocos do painel.
/// Com [titulo], mostra um cabeçalho e o conteúdo ocupa o espaço que sobrar.
/// Use [ajustarAoConteudo] quando a caixa estiver dentro de uma área com rolagem.
class Cartao extends StatelessWidget {
  final String? titulo;
  final String? subtitulo;
  final Widget? acao;
  final Widget child;
  final EdgeInsets padding;
  final bool ajustarAoConteudo;

  const Cartao({
    super.key,
    this.titulo,
    this.subtitulo,
    this.acao,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 14, 18, 16),
    this.ajustarAoConteudo = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.cartao,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borda),
      ),
      child: titulo == null
          ? child
          : Column(
              mainAxisSize:
                  ajustarAoConteudo ? MainAxisSize.min : MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(titulo!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          if (subtitulo != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(subtitulo!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textoSuave)),
                            ),
                        ],
                      ),
                    ),
                    if (acao != null) acao!,
                  ],
                ),
                const SizedBox(height: 12),
                if (ajustarAoConteudo) child else Expanded(child: child),
              ],
            ),
    );
  }
}

/// Texto centralizado para quando não há o que mostrar em um bloco.
class SemDados extends StatelessWidget {
  final String texto;
  const SemDados(
      {super.key, this.texto = 'Sem dados para o período selecionado.'});

  @override
  Widget build(BuildContext context) => Center(
        child: Text(texto,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textoSuave, fontSize: 14)),
      );
}
