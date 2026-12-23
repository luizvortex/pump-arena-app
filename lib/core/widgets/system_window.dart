import 'package:flutter/material.dart';

/// Janela do Sistema: nasce como um traço de luz e se abre.
class SystemWindow extends StatefulWidget {
  const SystemWindow({
    super.key,
    required this.title,
    required this.child,
    this.onOpened,
  });

  final String title;
  final Widget child;
  final VoidCallback? onOpened;

  @override
  State<SystemWindow> createState() => _SystemWindowState();
}

class _SystemWindowState extends State<SystemWindow>
    with SingleTickerProviderStateMixin {
  late final _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _opening.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => _opened());
    } else {
      _opening.forward().then((_) => _opened());
    }
  }

  void _opened() {
    if (mounted) widget.onOpened?.call();
  }

  @override
  void dispose() {
    _opening.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cyan = theme.colorScheme.secondary;

    return AnimatedBuilder(
      animation: _opening,
      builder: (context, child) {
        final t = _opening.value;
        final width = const Interval(
          0,
          0.4,
          curve: Curves.easeOutCubic,
        ).transform(t);
        final height = const Interval(
          0.35,
          1,
          curve: Curves.easeOutBack,
        ).transform(t);
        return Transform.scale(
          scaleX: width,
          scaleY: 0.012 + 0.988 * height,
          child: CustomPaint(
            painter: _FramePainter(cyan, flash: 1 - height.clamp(0, 1)),
            child: Opacity(
              opacity: const Interval(0.7, 1).transform(t),
              child: child,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                fontSize: 14,
                letterSpacing: 4,
                color: cyan,
                shadows: [Shadow(color: cyan, blurRadius: 12)],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    cyan.withValues(alpha: 0),
                    cyan,
                    cyan.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            widget.child,
          ],
        ),
      ),
    );
  }
}

/// Painel com dois cantos cortados e cantoneiras de luz.
class _FramePainter extends CustomPainter {
  const _FramePainter(this.color, {required this.flash});

  final Color color;

  /// 1 = só luz, 0 = painel escuro.
  final double flash;

  @override
  void paint(Canvas canvas, Size size) {
    const cut = 18.0;
    final Size(width: w, height: h) = size;
    final frame = Path()
      ..moveTo(cut, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - cut)
      ..lineTo(w - cut, h)
      ..lineTo(0, h)
      ..lineTo(0, cut)
      ..close();
    Paint line(double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;

    canvas
      ..drawPath(
        frame,
        line(8)
          ..color = color.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      )
      ..drawPath(
        frame,
        Paint()
          ..color = Color.lerp(const Color(0xE6071426), color, flash * 0.9)!,
      )
      ..drawPath(frame, line(1.5));

    // Cantoneiras por fora, nos cantos cortados.
    final corners = Path()
      ..moveTo(-5, 44)
      ..lineTo(-5, cut - 2)
      ..lineTo(cut - 2, -5)
      ..lineTo(64, -5)
      ..moveTo(w + 5, h - 44)
      ..lineTo(w + 5, h - cut + 2)
      ..lineTo(w - cut + 2, h + 5)
      ..lineTo(w - 64, h + 5);
    canvas.drawPath(corners, line(3));
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.flash != flash || old.color != color;
}
