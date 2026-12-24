import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/exercise.dart';

/// Ilustração do movimento: a pessoa em contorno branco e, por cima, as
/// articulações que a câmera mede, na cor [color].
///
/// O desenho é vetorial, em 4:3, e serve do cartão à tela cheia. Se o espaço
/// tiver outra proporção, ele se ajusta por dentro, sem cortar.
class ExerciseFigure extends StatelessWidget {
  const ExerciseFigure(
    this.exercise, {
    super.key,
    required this.color,
    this.size = 132,
  });

  final Exercise exercise;
  final Color color;

  /// Largura; a altura é três quartos dela.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(size, size * 0.75),
      painter: _FigurePainter(exercise, color),
    ),
  );
}

class _FigurePainter extends CustomPainter {
  const _FigurePainter(this.exercise, this.color);

  final Exercise exercise;
  final Color color;

  static const _grid = Size(400, 300);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final fit = math.min(size.width / _grid.width, size.height / _grid.height);
    // O traço cresce mais devagar que o desenho: não some no cartão nem pesa
    // na tela cheia.
    final stroke = (0.85 + _grid.width * fit * 0.0029) / fit;
    final scene = switch (exercise) {
      Exercise.pushUp => _pushUp,
      Exercise.sitUp => _sitUp,
      Exercise.squat => _squat,
    };

    canvas
      ..save()
      ..translate(
        (size.width - _grid.width * fit) / 2,
        (size.height - _grid.height * fit) / 2,
      )
      ..scale(fit);
    _paintFloor(canvas, scene.floor, stroke);

    canvas
      ..save()
      ..translate(scene.origin.dx, scene.origin.dy)
      ..scale(scene.scale);
    for (final piece in scene.pieces) {
      _paintPiece(canvas, piece, stroke / scene.scale);
    }
    canvas.restore();

    final radius = math.max(7.2, 2.7 / fit);
    for (final chain in scene.joints) {
      _paintJoints(
        canvas,
        [for (final joint in chain) joint * scene.scale + scene.origin],
        stroke,
        radius,
      );
    }
    canvas.restore();
  }

  /// A linha do chão se apaga nas pontas, para não bater na borda do cartão.
  void _paintFloor(Canvas canvas, double y, double stroke) {
    final line = AppColors.text.withValues(alpha: 0.45);
    final clear = AppColors.text.withValues(alpha: 0);
    canvas.drawLine(
      Offset(0, y),
      Offset(_grid.width, y),
      Paint()
        ..strokeWidth = stroke
        ..shader = LinearGradient(
          colors: [clear, line, line, clear],
          stops: const [0, 0.12, 0.88, 1],
        ).createShader(Offset.zero & _grid),
    );
  }

  void _paintPiece(Canvas canvas, _Piece piece, double stroke) {
    if (piece.ink case final ink?) {
      // Opaco, para esconder o que fica atrás.
      final tint = ink.tint * (piece.far ? 0.55 : 1);
      canvas.drawPath(
        piece.path,
        Paint()..color = Color.lerp(AppColors.ink, color, tint)!,
      );
    }
    if (!piece.outline) return;
    final alpha = switch (piece) {
      _Piece(far: true, detail: true) => 0.4,
      _Piece(far: true) => 0.6,
      _Piece(detail: true) => 0.8,
      _ => 1.0,
    };
    canvas.drawPath(
      piece.path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * (piece.detail ? 0.75 : 1)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.text.withValues(alpha: alpha),
    );
  }

  void _paintJoints(
    Canvas canvas,
    List<Offset> chain,
    double stroke,
    double radius,
  ) {
    canvas.drawPath(
      Path()..addPolygon(chain, false),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 1.9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    for (final joint in chain) {
      canvas
        ..drawCircle(joint, radius + stroke / 2, Paint()..color = AppColors.ink)
        ..drawCircle(joint, radius - stroke / 2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_FigurePainter old) =>
      old.exercise != exercise || old.color != color;
}

/// O quanto cada parte puxa da cor do modo.
enum _Ink {
  skin(0.13),
  shoe(0.17),
  shirt(0.21),
  shorts(0.33),
  hair(0.46);

  const _Ink(this.tint);

  final double tint;
}

class _Scene {
  const _Scene({
    required this.scale,
    required this.origin,
    required this.floor,
    required this.joints,
    required this.pieces,
  });

  /// Leva as medidas do corpo para a grade de 400 por 300.
  final double scale;
  final Offset origin;

  /// Altura do chão, já na grade.
  final double floor;

  /// Articulações medidas, em sequência, nas medidas do corpo.
  final List<List<Offset>> joints;

  /// De trás para a frente: cada uma cobre as anteriores.
  final List<_Piece> pieces;
}

class _Piece {
  const _Piece(
    this.path, {
    this.ink,
    this.outline = true,
    this.detail = false,
    this.far = false,
  });

  final Path path;

  /// Preenchimento; nulo quando é só traço.
  final _Ink? ink;
  final bool outline;

  /// Dobra ou costura: traço mais leve.
  final bool detail;

  /// Do outro lado do corpo: mais apagado, para dar profundidade.
  final bool far;
}

_Piece _shape(
  _Ink ink,
  String points, {
  bool outline = true,
  bool far = false,
  bool mirrored = false,
}) => _Piece(
  _curve(points, mirrored: mirrored),
  ink: ink,
  outline: outline,
  far: far,
);

_Piece _line(String points, {bool mirrored = false}) =>
    _Piece(_curve(points, mirrored: mirrored));

_Piece _detail(String points, {bool far = false, bool mirrored = false}) =>
    _Piece(_curve(points, mirrored: mirrored), detail: true, far: far);

/// Curva suave pelos pontos "x,y". Um "!" no ponto faz quina e um "z" no fim
/// fecha a curva. [mirrored] repete o traço do outro lado do eixo vertical.
Path _curve(String points, {bool mirrored = false}) {
  final tokens = points.split(' ');
  final closed = tokens.last == 'z';
  if (closed) tokens.removeLast();
  final corner = [for (final token in tokens) token.endsWith('!')];
  final at = [
    for (final token in tokens)
      if (token.replaceAll('!', '').split(',') case [final x, final y])
        Offset(double.parse(x), double.parse(y)),
  ];
  final count = at.length;

  /// Direção da curva no ponto; nula nas quinas e nas pontas soltas.
  Offset? tangent(int i) {
    if (corner[i] || (!closed && (i == 0 || i == count - 1))) return null;
    final before = at[i] - at[(i - 1 + count) % count];
    final after = at[(i + 1) % count] - at[i];
    // O trecho mais curto pesa mais, para a curva não passar do ponto.
    return _unit(
      _unit(before) * after.distance + _unit(after) * before.distance,
    );
  }

  final path = Path()..moveTo(at.first.dx, at.first.dy);
  for (var i = 0; i < (closed ? count : count - 1); i++) {
    final next = (i + 1) % count;
    final from = at[i];
    final to = at[next];
    final chord = _unit(to - from);
    final leaving = tangent(i);
    final arriving = tangent(next);
    if (leaving == null && arriving == null) {
      path.lineTo(to.dx, to.dy);
      continue;
    }
    // Na quina, a ponta espelha a outra: o trecho vira um arco.
    final reach = (to - from).distance / 3;
    final a = from + (leaving ?? _reflect(arriving!, chord)) * reach;
    final b = to - (arriving ?? _reflect(leaving!, chord)) * reach;
    path.cubicTo(a.dx, a.dy, b.dx, b.dy, to.dx, to.dy);
  }
  if (closed) path.close();
  if (!mirrored) return path;
  final flip = Matrix4.diagonal3Values(-1, 1, 1).storage;
  return Path.from(path)..addPath(path, Offset.zero, matrix4: flip);
}

Offset _unit(Offset v) => v.distance == 0 ? v : v / v.distance;

Offset _reflect(Offset v, Offset axis) =>
    axis * (2 * (v.dx * axis.dx + v.dy * axis.dy)) - v;

/// Flexão de frente, no meio da descida. O eixo do corpo é o x zero.
final _pushUp = _Scene(
  scale: 1.22,
  origin: const Offset(200, -52),
  floor: 244,
  joints: const [
    [Offset(67, 146), Offset(112, 188), Offset(105, 250)],
    [Offset(-67, 146), Offset(-112, 188), Offset(-105, 250)],
  ],
  pieces: [
    // Pernas, ao fundo.
    _shape(
      _Ink.skin,
      '7,200! 6,212 8.5,222 8,234! 20,234! 21.5,222 25.5,212 26,200! z',
      far: true,
      mirrored: true,
    ),
    _shape(
      _Ink.shoe,
      '5.5,244! 4.5,238 8,231 14,229 20,231 23.5,238 22.5,244! z',
      far: true,
      mirrored: true,
    ),
    _detail('5,240.5 14,238.5 23,240.5', far: true, mirrored: true),
    _detail('10.5,235 14,234 17.5,235', far: true, mirrored: true),
    _shape(
      _Ink.shorts,
      '-31,184! -34,196 -30,209! -18,212 -4,209! 0,202! 4,209! 18,212 '
      '30,209! 34,196 31,184! z',
      far: true,
    ),
    // Tronco.
    _shape(
      _Ink.shirt,
      '0,114! 20,120 32,126 50,130 74,146 62,174! 53,186 38,194 20,198 '
      '0,199 -20,198 -38,194 -53,186 -62,174! -74,146 -50,130 -32,126 '
      '-20,120 z',
    ),
    _detail('37,185 28,190 16,190', mirrored: true),
    // Braços e mãos.
    _shape(
      _Ink.skin,
      '100,150! 107,157! 117,168 124,182 125,196 120,218 114,238 '
      '112.5,248! 97,248! 96.5,238 95,222 95.5,210 97,201! 89,193 80,184! '
      'z',
      outline: false,
      mirrored: true,
    ),
    _line(
      '106,156 117,168 124,182 125,196 120,218 114,236 112.5,243',
      mirrored: true,
    ),
    _line(
      '80,185 89,193 97,201! 95.5,210 95,222 96.5,236 96.3,243',
      mirrored: true,
    ),
    _detail('97,201 102,199 105,195', mirrored: true),
    _shape(
      _Ink.skin,
      '112.5,243 113.5,248 120.7,256.6 124,265 125,271 123,274 119.5,273 '
      '117,269 114.3,263.5! 115.6,270 115.8,275 113,281 109.6,279 '
      '107.7,274 106.6,264.5! 106.6,272 105.3,280.5 102,283 99,280.4 '
      '98.2,275 98.7,264.5! 97.6,272 95.4,277.5 92,279 89.4,276 89.5,270 '
      '90.8,263.5! 87,266.5 82.7,267.7 79,266 79,262 84,257.5 91.4,252.2 '
      '95.5,248 96.3,243 z',
      outline: false,
      mirrored: true,
    ),
    _line(
      '112.5,243 113.5,248 120.7,256.6 124,265 125,271 123,274 119.5,273 '
      '117,269 114.3,263.5! 115.6,270 115.8,275 113,281 109.6,279 '
      '107.7,274 106.6,264.5! 106.6,272 105.3,280.5 102,283 99,280.4 '
      '98.2,275 98.7,264.5! 97.6,272 95.4,277.5 92,279 89.4,276 89.5,270 '
      '90.8,263.5! 87,266.5 82.7,267.7 79,266 79,262 84,257.5 91.4,252.2 '
      '95.5,248 96.3,243',
      mirrored: true,
    ),
    // Mangas.
    _shape(
      _Ink.shirt,
      '44,128! 62,127.5 76,129.5 89,136 100,146 108,157! 97,175 80,187! '
      '71,180 62,174! 50,165 z',
      outline: false,
      mirrored: true,
    ),
    _line(
      '44,128.5 62,127.5 76,129.5 89,136 100,146 108,157! 97,175 80,187! '
      '71,180 62,174! 64,164 70,156',
      mirrored: true,
    ),
    _detail('104,156 92,171 78,182', mirrored: true),
    // Pescoço e gola.
    _shape(
      _Ink.skin,
      '-21,118! 21,118! 22,134 0,154 -22,134 z',
      outline: false,
    ),
    _line('-21,120 -17,140 0,152 17,140 21,120'),
    _detail('-25,122 -20,145 0,157 20,145 25,122'),
    // Cabeça.
    _shape(
      _Ink.skin,
      '0,143 -12,137 -21,122 -24,102 -20,86 0,78 20,86 24,102 21,122 '
      '12,137 z',
    ),
    _shape(_Ink.skin, '23,99! 28,96 30,102 27,113 23,117! z', mirrored: true),
    _shape(
      _Ink.hair,
      '-24,106! -28,92 -25,78! -20,70 -10,65! 4,61 17,66 22,73! 28,80 '
      '28,92 24,106! 20,98 19,89! 14,93 6,93! 9,90 9,87! 2,94 -9,93 '
      '-14,88! -18,96 -21,106 z',
    ),
    _detail('-10,65 -2,68 4,74'),
    _detail('22,73 14,74 9,78'),
  ],
);

/// Abdominal de perfil, com o tronco subindo.
final _sitUp = _Scene(
  scale: 1.32,
  origin: const Offset(-32, -92),
  floor: 275,
  joints: const [
    [Offset(82, 174), Offset(148, 250), Offset(212, 189)],
  ],
  pieces: [
    // Braço e perna do outro lado.
    _shape(
      _Ink.skin,
      '162,159 156,169 144,165 128,153 116,143 107,139 98,134! 94,133 '
      '93.5,129! 90,127 91,123! 89,119 92,117! 92,112 97,112 104,116 '
      '114,124 128,131 143,139 158,149 z',
      far: true,
    ),
    _shape(
      _Ink.skin,
      '200,190 222,171 235,171 245,181 256,204 269,230 279,252! 262,256! '
      '244,240 226,215 z',
      far: true,
    ),
    _shape(
      _Ink.shoe,
      '261,248! 259,256 255,264 255,272! 314,272! 315,267 309,262 298,259 '
      '287,254 280,246! 270,250 261,248! z',
      far: true,
    ),
    _shape(
      _Ink.shoe,
      '254.5,271.5! 254,277! 307,277! 314,276 317,271.5! z',
      far: true,
    ),
    // Pescoço.
    _shape(
      _Ink.skin,
      '62,164! 72,152 76,136! 104,140! 114,152 112,168! z',
      outline: false,
    ),
    _line('67,157 73,149 76,136'),
    // Perna.
    _shape(
      _Ink.skin,
      '168,208 192,183 206,173 219,173 229,183 240,206 253,232 263,252! '
      '246,257! 236,249 224,236 216,220 214,205! 200,223 186,236 z',
    ),
    _detail('214,205 211,199 205,196'),
    _detail('215,179 222,184 224,191'),
    // Tênis.
    _shape(
      _Ink.shoe,
      '245,249! 243,257 239,265 239,273! 298,273! 299,268 293,263 282,260 '
      '271,255 264,247! 254,251 245,249! z',
    ),
    _shape(_Ink.shoe, '238.5,272.5! 238,278! 291,278! 298,277 301,272.5! z'),
    _detail('271,255 267,260'),
    _detail('277,258 273,263'),
    _detail('240,263 249,265 251,272'),
    // Calção.
    _shape(
      _Ink.shorts,
      '130,226! 148,214 166,201 181,190! 197,203 206,220! 192,237 176,255 '
      '160,270 144,277 126,277 112,266 z',
    ),
    _detail('177,194 192,206 201,223'),
    _detail('152,217 154,228 148,238'),
    // Camiseta.
    _shape(
      _Ink.shirt,
      '67,155! 57,170 57,198 71,226 90,250 111,270! 130,262 145,243 '
      '151,224! 138,208 128,190 119,174 106,160! 88,165 67,155! z',
    ),
    _detail('64,159 84,170 105,164'),
    _detail('146,222 134,226 128,234'),
    _detail('137,212 126,214 120,220'),
    _detail('80,232 90,232 97,238'),
    // Cabeça.
    _shape(
      _Ink.skin,
      '97.7,107! 102.7,110.3 106.1,112.9 106.9,116.6 112.7,118.8 '
      '116.7,120.5 116.5,123 113.8,125.2! 116.4,126.6 116,129.2! '
      '118.1,130.2 117.3,133.7 119.8,136.2 117.9,140.3 110,141.8 '
      '101,139.7 94,134.1 89.2,121.7 z',
    ),
    _shape(
      _Ink.hair,
      '98.9,108! 99.4,104.1 98.7,99.3 95.2,97.4! 92.6,96 87.7,96.7! '
      '80.4,98.3 72.5,104.5 68.1,112.5 67.2,122.5 71.3,131.7 78.7,138.9 '
      '86.4,144.7! 90.6,140.9 90.5,135.1 87.4,126.4! 91.9,122.4 '
      '98.5,129.5! 98.1,123.8 94.7,118.3! 95.9,116.4 98,113.3! 98.1,111.5 '
      '98.9,108! z',
    ),
    _detail('95.2,97.4! 91.4,102.7 85.7,106.8'),
    _detail('98,113.3 94.8,111.8 93.2,109.2'),
    _detail('78.2,128.6 76.8,123.6 77.6,118.3'),
    // Braço, com a mão junto à cabeça.
    _shape(
      _Ink.skin,
      '84,161 108,157 130,154 145,157 148,166 137,173 114,180 92,186 z',
      outline: false,
    ),
    _line('116,180 128,177 137,173 146,167'),
    _shape(
      _Ink.skin,
      '150,163 144,173 132,169 116,157 104,147 95,143 86,138! 82,137 '
      '81.5,133! 78,131 79,127! 77,123 80,121! 80,116 85,116 92,120 '
      '102,128 116,135 131,143 146,153 z',
    ),
    _detail('80,121 88,124 94,130'),
    _detail('79,127 87,130 92,135'),
    _detail('81.5,133 87,135 91,139'),
    // Manga.
    _shape(
      _Ink.shirt,
      '66,176 73,163 84,158 100,156 114,154! 121,166 119,180! 104,185 '
      '90,190 74,188 z',
      outline: false,
    ),
    _line(
      '72,163 80,159 98,156 114,154! 121,166 119,180! 106,184 92,190 '
      '80,190 71,185',
    ),
    _detail('110,157 117,167 115,179'),
  ],
);

/// Agachamento de perfil, com as coxas quase na horizontal.
final _squat = _Scene(
  scale: 1,
  origin: const Offset(-38, 4),
  floor: 284,
  joints: const [
    [Offset(146, 171), Offset(230, 184), Offset(190, 262)],
  ],
  pieces: [
    // Braço e perna do outro lado.
    _shape(
      _Ink.skin,
      '214,84 250,80 285,74 320,72 346,68 362,70 362,75 345,79 322,82 '
      '290,92 250,98 z',
      far: true,
    ),
    _shape(
      _Ink.skin,
      '204,157 236,157 256,163 267,173 270,185 265,200 254,223 241,243 '
      '232,255! 206,255! 207,239 211,219 223,202! 212,204 200,201 z',
      far: true,
    ),
    _shape(
      _Ink.shoe,
      '205,250! 203,258 199,266 199,274! 258,274! 259,269 253,264 242,261 '
      '231,256 224,248! 214,252 205,250! z',
      far: true,
    ),
    _shape(
      _Ink.shoe,
      '198.5,273.5! 198,279! 251,279! 258,278 261,273.5! z',
      far: true,
    ),
    // Pescoço.
    _shape(_Ink.skin, '190,76! 199,62 203,48! 226,56! 223,68 226,84! z'),
    // Perna.
    _shape(
      _Ink.skin,
      '180,158 212,158 232,164 243,174 246,186 241,201 230,224 217,244 '
      '208,256! 182,256! 183,240 187,220 199,203! 188,205 176,202 z',
    ),
    _detail('199,203 208,201 214,196'),
    _detail('237,172 241,180 239,189'),
    // Tênis.
    _shape(
      _Ink.shoe,
      '181,251! 179,259 175,267 175,275! 234,275! 235,270 229,265 218,262 '
      '207,257 200,249! 190,253 181,251! z',
    ),
    _shape(_Ink.shoe, '174.5,274.5! 174,280! 227,280! 234,279 237,274.5! z'),
    _detail('207,257 203,262'),
    _detail('213,260 209,265'),
    _detail('176,265 185,267 187,274'),
    // Calção.
    _shape(
      _Ink.shorts,
      '140,148! 172,150 192,153 216,159! 215,182 208,205! 185,207 160,207 '
      '138,204 122,191 118,172 124,154 z',
    ),
    _detail('211,163 209,182 203,201'),
    _detail('186,157 176,166 162,171'),
    // Camiseta.
    _shape(
      _Ink.shirt,
      '196,66! 180,74 162,92 144,116 130,138 121,160! 140,170 160,171 '
      '176,163! 184,146 201,128 218,113 227,96 226,78! 211,79 196,66! z',
    ),
    _detail('193.5,69 208,84 225,83'),
    _detail('172,157 160,152 148,154'),
    _detail('139,132 148,134 154,140'),
    _detail('198,114 203,120 210,121'),
    // Cabeça.
    _shape(
      _Ink.skin,
      '232.6,30.4! 234.5,36.1 235.6,40.2 234,43.6 237.2,48.9 239.3,52.7 '
      '237.6,54.5 234.1,54.7! 235.3,57.3 233.4,59.1! 234.4,61.2 '
      '231.7,63.4 232,67 228.1,69.1 220.9,65.3 215.1,58.2 213,49.4 '
      '216.9,36.8 z',
    ),
    _shape(
      _Ink.hair,
      '233,31.9! 235.8,29.2 238.2,24.9 236.6,21.2! 235.4,18.6 231.1,16.1! '
      '224.4,12.9 214.4,12.9 205.9,16.5 199.1,23.8 196.6,33.6 198,43.8 '
      '200.6,53.1! 206.1,52.7 209.7,48.1 212.6,39.3! 218.7,39 219.4,48.6! '
      '222.7,43.9 223.3,37.4! 225.4,36.6 229.1,35.5! 230.2,34.1 233,31.9! '
      'z',
    ),
    _shape(
      _Ink.skin,
      '212.9,40.9 215.6,39.1 217.8,41.9 216.8,46.8 213.9,51 211.6,48.3 z',
    ),
    _detail('236.6,21.2! 230.4,23.1 223.4,22.9'),
    _detail('229.1,35.5 227.4,32.3 227.7,29.3'),
    _detail('203.9,35.4 206,30.6 209.9,27'),
    // Braço à frente.
    _shape(
      _Ink.skin,
      '215,76 244,78 266,81 292,78 318,77 332,74 352,73 366,76 367,80 '
      '350,83 338,86 331,92 323,92 321,86 296,93 270,101 246,104 222,104 '
      'z',
    ),
    _detail('366,78 354,78 344,80'),
    // Manga.
    _shape(
      _Ink.shirt,
      '190,86 198,74 214,71 232,74 246,75! 250,90 247,106! 228,107 '
      '208,108 194,100 z',
      outline: false,
    ),
    _line(
      '196,78 204,72 216,71 232,74 246,75! 250,90 247,106! 230,107 '
      '212,109 201,106 193,98',
    ),
    _detail('243,79 246,90 243,103'),
  ],
);
