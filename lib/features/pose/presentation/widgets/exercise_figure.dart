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
    this.depth,
  });

  final Exercise exercise;
  final Color color;

  /// Largura; a altura é três quartos dela.
  final double size;

  /// Quanto da repetição: 0 na posição inicial e 1 nela completa, com o
  /// enquadramento parado para o movimento inteiro caber. Nulo mostra a pose de
  /// retrato, que ocupa todo o espaço.
  final double? depth;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(size, size * 0.75),
      painter: _FigurePainter(exercise, color, depth?.clamp(0.0, 1.0)),
    ),
  );
}

/// A mesma figura repetindo o movimento, com um respiro na posição inicial.
/// Fica parada nela para quem desligou as animações do aparelho.
class MovingExerciseFigure extends StatefulWidget {
  const MovingExerciseFigure(this.exercise, {super.key, required this.color});

  final Exercise exercise;
  final Color color;

  /// Uma repetição e o respiro.
  static const cycle = Duration(milliseconds: 2600);

  @override
  State<MovingExerciseFigure> createState() => _MovingExerciseFigureState();
}

class _MovingExerciseFigureState extends State<MovingExerciseFigure>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: MovingExerciseFigure.cycle,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.value = 0;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void didUpdateWidget(MovingExerciseFigure old) {
    super.didUpdateWidget(old);
    // O novo exercício começa da posição inicial.
    if (old.exercise == widget.exercise) return;
    final moving = _loop.isAnimating;
    _loop.value = 0;
    if (moving) _loop.repeat();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _loop,
      builder: (_, _) {
        final move = ((_loop.value - 0.15) / 0.75).clamp(0.0, 1.0);
        return ExerciseFigure(
          widget.exercise,
          color: widget.color,
          depth: (1 - math.cos(move * 2 * math.pi)) / 2,
        );
      },
    ),
  );
}

class _FigurePainter extends CustomPainter {
  const _FigurePainter(this.exercise, this.color, this.depth);

  final Exercise exercise;
  final Color color;
  final double? depth;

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
    final depth = this.depth;
    final frame = depth == null ? scene.portrait : scene.motion;

    canvas
      ..save()
      ..translate(
        (size.width - _grid.width * fit) / 2,
        (size.height - _grid.height * fit) / 2,
      )
      ..scale(fit);
    _paintFloor(canvas, scene.floor * frame.scale + frame.origin.dy, stroke);

    canvas
      ..save()
      ..translate(frame.origin.dx, frame.origin.dy)
      ..scale(frame.scale);
    final pose = depth == null ? scene.rest : scene.pose(depth);
    for (final piece in scene.pieces) {
      final path = depth == null
          ? piece.restPath
          : piece.pathAt(scene, pose, depth);
      _paintPiece(canvas, piece, path, stroke / frame.scale);
    }
    canvas.restore();

    final radius = math.max(7.2, 2.7 / fit);
    for (final chain in scene.joints(pose)) {
      _paintJoints(
        canvas,
        [for (final joint in chain) joint * frame.scale + frame.origin],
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

  void _paintPiece(Canvas canvas, _Piece piece, Path path, double stroke) {
    if (piece.ink case final ink?) {
      // Opaco, para esconder o que fica atrás.
      final tint = ink.tint * (piece.far ? 0.55 : 1);
      canvas.drawPath(
        path,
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
      path,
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
      old.exercise != exercise || old.color != color || old.depth != depth;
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

/// Ossos que levam o desenho de uma pose a outra.
enum _Bone {
  trunk,
  neck,
  head,
  arm,
  forearm,
  hand,
  farArm,
  hips,
  knee,
  thigh,
  shin,
  farThigh,
  farShin,
}

/// De uma ponta à outra de cada osso.
typedef _Pose = Map<_Bone, (Offset, Offset)>;

/// Leva as medidas do corpo para a grade de 400 por 300.
typedef _Frame = ({double scale, Offset origin});

class _Scene {
  _Scene({
    required this.portrait,
    required this.motion,
    required this.floor,
    required this.restDepth,
    required this.otherDepth,
    required this.pose,
    required this.joints,
    required this.pieces,
  });

  /// Enquadramento da pose de retrato e o do movimento inteiro.
  final _Frame portrait;
  final _Frame motion;

  /// Altura do chão, nas medidas do corpo.
  final double floor;

  /// Profundidade em que as peças foram desenhadas e a da segunda pose delas.
  final double restDepth;
  final double otherDepth;

  /// Os ossos giram pelas articulações, então nenhum encolhe no caminho.
  final _Pose Function(double depth) pose;

  /// Articulações medidas, em sequência.
  final List<List<Offset>> Function(_Pose pose) joints;

  /// De trás para a frente: cada uma cobre as anteriores.
  final List<_Piece> pieces;

  late final _Pose rest = pose(restDepth);
  late final _Pose other = pose(otherDepth);
}

class _Piece {
  _Piece(
    String points, {
    this.ink,
    this.outline = true,
    this.detail = false,
    this.far = false,
    this.mirrored = false,
    this.on,
    this.to,
    String? other,
  }) : _rest = _Curve.parse(points),
       _other = other == null ? null : _Curve.parse(other).points;

  /// Preenchimento; nulo quando é só traço.
  final _Ink? ink;
  final bool outline;

  /// Dobra ou costura: traço mais leve.
  final bool detail;

  /// Do outro lado do corpo: mais apagado, para dar profundidade.
  final bool far;

  /// Repete a peça do outro lado do eixo vertical.
  final bool mirrored;

  /// Osso que carrega a peça, e o seguinte quando ela passa da articulação.
  /// Sem osso, a peça não se mexe.
  final _Bone? on;
  final _Bone? to;

  final _Curve _rest;

  /// Os mesmos pontos, redesenhados para a outra ponta do movimento.
  final List<Offset>? _other;

  late final Path restPath = _path(_rest.points);

  /// Quanto cada ponto segue o segundo osso, de 0 a 1.
  List<double>? _weights;

  Path _path(List<Offset> points) => _rest.path(points, mirrored: mirrored);

  Path pathAt(_Scene scene, _Pose pose, double depth) {
    final on = this.on;
    if (on == null) return restPath;
    final weights = _weights ??= [
      for (final point in _rest.points)
        if (to case final to?)
          _follow(scene.rest[on]!, scene.rest[to]!, point)
        else
          0,
    ];

    Offset carry(Offset point, _Pose from, int i) {
      final first = _carry(point, from[on]!, pose[on]!);
      if (weights[i] == 0) return first;
      final second = _carry(point, from[to]!, pose[to]!);
      return Offset.lerp(first, second, weights[i])!;
    }

    // Longe da pose de origem, a segunda pose corrige o contorno.
    final towards =
        ((depth - scene.restDepth) / (scene.otherDepth - scene.restDepth))
            .clamp(0.0, 1.0);
    final rest = _rest.points;
    return _path([
      for (var i = 0; i < rest.length; i++)
        if (_other case final other? when towards > 0)
          Offset.lerp(
            carry(rest[i], scene.rest, i),
            carry(other[i], scene.other, i),
            towards,
          )!
        else
          carry(rest[i], scene.rest, i),
    ]);
  }
}

/// Leva o ponto junto com o osso, de uma posição dele para outra.
Offset _carry(Offset point, (Offset, Offset) from, (Offset, Offset) to) {
  final before = _unit(from.$2 - from.$1);
  final after = _unit(to.$2 - to.$1);
  final stretch = (to.$2 - to.$1).distance / (from.$2 - from.$1).distance;
  final offset = point - from.$1;
  final along = (offset.dx * before.dx + offset.dy * before.dy) * stretch;
  final across = offset.dy * before.dx - offset.dx * before.dy;
  return to.$1 + after * along + Offset(-after.dy, after.dx) * across;
}

/// Perto da articulação, a passagem de um osso para o outro é gradual.
double _follow((Offset, Offset) first, (Offset, Offset) second, Offset point) {
  const reach = 14.0;
  bool same(Offset a, Offset b) => (a - b).distance < 0.05;
  final startsAtJoint = same(first.$1, second.$1) || same(first.$1, second.$2);
  final joint = startsAtJoint ? first.$1 : first.$2;
  final before = startsAtJoint ? first.$2 : first.$1;
  final after = same(second.$1, joint) ? second.$2 : second.$1;
  final axis = _unit(_unit(joint - before) + _unit(after - joint));
  final offset = point - joint;
  final t = (0.5 + (offset.dx * axis.dx + offset.dy * axis.dy) / (2 * reach))
      .clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

_Piece _shape(
  _Ink ink,
  String points, {
  bool outline = true,
  bool far = false,
  bool mirrored = false,
  _Bone? on,
  _Bone? to,
  String? other,
}) => _Piece(
  points,
  ink: ink,
  outline: outline,
  far: far,
  mirrored: mirrored,
  on: on,
  to: to,
  other: other,
);

_Piece _line(
  String points, {
  bool mirrored = false,
  _Bone? on,
  _Bone? to,
  String? other,
}) => _Piece(points, mirrored: mirrored, on: on, to: to, other: other);

_Piece _detail(
  String points, {
  bool far = false,
  bool mirrored = false,
  _Bone? on,
  _Bone? to,
  String? other,
}) => _Piece(
  points,
  detail: true,
  far: far,
  mirrored: mirrored,
  on: on,
  to: to,
  other: other,
);

/// Curva suave pelos pontos "x,y". Um "!" no ponto faz quina e um "z" no fim
/// fecha a curva.
class _Curve {
  const _Curve(this.points, this.corners, {required this.closed});

  factory _Curve.parse(String source) {
    final tokens = source.split(' ');
    final closed = tokens.last == 'z';
    if (closed) tokens.removeLast();
    return _Curve(
      [
        for (final token in tokens)
          if (token.replaceAll('!', '').split(',') case [final x, final y])
            Offset(double.parse(x), double.parse(y)),
      ],
      [for (final token in tokens) token.endsWith('!')],
      closed: closed,
    );
  }

  final List<Offset> points;
  final List<bool> corners;
  final bool closed;

  /// A curva por [at], que tem os mesmos pontos em outra posição.
  Path path(List<Offset> at, {required bool mirrored}) {
    final count = at.length;

    /// Direção da curva no ponto; nula nas quinas e nas pontas soltas.
    Offset? tangent(int i) {
      if (corners[i] || (!closed && (i == 0 || i == count - 1))) return null;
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
}

Offset _unit(Offset v) => v.distance == 0 ? v : v / v.distance;

Offset _reflect(Offset v, Offset axis) =>
    axis * (2 * (v.dx * axis.dx + v.dy * axis.dy)) - v;

/// Ponto a [length] de [from], com o ângulo em graus a partir da vertical.
Offset _reach(Offset from, double degrees, double length) {
  final angle = degrees * math.pi / 180;
  return from + Offset(math.sin(angle), -math.cos(angle)) * length;
}

double _mix(double a, double b, double t) => a + (b - a) * t;

/// Flexão de frente. O eixo do corpo é o x zero.
///
/// Mãos e pés não saem do lugar. O braço aponta para trás ao dobrar e, visto de
/// frente, parece mais curto embaixo; o antebraço guarda a medida.
final _pushUp = _Scene(
  portrait: (scale: 1, origin: const Offset(200, 0)),
  motion: (scale: 1, origin: const Offset(200, 0)),
  floor: 264,
  restDepth: 0.13,
  otherDepth: 1,
  pose: (depth) {
    // O retrato já tem os cotovelos começando a dobrar.
    final up = depth < 0.13;
    final t = up ? (depth - 0.13) / 0.13 : (depth - 0.13) / 0.87;
    final drop = up ? 8 * t : 54 * t;
    const wrist = Offset(104, 258);
    final shoulder = Offset(72, 122 + drop);
    final elbow = _reach(wrist, up ? 1.8 + 13 * t : 1.8 + 22 * t, 63);
    // Quanto mais perto dos pés, menos a parte desce.
    (Offset, Offset) sink(double share) =>
        (Offset(0, 100 + drop * share), Offset(0, 200 + drop * share));
    return {
      _Bone.trunk: (Offset(0, shoulder.dy), shoulder),
      _Bone.arm: (shoulder, elbow),
      _Bone.forearm: (elbow, wrist),
      _Bone.hand: (wrist, const Offset(104, 283)),
      _Bone.hips: sink(0.55),
      _Bone.knee: sink(0.28),
      _Bone.shin: sink(0.1),
    };
  },
  joints: (pose) {
    final (shoulder, elbow) = pose[_Bone.arm]!;
    final arm = [shoulder, elbow, pose[_Bone.forearm]!.$2];
    return [
      arm,
      [for (final joint in arm) Offset(-joint.dx, joint.dy)],
    ];
  },
  pieces: [
    // Pernas e quadril, em perspectiva: cada parte cobre a de trás.
    _shape(
      _Ink.shoe,
      '5,265! 4,257 7,250 15,247 23,250 26,257 25,265! z',
      far: true,
      mirrored: true,
    ),
    _detail('4.5,260 15,257.5 25.5,260', far: true, mirrored: true),
    _shape(
      _Ink.skin,
      '6,230! 8,241 9,251! 15,253 21,251! 24,241 28,230! z',
      far: true,
      mirrored: true,
      on: _Bone.shin,
    ),
    _shape(
      _Ink.skin,
      '2,208! 2,224 6,236 16,241 26,237 32,226 35,208! z',
      far: true,
      mirrored: true,
      on: _Bone.knee,
    ),
    _shape(
      _Ink.shorts,
      '-51,166! -48,187 -43,206 -36,221! -20,229 -3,222! 0,209! '
      '3,222! 20,229 36,221! 43,206 48,187 51,166! z',
      far: true,
      on: _Bone.hips,
    ),
    // Tronco.
    _shape(
      _Ink.shirt,
      '0,76! 20,83 38,95 58,101 82,120 62,147! 57,165 44,182 24,191 '
      '0,193.5 -24,191 -44,182 -57,165 -62,147! -82,120 -58,101 '
      '-38,95 -20,83 z',
      outline: false,
      on: _Bone.trunk,
    ),
    _line(
      '62,147! 57,165 44,182 24,191 0,193.5 -24,191 -44,182 -57,165 '
      '-62,147!',
      on: _Bone.trunk,
    ),
    _detail(
      '60,143 53,156 39,164 23,165 9,159',
      mirrored: true,
      on: _Bone.trunk,
    ),
    _detail('42,176 34,177 27,182', mirrored: true, on: _Bone.trunk),
    // Braços.
    _shape(
      _Ink.skin,
      '90,140! 105,156! 112,171 118,186 122,202 121,218 116,237 '
      '112,254! 96.5,254! 96,240 93,223 90,208 91,194! 85,182 76,169! '
      'z',
      outline: false,
      mirrored: true,
      on: _Bone.arm,
      to: _Bone.forearm,
    ),
    _line(
      '104,156 112,171 118,186 122,202 121,218 116,237 112,252',
      mirrored: true,
      on: _Bone.arm,
      to: _Bone.forearm,
    ),
    _line(
      '76,169 85,182 91,194! 90,208 93,223 96,240 96.5,252',
      mirrored: true,
      on: _Bone.arm,
      to: _Bone.forearm,
    ),
    _detail(
      '91,194 95,193 98,190',
      mirrored: true,
      on: _Bone.arm,
      to: _Bone.forearm,
    ),
    _detail(
      '112,206 111,217 107,228',
      mirrored: true,
      on: _Bone.arm,
      to: _Bone.forearm,
    ),
    // Mãos apoiadas.
    _shape(
      _Ink.skin,
      '112,252 114.5,258 121,263.5 129,268 133,273 130.5,277 '
      '125.5,276! 124.5,280.5 119,282 115,278.5! 112.5,283 '
      '106.5,283.5 103,279.5! 100,283 94.5,282.5 91.5,277! 85,279 '
      '79.5,276 81.5,270 89,264 95,258 96.5,252 z',
      outline: false,
      mirrored: true,
      on: _Bone.forearm,
      to: _Bone.hand,
    ),
    _line(
      '112,252 114.5,258 121,263.5 129,268 133,273 130.5,277 '
      '125.5,276! 124.5,280.5 119,282 115,278.5! 112.5,283 '
      '106.5,283.5 103,279.5! 100,283 94.5,282.5 91.5,277! 85,279 '
      '79.5,276 81.5,270 89,264 95,258 96.5,252',
      mirrored: true,
      on: _Bone.forearm,
      to: _Bone.hand,
    ),
    _detail('125.5,276 123,272.5 120,270', mirrored: true),
    _detail('115,278.5 114,274 112,271', mirrored: true),
    _detail('103,279.5 103.5,275 103,271', mirrored: true),
    // Mangas.
    _shape(
      _Ink.shirt,
      '52,100! 66,101 82,107 94,120 100,138 106,156! 93,167 75,171! '
      '68,160 62,147! 56,120 z',
      outline: false,
      mirrored: true,
      on: _Bone.trunk,
      to: _Bone.arm,
      other:
          '52,153! 64,154 76,157 88,161 100,167 111,174! 107,190 97,205! '
          '82,205 64,201! 56,176 z',
    ),
    _line(
      '20,83 36,94 52,99.5 66,101 82,107 94,120 100,138 106,156! '
      '93,167 75,171! 68,160 62,147! 61,138 64,130',
      mirrored: true,
      on: _Bone.trunk,
      to: _Bone.arm,
      other:
          '20,137 36,147.5 52,153 64,154 76,157 88,161 100,167 111,174! '
          '107,190 97,205! 82,204.5 64,201! 62,193 66,186',
    ),
    _detail('103,151 90,162 73,166', mirrored: true, on: _Bone.arm),
    // Pescoço e gola.
    _shape(
      _Ink.skin,
      '-21,75! 21,75! 22,91 0,111 -22,91 z',
      outline: false,
      on: _Bone.trunk,
    ),
    _line('-21,79 -17,97 0,108 17,97 21,79', on: _Bone.trunk),
    _detail('-24.5,87 -18,104 0,114 18,104 24.5,87', on: _Bone.trunk),
    // Cabeça.
    _shape(
      _Ink.skin,
      '0,100 -12,94 -21,79 -24,59 -20,43 0,35 20,43 24,59 21,79 12,94 '
      'z',
      on: _Bone.trunk,
    ),
    _shape(
      _Ink.skin,
      '23,56! 28,53 30,59 27,70 23,74! z',
      mirrored: true,
      on: _Bone.trunk,
    ),
    _shape(
      _Ink.hair,
      '-24,63! -28,49 -25,35! -20,27 -10,22! 4,18 17,23 22,30! 28,37 '
      '28,49 24,63! 20,55 19,46! 14,50 6,50! 9,47 9,44! 2,51 -9,50 '
      '-14,45! -18,53 -21,63 z',
      on: _Bone.trunk,
    ),
    _detail('-10,22 -2,25 4,31', on: _Bone.trunk),
    _detail('22,30 14,31 9,35', on: _Bone.trunk),
  ],
);

/// Abdominal de perfil: pés e quadril parados, o tronco sobe girando por ele.
final _sitUp = _Scene(
  portrait: (scale: 1.32, origin: const Offset(-32, -92)),
  motion: (scale: 1.1, origin: const Offset(33, -30.8)),
  floor: 278,
  restDepth: 1,
  otherDepth: 0,
  pose: (depth) {
    const hip = Offset(148, 250);
    final lying = 1 - depth;
    final lean = -49.5 * lying;
    // Deitada, a cabeça cai mais que o tronco, e as mãos vão junto.
    final nod = lean - 22 * lying;
    final shoulder = _reach(hip, lean - 41, 100.66);
    final nape = _reach(hip, lean - 39, 108.1);
    return {
      _Bone.trunk: (hip, shoulder),
      _Bone.thigh: (hip, const Offset(212, 189)),
      _Bone.neck: (hip, nape),
      _Bone.head: (nape, _reach(nape, nod + 18, 38)),
      _Bone.arm: (shoulder, _reach(nape, nod + 92, 70)),
    };
  },
  joints: (pose) {
    final (hip, shoulder) = pose[_Bone.trunk]!;
    return [
      [shoulder, hip, pose[_Bone.thigh]!.$2],
    ];
  },
  pieces: [
    // Braço e perna do outro lado.
    _shape(
      _Ink.skin,
      '159,162.5! 150,162 140,158.5 128,152 116,143 107,139 99,135 '
      '92,128 88,120 89,113 94,111 100,113 107,117 116,124 128,131 '
      '143,138 157,145 165,151.5 165.5,157 z',
      far: true,
      on: _Bone.head,
    ),
    _shape(
      _Ink.skin,
      '200,190 222,171 235,171 245,181 256,204 269,230 279,252! '
      '262,256! 244,240 226,215 z',
      far: true,
    ),
    _shape(
      _Ink.shoe,
      '261,248! 259,256 255,264 255,272! 314,272! 315,267 309,262 '
      '298,259 287,254 280,246! 270,250 261,248! z',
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
      on: _Bone.neck,
      to: _Bone.head,
    ),
    _line('67,157 73,149 76,136', on: _Bone.neck, to: _Bone.head),
    // Perna.
    _shape(
      _Ink.skin,
      '168,208 192,183 206,173 219,173 229,183 240,206 253,232 '
      '263,252! 246,257! 236,249 224,236 216,220 214,205! 200,223 '
      '186,236 z',
    ),
    _detail('214,205 211,199 205,196'),
    _detail('215,179 222,184 224,191'),
    // Tênis.
    _shape(
      _Ink.shoe,
      '245,249! 243,257 239,265 239,273! 298,273! 299,268 293,263 '
      '282,260 271,255 264,247! 254,251 245,249! z',
    ),
    _shape(_Ink.shoe, '238.5,272.5! 238,278! 291,278! 298,277 301,272.5! z'),
    _detail('271,255 267,260'),
    _detail('277,258 273,263'),
    _detail('240,263 249,265 251,272'),
    // Calção.
    _shape(
      _Ink.shorts,
      '130,226! 148,214 166,201 181,190! 197,203 206,220! 192,237 '
      '176,255 160,270 144,277 126,277 112,266 z',
      on: _Bone.trunk,
      to: _Bone.thigh,
      other:
          '130,230! 146,220 166,202 181,190! 197,203 206,220! 193,238 '
          '178,257 164,272 150,277.5 138,277 134,262 z',
    ),
    _detail('177,194 192,206 201,223'),
    _detail('152,217 154,228 148,238'),
    // Camiseta.
    _shape(
      _Ink.shirt,
      '67,155! 57,170 57,198 71,226 90,250 111,270! 130,262 145,243 '
      '151,224! 138,208 128,190 119,174 106,160! 88,165 67,155! z',
      on: _Bone.trunk,
      other:
          '24,254! 28,266 44,276 76,276.5 108,274 140,276! 148,266 '
          '146,248 136,230! 113,227 90,223 71,221 52,223! 40,240 24,254! '
          'z',
    ),
    _detail('64,159 84,170 105,164', on: _Bone.trunk),
    _detail(
      '146,222 134,226 128,234',
      on: _Bone.trunk,
      other: '125,233 121,244 123,253',
    ),
    _detail(
      '137,212 126,214 120,220',
      on: _Bone.trunk,
      other: '111,231 107,240 108,248',
    ),
    _detail(
      '80,232 90,232 97,238',
      on: _Bone.trunk,
      other: '88,262 97,261 104,265',
    ),
    // Cabeça.
    _shape(
      _Ink.skin,
      '97.7,107! 102.7,110.3 106.1,112.9 106.9,116.6 112.7,118.8 '
      '116.7,120.5 116.5,123 113.8,125.2! 116.4,126.6 116,129.2! '
      '118.1,130.2 117.3,133.7 119.8,136.2 117.9,140.3 110,141.8 '
      '101,139.7 94,134.1 89.2,121.7 z',
      on: _Bone.head,
    ),
    _shape(
      _Ink.hair,
      '98.9,108! 99.4,104.1 98.7,99.3 95.2,97.4! 92.6,96 87.7,96.7! '
      '80.4,98.3 72.5,104.5 68.1,112.5 67.2,122.5 71.3,131.7 '
      '78.7,138.9 86.4,144.7! 90.6,140.9 90.5,135.1 87.4,126.4! '
      '91.9,122.4 98.5,129.5! 98.1,123.8 94.7,118.3! 95.9,116.4 '
      '98,113.3! 98.1,111.5 98.9,108! z',
      on: _Bone.head,
    ),
    _detail('95.2,97.4! 91.4,102.7 85.7,106.8', on: _Bone.head),
    _detail('98,113.3 94.8,111.8 93.2,109.2', on: _Bone.head),
    _detail('78.2,128.6 76.8,123.6 77.6,118.3', on: _Bone.head),
    // Braço, com a mão junto à cabeça.
    _shape(
      _Ink.skin,
      '84,161 108,157 130,154 145,157 148,166 137,173 114,180 92,186 '
      'z',
      outline: false,
      on: _Bone.arm,
    ),
    _line('116,180 128,177 139,172 148,166', on: _Bone.arm),
    _shape(
      _Ink.skin,
      '147,166.5! 138,166 128,162.5 116,156 104,147 95,143 87,139 '
      '80,132 76,124 77,117 82,115 88,117 95,121 104,128 116,135 '
      '131,142 145,149 153,155.5 153.5,161 z',
      on: _Bone.head,
    ),
    _detail('78,121 86,124 92,130', on: _Bone.head),
    _detail('80,129 86,131 90,135', on: _Bone.head),
    // Manga.
    _shape(
      _Ink.shirt,
      '66,176 73,163 84,158 100,156 114,154! 121,166 119,180! 104,185 '
      '90,190 74,188 z',
      outline: false,
      on: _Bone.arm,
    ),
    _line(
      '72,163 80,159 98,156 114,154! 121,166 119,180! 106,184 92,190 '
      '80,190 71,185',
      on: _Bone.arm,
    ),
    _detail('110,157 117,167 115,179', on: _Bone.arm),
  ],
);

/// Agachamento de perfil: de pé até a coxa quase na horizontal, com os pés
/// parados e os braços subindo para equilibrar.
final _squat = _Scene(
  portrait: (scale: 1, origin: const Offset(-38, 4)),
  motion: (scale: 0.77, origin: const Offset(30, 74.4)),
  floor: 280,
  restDepth: 1,
  otherDepth: 0,
  pose: (depth) {
    const ankle = Offset(190, 262);
    final standing = 1 - depth;
    // O joelho avança primeiro, para o corpo não cair para trás.
    final knee = _reach(
      ankle,
      _mix(3, 27.15, math.sin(depth * math.pi / 2)),
      87.66,
    );
    final hip = _reach(knee, _mix(-3, -81.2, depth), 85);
    final lean = _mix(2, 35.2, depth);
    final shoulder = _reach(hip, lean, 104.04);
    final nape = _reach(shoulder, lean - 29.2, 18.1);
    final armpit =
        _reach(shoulder, lean + 8.8, 9) + const Offset(-3, 12) * standing;
    final raise = _mix(168, 87, math.min(1, depth * 1.25));

    // A outra perna fica um passo à frente.
    final farAnkle = ankle + const Offset(24, -1);
    final farKnee = knee + Offset(_mix(15, 24, depth), -1);
    final farHip = hip + Offset(_mix(6, 24, depth), -1);
    final farArmpit = armpit - Offset(8 * standing, 0);
    return {
      _Bone.trunk: (shoulder, hip),
      _Bone.thigh: (hip, knee),
      _Bone.shin: (knee, ankle),
      _Bone.farThigh: (farHip, farKnee),
      _Bone.farShin: (farKnee, farAnkle),
      _Bone.neck: (shoulder, nape),
      _Bone.head: (nape, _reach(nape, 6 * depth, 24)),
      _Bone.arm: (armpit, _reach(armpit, raise, 100)),
      _Bone.farArm: (farArmpit, _reach(farArmpit, raise - 10 * standing, 100)),
    };
  },
  joints: (pose) {
    final (hip, knee) = pose[_Bone.thigh]!;
    return [
      [hip, knee, pose[_Bone.shin]!.$2],
    ];
  },
  pieces: [
    // Braço e perna do outro lado.
    _shape(
      _Ink.skin,
      '214,84 250,80 285,74 320,72 346,68 362,70 362,75 345,79 322,82 '
      '290,92 250,98 z',
      far: true,
      on: _Bone.farArm,
    ),
    _shape(
      _Ink.skin,
      '204,157 236,157 256,163 267,173 270,185 265,200 254,223 '
      '241,243 232,255! 206,255! 207,239 211,219 223,202! 212,204 '
      '200,201 z',
      far: true,
      on: _Bone.farThigh,
      to: _Bone.farShin,
      other:
          '211,110 219,140 223,160 224,172 226,186 225,204 226,224 '
          '225,244 226,256! 204,256! 202,240 194,216 194,186! 188,168 '
          '172,130 z',
    ),
    _shape(
      _Ink.shorts,
      '190,165! 205,165 209,180! 200,195 185,195! z',
      far: true,
      on: _Bone.farThigh,
      other: '205,95! 217,120 221,150! 205,156 190,155! z',
    ),
    _shape(
      _Ink.shoe,
      '205,250! 203,258 199,266 199,274! 258,274! 259,269 253,264 '
      '242,261 231,256 224,248! 214,252 205,250! z',
      far: true,
    ),
    _shape(
      _Ink.shoe,
      '198.5,273.5! 198,279! 251,279! 258,278 261,273.5! z',
      far: true,
    ),
    // Pescoço.
    _shape(
      _Ink.skin,
      '190,76! 199,62 203,48! 226,56! 223,68 226,84! z',
      on: _Bone.trunk,
      to: _Bone.neck,
      other: '177,-14! 178,-30 179,-44! 197,-50! 200,-38 209,-27! z',
    ),
    // Perna.
    _shape(
      _Ink.skin,
      '180,158 212,158 232,164 243,174 246,186 241,201 230,224 '
      '217,244 208,256! 182,256! 183,240 187,220 199,203! 188,205 '
      '176,202 z',
      on: _Bone.thigh,
      to: _Bone.shin,
      other:
          '205,110 212,140 210,160 209,172 210,186 207,204 205,224 '
          '202,244 202,257! 180,257! 179,240 174,216 178,186! 174,168 '
          '166,130 z',
    ),
    _detail(
      '199,203 208,201 214,196',
      on: _Bone.thigh,
      to: _Bone.shin,
      other: '179,186 184,187 188,186',
    ),
    _detail(
      '237,172 241,180 239,189',
      on: _Bone.thigh,
      to: _Bone.shin,
      other: '203,168 207,175 204,182',
    ),
    // Tênis.
    _shape(
      _Ink.shoe,
      '181,251! 179,259 175,267 175,275! 234,275! 235,270 229,265 '
      '218,262 207,257 200,249! 190,253 181,251! z',
    ),
    _shape(_Ink.shoe, '174.5,274.5! 174,280! 227,280! 234,279 237,274.5! z'),
    _detail('207,257 203,262'),
    _detail('213,260 209,265'),
    _detail('176,265 185,267 187,274'),
    // Calção.
    _shape(
      _Ink.shorts,
      '140,148! 172,150 192,153 216,159! 215,182 208,205! 185,207 '
      '160,207 138,204 122,191 118,172 124,154 z',
      on: _Bone.trunk,
      to: _Bone.thigh,
      other:
          '164,84! 190,82 212,88 215,152! 193,157 169,154! 164,138 '
          '158,124 154,111 155,101 158,94 161,88 z',
    ),
    _detail('211,163 209,182 203,201', on: _Bone.thigh),
    _detail(
      '186,157 176,166 162,171',
      on: _Bone.trunk,
      to: _Bone.thigh,
      other: '211,108 203,112 194,111',
    ),
    // Camiseta.
    _shape(
      _Ink.shirt,
      '196,66! 180,74 162,92 144,116 130,138 121,160! 140,170 160,171 '
      '176,163! 184,146 201,128 218,113 227,96 226,78! 211,79 196,66! '
      'z',
      on: _Bone.trunk,
      other:
          '174,-25! 164,-10 159,14 160,40 163,64 160,98! 180,102 198,102 '
          '214,98! 215,76 214,50 218,26 219,6 206,-32! 194,-22 174,-25! z',
    ),
    _detail('193.5,69 208,84 225,83', on: _Bone.trunk),
    _detail('172,157 160,152 148,154', on: _Bone.trunk),
    _detail('139,132 148,134 154,140', on: _Bone.trunk),
    _detail('198,114 203,120 210,121', on: _Bone.trunk),
    // Cabeça.
    _shape(
      _Ink.skin,
      '232.6,30.4! 234.5,36.1 235.6,40.2 234,43.6 237.2,48.9 '
      '239.3,52.7 237.6,54.5 234.1,54.7! 235.3,57.3 233.4,59.1! '
      '234.4,61.2 231.7,63.4 232,67 228.1,69.1 220.9,65.3 215.1,58.2 '
      '213,49.4 216.9,36.8 z',
      on: _Bone.head,
    ),
    _shape(
      _Ink.hair,
      '233,31.9! 235.8,29.2 238.2,24.9 236.6,21.2! 235.4,18.6 '
      '231.1,16.1! 224.4,12.9 214.4,12.9 205.9,16.5 199.1,23.8 '
      '196.6,33.6 198,43.8 200.6,53.1! 206.1,52.7 209.7,48.1 '
      '212.6,39.3! 218.7,39 219.4,48.6! 222.7,43.9 223.3,37.4! '
      '225.4,36.6 229.1,35.5! 230.2,34.1 233,31.9! z',
      on: _Bone.head,
    ),
    _shape(
      _Ink.skin,
      '212.9,40.9 215.6,39.1 217.8,41.9 216.8,46.8 213.9,51 '
      '211.6,48.3 z',
      on: _Bone.head,
    ),
    _detail('236.6,21.2! 230.4,23.1 223.4,22.9', on: _Bone.head),
    _detail('229.1,35.5 227.4,32.3 227.7,29.3', on: _Bone.head),
    _detail('203.9,35.4 206,30.6 209.9,27', on: _Bone.head),
    // Braço.
    _shape(
      _Ink.skin,
      '215,76 244,78 266,81 292,78 318,77 332,74 352,73 366,76 367,80 '
      '350,83 338,86 331,92 323,92 321,86 296,93 270,101 246,104 '
      '222,104 z',
      on: _Bone.arm,
    ),
    _detail('366,78 354,78 344,80', on: _Bone.arm),
    // Manga.
    _shape(
      _Ink.shirt,
      '190,86 198,74 214,71 232,74 246,75! 250,90 247,106! 228,107 '
      '208,108 194,100 z',
      outline: false,
      on: _Bone.arm,
    ),
    _line(
      '196,78 204,72 216,71 232,74 246,75! 250,90 247,106! 230,107 '
      '212,109 201,106 193,98',
      on: _Bone.arm,
    ),
    _detail('243,79 246,90 243,103', on: _Bone.arm),
  ],
);
