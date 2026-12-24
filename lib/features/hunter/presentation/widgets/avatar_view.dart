import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/image_layers.dart';
import '../../domain/avatar.dart';
import 'avatar_layers.dart';

/// Retrato do Caçador, montado peça por peça.
class AvatarView extends StatelessWidget {
  const AvatarView({
    super.key,
    required this.avatar,
    this.size = 200,
    this.accent = AppColors.ice,
    this.radius = 24,
    this.zoom,
  });

  final Avatar avatar;
  final double size;

  /// Cor da luz atrás do personagem.
  final Color accent;
  final double radius;

  /// Parte do retrato que ocupa o quadro, na grade das camadas.
  final Rect? zoom;

  @override
  Widget build(BuildContext context) {
    final area = zoom ?? Offset.zero & AvatarLayers.grid;
    final scale = size / area.width;
    final whole = AvatarLayers.grid.width * scale;
    return Semantics(
      label: 'Seu avatar',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: RepaintBoundary(
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _BackdropPainter(accent)),
                Positioned(
                  left: -area.left * scale,
                  top: -area.top * scale,
                  width: whole,
                  height: whole,
                  child: CustomPaint(
                    foregroundPainter: AvatarMarksPainter(avatar, accent),
                    child: ImageLayers(
                      AvatarLayers.of(avatar),
                      grid: AvatarLayers.grid,
                    ),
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

/// Luz da classe e linhas de velocidade, atrás do personagem.
class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(this.accent);

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas
      ..drawRect(area, Paint()..color = AppColors.surface)
      ..drawRect(
        area,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, -0.25),
            radius: 0.78,
            colors: [
              accent.withValues(alpha: 0.6),
              accent.withValues(alpha: 0.12),
              accent.withValues(alpha: 0),
            ],
            stops: const [0, 0.6, 1],
          ).createShader(area),
      )
      ..clipRect(area)
      ..scale(size.width / 200, size.height / 200);
    final random = Random(4);
    final line = Paint()..color = accent.withValues(alpha: 0.28);
    for (var i = 0; i < 26; i++) {
      final angle = i / 26 * 2 * pi + random.nextDouble() * 0.16;
      final start = 92 + random.nextDouble() * 26;
      Offset at(double r, double a) =>
          Offset(100 + r * cos(a), 88 + r * sin(a));
      canvas.drawPath(
        Path()..addPolygon([
          at(start, angle),
          at(190, angle - 0.016),
          at(190, angle + 0.016),
        ], true),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.accent != accent;
}

/// Cicatriz e brincos, na mesma grade do retrato.
class AvatarMarksPainter extends CustomPainter {
  const AvatarMarksPainter(this.avatar, this.accent);

  final Avatar avatar;
  final Color accent;

  static const _ink = Color(0xFF0A0B12);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / AvatarLayers.grid.width);
    switch (avatar.extra) {
      case Extra.none || Extra.glasses:
        break;
      case Extra.scar:
        _scar(canvas);
      case Extra.earring:
        // Um brinco só passa à frente de cabelo curto; no longo, some.
        if (avatar.hair case HairStyle.long || HairStyle.bob) return;
        for (final x in const [321.0, 703.0]) {
          canvas
            ..drawCircle(Offset(x, 500), 9, Paint()..color = _ink)
            ..drawCircle(Offset(x, 500), 6, Paint()..color = accent)
            ..drawCircle(
              Offset(x - 2, 498),
              2,
              Paint()..color = const Color(0xCCFFFFFF),
            );
        }
    }
  }

  void _scar(Canvas canvas) {
    final skin = Color(Avatar.skins[avatar.skin]);
    Paint line(double width, Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color;
    final cut = Path()
      ..moveTo(648, 446)
      ..quadraticBezierTo(622, 480, 604, 532);
    final dark = Color.lerp(skin, const Color(0xFF5A1414), 0.72)!;
    canvas
      ..drawPath(cut, line(9, dark))
      ..drawPath(cut, line(4, Color.lerp(skin, Colors.white, 0.3)!));
    for (final (x, y) in const [
      (634.0, 465.0),
      (620.0, 490.0),
      (609.0, 515.0),
    ]) {
      canvas.drawLine(
        Offset(x - 9, y - 5),
        Offset(x + 9, y + 5),
        line(4, dark),
      );
    }
  }

  @override
  bool shouldRepaint(AvatarMarksPainter old) =>
      old.avatar != avatar || old.accent != accent;
}
