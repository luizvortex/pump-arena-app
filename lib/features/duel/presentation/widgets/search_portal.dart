import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../hunter/domain/avatar.dart';
import 'hex_avatar.dart';

/// Meu avatar no meio de um portal que procura alguém.
class SearchPortal extends StatefulWidget {
  const SearchPortal({
    super.key,
    required this.avatar,
    required this.size,
    this.searching = true,
  });

  final Avatar avatar;
  final double size;

  /// Falso: o portal fica parado e apagado.
  final bool searching;

  @override
  State<SearchPortal> createState() => _SearchPortalState();
}

class _SearchPortalState extends State<SearchPortal>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
    value: 0.1,
  );

  void _sync() {
    if (widget.searching && !MediaQuery.disableAnimationsOf(context)) {
      if (!_loop.isAnimating) _loop.repeat();
    } else {
      _loop.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SearchPortal old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.searching ? AppColors.ice : AppColors.muted;
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: _PortalPainter(_loop, color, waves: widget.searching),
          child: Center(
            child: HexAvatar(
              avatar: widget.avatar,
              color: color,
              size: widget.size * 0.46,
            ),
          ),
        ),
      ),
    );
  }
}

class _PortalPainter extends CustomPainter {
  _PortalPainter(this.loop, this.color, {required this.waves})
    : super(repaint: loop);

  final Animation<double> loop;
  final Color color;
  final bool waves;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final t = loop.value;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.34),
            color.withValues(alpha: 0.1),
            color.withValues(alpha: 0),
          ],
          stops: const [0.3, 0.7, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    if (waves) {
      // Três voltas de onda por ciclo, uma atrás da outra.
      for (var i = 0; i < 3; i++) {
        final p = (t * 3 + i / 3) % 1;
        canvas.drawCircle(
          center,
          radius * (0.5 + 0.5 * p),
          stroke
            ..strokeWidth = 3 - 2 * p
            ..color = color.withValues(alpha: 0.55 * (1 - p)),
        );
      }
    }

    // Borda do portal, que ondula sem parar.
    final rim = Path();
    const steps = 120;
    for (var i = 0; i < steps; i++) {
      final a = 2 * pi * i / steps;
      final wobble =
          1 + 0.022 * sin(3 * a + 2 * pi * t) + 0.014 * sin(7 * a - 4 * pi * t);
      final p = center + Offset.fromDirection(a, radius * 0.66 * wobble);
      i == 0 ? rim.moveTo(p.dx, p.dy) : rim.lineTo(p.dx, p.dy);
    }
    rim.close();
    canvas
      ..drawPath(
        rim,
        stroke
          ..strokeWidth = 12
          ..color = color.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      )
      ..drawPath(
        rim,
        stroke
          ..strokeWidth = 3.5
          ..color = Color.lerp(color, Colors.white, 0.45)!
          ..maskFilter = null,
      );

    // Arcos que giram como um radar.
    for (final (r, from, sweep, turns) in const [
      (0.8, 0.0, 1.1, 2),
      (0.8, pi, 1.1, 2),
      (0.92, 1.2, 0.6, -1),
      (0.92, 3.3, 0.6, -1),
      (0.92, 5.4, 0.6, -1),
    ]) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius * r),
        from + 2 * pi * t * turns,
        sweep,
        false,
        stroke
          ..strokeWidth = r < 0.9 ? 4 : 2
          ..color = color.withValues(alpha: r < 0.9 ? 0.8 : 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(_PortalPainter old) =>
      old.color != color || old.waves != waves;
}
