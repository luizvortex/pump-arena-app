import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../rift_boss.dart';

/// O monstro saindo da Fenda. Respira devagar; derrotado, some na luz dela.
class RiftStage extends StatefulWidget {
  const RiftStage(
    this.boss, {
    super.key,
    required this.defeated,
    this.height = 270,
  });

  final RiftBoss boss;
  final bool defeated;
  final double height;

  @override
  State<RiftStage> createState() => _RiftStageState();
}

class _RiftStageState extends State<RiftStage>
    with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.value = 0.5;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _breath,
          child: _monster(),
          builder: (context, monster) {
            final t = Curves.easeInOut.transform(_breath.value);
            return CustomPaint(
              painter: _RiftPainter(widget.boss.color, t),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(
                    1 - 0.008 * t,
                    1 + 0.022 * t,
                    1,
                  ),
                  child: monster,
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  Widget _monster() {
    final image = Image.asset(
      widget.boss.asset,
      height: widget.height * 0.86,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
    if (!widget.defeated) return image;
    // Só o vulto, já do outro lado.
    return Opacity(
      opacity: 0.4,
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(
          Color.lerp(widget.boss.color, AppColors.ink, 0.55)!,
          BlendMode.srcATop,
        ),
        child: image,
      ),
    );
  }
}

/// Um rasgo de luz, de borda irregular, e o chão iluminado por ele.
class _RiftPainter extends CustomPainter {
  const _RiftPainter(this.color, this.pulse);

  final Color color;

  /// De 0 a 1, no ritmo da respiração.
  final double pulse;

  Path _tear(Size size, double width) {
    final random = Random(11);
    const steps = 13;
    final middle = size.width / 2;
    Offset at(int i, int side) {
      final y = i / steps;
      // Fino nas pontas e largo no meio, com lascas.
      final reach = sin(y * pi) * width * (0.72 + random.nextDouble() * 0.5);
      return Offset(
        middle + side * reach + (y - 0.5) * -size.height * 0.12,
        size.height * (0.98 * y - 0.02),
      );
    }

    return Path()..addPolygon([
      for (var i = 0; i <= steps; i++) at(i, -1),
      for (var i = steps - 1; i > 0; i--) at(i, 1),
    ], true);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height;
    final center = Offset(size.width / 2, unit * 0.46);
    final glow = Rect.fromCircle(center: center, radius: unit * 0.78);
    final tear = _tear(size, unit * 0.27);
    final floor = Rect.fromCenter(
      center: Offset(size.width / 2, unit * 0.95),
      width: unit * 1.25,
      height: unit * 0.15,
    );
    canvas
      ..drawRect(
        glow,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.42 + 0.14 * pulse),
              color.withValues(alpha: 0),
            ],
          ).createShader(glow),
      )
      ..drawPath(
        tear,
        Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.06)
          ..color = color.withValues(alpha: 0.75),
      )
      ..drawPath(
        tear,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  Color.lerp(color, Colors.white, 0.75)!,
                  Color.lerp(color, Colors.white, 0.2)!,
                  Color.lerp(color, AppColors.ink, 0.55)!,
                ],
                stops: const [0, 0.45, 1],
              ).createShader(
                Rect.fromCenter(
                  center: center,
                  width: unit * 0.7,
                  height: unit * 1.1,
                ),
              ),
      )
      ..drawPath(
        tear,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..color = Color.lerp(color, Colors.white, 0.7)!,
      )
      ..drawOval(
        floor,
        Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.04)
          ..color = color.withValues(alpha: 0.4),
      )
      ..drawOval(
        floor.deflate(unit * 0.035),
        Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.03)
          ..color = AppColors.ink.withValues(alpha: 0.85),
      );
  }

  @override
  bool shouldRepaint(_RiftPainter old) =>
      old.color != color || old.pulse != pulse;
}
