import 'package:flutter/material.dart';

enum FloorStatus { locked, open, cleared }

/// Um andar da torre: placa de pedra em trapézio, mais estreita no alto.
class FloorPlate extends StatelessWidget {
  const FloorPlate({
    super.key,
    required this.number,
    required this.status,
    required this.progress,
    required this.bottomInset,
    required this.topInset,
    required this.onTap,
  });

  final int number;
  final FloorStatus status;

  /// De 0 a 1, quanto do andar já foi vencido.
  final double progress;

  /// Recuo das laterais, em fração da largura.
  final double bottomInset;
  final double topInset;

  /// Nulo quando trancado.
  final VoidCallback? onTap;

  static const _gold = Color(0xFFFFD54A);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (color, icon, label) = switch (status) {
      FloorStatus.locked => (const Color(0xFF6B7376), Icons.lock, 'trancado'),
      FloorStatus.open => (theme.colorScheme.secondary, null, 'aberto'),
      FloorStatus.cleared => (_gold, Icons.check_circle, 'vencido'),
    };
    final locked = status == FloorStatus.locked;

    return Semantics(
      button: !locked,
      label: 'Andar $number, $label',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: _PlatePainter(
            color: color,
            glow: status == FloorStatus.open,
            progress: progress,
            bottomInset: bottomInset,
            topInset: topInset,
          ),
          child: SizedBox(
            height: 84,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 10),
                ],
                Text(
                  'ANDAR $number',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontSize: 24,
                    letterSpacing: 2,
                    color: locked ? const Color(0xFF8A9295) : Colors.white,
                    shadows: [
                      if (status == FloorStatus.open)
                        Shadow(color: color, blurRadius: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlatePainter extends CustomPainter {
  const _PlatePainter({
    required this.color,
    required this.glow,
    required this.progress,
    required this.bottomInset,
    required this.topInset,
  });

  final Color color;
  final bool glow;
  final double progress;
  final double bottomInset;
  final double topInset;

  /// Espessura da laje, na frente da placa.
  static const _slab = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    final top = size.width * topInset;
    final bottom = size.width * bottomInset;
    final edge = size.height - _slab;
    final face = Path()
      ..moveTo(top, 2)
      ..lineTo(size.width - top, 2)
      ..lineTo(size.width - bottom, edge)
      ..lineTo(bottom, edge)
      ..close();
    final slab = Rect.fromLTRB(bottom, edge, size.width - bottom, size.height);

    if (glow) {
      canvas.drawPath(
        face,
        Paint()
          ..color = color.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
    }
    canvas
      ..drawPath(
        face,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF151C1F),
              Color.lerp(const Color(0xFF232E32), color, glow ? 0.25 : 0.08)!,
            ],
          ).createShader(Offset.zero & size),
      )
      ..drawRect(slab, Paint()..color = const Color(0xFF0C1113));
    if (progress > 0) {
      canvas.drawRect(
        Rect.fromLTWH(slab.left, slab.top, slab.width * progress, _slab),
        Paint()..color = color,
      );
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas
      ..drawPath(face, line)
      ..drawRect(slab, line);
  }

  @override
  bool shouldRepaint(_PlatePainter old) =>
      old.color != color || old.progress != progress;
}
