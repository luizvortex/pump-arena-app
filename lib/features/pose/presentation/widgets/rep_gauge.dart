import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../../game/fire_game.dart';
import '../../domain/heat_meter.dart';
import '../../domain/rep_counter.dart';

/// Contador de repetições dentro de um anel que enche conforme o cotovelo
/// dobra, com fogo em volta conforme a amplitude.
class RepGauge extends StatefulWidget {
  const RepGauge({
    super.key,
    required this.reps,
    required this.angle,
    required this.heat,
    required this.level,
  });

  final List<RepEvent> reps;
  final double? angle;
  final double heat;
  final HeatLevel level;

  @override
  State<RepGauge> createState() => _RepGaugeState();
}

class _RepGaugeState extends State<RepGauge> {
  // Folga em volta do anel para as chamas.
  static const _fireSize = Size(360, 400);
  static const _ringSize = FireGame.ringRadius * 2;

  final _fire = FireGame();

  @override
  void didUpdateWidget(RepGauge old) {
    super.didUpdateWidget(old);
    _fire.setFire(widget.heat, fury: widget.level == HeatLevel.fury);
    if (widget.reps.length > old.reps.length) {
      _fire.burst(HeatMeter.isDeep(widget.reps.last) ? widget.heat : 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = widget.reps.length;
    final glow = widget.level == HeatLevel.fury
        ? theme.colorScheme.secondary
        : theme.colorScheme.primary;

    return SizedBox.square(
      dimension: _ringSize + 16,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: OverflowBox(
              maxWidth: _fireSize.width,
              maxHeight: _fireSize.height,
              child: SizedBox.fromSize(
                size: _fireSize,
                child: IgnorePointer(child: GameWidget(game: _fire)),
              ),
            ),
          ),
          CustomPaint(
            size: const Size.square(_ringSize),
            painter: _RingPainter(
              angle: widget.angle,
              colors: theme.colorScheme,
            ),
          ),
          SizedBox(
            width: _ringSize - 48,
            height: _ringSize - 48,
            child: FittedBox(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(count),
                tween: Tween(begin: count == 0 ? 1 : 1.4, end: 1),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutBack,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Text(
                  '$count',
                  semanticsLabel: '$count flexões',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontSize: 136,
                    height: 1.15,
                    letterSpacing: 0,
                    shadows: [
                      const Shadow(color: Colors.black, blurRadius: 12),
                      Shadow(
                        color: glow.withValues(alpha: widget.heat),
                        blurRadius: 36,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.angle, required this.colors});

  // Arco aberto embaixo; a marca mostra até onde descer para a flexão valer.
  static const _start = pi * 0.75;
  static const _sweep = pi * 1.5;
  static const _top = 170.0;
  static const _bottom = 65.0;

  final double? angle;
  final ColorScheme colors;

  static double _fill(double angle) =>
      ((_top - angle) / (_top - _bottom)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 12;

    // Miolo escuro: o número continua legível sobre o fogo e o vídeo.
    canvas
      ..drawCircle(center, radius, Paint()..color = const Color(0xF2121212))
      ..drawArc(rect, _start, _sweep, false, stroke..color = Colors.white24);

    final angle = this.angle;
    if (angle != null) {
      final color = angle <= HeatMeter.deepAngle
          ? const Color(0xFFFFC53D)
          : angle < RepThresholds.pushUp.bent
          ? colors.primary
          : colors.secondary;
      canvas.drawArc(
        rect,
        _start,
        max(0.01, _sweep * _fill(angle)),
        false,
        stroke..color = color,
      );
    }

    final mark = _start + _sweep * _fill(RepThresholds.pushUp.bent);
    final direction = Offset(cos(mark), sin(mark));
    canvas.drawLine(
      center + direction * (radius - 11),
      center + direction * (radius + 11),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.angle != angle;
}
