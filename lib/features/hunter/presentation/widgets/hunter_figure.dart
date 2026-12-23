import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/avatar.dart';
import 'avatar_view.dart';

/// O Caçador de corpo inteiro, no mesmo traço do retrato. A roupa e a espada
/// são provisórias, até existir a arte dos itens.
class HunterFigure extends StatelessWidget {
  const HunterFigure({
    super.key,
    required this.avatar,
    this.accent = AppColors.ice,
    this.armed = false,
  });

  final Avatar avatar;

  /// Cor da classe, nos detalhes da roupa.
  final Color accent;
  final bool armed;

  static const aspectRatio = 240 / 400;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Seu Caçador',
    image: true,
    child: AspectRatio(
      aspectRatio: aspectRatio,
      child: RepaintBoundary(
        child: CustomPaint(painter: _FigurePainter(avatar, accent, armed)),
      ),
    ),
  );
}

typedef _P = (double, double);

/// Desenhado em uma grade de 240 por 400, com o corpo centrado em x = 120.
class _FigurePainter extends CustomPainter {
  _FigurePainter(this.avatar, this.accent, this.armed);

  final Avatar avatar;
  final Color accent;
  final bool armed;

  static const _ink = Color(0xFF0A0B12);
  static const _coat = Color(0xFF222737);
  static const _coatLight = Color(0xFF363E54);
  static const _coatDark = Color(0xFF151824);
  static const _pants = Color(0xFF2B3040);
  static const _pantsDark = Color(0xFF1C202D);
  static const _metal = Color(0xFF5A6580);
  static const _metalLight = Color(0xFF8E9BB8);

  /// Tamanho da cabeça em relação ao retrato.
  static const _head = 0.47;

  static Paint _line([double width = 2.2, Color color = _ink]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  static Path _polygon(List<_P> points) =>
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);

  static void _shape(Canvas canvas, List<_P> points, Color color) {
    final path = _polygon(points);
    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(path, _line());
  }

  static void _tone(Canvas canvas, List<_P> points, Color color) =>
      canvas.drawPath(_polygon(points), Paint()..color = color);

  static void _stroke(
    Canvas canvas,
    List<_P> points,
    double width,
    Color color,
  ) => canvas.drawPath(
    Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], false),
    _line(width, color),
  );

  /// Desenha o lado esquerdo e o seu reflexo.
  static void _sides(Canvas canvas, void Function() draw) {
    draw();
    canvas
      ..save()
      ..translate(240, 0)
      ..scale(-1, 1);
    draw();
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final portrait = AvatarPainter(avatar, accent);
    void head(void Function(Canvas) draw) {
      canvas
        ..save()
        ..translate(120 - 100 * _head, 2)
        ..scale(_head);
      draw(canvas);
      canvas.restore();
    }

    canvas
      ..save()
      ..scale(size.width / 240, size.height / 400)
      ..drawOval(
        const Rect.fromLTRB(44, 372, 196, 394),
        Paint()..color = const Color(0x99000000),
      );
    _tail(canvas);
    head(portrait.paintBackHair);
    _sides(canvas, () => _leg(canvas));
    _torso(canvas);
    if (armed) _sword(canvas);
    _sides(canvas, () => _arm(canvas));
    _sides(canvas, () => _hand(canvas));
    _neck(canvas);
    head(portrait.paintHead);
    canvas.restore();
  }

  /// Fundo do casaco, atrás das pernas.
  void _tail(Canvas canvas) {
    _shape(canvas, [
      (92, 160), (76, 236), (64, 312), (78, 304), (88, 322), (102, 306), //
      (120, 316), (138, 306), (152, 322), (162, 304), (176, 312), (164, 236),
      (148, 160),
    ], _coatDark);
  }

  void _leg(Canvas canvas) {
    _shape(canvas, [
      (90, 184), (121, 184), (121, 204), (116, 246), (111, 282), (108, 340), //
      (84, 340), (82, 292), (84, 268), (86, 224),
    ], _pants);
    _tone(canvas, [
      (119, 190), (119, 204), (114, 246), (109, 282), (106, 338), (99, 338), //
      (101, 286), (106, 240),
    ], _pantsDark);
    // Joelheira.
    _shape(canvas, [
      (82, 262), (98, 256), (113, 262), (110, 282), (97, 292), (83, 282), //
    ], _metal);
    _tone(canvas, [(85, 264), (97, 260), (96, 286), (86, 280)], _metalLight);
    // Bota.
    _shape(canvas, [
      (81, 316), (111, 316), (109, 352), (112, 372), (110, 383), (68, 383), //
      (68, 374), (82, 358),
    ], _coat);
    _tone(canvas, [
      (84, 319), (93, 319), (93, 358), (80, 372), (72, 374), (84, 360), //
    ], _coatLight);
    _stroke(canvas, [(82, 322), (110, 322)], 3.4, accent);
    _stroke(canvas, [(84, 344), (109, 344)], 2, _ink);
    _stroke(canvas, [(69, 379), (110, 379)], 3, _ink);
  }

  void _torso(Canvas canvas) {
    // Camisa justa por baixo.
    _shape(canvas, [
      (88, 82), (152, 82), (158, 118), (148, 160), (148, 188), (92, 188), //
      (92, 160), (82, 118),
    ], const Color(0xFF10131C));
    const crease = Color(0xFF39415A);
    _stroke(canvas, [(120, 96), (120, 168)], 1.6, crease);
    _stroke(
      canvas,
      [(104, 120), (112, 126), (120, 122), (128, 126), (136, 120)],
      1.8,
      crease,
    );
    for (final y in [138.0, 151.0]) {
      _stroke(canvas, [(108, y), (118, y + 2)], 1.4, crease);
      _stroke(canvas, [(132, y), (122, y + 2)], 1.4, crease);
    }
    // Casaco aberto.
    _sides(canvas, () {
      _shape(canvas, [
        (110, 76), (88, 82), (74, 92), (80, 124), (90, 160), (84, 214), //
        (78, 246), (98, 236), (107, 180), (104, 156), (101, 122), (107, 96),
      ], _coat);
      _tone(canvas, [
        (86, 86), (78, 94), (84, 124), (94, 160), (88, 206), (96, 180), //
        (98, 160), (92, 124),
      ], _coatLight);
      _stroke(
        canvas,
        [
          (108, 94), (102, 122), (105, 156), (108, 180), (99, 234), //
        ],
        2.4,
        accent,
      );
    });
    // Cinto.
    _shape(canvas, [(91, 166), (149, 166), (150, 180), (90, 180)], _coatDark);
    _shape(canvas, [
      (111, 163), (129, 163), (132, 173), (120, 184), (108, 173), //
    ], accent);
  }

  void _arm(Canvas canvas) {
    _shape(canvas, [
      (86, 86), (70, 90), (60, 108), (54, 140), (46, 168), (44, 192), //
      (61, 196), (68, 172), (75, 146), (84, 120),
    ], _coat);
    _tone(canvas, [
      (70, 94), (62, 110), (57, 140), (49, 168), (47, 190), (52, 191), //
      (57, 168), (65, 140), (72, 112),
    ], _coatLight);
    // Braçadeira.
    _shape(canvas, [(51, 154), (71, 160), (63, 197), (43, 192)], _metal);
    _tone(canvas, [(53, 157), (60, 160), (53, 192), (46, 190)], _metalLight);
    _stroke(canvas, [(50, 164), (68, 169)], 2.4, accent);
    // Ombreira, em duas placas.
    _shape(canvas, [
      (60, 104), (84, 102), (80, 124), (68, 130), (56, 124), //
    ], _metal);
    _shape(canvas, [
      (96, 80), (76, 78), (58, 88), (50, 108), (66, 112), (88, 106), //
    ], _metal);
    _tone(canvas, [
      (90, 82), (76, 81), (61, 90), (54, 105), (62, 107), (70, 93), //
    ], _metalLight);
    _stroke(canvas, [(53, 108), (66, 111), (87, 105)], 2, accent);
  }

  void _hand(Canvas canvas) {
    _shape(canvas, [
      (45, 193), (60, 196), (63, 207), (59, 218), (48, 219), (41, 210), //
    ], _coatDark);
    _stroke(canvas, [(46, 206), (57, 208)], 1.4, _coatLight);
    _stroke(canvas, [(47, 212), (57, 213)], 1.4, _coatLight);
  }

  /// Apontada para o chão, na mão esquerda de quem olha.
  void _sword(Canvas canvas) {
    canvas
      ..save()
      ..translate(52, 207)
      ..rotate(0.2);
    // Cabo.
    _shape(canvas, [(-4, -26), (4, -26), (4, 16), (-4, 16)], _coatDark);
    // Lâmina.
    _shape(canvas, [
      (-10, 22), (10, 22), (10, 142), (0, 168), (-10, 142), //
    ], const Color(0xFFB9C6DE));
    _tone(canvas, [
      (1, 24),
      (9, 24),
      (9, 141),
      (1, 164),
    ], const Color(0xFF7F8DAA));
    _stroke(canvas, [(0, 30), (0, 136)], 2, accent);
    // Guarda.
    _shape(canvas, [
      (-23, 12), (-18, 24), (18, 24), (23, 12), (10, 16), (-10, 16), //
    ], _metal);
    canvas.restore();
  }

  void _neck(Canvas canvas) {
    final skin = Color(Avatar.skins[avatar.skin]);
    _shape(canvas, [
      (109, 56), (131, 56), (132, 80), (120, 92), (108, 80), //
    ], Color.lerp(skin, const Color(0xFF2A1030), 0.3)!);
    // Gola alta.
    _sides(canvas, () {
      _shape(canvas, [
        (104, 60), (99, 66), (97, 80), (112, 100), (117, 100), (107, 78), //
      ], _coatLight);
      _stroke(canvas, [(103, 65), (103, 78), (113, 96)], 1.8, accent);
    });
  }

  @override
  bool shouldRepaint(_FigurePainter old) =>
      old.avatar != avatar || old.accent != accent || old.armed != armed;
}
