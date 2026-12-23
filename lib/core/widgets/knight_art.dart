import 'package:flutter/material.dart';

/// Cavaleiro em flexão, sumindo no fundo escuro na parte de baixo.
class KnightArt extends StatelessWidget {
  const KnightArt({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [0.7, 1],
      colors: [Colors.white, Colors.transparent],
    ).createShader(bounds),
    child: ClipRect(
      // A arte original tem uma moldura de cantos redondos; isto a corta.
      child: Transform.scale(
        scale: 1.12,
        alignment: Alignment.bottomCenter,
        child: Image.asset(
          'assets/game/scenes/cavaleiro-flexao.webp',
          width: double.infinity,
          height: height,
          fit: BoxFit.cover,
          alignment: Alignment.topLeft,
        ),
      ),
    ),
  );
}
