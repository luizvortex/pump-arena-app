import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/rank.dart';
import '../widgets/rank_emblem.dart';

/// O Sistema mostra o rank: na primeira vez ou quando ele sobe.
class RankPage extends StatefulWidget {
  const RankPage({super.key, required this.rank, this.previous});

  final Rank rank;

  /// Nulo na revelação.
  final Rank? previous;

  @override
  State<RankPage> createState() => _RankPageState();
}

class _RankPageState extends State<RankPage>
    with SingleTickerProviderStateMixin {
  /// Fração da animação em que a letra aparece.
  static const _impact = 0.5;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      unawaited(_controller.forward());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final RankPage(:rank, :previous) = widget;
    final text = Theme.of(context).textTheme;
    final revealing = previous == null;
    return Scaffold(
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final before = min(1.0, t / _impact);
          final after = max(0.0, (t - _impact) / (1 - _impact));
          final shown = t >= _impact;
          final settle = Curves.easeOutCubic.transform(min(1, after * 2.5));
          final words = Curves.easeOut.transform(
            ((after - 0.35) / 0.4).clamp(0, 1),
          );
          // Treme cada vez mais até o impacto.
          final shake = shown ? 0.0 : sin(t * 260) * 7 * before * before;
          return CustomPaint(
            painter: _BurstPainter(
              color: shown ? rank.color : AppColors.ice,
              gather: shown ? 0 : before,
              burst: shown ? after : null,
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Text(
                              revealing
                                  ? 'O SISTEMA AVALIOU VOCÊ'
                                  : 'O SISTEMA RECONHECE SUA FORÇA',
                              textAlign: TextAlign.center,
                              style: text.labelLarge?.copyWith(
                                color: AppColors.ice,
                                letterSpacing: 2.5,
                              ),
                            ),
                            const SizedBox(height: 36),
                            Transform.translate(
                              offset: Offset(shake, 0),
                              child: Transform.scale(
                                scale: shown
                                    ? 1 + 1.1 * (1 - settle)
                                    : 0.86 + 0.06 * sin(t * 40),
                                child: RankEmblem(
                                  shown ? rank : previous,
                                  size: 220,
                                ),
                              ),
                            ),
                            const SizedBox(height: 36),
                            Opacity(
                              opacity: words,
                              child: Column(
                                children: [
                                  Text(
                                    'RANK ${rank.letter}',
                                    style: text.displayLarge?.copyWith(
                                      fontSize: 56,
                                      height: 1.1,
                                      color: rank.color,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    revealing && rank == Rank.e
                                        ? 'Todo Caçador começa aqui.'
                                        : 'Cada dia de esforço trouxe você até aqui.',
                                    textAlign: TextAlign.center,
                                    style: text.labelLarge,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    switch (rank.next) {
                                      final next? =>
                                        'O rank ${next.letter} espera você '
                                            'no nível ${next.level}.',
                                      null => 'Não há rank acima deste.',
                                    },
                                    textAlign: TextAlign.center,
                                    style: text.bodyLarge,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
                    child: Visibility.maintain(
                      visible: words == 1,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('CONTINUAR'),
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

/// Luz que se junta no selo e depois explode em linhas de impacto.
class _BurstPainter extends CustomPainter {
  const _BurstPainter({
    required this.color,
    required this.gather,
    required this.burst,
  });

  final Color color;
  final double gather;

  /// Nulo antes do impacto.
  final double? burst;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.4);
    final reach = size.longestSide;
    final area = Offset.zero & size;
    final random = Random(7);
    final b = burst;
    final glow = b == null ? 0.35 * gather : 0.28 + 0.4 * (1 - b);
    canvas.drawRect(
      area,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: glow),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: reach * 0.42)),
    );
    const count = 44;
    for (var i = 0; i < count; i++) {
      final angle = 2 * pi * (i + random.nextDouble() * 0.8) / count;
      final offset = random.nextDouble();
      if (b == null) {
        // Riscos correndo para dentro.
        final phase = (gather * 2.2 + offset) % 1;
        final far = reach * 0.6 * (1 - phase) + 120;
        canvas.drawLine(
          center + Offset.fromDirection(angle, far),
          center + Offset.fromDirection(angle, far + 46 * (1 - phase) + 8),
          Paint()
            ..color = color.withValues(alpha: gather * phase * 0.8)
            ..strokeWidth = 2,
        );
        continue;
      }
      final inner = 135 + reach * (0.08 * offset + 0.25 * b);
      final half = (0.008 + 0.016 * offset) * (1 - 0.6 * b);
      canvas.drawPath(
        Path()..addPolygon([
          center + Offset.fromDirection(angle, inner),
          center + Offset.fromDirection(angle - half, reach),
          center + Offset.fromDirection(angle + half, reach),
        ], true),
        Paint()..color = color.withValues(alpha: 0.12 + 0.6 * pow(1 - b, 2)),
      );
    }
    if (b != null && b < 0.12) {
      canvas.drawRect(
        area,
        Paint()..color = Colors.white.withValues(alpha: 0.75 * (1 - b / 0.12)),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) =>
      old.gather != gather || old.burst != burst || old.color != color;
}
