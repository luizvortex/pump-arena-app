import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../../game/fire_game.dart';
import '../../domain/exercise.dart';
import '../../domain/heat_meter.dart';
import '../../domain/rep_counter.dart';

/// Contador de repetições dentro de um anel que enche conforme o
/// movimento, com fogo em volta conforme a amplitude.
class RepGauge extends StatefulWidget {
  const RepGauge({
    super.key,
    required this.exercise,
    required this.reps,
    required this.angle,
    required this.heat,
    required this.level,
  });

  final Exercise exercise;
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

  /// Tamanho na tela; o desenho interno é feito em escala maior.
  static const _displaySize = 164.0;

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
      dimension: _displaySize,
      child: FittedBox(
        child: SizedBox.square(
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
                  thresholds: widget.exercise.thresholds,
                  angle: widget.angle,
                  lastAmplitude: widget.reps.lastOrNull?.amplitude,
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
                      semanticsLabel:
                          '$count ${count == 1 ? 'repetição' : 'repetições'}',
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
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.thresholds,
    required this.angle,
    required this.lastAmplitude,
    required this.colors,
  });

  // Arco aberto embaixo. O terço final é a zona de poder: ela começa onde a
  // repetição passa a valer e termina na amplitude máxima.
  static const _start = pi * 0.75;
  static const _sweep = pi * 1.5;
  static const _zoneStart = _start + _sweep * 0.66;
  static const _zoneSweep = _sweep * 0.34;
  static const _segments = 6;
  static const _gap = 0.035;

  static const _zoneColors = [
    Color(0xFFFFD54A),
    Color(0xFFFF9A1F),
    Color(0xFFFF3D1F),
  ];

  final RepThresholds thresholds;
  final double? angle;

  /// Marca da última repetição, para o usuário tentar superar.
  final double? lastAmplitude;
  final ColorScheme colors;

  static Color _zoneColor(double t) => t < 0.5
      ? Color.lerp(_zoneColors[0], _zoneColors[1], t * 2)!
      : Color.lerp(_zoneColors[1], _zoneColors[2], t * 2 - 1)!;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final angle = this.angle;

    // Miolo escuro: o número continua legível sobre o fogo e o vídeo.
    canvas.drawCircle(
      center,
      size.width / 2,
      Paint()..color = const Color(0xF2121212),
    );

    _paintApproach(canvas, rect, angle);
    _paintZone(canvas, rect, angle == null ? 0 : thresholds.amplitude(angle));

    final last = lastAmplitude;
    if (last != null) {
      final direction = Offset.fromDirection(_zoneStart + _zoneSweep * last);
      canvas.drawLine(
        center + direction * (radius - 15),
        center + direction * (radius + 15),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// Trecho até a repetição valer.
  void _paintApproach(Canvas canvas, Rect rect, double? angle) {
    const sweep = _zoneStart - _start - _gap * 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    canvas.drawArc(rect, _start, sweep, false, stroke..color = Colors.white24);
    if (angle == null) return;

    final top = thresholds.extended + 10;
    final fill = ((top - angle) / (top - thresholds.bent)).clamp(0.0, 1.0);
    canvas.drawArc(
      rect,
      _start,
      sweep * fill,
      false,
      stroke..color = colors.secondary,
    );
  }

  /// Gomos que engrossam e esquentam até a amplitude máxima.
  void _paintZone(Canvas canvas, Rect rect, double amplitude) {
    const slot = _zoneSweep / _segments;
    for (var i = 0; i < _segments; i++) {
      final start = _zoneStart + slot * i;
      final color = _zoneColor(i / (_segments - 1));
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14 + 10 * i / (_segments - 1);
      canvas.drawArc(
        rect,
        start,
        slot - _gap,
        false,
        stroke..color = Color.lerp(color, const Color(0xFF121212), 0.68)!,
      );

      final fill = (amplitude * _segments - i).clamp(0.0, 1.0);
      if (fill == 0) continue;
      final lit = (slot - _gap) * fill;
      canvas
        ..drawArc(
          rect,
          start,
          lit,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke.strokeWidth + 6
            ..color = color.withValues(alpha: 0.6)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        )
        ..drawArc(rect, start, lit, false, stroke..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.thresholds != thresholds ||
      old.angle != angle ||
      old.lastAmplitude != lastAmplitude;
}
