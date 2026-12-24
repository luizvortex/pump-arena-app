import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/image_layers.dart';
import '../../domain/avatar.dart';
import 'avatar_layers.dart';
import 'avatar_view.dart';

/// O Caçador de corpo inteiro, com o rosto e a roupa do retrato.
class HunterFigure extends StatelessWidget {
  const HunterFigure({
    super.key,
    required this.avatar,
    this.accent = AppColors.ice,
    this.armed = false,
  });

  final Avatar avatar;

  /// Cor da luz atrás do personagem.
  final Color accent;
  final bool armed;

  static final aspectRatio = AvatarLayers.bodyGrid.aspectRatio;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Seu Caçador',
    image: true,
    child: AspectRatio(
      aspectRatio: aspectRatio,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _GlowPainter(accent),
          foregroundPainter: _MarksPainter(avatar, accent),
          child: ImageLayers(
            AvatarLayers.body(avatar, armed: armed),
            grid: AvatarLayers.bodyGrid,
          ),
        ),
      ),
    ),
  );
}

/// Luz da classe atrás do corpo e sombra no chão.
class _GlowPainter extends CustomPainter {
  const _GlowPainter(this.accent);

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    void oval(Rect area, List<Color> colors) {
      const circle = Rect.fromLTRB(-1, -1, 1, 1);
      canvas
        ..save()
        ..translate(area.center.dx, area.center.dy)
        ..scale(area.width / 2, area.height / 2)
        ..drawOval(
          circle,
          Paint()..shader = RadialGradient(colors: colors).createShader(circle),
        )
        ..restore();
    }

    final Size(:width, :height) = size;
    oval(
      Rect.fromCenter(
        center: Offset(width / 2, height * 0.42),
        width: width * 1.1,
        height: height * 0.9,
      ),
      [accent.withValues(alpha: 0.32), accent.withValues(alpha: 0)],
    );
    oval(
      Rect.fromCenter(
        center: Offset(width / 2, height * 0.965),
        width: width * 0.8,
        height: height * 0.07,
      ),
      const [Color(0xE6000000), Color(0x00000000)],
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.accent != accent;
}

/// Cicatriz e brincos, no lugar do rosto.
class _MarksPainter extends CustomPainter {
  const _MarksPainter(this.avatar, this.accent);

  final Avatar avatar;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const face = AvatarLayers.faceInBody;
    canvas
      ..scale(size.width / AvatarLayers.bodyGrid.width)
      ..translate(face.left, face.top);
    AvatarMarksPainter(avatar, accent).paint(canvas, face.size);
  }

  @override
  bool shouldRepaint(_MarksPainter old) =>
      old.avatar != avatar || old.accent != accent;
}
