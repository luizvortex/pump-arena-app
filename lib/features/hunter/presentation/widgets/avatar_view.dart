import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/avatar.dart';

/// Retrato do Caçador em traço de manhwa.
class AvatarView extends StatelessWidget {
  const AvatarView({
    super.key,
    required this.avatar,
    this.size = 200,
    this.accent = AppColors.ice,
    this.radius = 24,
  });

  final Avatar avatar;
  final double size;

  /// Cor da luz atrás do personagem e do detalhe da roupa.
  final Color accent;
  final double radius;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Seu avatar',
    image: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: AvatarPainter(avatar, accent),
        ),
      ),
    ),
  );
}

typedef _P = (double, double);

/// Desenhado em uma grade de 200 por 200, com o rosto centrado em x = 100.
class AvatarPainter extends CustomPainter {
  AvatarPainter(this.avatar, this.accent)
    : _skin = Color(Avatar.skins[avatar.skin]),
      _hair = Color(Avatar.hairColors[avatar.hairColor]);

  final Avatar avatar;
  final Color accent;
  final Color _skin;
  final Color _hair;

  static const _ink = Color(0xFF0A0B12);

  late final _skinShade = Color.lerp(_skin, const Color(0xFF2A1030), 0.3)!;
  late final _hairShade = Color.lerp(_hair, Colors.black, 0.42)!;
  late final _hairLight = Color.lerp(_hair, Colors.white, 0.28)!;

  static Paint _fill(Color color) => Paint()..color = color;

  static Paint _line(double width, [Color color = _ink]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  static _P _mirror(_P p) => (200 - p.$1, p.$2);

  static Path _polygon(List<_P> points) =>
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);

  /// Contorno que alterna pontas e vales, com lados levemente curvos.
  /// [bend] positivo arredonda a mecha para a esquerda de quem percorre.
  static Path _locks(List<_P> points, {double bend = 0.12, bool close = true}) {
    final path = Path()..moveTo(points.first.$1, points.first.$2);
    final all = close ? [...points.skip(1), points.first] : points.skip(1);
    var (px, py) = points.first;
    for (final (x, y) in all) {
      final dx = x - px;
      final dy = y - py;
      path.quadraticBezierTo(
        (px + x) / 2 + dy * bend,
        (py + y) / 2 - dx * bend,
        x,
        y,
      );
      (px, py) = (x, y);
    }
    return close ? (path..close()) : path;
  }

  /// Curva suave que passa por todos os pontos.
  static Path _smooth(List<_P> points) {
    _P mid(_P a, _P b) => ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
    final start = mid(points.last, points.first);
    final path = Path()..moveTo(start.$1, start.$2);
    for (var i = 0; i < points.length; i++) {
      final m = mid(points[i], points[(i + 1) % points.length]);
      path.quadraticBezierTo(points[i].$1, points[i].$2, m.$1, m.$2);
    }
    return path..close();
  }

  Path get _facePath {
    // Meia largura na maçã, na mandíbula e no queixo.
    final (cheek, jaw, jawY, chin, curve) = switch (avatar.face) {
      FaceShape.oval => (37.0, 29.0, 126.0, 9.0, 0.35),
      FaceShape.square => (38.0, 34.0, 130.0, 15.0, 0.12),
      FaceShape.sharp => (36.0, 26.0, 124.0, 5.0, 0.05),
      FaceShape.round => (39.5, 34.5, 125.0, 13.0, 0.75),
    };
    final path = Path()..moveTo(100 - cheek, 62);
    path
      ..quadraticBezierTo(100 - cheek, 30, 100, 28)
      ..quadraticBezierTo(100 + cheek, 30, 100 + cheek, 62)
      ..lineTo(100 + cheek - 0.5, 96)
      ..quadraticBezierTo(100 + cheek - 1, 112, 100 + jaw, jawY);
    void side(double s, {required bool down}) {
      final from = down
          ? Offset(100 + s * jaw, jawY)
          : Offset(100 + s * chin, 148);
      final to = down
          ? Offset(100 + s * chin, 148)
          : Offset(100 + s * jaw, jawY);
      final middle = Offset.lerp(from, to, 0.5)!;
      final corner = Offset(100 + s * jaw * 0.92, 146);
      final c = Offset.lerp(middle, corner, curve)!;
      path.quadraticBezierTo(c.dx, c.dy, to.dx, to.dy);
    }

    side(1, down: true);
    path.quadraticBezierTo(100, 152, 100 - chin, 148);
    side(-1, down: false);
    path
      ..quadraticBezierTo(100 - cheek + 1, 112, 100 - cheek + 0.5, 96)
      ..close();
    return path;
  }

  bool get _longHair =>
      avatar.hair == HairStyle.long || avatar.hair == HairStyle.bob;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 200, size.height / 200);
    _background(canvas);
    paintBackHair(canvas);
    _body(canvas);
    paintHead(canvas);
    canvas.restore();
  }

  /// O que fica atrás do corpo, na mesma grade de 200 por 200.
  void paintBackHair(Canvas canvas) => _backHair(canvas);

  /// Só a cabeça, para quem desenha o corpo por conta própria.
  void paintHead(Canvas canvas) {
    final face = _facePath;
    if (!_longHair) _ears(canvas);
    canvas.drawPath(face, _fill(_skin));
    canvas
      ..save()
      ..clipPath(face);
    _faceShade(canvas);
    _beard(canvas);
    canvas.restore();
    _features(canvas);
    canvas.drawPath(face, _line(2.6));
    _frontHair(canvas, face);
    _extra(canvas);
  }

  void _background(Canvas canvas) {
    const area = Rect.fromLTWH(0, 0, 200, 200);
    canvas
      ..drawRect(area, _fill(AppColors.surface))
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
      );
    // Linhas de velocidade, vindas das bordas.
    final random = Random(4);
    for (var i = 0; i < 26; i++) {
      final angle = i / 26 * 2 * pi + random.nextDouble() * 0.16;
      final start = 92 + random.nextDouble() * 26;
      Offset at(double r, double a) =>
          Offset(100 + r * cos(a), 88 + r * sin(a));
      canvas.drawPath(
        Path()
          ..moveTo(at(start, angle).dx, at(start, angle).dy)
          ..lineTo(at(190, angle - 0.016).dx, at(190, angle - 0.016).dy)
          ..lineTo(at(190, angle + 0.016).dx, at(190, angle + 0.016).dy)
          ..close(),
        _fill(accent.withValues(alpha: 0.28)),
      );
    }
  }

  void _body(Canvas canvas) {
    // Pescoço, com a sombra do queixo.
    final neck = _polygon([(74, 120), (126, 120), (129, 176), (71, 176)]);
    canvas
      ..drawPath(neck, _fill(_skin))
      ..drawPath(
        _polygon([(74, 122), (126, 122), (128, 158), (104, 168), (74, 142)]),
        _fill(_skinShade),
      )
      ..drawPath(neck, _line(2.4))
      // Camiseta.
      ..drawPath(
        _polygon([(66, 168), (100, 186), (134, 168), (134, 204), (66, 204)]),
        _fill(_ink),
      );

    const cloth = Color(0xFF1A1D28);
    const clothLight = Color(0xFF2B3040);
    final shoulders = _polygon([
      (62, 158), (30, 170), (4, 182), (-4, 210), (204, 210), (196, 182), //
      (170, 170), (138, 158), (118, 184), (100, 196), (82, 184),
    ]);
    canvas
      ..drawPath(shoulders, _fill(cloth))
      ..drawPath(
        _polygon([(38, 169), (10, 181), (3, 204), (30, 204), (34, 184)]),
        _fill(clothLight),
      )
      ..drawPath(shoulders, _line(2.8));
    // Gola alta, uma aba de cada lado.
    for (final left in [true, false]) {
      List<_P> side(List<_P> points) =>
          left ? points : points.map(_mirror).toList();
      final collar = _polygon(
        side([
          (64, 126),
          (56, 138),
          (56, 170),
          (90, 204),
          (98, 204),
          (72, 160),
        ]),
      );
      canvas
        ..drawPath(collar, _fill(left ? clothLight : cloth))
        ..drawPath(collar, _line(2.6))
        ..drawPath(
          _locks(side([(62, 134), (63, 164), (92, 200)]), close: false),
          _line(2.2, accent),
        );
    }
  }

  void _ears(Canvas canvas) {
    for (final left in [true, false]) {
      List<_P> side(List<_P> points) =>
          left ? points : points.map(_mirror).toList();
      final ear = _smooth(
        side([(66, 76), (56, 74), (54, 86), (58, 101), (65, 105), (68, 92)]),
      );
      canvas
        ..drawPath(ear, _fill(left ? _skin : _skinShade))
        ..drawPath(ear, _line(2.4))
        ..drawPath(
          _locks(side([(62, 81), (58, 87), (62, 98)]), close: false),
          _line(1.5, _skinShade == _skin ? _ink : const Color(0x99200A18)),
        );
    }
  }

  void _faceShade(Canvas canvas) {
    final shade = _fill(_skinShade);
    canvas
      // Sombra do cabelo na testa e lateral longe da luz.
      ..drawPath(
        _polygon([
          (55, 20),
          (145, 20),
          (145, 64),
          (120, 58),
          (100, 64),
          (78, 57),
          (55, 66),
        ]),
        avatar.hair == HairStyle.bald ? _fill(const Color(0x00000000)) : shade,
      )
      ..drawPath(
        _polygon([
          (145, 50),
          (133, 66),
          (134, 92),
          (127, 112),
          (124, 130),
          (106, 150),
          (145, 156),
        ]),
        shade,
      )
      // Lateral do nariz e abaixo do lábio.
      ..drawPath(
        _polygon([(103, 84), (107, 106), (101, 111), (110, 109)]),
        shade,
      )
      ..drawPath(
        _polygon([(93, 128), (107, 128), (103, 131.5), (97, 131.5)]),
        shade,
      );
    if (avatar.hair == HairStyle.bald) {
      canvas.drawPath(
        _smooth([(76, 44), (88, 36), (94, 40), (82, 50)]),
        _fill(Color.lerp(_skin, Colors.white, 0.35)!),
      );
    }
  }

  void _features(Canvas canvas) {
    for (final left in [true, false]) {
      canvas.save();
      if (!left) {
        canvas
          ..translate(200, 0)
          ..scale(-1, 1);
      }
      _eye(canvas, left: left);
      canvas.restore();
    }
    final soft = _line(1.8, Color.lerp(_skinShade, _ink, 0.75)!);
    canvas
      // Nariz: só a base e um risco da ponte.
      ..drawPath(
        _locks(
          [(94, 108), (99, 111.5), (105, 108.5)],
          close: false,
          bend: -0.1,
        ),
        soft,
      )
      ..drawLine(const Offset(103.5, 90), const Offset(105, 98), soft)
      // Boca, com um canto mais firme que o outro.
      ..drawPath(
        Path()
          ..moveTo(86, 121.5)
          ..quadraticBezierTo(100, 124.5, 115, 120),
        _line(2.3),
      );
  }

  /// O olho esquerdo; o direito é o reflexo.
  void _eye(Canvas canvas, {required bool left}) {
    // Alturas do canto de dentro, do topo, do canto de fora e da base.
    final (inner, top, outer, base) = switch (avatar.eyes) {
      EyeStyle.steady => (85.0, 78.5, 81.0, 88.5),
      EyeStyle.calm => (84.5, 78.5, 84.5, 88.5),
      EyeStyle.bright => (86.0, 74.5, 82.0, 91.0),
      EyeStyle.narrow => (84.5, 80.5, 80.5, 87.0),
    };
    final white = Path()
      ..moveTo(91, inner)
      ..quadraticBezierTo(82, top - 2.5, 69, outer)
      ..quadraticBezierTo(74, base + 1.5, 80, base)
      ..quadraticBezierTo(88, base, 91, inner)
      ..close();
    final height = base - top;
    final center = Offset(80.5, top + height * 0.46);
    final radius = max(5.2, height * 0.53);
    final iris = Color(Avatar.eyeColors[avatar.eyeColor]);

    canvas
      ..drawPath(white, _fill(const Color(0xFFF4F5F8)))
      ..save()
      ..clipPath(white)
      ..drawCircle(center, radius, _fill(Color.lerp(iris, _ink, 0.45)!))
      ..drawCircle(center.translate(0, 1.6), radius * 0.78, _fill(iris))
      ..drawCircle(center, radius * 0.44, _fill(_ink))
      ..drawCircle(
        center.translate(left ? -1.9 : 1.9, -radius * 0.42),
        1.5,
        _fill(Colors.white),
      )
      // Sombra da pálpebra.
      ..drawPath(
        Path()
          ..moveTo(91, inner)
          ..quadraticBezierTo(82, top - 2.5, 69, outer)
          ..lineTo(69, outer + 2)
          ..quadraticBezierTo(82, top + 1, 91, inner + 1)
          ..close(),
        _fill(const Color(0x66101020)),
      )
      ..restore()
      // Pálpebra grossa que afina para dentro.
      ..drawPath(
        Path()
          ..moveTo(92, inner + 0.6)
          ..quadraticBezierTo(82, top - 5.4, 68, outer - 2.6)
          ..lineTo(65, outer - (avatar.eyes == EyeStyle.bright ? 5 : 2.6))
          ..lineTo(68.5, outer + 2)
          ..quadraticBezierTo(82, top - 1.4, 92, inner + 0.6)
          ..close(),
        _fill(_ink),
      )
      ..drawPath(
        Path()
          ..moveTo(74, base - 0.4)
          ..quadraticBezierTo(80, base + 1.6, 86, base - 0.6),
        _line(1.3),
      );
    if (avatar.eyes == EyeStyle.bright) {
      canvas
        ..drawLine(Offset(68.5, outer), Offset(63.5, outer - 1), _line(1.7))
        ..drawLine(Offset(71, top + 2), Offset(66.5, top - 2), _line(1.7));
    }

    // Sobrancelha, na cor do cabelo.
    final (browIn, browOut, thick) = switch (avatar.eyes) {
      EyeStyle.steady => (77.5, 66.5, 6.0),
      EyeStyle.calm => (72.0, 70.0, 4.6),
      EyeStyle.bright => (69.0, 66.5, 3.0),
      EyeStyle.narrow => (77.0, 69.0, 5.2),
    };
    final brow = Path()
      ..moveTo(92, browIn)
      ..lineTo(91, browIn - thick)
      ..quadraticBezierTo(78, browOut - 4, 65, browOut + 2.5)
      ..quadraticBezierTo(78, browOut + 0.6, 92, browIn)
      ..close();
    canvas
      ..drawPath(brow, _fill(Color.lerp(_hair, _ink, 0.35)!))
      ..drawPath(brow, _line(1));
  }

  void _beard(Canvas canvas) {
    final color = Color.lerp(_hair, _ink, 0.25)!;
    final jaw = Path()
      ..moveTo(55, 92)
      ..lineTo(66, 94)
      ..quadraticBezierTo(69, 112, 80, 116)
      ..quadraticBezierTo(90, 112, 100, 114.5)
      ..quadraticBezierTo(110, 112, 120, 116)
      ..quadraticBezierTo(131, 112, 134, 94)
      ..lineTo(145, 92)
      ..lineTo(145, 160)
      ..lineTo(55, 160)
      ..close();
    // Os lábios ficam de fora.
    final mouth = _smooth([
      (84, 121),
      (100, 117.5),
      (116, 120),
      (110, 127),
      (100, 128),
      (90, 127),
    ]);
    switch (avatar.beard) {
      case Beard.none:
        break;
      case Beard.stubble:
        canvas.drawPath(
          Path.combine(PathOperation.difference, jaw, mouth),
          _fill(color.withValues(alpha: 0.3)),
        );
      case Beard.goatee:
        final goatee = _smooth([
          (83, 114), (100, 113), (117, 114), (119, 126), (113, 140), //
          (108, 154), (92, 154), (87, 140), (81, 126),
        ]);
        final shape = Path.combine(PathOperation.difference, goatee, mouth);
        canvas
          ..drawPath(shape, _fill(color))
          ..drawPath(shape, _line(1.2));
      case Beard.full:
        final shape = Path.combine(PathOperation.difference, jaw, mouth);
        canvas
          ..drawPath(shape, _fill(color))
          ..drawPath(shape, _line(1.6));
        for (final (x, y) in [
          (72.0, 122.0),
          (82.0, 134.0),
          (94.0, 139.0),
          (107.0, 139.0),
          (118.0, 133.0),
          (128.0, 121.0),
        ]) {
          canvas.drawLine(
            Offset(x, y),
            Offset(x + (100 - x) * 0.1, y + 7),
            _line(1.4, Color.lerp(color, Colors.white, 0.22)!),
          );
        }
    }
  }

  void _hairShape(Canvas canvas, Path path, {Color? color}) {
    canvas
      ..drawPath(path, _fill(color ?? _hair))
      ..drawPath(path, _line(2.6));
  }

  /// Sombra e luz recortadas na forma do cabelo.
  void _hairTone(
    Canvas canvas,
    Path shape, {
    List<List<_P>> shade = const [],
    List<List<_P>> light = const [],
    List<List<_P>> strands = const [],
  }) {
    canvas
      ..save()
      ..clipPath(shape);
    for (final s in shade) {
      canvas.drawPath(_locks(s), _fill(_hairShade));
    }
    for (final l in light) {
      canvas.drawPath(_locks(l), _fill(_hairLight));
    }
    for (final s in strands) {
      canvas.drawPath(
        _locks(s, close: false),
        _line(1.5, Color.lerp(_hair, _ink, 0.7)!),
      );
    }
    canvas
      ..restore()
      ..drawPath(shape, _line(2.6));
  }

  void _backHair(Canvas canvas) {
    switch (avatar.hair) {
      case HairStyle.long:
        _hairShape(
          canvas,
          _locks([
            (100, 10),
            (58, 26),
            (46, 70),
            (44, 120),
            (34, 168),
            (48, 164),
            (46, 184), //
            (66, 172),
            (100, 170),
            (134, 172),
            (154, 184),
            (152, 164),
            (166, 168),
            (156, 120), (154, 70), (142, 26),
          ], bend: 0.06),
          color: _hairShade,
        );
      case HairStyle.bob:
        _hairShape(
          canvas,
          _locks([
            (100, 10), (56, 26), (45, 70), (42, 112), (48, 142), (64, 146), //
            (100, 140),
            (136, 146),
            (152, 142),
            (158, 112),
            (155, 70),
            (144, 26),
          ], bend: 0.1),
          color: _hairShade,
        );
      case HairStyle.ponytail:
        final tail = _locks([
          (128, 22), (158, 14), (178, 40), (180, 84), (170, 128), (168, 100), //
          (156, 118), (158, 80), (150, 50), (134, 40),
        ]);
        _hairShape(canvas, tail);
        _hairTone(
          canvas,
          tail,
          shade: [
            [(150, 50), (164, 60), (170, 128), (156, 118), (158, 80)],
          ],
          strands: [
            [(146, 30), (166, 54), (169, 90)],
          ],
        );
      case HairStyle.afro:
        final cloud = _puffs(100, 62, 58, 17, 13);
        _hairShape(canvas, cloud, color: _hairShade);
      case HairStyle.curly:
        _hairShape(canvas, _puffs(100, 56, 45, 13, 12), color: _hairShade);
      case _:
        break;
    }
  }

  /// Nuvem de bolinhas em volta de um centro.
  static Path _puffs(double x, double y, double r, double puff, int count) {
    var path = Path()
      ..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
    for (var i = 0; i < count; i++) {
      final a = i / count * 2 * pi;
      path = Path.combine(
        PathOperation.union,
        path,
        Path()..addOval(
          Rect.fromCircle(
            center: Offset(x + r * cos(a), y + r * sin(a)),
            radius: puff,
          ),
        ),
      );
    }
    return path;
  }

  void _frontHair(Canvas canvas, Path face) {
    switch (avatar.hair) {
      case HairStyle.spiky:
        final shape = _locks([
          (58, 92),
          (50, 74),
          (38, 66),
          (48, 56),
          (36, 40),
          (52, 38),
          (50, 18),
          (68, 24), //
          (78, 4),
          (92, 16),
          (112, 0),
          (118, 16),
          (140, 10),
          (138, 28),
          (158, 32),
          (149, 46),
          (164, 62),
          (151, 68),
          (150, 84),
          (142, 92),
          (139, 70),
          (132, 60),
          (124, 74),
          (118, 56),
          (106, 76),
          (100, 54),
          (88, 72),
          (84, 54),
          (72, 68),
          (66, 62),
          (62, 78),
        ]);
        _hairShape(canvas, shape);
        _hairTone(
          canvas,
          shape,
          shade: [
            [
              (150, 84),
              (142, 92),
              (139, 70),
              (132, 60),
              (124, 74),
              (118, 56),
              (130, 40),
              (150, 30),
              (164, 62),
            ],
            [(106, 76), (100, 54), (104, 44), (110, 58)],
            [
              (72, 68),
              (66, 62),
              (62, 78),
              (58, 92),
              (52, 70),
              (64, 48),
              (70, 56),
            ],
          ],
          light: [
            [(62, 40), (76, 26), (92, 24), (78, 32), (68, 44)],
            [(102, 22), (118, 22), (126, 30), (112, 28)],
          ],
          strands: [
            [(92, 16), (88, 34), (84, 54)],
            [(118, 16), (112, 36), (118, 56)],
            [(68, 24), (66, 40), (62, 52)],
          ],
        );
      case HairStyle.swept:
        final shape = _locks([
          (58, 90),
          (52, 66),
          (52, 40),
          (64, 18),
          (90, 6),
          (118, 8),
          (140, 22),
          (149, 44), //
          (149, 70),
          (142, 90),
          (139, 66),
          (130, 50),
          (112, 42),
          (102, 58),
          (84, 72),
          (60, 78),
          (74, 62), (64, 66),
        ], bend: 0.1);
        _hairShape(canvas, shape);
        _hairTone(
          canvas,
          shape,
          shade: [
            [
              (142, 90),
              (139, 66),
              (130, 50),
              (112, 42),
              (128, 30),
              (146, 34),
              (152, 70),
            ],
            [(102, 58), (84, 72), (60, 78), (74, 62), (94, 54), (112, 42)],
          ],
          light: [
            [(66, 40), (80, 22), (104, 16), (86, 28), (74, 44)],
          ],
          strands: [
            [(112, 42), (92, 44), (72, 58)],
            [(112, 42), (98, 28), (76, 30)],
            [(112, 42), (122, 26), (138, 34)],
          ],
        );
      case HairStyle.undercut:
        // Lateral raspada e volume no alto.
        _fade(canvas, face, 0.5);
        final top = _locks([
          (64, 50),
          (56, 32),
          (66, 22),
          (66, 8),
          (84, 12),
          (100, -2),
          (112, 8),
          (134, 4), //
          (134, 20),
          (146, 30),
          (137, 50),
          (126, 44),
          (110, 50),
          (96, 42),
          (80, 50),
        ]);
        _hairShape(canvas, top);
        _hairTone(
          canvas,
          top,
          shade: [
            [
              (64, 50),
              (80, 50),
              (96, 42),
              (110, 50),
              (126, 44),
              (137, 50),
              (136, 36),
              (110, 38),
              (84, 36),
              (62, 40),
            ],
          ],
          light: [
            [(74, 24), (90, 12), (106, 12), (92, 20), (82, 30)],
          ],
          strands: [
            [(84, 12), (82, 28), (90, 42)],
            [(112, 8), (106, 26), (112, 46)],
          ],
        );
      case HairStyle.buzz:
        _fade(canvas, face, 0.82);
      case HairStyle.curly:
        _curls(canvas, const [
          (64, 60, 10),
          (62, 44, 12),
          (74, 30, 13),
          (92, 22, 14),
          (112, 22, 14),
          (130, 32, 13), //
          (139, 46, 11),
          (137, 61, 9),
          (78, 50, 11),
          (94, 44, 14),
          (111, 45, 14),
          (125, 50, 12),
        ]);
      case HairStyle.afro:
        _curls(canvas, const [
          (52, 62, 12),
          (52, 42, 14),
          (66, 26, 15),
          (86, 14, 16),
          (110, 14, 16),
          (132, 26, 15), //
          (148, 42, 14),
          (148, 62, 12),
          (68, 46, 11),
          (84, 38, 13),
          (102, 36, 13),
          (119, 39, 13),
          (134, 47, 11),
        ]);
      case HairStyle.bob:
        final shape = _locks([
          (52, 128),
          (46, 80),
          (52, 34),
          (74, 12),
          (100, 6),
          (126, 12),
          (148, 34),
          (154, 80), //
          (148, 128),
          (140, 122),
          (142, 72),
          (130, 66),
          (120, 70),
          (110, 64),
          (100, 69),
          (90, 64), (80, 70), (70, 66), (58, 72), (60, 122),
        ], bend: 0.07);
        _hairShape(canvas, shape);
        _hairTone(
          canvas,
          shape,
          shade: [
            [
              (148, 128),
              (140, 122),
              (142, 72),
              (130, 66),
              (134, 46),
              (150, 46),
              (156, 90),
            ],
          ],
          light: [
            [
              (62, 46),
              (80, 34),
              (108, 32),
              (124, 38),
              (104, 40),
              (80, 44),
              (66, 54),
            ],
          ],
          strands: [
            [(98, 8), (86, 36), (80, 68)],
            [(104, 8), (116, 36), (120, 68)],
          ],
        );
      case HairStyle.long:
        final shape = _locks([
          (54, 142),
          (45, 96),
          (48, 44),
          (68, 16),
          (100, 6),
          (132, 16),
          (152, 44),
          (155, 96), //
          (146, 142),
          (141, 104),
          (138, 70),
          (126, 48),
          (106, 26),
          (92, 44),
          (66, 68),
          (61, 104),
        ], bend: 0.09);
        _hairShape(canvas, shape);
        _hairTone(
          canvas,
          shape,
          shade: [
            [
              (146, 142),
              (141, 104),
              (138, 70),
              (126, 48),
              (138, 40),
              (154, 70),
              (156, 110),
            ],
          ],
          light: [
            [(60, 52), (74, 32), (92, 26), (78, 40), (66, 62)],
          ],
          strands: [
            [(106, 26), (74, 34), (54, 72), (53, 112)],
            [(106, 26), (132, 36), (147, 72), (148, 112)],
          ],
        );
      case HairStyle.ponytail:
        final shape = _locks([
          (61, 88),
          (55, 58),
          (64, 26),
          (86, 10),
          (114, 8),
          (137, 22),
          (146, 52),
          (140, 88), //
          (137, 62), (122, 42), (100, 36), (78, 42), (64, 62),
        ], bend: 0.08);
        _hairShape(canvas, shape);
        _hairTone(
          canvas,
          shape,
          shade: [
            [(140, 88), (137, 62), (122, 42), (134, 32), (148, 52)],
          ],
          light: [
            [(70, 34), (86, 20), (106, 17), (90, 26), (78, 38)],
          ],
          strands: [
            [(78, 42), (94, 24), (126, 20)],
            [(100, 36), (116, 26), (132, 26)],
            [(64, 62), (72, 36), (96, 16)],
          ],
        );
        // Mecha solta.
        canvas.drawPath(
          _locks([(82, 39), (64, 62), (66, 96), (71, 72), (90, 41)]),
          _fill(_hair),
        );
        canvas.drawPath(
          _locks([(82, 39), (64, 62), (66, 96), (71, 72), (90, 41)]),
          _line(2),
        );
      case HairStyle.bald:
        break;
    }
  }

  /// Cabelo rente ao crânio.
  void _fade(Canvas canvas, Path face, double strength) {
    final cap = _smooth([
      (60, 74),
      (59, 44),
      (74, 25),
      (100, 20),
      (126, 25),
      (141, 44),
      (140, 74), //
      (135, 66), (132, 52), (118, 46), (100, 48), (82, 46), (68, 52), (65, 66),
    ]);
    canvas
      ..drawPath(
        cap,
        _fill(Color.lerp(_skin, Color.lerp(_hair, _ink, 0.2), strength)!),
      )
      ..drawPath(cap, _line(2));
  }

  void _curls(Canvas canvas, List<(double, double, double)> curls) {
    var shape = Path();
    for (final (x, y, r) in curls) {
      shape = Path.combine(
        PathOperation.union,
        shape,
        Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
      );
    }
    _hairShape(canvas, shape);
    canvas
      ..save()
      ..clipPath(shape);
    for (final (x, y, r) in curls) {
      final circle = Rect.fromCircle(center: Offset(x, y), radius: r * 0.72);
      canvas
        ..drawArc(circle, 0.1, 2.3, false, _line(3, _hairShade))
        ..drawArc(circle, 3.5, 1.1, false, _line(2.4, _hairLight));
    }
    canvas.restore();
  }

  void _extra(Canvas canvas) {
    switch (avatar.extra) {
      case Extra.none:
        break;
      case Extra.glasses:
        for (final x in [79.5, 120.5]) {
          final lens = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, 84), width: 32, height: 22),
            const Radius.circular(7),
          );
          canvas
            ..drawRRect(lens, _fill(const Color(0x223FD8FF)))
            ..drawRRect(lens, _line(2.6));
        }
        canvas
          ..drawLine(
            const Offset(95.5, 82),
            const Offset(104.5, 82),
            _line(2.6),
          )
          ..drawLine(const Offset(63.5, 81), const Offset(58, 79), _line(2.6))
          ..drawLine(const Offset(136.5, 81), const Offset(142, 79), _line(2.6))
          ..drawLine(
            const Offset(70, 90),
            const Offset(78, 77),
            _line(1.6, const Color(0x88FFFFFF)),
          )
          ..drawLine(
            const Offset(111, 90),
            const Offset(119, 77),
            _line(1.6, const Color(0x88FFFFFF)),
          );
      case Extra.scar:
        final scar = Color.lerp(_skin, const Color(0xFFC03A3A), 0.6)!;
        canvas
          ..drawPath(
            _locks(
              [(127, 64), (121, 82), (125, 106)],
              close: false,
              bend: 0.06,
            ),
            _line(2.6, scar),
          )
          ..drawLine(
            const Offset(119, 94),
            const Offset(127, 92),
            _line(1.6, scar),
          )
          ..drawLine(
            const Offset(120.5, 100),
            const Offset(128, 98),
            _line(1.6, scar),
          );
      case Extra.earring:
        canvas
          ..drawCircle(const Offset(59, 108), 3.4, _fill(accent))
          ..drawCircle(const Offset(59, 108), 3.4, _line(1.5))
          ..drawCircle(const Offset(141, 108), 3.4, _fill(accent))
          ..drawCircle(const Offset(141, 108), 3.4, _line(1.5));
    }
  }

  @override
  bool shouldRepaint(AvatarPainter old) =>
      old.avatar != avatar || old.accent != accent;
}
