import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_logo.dart';

/// Selo que se aceita segurando o dedo até o anel fechar.
class HoldSeal extends StatefulWidget {
  const HoldSeal({
    super.key,
    required this.hold,
    required this.label,
    required this.onAccepted,
    this.ringKey,
  });

  /// Quanto o selo já foi segurado. É de quem usa o selo, para que o resto da
  /// tela acompanhe.
  final AnimationController hold;

  /// Marca a posição do anel na tela.
  final GlobalKey? ringKey;

  final String label;
  final VoidCallback onAccepted;

  @override
  State<HoldSeal> createState() => _HoldSealState();
}

class _HoldSealState extends State<HoldSeal> {
  late final AnimationController _hold = widget.hold;
  bool _accepted = false;

  @override
  void initState() {
    super.initState();
    _hold.addStatusListener(_onStatus);
  }

  void _onStatus(AnimationStatus status) {
    if (status.isCompleted) _accept();
  }

  void _accept() {
    if (_accepted) return;
    _accepted = true;
    HapticFeedback.heavyImpact();
    widget.onAccepted();
  }

  void _press() {
    HapticFeedback.lightImpact();
    _hold.forward();
  }

  void _release() {
    if (!_accepted) _hold.reverse();
  }

  @override
  void dispose() {
    _hold.removeStatusListener(_onStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Sem animações, um toque basta.
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: widget.label,
      onTap: _accept,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: still ? _accept : null,
        onTapDown: still ? null : (_) => _press(),
        onTapUp: still ? null : (_) => _release(),
        onTapCancel: still ? null : _release,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _hold,
              builder: (_, child) => CustomPaint(
                key: widget.ringKey,
                painter: _RingPainter(_hold.value),
                child: Transform.scale(
                  scale: 1 - 0.08 * _hold.value,
                  child: child,
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: LogoMark(size: 52),
              ),
            ),
            const SizedBox(height: 10),
            Text(widget.label, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 3;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawCircle(
        center,
        radius,
        Paint()
          ..color = Color.lerp(
            const Color(0xCC07090F),
            AppColors.ice.withValues(alpha: 0.35),
            value,
          )!,
      )
      ..drawCircle(
        center,
        radius,
        ring..color = Colors.white.withValues(alpha: 0.3),
      )
      ..drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * value,
        false,
        ring..color = AppColors.ice,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}
