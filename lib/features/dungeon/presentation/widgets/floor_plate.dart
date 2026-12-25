import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../hunter/domain/avatar.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';

enum FloorStatus { locked, open, cleared }

/// Um andar da torre: uma janela para o cenário, mais estreita no alto. Não
/// mostra o que há nele.
class FloorPlate extends StatelessWidget {
  const FloorPlate({
    super.key,
    required this.number,
    required this.count,
    required this.scene,
    required this.status,
    required this.progress,
    required this.onTap,
    this.current = false,
    this.avatar,
  });

  final int number;

  /// Quantos andares a torre tem.
  final int count;

  /// Arquivo em assets/game/scenes; o mesmo em todos os andares.
  final String scene;
  final FloorStatus status;

  /// De 0 a 1, quanto do andar já foi vencido.
  final double progress;

  /// Nulo quando trancado.
  final VoidCallback? onTap;

  /// É aqui que o Caçador está.
  final bool current;
  final Avatar? avatar;

  /// Recuo lateral total entre a base e o topo da torre.
  static const _slope = 0.16;
  static const _height = 92.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final locked = status == FloorStatus.locked;
    final (color, label, detail) = switch (status) {
      FloorStatus.locked => (
        AppColors.muted,
        'trancado',
        'Vença o andar ${number - 1}',
      ),
      FloorStatus.open => (
        AppColors.ice,
        'aberto',
        progress > 0
            ? '${(progress * 100).round()}% vencido'
            : 'Ninguém voltou para contar',
      ),
      FloorStatus.cleared => (AppColors.gold, 'vencido', 'Vencido'),
    };
    final shape = _Trapezoid(
      bottomInset: _slope * (number - 1) / count,
      topInset: _slope * number / count,
    );

    return Semantics(
      button: !locked,
      label: 'Andar $number, $label',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: _height,
          child: CustomPaint(
            foregroundPainter: _FramePainter(
              shape: shape,
              color: locked ? AppColors.line : color,
              glow: current,
              progress: progress,
            ),
            child: ClipPath(
              clipper: shape,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColorFiltered(
                    colorFilter: ColorFilter.mode(switch (status) {
                      FloorStatus.locked => const Color(0xFF6C7A99),
                      FloorStatus.open => Colors.white,
                      FloorStatus.cleared => const Color(0xFFC9A66B),
                    }, BlendMode.modulate),
                    child: Image.asset(
                      'assets/game/scenes/$scene',
                      fit: BoxFit.cover,
                      // Cada andar olha para um lado do mesmo cenário.
                      alignment: Alignment(0, number.isOdd ? -0.35 : 0.1),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.ink.withValues(alpha: 0.35),
                          AppColors.ink.withValues(alpha: 0.72),
                          AppColors.ink.withValues(alpha: 0.35),
                        ],
                      ),
                    ),
                  ),
                  // Dentro da largura do alto, a mais estreita.
                  FractionallySizedBox(
                    widthFactor: 1 - 2 * shape.topInset,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (current && avatar != null)
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.ice,
                                  width: 2,
                                ),
                              ),
                              child: AvatarView(
                                avatar: avatar!,
                                size: 50,
                                radius: 25,
                              ),
                            )
                          else if (status != FloorStatus.open)
                            Icon(
                              locked ? Icons.lock : Icons.check_circle,
                              color: color,
                              size: 24,
                            ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ANDAR $number',
                                    style: text.displayLarge?.copyWith(
                                      fontSize: 25,
                                      letterSpacing: 1.5,
                                      color: locked ? AppColors.muted : null,
                                    ),
                                  ),
                                  Text(
                                    detail,
                                    style: text.labelLarge?.copyWith(
                                      fontSize: 13,
                                      color: color,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Trapezoid extends CustomClipper<Path> {
  const _Trapezoid({required this.bottomInset, required this.topInset});

  /// Recuo das laterais, em fração da largura.
  final double bottomInset;
  final double topInset;

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width * topInset, 0)
    ..lineTo(size.width * (1 - topInset), 0)
    ..lineTo(size.width * (1 - bottomInset), size.height)
    ..lineTo(size.width * bottomInset, size.height)
    ..close();

  @override
  bool shouldReclip(_Trapezoid old) =>
      old.bottomInset != bottomInset || old.topInset != topInset;
}

class _FramePainter extends CustomPainter {
  const _FramePainter({
    required this.shape,
    required this.color,
    required this.glow,
    required this.progress,
  });

  final _Trapezoid shape;
  final Color color;
  final bool glow;
  final double progress;

  /// Laje na base, que se enche conforme o andar é vencido.
  static const _slab = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = shape.getClip(size);
    final left = size.width * shape.bottomInset;
    final width = size.width - 2 * left;
    canvas
      ..save()
      ..clipPath(outline)
      ..drawRect(
        Rect.fromLTWH(left, size.height - _slab, width, _slab),
        Paint()..color = AppColors.ink,
      )
      ..drawRect(
        Rect.fromLTWH(left, size.height - _slab, width * progress, _slab),
        Paint()..color = color,
      )
      ..restore();
    if (glow) {
      canvas.drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = color.withValues(alpha: 0.6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 9),
      );
    }
    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = glow ? 2.5 : 1.5
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.color != color || old.progress != progress || old.glow != glow;
}
