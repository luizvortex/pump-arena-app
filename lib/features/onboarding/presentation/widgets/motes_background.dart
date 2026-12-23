import 'dart:math';

import 'package:flutter/material.dart';

/// Faíscas azuis subindo devagar.
class MotesBackground extends StatefulWidget {
  const MotesBackground({super.key});

  @override
  State<MotesBackground> createState() => _MotesBackgroundState();
}

class _MotesBackgroundState extends State<MotesBackground>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _MotesPainter(_loop, Theme.of(context).colorScheme.secondary),
    ),
  );
}

class _MotesPainter extends CustomPainter {
  _MotesPainter(this.time, this.color) : super(repaint: time);

  final Animation<double> time;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(5);
    for (var i = 0; i < 46; i++) {
      final x = random.nextDouble();
      final start = random.nextDouble();
      // Voltas inteiras por ciclo, para o fim emendar no começo.
      final laps = 1 + random.nextInt(4);
      final radius = 0.8 + random.nextDouble() * 1.8;
      final p = (start + time.value * laps) % 1;
      final center = Offset(
        x * size.width + 14 * sin(p * 2 * pi + i),
        size.height * (1.05 - 1.1 * p),
      );
      final light = sin(p * pi);
      canvas
        ..drawCircle(
          center,
          radius * 3.5,
          Paint()..color = color.withValues(alpha: 0.14 * light),
        )
        ..drawCircle(
          center,
          radius,
          Paint()..color = color.withValues(alpha: 0.85 * light),
        );
    }
  }

  @override
  bool shouldRepaint(_MotesPainter old) => old.color != color;
}
