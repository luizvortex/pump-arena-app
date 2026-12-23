import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/rank.dart';

/// Selo de seis lados com a letra do rank; sem [rank], um "?".
class RankEmblem extends StatelessWidget {
  const RankEmblem(this.rank, {super.key, this.size = 56});

  final Rank? rank;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = rank?.color ?? AppColors.muted;
    return Semantics(
      label: rank == null ? 'Rank oculto' : 'Rank ${rank!.letter}',
      excludeSemantics: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _SealPainter(color),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: Text(
              rank?.letter ?? '?',
              textScaler: TextScaler.noScaling,
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: size * 0.56,
                height: 1.1,
                color: color,
                shadows: [Shadow(color: color, blurRadius: size * 0.18)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  const _SealPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    Path seal(double radius) => Path()
      ..addPolygon([
        for (var i = 0; i < 6; i++)
          center + Offset.fromDirection(-pi / 2 + i * pi / 3, radius),
      ], true);
    final radius = size.width / 2;
    canvas
      ..drawPath(seal(radius * 0.96), Paint()..color = AppColors.ink)
      ..drawPath(
        seal(radius * 0.92),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.miter
          ..strokeWidth = radius * 0.1,
      )
      ..drawPath(
        seal(radius * 0.74),
        Paint()
          ..color = color.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * 0.03,
      );
  }

  @override
  bool shouldRepaint(_SealPainter old) => old.color != color;
}
