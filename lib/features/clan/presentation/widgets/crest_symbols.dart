import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart' show Matrix4;

import '../../domain/crest.dart';

/// Uma camada do símbolo, em uma grade de 100 por 100. Cada camada ganha
/// contorno próprio, então o que está na frente se separa do que está atrás.
class CrestPart {
  const CrestPart(
    this.body, {
    this.shade,
    this.light,
    this.ink,
    this.lines,
    this.lineWidth = 2.4,
  });

  final Path body;

  /// Faces escuras e claras, recortadas pelo corpo.
  final Path? shade;
  final Path? light;

  /// Vãos e olhos: aparecem em qualquer tamanho.
  final Path? ink;

  /// Riscos finos: somem quando o brasão fica pequeno.
  final Path? lines;
  final double lineWidth;

  CrestPart moved(Matrix4 matrix) {
    final m = matrix.storage;
    return CrestPart(
      body.transform(m),
      shade: shade?.transform(m),
      light: light?.transform(m),
      ink: ink?.transform(m),
      lines: lines?.transform(m),
      lineWidth: lineWidth,
    );
  }
}

final _cache = <CrestSymbol, List<CrestPart>>{};

/// As camadas do símbolo, de trás para a frente.
List<CrestPart> crestSymbolParts(CrestSymbol symbol) =>
    _cache[symbol] ??= switch (symbol) {
      CrestSymbol.sword => _sword(),
      CrestSymbol.swords => _swords(),
      CrestSymbol.axe => _axe(),
      CrestSymbol.hammer => _hammer(),
      CrestSymbol.wolf => _wolf(),
      CrestSymbol.dragon => _dragon(),
      CrestSymbol.raven => _raven(),
      CrestSymbol.skull => _skull(),
      CrestSymbol.crown => _crown(),
      CrestSymbol.tower => _tower(),
      CrestSymbol.portal => _portal(),
      CrestSymbol.rune => _rune(),
      CrestSymbol.flame => _flame(),
      CrestSymbol.bolt => _bolt(),
      CrestSymbol.moon => _moon(),
      CrestSymbol.fist => _fist(),
      CrestSymbol.wing => _wing(),
      CrestSymbol.eye => _eye(),
      CrestSymbol.mountain => _mountain(),
      CrestSymbol.tree => _tree(),
    };

/// Lê um traçado curto: M, L, C e Z, com coordenadas absolutas.
Path _p(String data) {
  final path = Path();
  for (final match in RegExp('([MLCZ])([^MLCZ]*)').allMatches(data)) {
    final n = [
      for (final number in RegExp(r'-?[\d.]+').allMatches(match[2]!))
        double.parse(number[0]!),
    ];
    switch (match[1]) {
      case 'M':
        path.moveTo(n[0], n[1]);
      case 'L':
        for (var i = 0; i < n.length; i += 2) {
          path.lineTo(n[i], n[i + 1]);
        }
      case 'C':
        for (var i = 0; i < n.length; i += 6) {
          path.cubicTo(n[i], n[i + 1], n[i + 2], n[i + 3], n[i + 4], n[i + 5]);
        }
      default:
        path.close();
    }
  }
  return path;
}

Path _union(Iterable<Path> paths) =>
    paths.reduce((a, b) => Path.combine(PathOperation.union, a, b));

Path _cut(Path a, Path b) => Path.combine(PathOperation.difference, a, b);

/// O lado esquerdo mais o seu reflexo no eixo x = 50.
Path _both(String half) {
  final left = _p(half);
  final mirror = Matrix4.translationValues(100, 0, 0)
    ..scaleByDouble(-1, 1, 1, 1);
  return _union([left, left.transform(mirror.storage)]);
}

/// Como [_both], para riscos, que não têm área.
Path _bothLines(String half) {
  final left = _p(half);
  final mirror = Matrix4.translationValues(100, 0, 0)
    ..scaleByDouble(-1, 1, 1, 1);
  return Path()
    ..addPath(left, Offset.zero)
    ..addPath(left.transform(mirror.storage), Offset.zero);
}

Path _circle(double x, double y, double r) =>
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

Matrix4 _turn(double degrees, {double scale = 1, double x = 0, double y = 0}) =>
    Matrix4.translationValues(50 + x, 50 + y, 0)
      ..rotateZ(degrees * math.pi / 180)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-50, -50, 0, 1);

final _rightHalf = _p('M50 -20 L120 -20 L120 120 L50 120 Z');

List<CrestPart> _sword() => [
  CrestPart(
    _p('M43 72 L57 72 L56 92 L44 92 Z'),
    shade: _rightHalf,
    lines: _p('M42 82 L58 78 M42 89 L58 85'),
  ),
  CrestPart(_circle(50, 97, 8), shade: _circle(55, 102, 9)),
  CrestPart(
    _p('M50 -7 L65 13 L62 68 L38 68 L35 13 Z'),
    shade: _rightHalf,
    light: _p('M50 -7 L35 13 L38 68 L43 68 L41 14 Z'),
    ink: _p('M50 15 L53 21 L52.3 60 L47.7 60 L47 21 Z'),
  ),
  CrestPart(
    _p(
      'M11 56 C23 66 36 62 50 62 C64 62 77 66 89 56 L94 66 '
      'C83 80 66 76 50 79 C34 76 17 80 6 66 Z',
    ),
    light: _p(
      'M11 56 C23 66 36 62 50 62 C64 62 77 66 89 56 L91 61 '
      'C77 71 64 67 50 67 C36 67 23 71 9 61 Z',
    ),
    ink: _p('M50 65 L55 70.5 L50 76 L45 70.5 Z'),
  ),
];

List<CrestPart> _swords() {
  // Mais finas e de guarda curta, para o X ficar limpo no meio.
  final sword = [
    CrestPart(
      _p('M46 70 L54 70 L54 92 L46 92 Z'),
      lines: _p('M45 78 L55 75 M45 85 L55 82'),
    ),
    CrestPart(_circle(50, 95, 6.5), shade: _circle(54, 99, 7)),
    CrestPart(
      _p('M50 -22 L58.5 -8 L57 66 L43 66 L41.5 -8 Z'),
      shade: _rightHalf,
      light: _p('M50 -22 L41.5 -8 L43 66 L46 66 L45 -7 Z'),
    ),
    CrestPart(
      _p('M31 60 L37 65 L63 65 L69 60 L71 67 L63 74 L37 74 L29 67 Z'),
      light: _p('M31 60 L37 65 L63 65 L69 60 L70 64 L63 69 L37 69 L30 64 Z'),
    ),
  ];
  return [
    for (final side in const [1, -1])
      for (final part in sword) part.moved(_turn(side * 45, y: 9, scale: 0.98)),
  ];
}

List<CrestPart> _axe() => [
  CrestPart(
    _p('M45 6 L50 0 L55 6 L55 95 L50 100 L45 95 Z'),
    shade: _rightHalf,
    lines: _p('M44 72 L56 67 M44 80 L56 75 M44 88 L56 83'),
  ),
  CrestPart(
    _both(
      'M50 22 C38 24 28 20 21 7 C2 20 0 50 19 66 '
      'C26 53 38 49 50 51 Z',
    ),
    light: _bothLines('M21 7 C2 20 0 50 19 66 L22 60 C9 48 10 24 24 13 Z'),
    shade: _p(
      'M50 22 L50 51 C62 49 74 53 81 66 L78 60 C70 48 62 42 50 40 '
      'C38 42 30 48 22 60 L19 66 C26 53 38 49 50 51 Z',
    ),
    lines: _bothLines('M23 14 C11 25 10 47 21 59'),
  ),
  CrestPart(
    _p('M42 16 L58 16 L58 57 L50 62 L42 57 Z'),
    shade: _rightHalf,
    ink: _p('M50 28 L55 36.5 L50 45 L45 36.5 Z'),
  ),
];

List<CrestPart> _hammer() => [
  for (final part in [
    CrestPart(
      _p('M44 40 L56 40 L55 97 L50 101 L45 97 Z'),
      shade: _rightHalf,
      lines: _p('M43 72 L57 67 M43 80 L57 75 M43 88 L57 83'),
    ),
    CrestPart(
      _p(
        'M18 4 L30 9 L70 9 L82 4 L92 12 L92 41 L82 49 L70 44 '
        'L30 44 L18 49 L8 41 L8 12 Z',
      ),
      light: _p('M18 4 L30 9 L70 9 L82 4 L92 12 L82 15 L70 18 L30 18 L18 15 Z'),
      shade: _p(
        'M8 41 L18 38 L30 34 L70 34 L82 38 L92 41 L82 49 L70 44 '
        'L30 44 L18 49 Z',
      ),
      lines: _p('M30 9 L30 44 M70 9 L70 44'),
    ),
    CrestPart(
      _p('M39 4 L61 4 L61 49 L50 56 L39 49 Z'),
      shade: _rightHalf,
      ink: _p('M50 15 L56 26.5 L50 38 L44 26.5 Z'),
    ),
  ])
    part.moved(_turn(32, scale: 0.95, x: 1, y: 1)),
];

List<CrestPart> _wolf() => [
  CrestPart(
    _both(
      'M50 23 L37 20 L18 -1 L13 32 L3 49 L13 52 L8 65 L21 68 '
      'L29 82 L41 95 L50 99 Z',
    ),
    shade: _both(
      'M20 11 L33 25 L20 34 Z M3 49 L22 58 L32 70 L38 84 L50 99 L41 95 '
      'L20 90 L0 66 Z',
    ),
    light: _both(
      'M50 23 L42 24 L46 44 L37 74 L44 78 L50 78 Z M37 20 L42 24 L34 41 '
      'L22 42 L26 34 Z',
    ),
    ink: _both('M20 43 L41 53 L39 60 L28 57 Z M39 78 L50 76 L50 91 L45 88 Z'),
    lines: _bothLines('M50 90 L50 95 M50 95 L40 88 M50 28 L50 44'),
  ),
];

List<CrestPart> _dragon() => [
  // Chifre de trás.
  CrestPart(
    _p('M54 26 C66 22 76 12 79 -3 C89 12 86 30 70 40 Z'),
    shade: _p('M79 -3 C89 12 86 30 70 40 L62 34 C76 26 82 14 79 -3 Z'),
  ),
  // Mandíbula, com a boca aberta.
  CrestPart(
    _p(
      'M56 60 L40 69 L30 70 L27 61 L22 71 L16 70 L8 59 C5 70 8 79 17 83 '
      'L20 92 L29 85 L43 85 L60 78 Z',
    ),
    shade: _p('M6 72 C13 77 24 78 34 77 L60 68 L60 90 L20 96 L4 90 Z'),
  ),
  // Cabeça e pescoço.
  CrestPart(
    _p(
      'M1 46 L6 32 L11 25 L18 30 L32 25 L38 10 L48 21 C64 24 82 21 99 9 '
      'C98 28 90 39 77 43 L95 49 L81 57 L98 68 L82 72 L92 87 L77 85 '
      'L74 102 L58 96 L40 101 C50 92 53 82 49 73 L45 62 L33 58 L28 69 '
      'L22 57 L15 57 L11 66 L5 55 Z',
    ),
    light: _p(
      'M1 46 L6 32 L11 25 L18 30 L32 25 L38 10 L48 21 L46 30 L34 33 L20 38 '
      'C12 38 6 41 1 46 Z M48 21 C64 24 82 21 99 9 C87 24 70 31 54 30 Z',
    ),
    shade: _p(
      'M99 9 C98 28 90 39 77 43 L95 49 L81 57 L98 68 L82 72 L92 87 L77 85 '
      'L74 102 L62 99 C71 84 69 62 58 48 C76 42 90 30 99 9 Z '
      'M45 62 L33 58 L15 57 L5 55 L4 50 L30 51 L46 55 Z',
    ),
    ink: _p('M30 38 L48 33 L45 43 L35 44 Z M7 41 L14 37 L12 43 L8 44 Z'),
    lines: _p('M53 63 L62 60 M55 73 L66 71 M54 83 L66 83 M50 92 L62 93'),
  ),
];

List<CrestPart> _raven() => [
  CrestPart(
    _p('M41 60 L33 90 L42 87 L50 100 L58 87 L67 90 L59 60 Z'),
    shade: _rightHalf,
    lines: _p('M46 70 L42 87 M54 70 L58 87'),
  ),
  for (final right in [false, true]) _ravenWing(right),
  CrestPart(
    _p(
      'M50 6 C60 6 64 14 63 22 C62 28 66 36 65 46 C64 58 58 68 50 76 '
      'C42 68 36 58 35 46 C34 38 38 32 40 27 C35 25 27 25 14 30 '
      'C19 19 30 12 39 12 C41 8 45 6 50 6 Z',
    ),
    shade: _p('M63 14 L68 50 L50 78 C56 64 58 52 55 38 C52 30 56 22 63 14 Z'),
    ink: _p('M41 15 L51 13 L50 19 L45 19 Z'),
    lines: _p(
      'M39 20 L24 25 M44 42 L49 46 L54 42 M44 51 L49 55 L54 51 '
      'M46 60 L50 63 L54 60',
    ),
  ),
];

CrestPart _ravenWing(bool right) {
  final part = CrestPart(
    _p(
      'M44 34 C36 24 24 22 2 4 C-1 16 1 24 5 31 L-1 32 C1 42 6 48 13 51 '
      'L8 55 C13 63 19 66 26 66 L24 71 C32 75 40 72 46 62 Z',
    ),
    light: _p('M44 34 C36 24 24 22 2 4 C6 20 18 32 40 42 Z'),
    shade: _p(
      'M5 31 L24 40 L13 51 L30 52 L26 66 L40 60 L46 62 L40 80 L0 80 '
      'L-4 32 Z',
    ),
    lines: _p('M5 31 L26 38 M13 51 L30 47 M26 66 L36 54'),
  );
  if (!right) return part;
  final mirror = Matrix4.translationValues(100, 0, 0)
    ..scaleByDouble(-1, 1, 1, 1);
  return part.moved(mirror);
}

List<CrestPart> _skull() => [
  CrestPart(
    _both(
      'M50 3 C22 3 7 21 8 43 C8 52 11 57 15 61 L17 73 L31 78 L33 95 '
      'L41 99 L50 99 Z',
    ),
    shade: _p(
      'M50 3 C78 3 93 21 92 43 C92 52 89 57 85 61 L83 73 L69 78 L67 95 '
      'L59 99 L56 99 L62 74 C78 62 82 30 62 6 Z '
      'M15 61 L34 70 L33 82 L31 78 L17 73 Z',
    ),
    light: _p('M20 26 C25 14 36 9 47 9 C38 14 29 20 25 32 Z'),
    ink: _both(
      'M17 42 L41 49 C43 60 37 67 29 66 C20 65 15 55 17 42 Z '
      'M50 60 L43 73 L50 76 Z',
    ),
    lines: _p('M41 84 L41 98 M50 84 L50 98 M59 84 L59 98 M62 8 L57 18 L63 25'),
    lineWidth: 3,
  ),
];

List<CrestPart> _crown() => [
  CrestPart(
    _p('M50 10 L70 46 L92 24 L84 72 L16 72 L8 24 L30 46 Z'),
    shade: _p(
      'M50 10 L70 46 L62 72 L50 72 Z M92 24 L84 72 L74 72 Z '
      'M8 24 L30 46 L36 72 L30 72 Z',
    ),
    ink: _p('M50 42 L57 53 L50 64 L43 53 Z'),
  ),
  CrestPart(_circle(8, 23, 7.5), shade: _circle(12, 28, 7)),
  CrestPart(_circle(92, 23, 7.5), shade: _circle(96, 28, 7)),
  CrestPart(_circle(50, 9, 8.5), shade: _circle(54, 14, 8)),
  CrestPart(
    _p('M12 72 C36 78 64 78 88 72 L86 90 C62 96 38 96 14 90 Z'),
    light: _p('M12 72 C36 78 64 78 88 72 L88 77 C64 83 36 83 12 77 Z'),
    ink: _p(
      'M50 81 L56 87 L50 93 L44 87 Z M27 80 L32 85.5 L27 91 L22 85.5 Z '
      'M73 80 L78 85.5 L73 91 L68 85.5 Z',
    ),
  ),
];

List<CrestPart> _tower() => [
  CrestPart(
    _p('M26 34 L74 34 L75 82 L86 98 L14 98 L25 82 Z'),
    shade: _p('M58 34 L74 34 L75 82 L86 98 L66 98 L60 82 Z'),
    light: _p('M26 34 L32 34 L32 82 L24 98 L14 98 L25 82 Z'),
    ink: _p(
      'M38 98 L38 77 C38 62 62 62 62 77 L62 98 Z '
      'M46 57 L46 47 C46 41 54 41 54 47 L54 57 Z',
    ),
    lines: _p(
      'M26 48 L36 48 M64 44 L74 44 M26 62 L34 62 M66 60 L75 60 '
      'M24 84 L32 84 M68 78 L76 78',
    ),
  ),
  CrestPart(
    _p(
      'M15 2 L30 2 L30 13 L42 13 L42 2 L58 2 L58 13 L70 13 L70 2 L85 2 '
      'L85 27 L75 38 L25 38 L15 27 Z',
    ),
    shade: _p('M15 27 L85 27 L75 38 L25 38 Z M76 2 L90 2 L90 27 L76 27 Z'),
    lines: _p('M15 26 L85 26'),
  ),
];

List<CrestPart> _portal() {
  // Dois braços escuros girando na energia que enche o vão.
  final swirl = _union([
    for (final turn in const [0.0, math.pi]) _arm(turn),
  ]);
  return [
    CrestPart(
      _p('M18 88 L18 46 C18 -6 82 -6 82 46 L82 88 Z'),
      light: _circle(50, 47, 13),
      ink: swirl,
    ),
    CrestPart(
      _cut(
        _p('M7 90 L7 46 C7 -18 93 -18 93 46 L93 90 Z'),
        _p('M22 100 L22 48 C22 4 78 4 78 48 L78 100 Z'),
      ),
      shade: _p(
        'M78 100 L78 48 C78 26 64 15 50 15 L50 6 C72 6 85 22 85 46 '
        'L85 -20 L110 -20 L110 100 Z',
      ),
      light: _p(
        'M7 100 L7 46 C7 -18 60 -10 74 4 C40 -8 13 12 13 46 '
        'L13 100 Z',
      ),
      lines: _p(
        'M5 70 L23 70 M77 70 L95 70 M5 46 L23 48 M95 46 L77 48 '
        'M15 18 L30 28 M85 18 L70 28',
      ),
      lineWidth: 3,
    ),
    CrestPart(_p('M40 -6 L60 -6 L57 12 L50 16 L43 12 Z'), shade: _rightHalf),
    // Degraus de pedra.
    CrestPart(
      _p('M4 82 L96 82 L96 92 L4 92 Z'),
      light: _p('M3 82 L97 82 L97 85 L3 85 Z'),
    ),
    CrestPart(
      _p('M-1 91 L101 91 L101 101 L-1 101 Z'),
      shade: _p('M-4 97 L104 97 L104 104 L-4 104 Z'),
    ),
  ];
}

/// Braço de espiral, mais grosso no meio e fino nas pontas.
Path _arm(double turn) {
  Offset at(double t, double side) {
    final angle = turn + t * 1.5 * math.pi;
    final radius = 4 + 25 * t + side * (1.5 + 3.8 * math.sin(math.pi * t));
    return Offset(
      50 + math.cos(angle) * radius,
      47 + math.sin(angle) * radius * 1.2,
    );
  }

  return Path()..addPolygon([
    for (var i = 0; i <= 24; i++) at(i / 24, 1),
    for (var i = 24; i >= 0; i--) at(i / 24, -1),
  ], true);
}

List<CrestPart> _rune() => [
  CrestPart(
    _p(
      'M52 -1 L74 11 L84 38 L80 74 L66 96 L40 101 L22 88 L15 56 '
      'L20 24 L34 6 Z',
    ),
    shade: _p(
      'M52 -1 L74 11 L84 38 L80 74 L66 96 L40 101 L22 88 L38 92 L62 87 '
      'L73 70 L76 40 L68 18 Z',
    ),
    light: _p('M52 -1 L34 6 L20 24 L15 56 L21 54 L26 27 L37 13 L68 18 Z'),
    ink: _p(
      'M42 13 L55 13 L55 28 L71 18 L71 33 L55 44 L55 54 L71 64 L71 79 '
      'L55 69 L55 88 L42 88 L42 62 L26 52 L26 37 L42 47 Z',
    ),
  ),
];

List<CrestPart> _flame() => [
  CrestPart(
    _p(
      'M54 -2 C58 16 72 24 74 40 C78 36 79 30 78 24 C88 36 93 50 90 66 '
      'C87 87 71 100 50 100 C28 100 11 86 10 64 C9 48 18 40 21 24 '
      'C28 30 32 36 33 43 C46 34 55 18 54 -2 Z',
    ),
    shade: _p(
      'M78 24 C88 36 93 50 90 66 C87 87 71 100 50 100 C36 100 24 94 17 85 '
      'C44 100 78 88 80 58 C81 50 80 44 74 40 C78 36 79 30 78 24 Z',
    ),
    light: _p('M54 -2 C55 18 46 34 33 43 L36 52 C52 40 60 22 54 -2 Z'),
    ink: _p(
      'M53 38 C54 52 72 56 71 74 C70 87 61 93 50 93 C38 93 29 86 29 74 '
      'C29 66 33 62 35 56 C39 58 41 61 42 65 C49 60 54 50 53 38 Z',
    ),
  ),
  CrestPart(
    _p(
      'M52 62 C54 70 61 73 60 82 C59 89 55 92 50 92 C44 92 39 88 39 82 '
      'C39 78 42 75 43 72 C48 72 51 68 52 62 Z',
    ),
  ),
];

List<CrestPart> _bolt() => [
  CrestPart(
    _p('M50 -2 L78 -2 L62 34 L86 34 L34 102 L46 58 L16 58 Z'),
    light: _p(
      'M50 -2 L78 -2 L74 6 L54 6 L26 53 L16 58 Z '
      'M86 34 L62 34 L60 39 L78 39 Z',
    ),
    shade: _p('M86 34 L34 102 L46 58 L16 58 L26 53 L53 53 L44 82 L78 39 Z'),
  ),
];

List<CrestPart> _moon() => [
  CrestPart(
    _cut(_circle(46, 50, 47), _circle(65, 40, 37)),
    shade: _cut(_circle(46, 50, 60), _circle(41, 44, 46)),
    light: _cut(_circle(46, 50, 47), _circle(50, 54, 46)),
    ink: _union([
      _circle(20, 58, 4.5),
      _circle(34, 77, 6),
      _circle(16, 42, 2.6),
    ]),
  ),
  CrestPart(
    _p('M69 14 L74 32 L92 38 L74 44 L69 62 L64 44 L46 38 L64 32 Z'),
    shade: _p('M69 14 L74 32 L92 38 L69 38 Z M69 62 L64 44 L46 38 L69 38 Z'),
  ),
];

List<CrestPart> _fist() {
  Path finger(double x, double top, double bottom) => Path()
    ..addRRect(
      RRect.fromLTRBR(x, top, x + 18.5, bottom, const Radius.circular(8)),
    );
  return [
    CrestPart(
      _p('M27 60 L75 60 L70 84 L32 84 Z'),
      shade: _p('M54 60 L80 60 L75 90 L54 90 Z'),
    ),
    CrestPart(
      _p('M12 36 L88 36 L88 56 C88 68 78 74 68 74 L30 74 C18 72 12 62 12 50 Z'),
      shade: _p('M12 60 L88 50 L88 80 L12 80 Z'),
    ),
    for (final (i, top) in const [6.0, 0.0, 2.0, 8.0].indexed)
      CrestPart(
        finger(12.0 + i * 19, top, 46),
        shade: Path()..addRect(Rect.fromLTRB(12 + i * 19, 32, 32 + i * 19, 50)),
        light: Path()
          ..addOval(Rect.fromLTRB(15 + i * 19, top + 3, 27 + i * 19, top + 13)),
      ),
    // Polegar por cima dos dedos.
    CrestPart(
      _p(
        'M10 44 C10 38 16 36 22 38 L54 42 C64 43 66 56 56 58 L40 58 '
        'C38 66 32 70 26 70 C16 68 10 58 10 44 Z',
      ),
      light: _p('M10 44 C10 38 16 36 22 38 L54 42 L56 46 L22 43 Z'),
    ),
    CrestPart(
      _p('M23 80 L77 80 L80 101 L20 101 Z'),
      shade: _p('M23 92 L90 92 L90 104 L10 104 Z'),
      ink: _p('M50 84 L55 90.5 L50 97 L45 90.5 Z'),
    ),
  ];
}

List<CrestPart> _wing() {
  // Uma pena, da raiz até a ponta, deitada no eixo x.
  Path feather(double x, double y, double angle, double length, double width) {
    final w = width / 2;
    final shape = Path()
      ..moveTo(0, -w * 0.7)
      ..cubicTo(length * 0.4, -w * 1.3, length * 0.8, -w, length, w * 0.5)
      ..cubicTo(length * 0.8, w * 1.2, length * 0.4, w * 1.2, 0, w * 0.7)
      ..close();
    return shape.transform(
      (Matrix4.translationValues(
        x,
        y,
        0,
      )..rotateZ(angle * math.pi / 180)).storage,
    );
  }

  CrestPart plume(double x, double y, double angle, double length, double w) {
    final body = feather(x, y, angle, length, w);
    return CrestPart(
      body,
      shade: body.shift(
        Offset(
              -math.sin(angle * math.pi / 180),
              math.cos(angle * math.pi / 180),
            ) *
            w *
            0.45,
      ),
    );
  }

  return [
    plume(18, 66, 62, 34, 17),
    plume(24, 58, 46, 49, 18),
    plume(28, 50, 30, 62, 18),
    plume(32, 42, 14, 68, 18),
    plume(34, 33, -3, 68, 18),
    plume(32, 24, -21, 70, 18),
    plume(14, 58, 48, 34, 16),
    plume(18, 48, 28, 40, 16),
    plume(20, 37, 8, 42, 16),
    CrestPart(
      _p(
        'M6 74 C-2 56 0 34 12 22 C22 12 40 10 58 2 C52 18 42 28 32 32 '
        'C22 38 20 48 22 58 C18 68 12 74 6 74 Z',
      ),
      light: _p(
        'M6 74 C-2 56 0 34 12 22 C22 12 40 10 58 2 C40 16 22 18 14 30 '
        'C6 42 5 58 6 74 Z',
      ),
    ),
  ];
}

List<CrestPart> _eye() => [
  // Raios de cima e gota de baixo.
  CrestPart(
    _p(
      'M50 -2 L58 34 L42 34 Z M20 8 L40 34 L26 42 Z M80 8 L60 34 L74 42 Z '
      'M50 102 L41 72 L59 72 Z',
    ),
    shade: _p(
      'M50 -2 L58 34 L50 34 Z M80 8 L60 34 L74 42 Z M50 102 L50 72 L59 72 Z',
    ),
  ),
  CrestPart(
    _p('M-1 54 C20 20 80 20 101 54 C80 88 20 88 -1 54 Z'),
    light: _p('M-1 54 C20 20 80 20 101 54 C80 30 20 30 -1 54 Z'),
    shade: _p('M-1 54 C20 88 80 88 101 54 C80 78 20 78 -1 54 Z'),
    ink: _p('M12 54 C28 31 72 31 88 54 C72 77 28 77 12 54 Z'),
  ),
  CrestPart(
    _circle(50, 54, 18),
    shade: _circle(56, 61, 17),
    ink: _p('M50 37 C57 48 57 60 50 71 C43 60 43 48 50 37 Z'),
  ),
];

List<CrestPart> _mountain() => [
  for (final part in [
    CrestPart(
      _p('M58 94 L79 38 L104 94 Z'),
      shade: _p('M79 38 L104 94 L82 94 L84 70 Z'),
    ),
    CrestPart(
      _p('M-4 94 L20 46 L46 94 Z'),
      shade: _p('M20 46 L46 94 L26 94 L28 72 Z'),
    ),
    CrestPart(
      _p('M8 97 L49 2 L92 97 Z'),
      shade: _p('M49 2 L92 97 L54 97 L62 74 L52 54 Z'),
      light: _p('M8 97 L34 37 L40 55 L30 76 L22 97 Z'),
    ),
    // Neve no pico.
    CrestPart(
      _p('M49 2 L69 46 L62 43 L58 56 L50 44 L42 55 L37 42 L30 46 Z'),
      shade: _p('M49 2 L69 46 L62 43 L58 56 L52 46 L54 28 Z'),
      light: _p('M49 2 L30 46 L37 42 L42 55 L50 44 L54 28 Z'),
    ),
  ])
    part.moved(_turn(0, scale: 0.93, y: 1)),
];

/// Pinheiro antigo: três copas, uma sobre a outra, e as raízes à mostra.
List<CrestPart> _tree() => [
  CrestPart(
    _p(
      'M42 70 L58 70 L60 85 L82 93 L66 95 L70 101 L56 97 L50 102 L44 97 '
      'L30 101 L34 95 L18 93 L40 85 Z',
    ),
    shade: _rightHalf,
  ),
  for (final (tier, shade) in const [
    (
      'M50 34 L70 56 L92 77 L79 77 L74 85 L64 79 L50 88 L36 79 L26 85 L21 77 '
          'L8 77 L30 56 Z',
      'M50 34 L70 56 L92 77 L79 77 L74 85 L64 79 L50 88 L56 70 Z',
    ),
    (
      'M50 16 L68 38 L84 55 L73 55 L68 62 L60 57 L50 65 L40 57 L32 62 L27 55 '
          'L16 55 L32 38 Z',
      'M50 16 L68 38 L84 55 L73 55 L68 62 L60 57 L50 65 L55 48 Z',
    ),
    (
      'M50 -3 L63 18 L76 33 L66 33 L61 39 L50 43 L39 39 L34 33 L24 33 L37 18 Z',
      'M50 -3 L63 18 L76 33 L66 33 L61 39 L50 43 L54 28 Z',
    ),
  ])
    CrestPart(_p(tier), shade: _p(shade)),
];
