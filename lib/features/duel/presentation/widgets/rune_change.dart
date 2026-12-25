import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';

/// As runas depois do duelo. Na vitória, mini runas saem do placar e voam até
/// o número, que sobe uma a uma; na derrota, elas se soltam dele e apagam.
class RuneChange extends StatelessWidget {
  const RuneChange({
    super.key,
    required this.label,
    required this.detail,
    required this.runes,
    required this.change,
    required this.color,
  });

  final String label;

  /// O que mudou, em palavras.
  final String detail;

  /// O total depois do duelo.
  final int runes;
  final int change;
  final Color color;

  static const _wait = 500;
  static const _between = 45;
  static const _flight = 800;

  /// Do começo até a última runa pousar.
  static Duration durationOf(BuildContext context, int change) =>
      change == 0 || MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: _wait + _between * (change.abs() - 1) + _flight);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final duration = durationOf(context, change);
    return Semantics(
      label: '$label: $runes. $detail',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: duration,
        builder: (context, t, _) {
          final time = t * duration.inMilliseconds;
          // Na vitória conta quando a runa chega; na derrota, quando sai.
          final since = time - _wait - (change > 0 ? _flight : 0);
          final moved = t == 1
              ? change.abs()
              : since < 0
              ? 0
              : min(change.abs(), since ~/ _between + 1);
          final moving = t < 1 && moved > 0;
          // Uma batida a cada runa.
          final beat = moving ? 1 - (since % _between) / _between : 0.0;
          final lit = change > 0 ? color : AppColors.muted;
          return CustomPaint(
            foregroundPainter: t == 1 || change == 0
                ? null
                : _FlightPainter(
                    time - _wait,
                    count: change.abs(),
                    gain: change > 0,
                    color: color,
                    digits: '$runes'.length,
                  ),
            child: SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                children: [
                  GameIcon(GameSymbol.rune, size: 34, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WholeWords(child: Text(label, style: text.labelLarge)),
                        WholeWords(
                          child: Text(
                            detail,
                            style: text.bodyLarge?.copyWith(
                              fontSize: 13,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Transform.scale(
                    scale: 1 + (change > 0 ? 0.14 : 0.05) * beat,
                    child: Text(
                      '${runes - change + change.sign * moved}',
                      style: text.displayLarge?.copyWith(
                        fontSize: 40,
                        height: 1.1,
                        color: moving ? lit : AppColors.text,
                        shadows: [
                          if (moving && change > 0)
                            Shadow(color: color, blurRadius: 10 + 14 * beat),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// As mini runas em voo, por cima do cartão e fora dele.
class _FlightPainter extends CustomPainter {
  const _FlightPainter(
    this.time, {
    required this.count,
    required this.gain,
    required this.color,
    required this.digits,
  });

  /// Milissegundos desde que a primeira saiu.
  final double time;
  final int count;
  final bool gain;
  final Color color;
  final int digits;

  @override
  void paint(Canvas canvas, Size size) {
    final number = Offset(size.width - 18 - digits * 8.5, size.height / 2);
    // Sorteio fixo: cada runa mantém o caminho de um quadro para o outro.
    final random = Random(11);
    double spread(double range) => (random.nextDouble() * 2 - 1) * range;
    for (var i = 0; i < count; i++) {
      final a = Offset(spread(1), spread(1));
      final b = Offset(spread(1), spread(1));
      final turn = spread(2.4);
      final scale = 0.8 + random.nextDouble() * 0.5;
      final t = (time - i * RuneChange._between) / RuneChange._flight;
      if (t <= 0 || t >= 1) continue;
      if (gain) {
        // Brotam em volta do placar de quem joga, abrem e são puxadas.
        final from = Offset(size.width * 0.22 + a.dx * 34, -78 + a.dy * 30);
        final bend = Offset(size.width * 0.42 + b.dx * 90, -120 + b.dy * 50);
        final pull = Curves.easeInQuad.transform(t);
        final at =
            from * pow(1 - pull, 2).toDouble() +
            bend * (2 * pull * (1 - pull)) +
            number * (pull * pull);
        _rune(
          canvas,
          at,
          size: 23 * scale * min(1, t * 5) * lerpDouble(1, 0.6, pull)!,
          angle: turn * (1 - pull),
          color: color,
          glow: 0.55,
        );
      } else {
        // Saltam do número, perdem a cor e caem.
        final at =
            number + Offset(a.dx * 70 * t, -26 * scale * t + 120 * t * t);
        _rune(
          canvas,
          at,
          size: 21 * scale,
          angle: turn * t,
          color: Color.lerp(color, AppColors.line, min(1, t * 1.6))!,
          glow: 0.4 * (1 - t),
          opacity: 1 - t * t,
        );
      }
    }
  }

  void _rune(
    Canvas canvas,
    Offset at, {
    required double size,
    required double angle,
    required Color color,
    required double glow,
    double opacity = 1,
  }) {
    canvas
      ..drawCircle(
        at,
        size * 0.75,
        Paint()
          ..color = color.withValues(alpha: glow * opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle)
      ..scale(size / 48)
      ..translate(-24, -24);
    paintRune(canvas, color, opacity: opacity);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FlightPainter old) => old.time != time;
}
