import 'package:flutter/material.dart';

/// Marca do painel: ícone de ônibus e o nome da secretaria, sobre fundo azul.
class Marca extends StatelessWidget {
  /// Lado do quadrado do ícone; o texto acompanha.
  final double tamanho;
  final bool mostrarTexto;
  const Marca({super.key, this.tamanho = 34, this.mostrarTexto = true});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: tamanho,
        height: tamanho,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(tamanho * 0.2),
        ),
        child: Icon(Icons.directions_bus_filled,
            size: tamanho * 0.64, color: const Color(0xFF0F2D57)),
      ),
      if (mostrarTexto) ...[
        SizedBox(width: tamanho * 0.3),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('SEMOB',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: tamanho * 0.5,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1)),
            SizedBox(height: tamanho * 0.08),
            Text('São Caetano do Sul',
                style: TextStyle(
                    color: const Color(0xFFB9C9E2),
                    fontSize: tamanho * 0.3,
                    height: 1)),
          ],
        ),
      ],
    ]);
  }
}
