import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Vertices, VertexMode;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_page.dart';

part 'floor_life.dart';
part 'tower_floor.dart';

/// O lugar de cada andar da torre: uma ilha própria, e não a mesma com outra
/// cor. Os três primeiros são também os portais da campanha.
enum PortalPlace {
  goblins(
    'toca-goblins',
    glow: Color(0xFFFFA24A),
    stone: Color(0xFF5B463B),
    stoneLight: Color(0xFF7A6151),
    tile: Color(0xFF1B1A22),
    tileLight: Color(0xFF262029),
    line: Color(0xFF5A4438),
  ),
  crypt(
    'cripta',
    glow: Color(0xFFB490FF),
    stone: Color(0xFF56627F),
    stoneLight: Color(0xFF8390AD),
    tile: Color(0xFF17182C),
    tileLight: Color(0xFF1F1E3A),
    line: Color(0xFF4B4680),
  ),
  slimes(
    'poco-slimes',
    glow: Color(0xFF6DFF6A),
    stone: Color(0xFF2F635F),
    stoneLight: Color(0xFF4F8F86),
    tile: Color(0xFF0E2026),
    tileLight: Color(0xFF13292D),
    line: Color(0xFF2C625C),
  ),
  wolves(
    'toca-matilha',
    soon: 'Toca da Matilha',
    glow: Color(0xFF8FE6FF),
    stone: Color(0xFF6FA9CC),
    stoneLight: Color(0xFFD6F1FF),
    tile: Color(0xFF10202F),
    tileLight: Color(0xFF172C3F),
    line: Color(0xFF3F6F8F),
  ),
  spiders(
    'ninho-aranhas',
    soon: 'Ninho das Aranhas',
    glow: Color(0xFFFF6FB5),
    stone: Color(0xFF5A3148),
    stoneLight: Color(0xFF8A4F6C),
    tile: Color(0xFF22121F),
    tileLight: Color(0xFF2D1729),
    line: Color(0xFF6D3558),
  ),
  forge(
    'forja-orcs',
    soon: 'Forja dos Orcs',
    glow: Color(0xFFFF5A36),
    stone: Color(0xFF3F434D),
    stoneLight: Color(0xFF6B707C),
    tile: Color(0xFF1D1417),
    tileLight: Color(0xFF2A1A1B),
    line: Color(0xFF6B2F28),
  ),
  swamp(
    'pantano-bruxas',
    soon: 'Pântano das Bruxas',
    glow: Color(0xFFDBE64C),
    stone: Color(0xFF4C4A2A),
    stoneLight: Color(0xFF77743C),
    tile: Color(0xFF1A1C10),
    tileLight: Color(0xFF242714),
    line: Color(0xFF5C5F28),
  ),
  ruins(
    'ruinas-golens',
    soon: 'Ruínas dos Golens',
    glow: Color(0xFF36F0D6),
    stone: Color(0xFF8A744F),
    stoneLight: Color(0xFFC9AE79),
    tile: Color(0xFF1C1A17),
    tileLight: Color(0xFF28241D),
    line: Color(0xFF6B5C3C),
  ),
  castle(
    'castelo-caidos',
    soon: 'Castelo dos Cavaleiros Caídos',
    glow: Color(0xFF5C86FF),
    stone: Color(0xFF6D7180),
    stoneLight: Color(0xFFB4B8C4),
    tile: Color(0xFF0F1530),
    tileLight: Color(0xFF151D42),
    line: Color(0xFF34478F),
  ),
  dragon(
    'covil-dragao',
    soon: 'Covil do Dragão',
    glow: Color(0xFFFFCB3D),
    stone: Color(0xFF3D2430),
    stoneLight: Color(0xFF6D3B42),
    tile: Color(0xFF260D12),
    tileLight: Color(0xFF351218),
    line: Color(0xFF8A3626),
  );

  const PortalPlace(
    this._file, {
    required this.glow,
    required this.stone,
    required this.stoneLight,
    required this.tile,
    required this.tileLight,
    required this.line,
    this.soon,
  });

  final String _file;
  final Color glow;
  final Color stone;
  final Color stoneLight;
  final Color tile;
  final Color tileLight;
  final Color line;

  /// Nome do portal da campanha que ainda não tem dungeon; nulo se já tem.
  final String? soon;

  String get image => 'assets/game/portals/$_file.webp';
}

/// Ilha flutuante de um portal: balança, com fogo, almas ou bolhas. Fechada,
/// é só uma sombra com cadeado.
class FloatingPortal extends StatefulWidget {
  const FloatingPortal(this.place, {super.key, this.open = true});

  final PortalPlace place;
  final bool open;

  /// Medida do desenho; quem usa escolhe o tamanho na tela.
  static const size = Size(680, 740);

  /// Só para testes: o laço não acaba, e uma tela com ele nunca assenta.
  @visibleForTesting
  static bool still = false;

  @override
  State<FloatingPortal> createState() => _FloatingPortalState();
}

class _FloatingPortalState extends State<FloatingPortal>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
    // Parado, mostra um instante com as partículas à vista.
    value: 0.3,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(FloatingPortal old) {
    super.didUpdateWidget(old);
    _run();
  }

  void _run() {
    final still =
        !widget.open ||
        FloatingPortal.still ||
        MediaQuery.disableAnimationsOf(context);
    if (still) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(widget.place.image, excludeFromSemantics: true);
    return FittedBox(
      child: SizedBox.fromSize(
        size: FloatingPortal.size,
        child: RepaintBoundary(
          child: widget.open
              ? AnimatedBuilder(
                  animation: _loop,
                  child: image,
                  builder: (context, island) => CustomPaint(
                    painter: _StonesPainter(widget.place, _loop.value),
                    child: Transform.translate(
                      offset: Offset(0, _wave(_loop.value, 1) * 11),
                      child: CustomPaint(
                        painter: _BackPainter(widget.place, _loop.value),
                        foregroundPainter: _LifePainter(
                          widget.place,
                          _loop.value,
                        ),
                        child: island,
                      ),
                    ),
                  ),
                )
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    ColorFiltered(
                      colorFilter: const ColorFilter.mode(
                        Color(0xC20B0F19),
                        BlendMode.srcATop,
                      ),
                      child: image,
                    ),
                    const Icon(
                      Icons.lock_rounded,
                      color: AppColors.gold,
                      size: 120,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Fundo de formas geométricas na cor do portal.
class PortalBackdrop extends StatelessWidget {
  const PortalBackdrop(this.place, {super.key});

  final PortalPlace place;

  @override
  Widget build(BuildContext context) => HexBackdrop(
    tile: place.tile,
    tileLight: place.tileLight,
    line: place.line,
    glow: place.glow,
  );
}

double _wave(double t, int times, [double phase = 0]) =>
    sin(2 * pi * (t * times + phase));

/// Número fixo de 0 a 1 para cada [seed]: as partículas nascem sempre iguais.
double _fixed(num seed) {
  final v = sin(seed * 127.1 + 3.7) * 43758.5;
  return v - v.floorToDouble();
}

/// O desenho tem a origem no meio do piso.
void _toArt(Canvas canvas, Size size) => canvas
  ..scale(
    size.width / FloatingPortal.size.width,
    size.height / FloatingPortal.size.height,
  )
  ..translate(340, 400);

Path _shape(List<Offset> points) => Path()..addPolygon(points, true);

Paint _ink([double width = 5]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..color = const Color(0xFF06080D);

/// Pedras soltas em volta da ilha.
class _StonesPainter extends CustomPainter {
  const _StonesPainter(this.place, this.t);

  final PortalPlace place;
  final double t;

  static const _stones = [
    (-285.0, 60.0, 17.0),
    (296.0, 110.0, 20.0),
    (-262.0, 165.0, 12.0),
    (256.0, 205.0, 13.0),
    (-110.0, 306.0, 11.0),
    (118.0, 306.0, 15.0),
    (312.0, -60.0, 11.0),
    (-308.0, -80.0, 13.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    _toArt(canvas, size);
    for (final (i, (x, y, r)) in _stones.indexed) {
      final body = _shape([
        Offset(-r, 0),
        Offset(-r * 0.4, -r),
        Offset(r * 0.8, -r * 0.7),
        Offset(r, r * 0.5),
        Offset(0, r),
      ]);
      canvas
        ..save()
        ..translate(x, y + _wave(t, 1, i * 0.21) * 9)
        ..rotate(_wave(t, 1, i * 0.3) * 0.17)
        ..drawPath(body, Paint()..color = place.stone)
        ..drawPath(
          _shape([
            Offset(-r * 0.4, -r),
            Offset(r * 0.8, -r * 0.7),
            Offset.zero,
          ]),
          Paint()..color = place.stoneLight,
        )
        ..drawPath(body, _ink(3.5))
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_StonesPainter old) => old.t != t || old.place != place;
}

/// Cada partícula nasce, vive de 0 a 1 e recomeça, sem emenda no laço.
void _each(
  double t,
  int count,
  int seed,
  void Function(int i, double life, double a, double b) draw,
) {
  for (var i = 0; i < count; i++) {
    final laps = 1 + (_fixed(i + seed) * 2).floor();
    final life = (t * laps + _fixed(i * 3 + seed)) % 1;
    draw(i, life, _fixed(i * 7 + seed), _fixed(i * 11 + seed));
  }
}

void _flame(
  Canvas canvas,
  double t,
  Offset at,
  double scale,
  Color outer,
  Color inner,
  double phase,
) {
  final w = _wave(t, 4, phase) * 5, h = _wave(t, 6, phase) * 5;
  final flame = Path()
    ..moveTo(w, -62 - h)
    ..cubicTo(10, -44, 25, -34, 22, -14)
    ..arcToPoint(
      const Offset(-22, -14),
      radius: const Radius.elliptical(22, 20),
    )
    ..cubicTo(-23, -30, -10 + w, -38, w, -62 - h);
  final heart = Path()
    ..moveTo(w * 0.5, -36)
    ..cubicTo(5, -26, 12, -20, 11, -9)
    ..arcToPoint(const Offset(-11, -9), radius: const Radius.circular(11))
    ..cubicTo(-11, -18, -4, -24, w * 0.5, -36);
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..scale(scale)
    ..drawPath(flame, Paint()..color = outer)
    ..drawPath(flame, _ink())
    ..drawPath(heart, Paint()..color = inner)
    ..restore();
}

/// O que se move na ilha.
class _LifePainter extends CustomPainter {
  const _LifePainter(this.place, this.t);

  final PortalPlace place;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    _toArt(canvas, size);
    switch (place) {
      case PortalPlace.goblins:
        _goblins(canvas);
      case PortalPlace.crypt:
        _crypt(canvas);
      case PortalPlace.slimes:
        _slimes(canvas);
      case PortalPlace.wolves:
        _wolves(canvas, t);
      case PortalPlace.spiders:
        _spiders(canvas, t);
      case PortalPlace.forge:
        _forge(canvas, t);
      case PortalPlace.swamp:
        _swamp(canvas, t);
      case PortalPlace.ruins:
        _ruins(canvas, t);
      case PortalPlace.castle:
        _castle(canvas, t);
      case PortalPlace.dragon:
        _dragon(canvas, t);
    }
  }

  void _goblins(Canvas canvas) {
    // Olhos no escuro, piscando.
    for (final (x, y, phase, scale) in const [
      (-38.0, -92.0, 0.2, 1.0),
      (34.0, -70.0, 0.6, 0.85),
      (2.0, -124.0, 0.85, 0.7),
    ]) {
      final shut = (t + phase) % 1 < 0.04;
      final eyes = Paint()..color = const Color(0xFFFFE14A);
      canvas
        ..save()
        ..translate(x, y)
        ..scale(scale, scale * (shut ? 0.1 : 1));
      for (final side in const [-1.0, 1.0]) {
        canvas.drawPath(
          _shape([
            Offset(20 * side, -5),
            Offset(4 * side, 3),
            Offset(16 * side, 6),
          ]),
          eyes,
        );
      }
      canvas.restore();
    }
    const fire = Color(0xFFFF8A2B), core = Color(0xFFFFE9A0);
    _flame(canvas, t, const Offset(-125, -206), 0.8, fire, core, 0.1);
    _flame(canvas, t, const Offset(125, -214), 0.8, fire, core, 0.5);
    _each(t, 26, 1, (i, life, a, b) {
      canvas.drawCircle(
        Offset((a - 0.5) * 330 + sin(life * 7 + i) * 14, 70 - life * 380),
        2 + b * 3,
        Paint()
          ..color = (b > 0.5 ? const Color(0xFFFFD27A) : fire).withValues(
            alpha: sin(life * pi),
          ),
      );
    });
  }

  void _crypt(Canvas canvas) {
    const violet = Color(0xFFA878FF);
    for (final (x, y) in const [
      (-104.0, 79.0),
      (-88.0, 75.0),
      (100.0, 71.0),
      (116.0, 89.0),
    ]) {
      _flame(canvas, t, Offset(x, y), 0.34, violet, Colors.white, x * 0.01);
    }
    final soul = Path()
      ..moveTo(0, -24)
      ..cubicTo(18, -24, 20, -4, 16, 10)
      ..cubicTo(12, 26, 6, 26, 2, 46)
      ..cubicTo(-4, 28, -14, 26, -16, 10)
      ..cubicTo(-20, -4, -18, -24, 0, -24);
    _each(t, 5, 9, (i, life, a, b) {
      final shown = sin(life * pi) * 0.8;
      final eye = Paint()
        ..color = const Color(0xFF2A1B4D).withValues(alpha: shown);
      canvas
        ..save()
        ..translate(
          (a - 0.5) * 300 + sin(life * 6 + i * 2) * 20,
          60 - life * 330,
        )
        ..scale(0.6 + b * 0.5)
        ..drawPath(
          soul,
          Paint()
            ..color = const Color(0xFFCDB4FF).withValues(alpha: shown * 0.75),
        )
        ..drawCircle(const Offset(-6, -6), 3.6, eye)
        ..drawCircle(const Offset(6, -6), 3.6, eye)
        ..restore();
    });
    _each(t, 16, 4, (i, life, a, b) {
      canvas.drawCircle(
        Offset((a - 0.5) * 420, 110 - life * 280),
        1.5 + b * 2.5,
        Paint()..color = violet.withValues(alpha: sin(life * pi) * 0.9),
      );
    });
  }

  void _slimes(Canvas canvas) {
    const goo = Color(0xFF38D44D), pale = Color(0xFFD9FFD0);
    // O núcleo boia dentro do casulo.
    final gem = _shape(const [
      Offset(0, -44),
      Offset(34, -14),
      Offset(22, 34),
      Offset(-22, 34),
      Offset(-34, -14),
    ]);
    canvas
      ..save()
      ..translate(0, -105 + _wave(t, 2, 0.2) * 8)
      ..rotate(_wave(t, 1) * 0.21)
      ..drawPath(gem, Paint()..color = const Color(0xFFC8FF9A))
      ..drawPath(
        _shape(const [
          Offset(0, -44),
          Offset(34, -14),
          Offset(22, 34),
          Offset(4, 4),
        ]),
        Paint()..color = const Color(0xFF7EE65A),
      )
      ..drawPath(
        _shape(const [Offset(0, -44), Offset(4, 4), Offset(-34, -14)]),
        Paint()..color = const Color(0xFFF0FFD8),
      )
      ..drawPath(gem, _ink())
      ..restore();
    void bubble(Offset at, double radius, double shown) => canvas.drawCircle(
      at,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = pale.withValues(alpha: shown),
    );
    _each(t, 9, 31, (i, life, a, b) {
      bubble(
        Offset((a - 0.5) * 130, -14 - life * 200),
        4 + b * 7,
        sin(life * pi) * 0.8,
      );
    });
    _each(t, 16, 23, (i, life, a, b) {
      bubble(
        Offset((a - 0.5) * 400 + sin(life * 6 + i) * 12, 70 - life * 330),
        3 + b * 8,
        sin(life * pi) * 0.7,
      );
    });
    // Gotas que caem da borda.
    _each(t, 5, 17, (i, life, a, b) {
      final x = const [-190.0, -132.0, 18.0, 96.0, 170.0][i];
      final y = 200 + life * life * 120;
      canvas.drawPath(
        Path()
          ..moveTo(x, y - 13)
          ..cubicTo(x + 9, y, x + 8, y + 10, x, y + 10)
          ..cubicTo(x - 8, y + 10, x - 9, y, x, y - 13),
        Paint()..color = goo.withValues(alpha: 1 - life),
      );
    });
  }

  @override
  bool shouldRepaint(_LifePainter old) => old.t != t || old.place != place;
}
