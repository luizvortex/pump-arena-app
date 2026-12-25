import 'dart:math';

import 'arm_reach.dart';
import 'exercise.dart';
import 'pose_frame.dart';
import 'planted_hands.dart';
import 'pose_geometry.dart';
import 'rep_counter.dart';

enum PoseStatus {
  /// Ninguém no quadro ou pontos pouco confiáveis.
  notVisible,

  /// Corpo visível, mas fora da posição do exercício.
  notInPosition,
  tracking,
}

class ExerciseReading {
  const ExerciseReading(this.status, {this.angle, this.rep});

  final PoseStatus status;
  final double? angle;
  final RepEvent? rep;
}

/// Transforma imagens analisadas em repetições de um exercício.
class ExerciseAnalyzer {
  ExerciseAnalyzer(this.exercise) : counter = RepCounter(exercise);

  static const minLikelihood = 0.5;

  /// Inclinação máxima do tronco para contar como deitado. Evita contar quem
  /// só dobra o braço ou levanta o joelho em pé.
  static const maxLyingInclination = 45.0;

  /// Mínima para contar como em pé, já que o tronco avança no agachamento.
  static const minStandingInclination = 30.0;

  /// Inclinação mínima da perna esticada, do quadril ao tornozelo: em pé dá
  /// perto de 90, mesmo com o celular torto; sentado, perto de 0.
  static const _minLegInclination = 45.0;

  /// Quanto o quadril desce no agachamento, em tamanhos de perna. O mais raso
  /// que vale desce 0,23; erguer o calcanhar tira até 0,1. Quem só mexe a perna
  /// não desce, mas o tremor engana um pouco.
  static const _minHipDrop = 0.12;

  /// Quanto o tronco sobe no abdominal, em graus. O mais curto que vale sobe
  /// 35; quem só puxa os joelhos não sobe.
  static const _minTorsoRise = 30.0;

  /// No abdominal a coxa aponta para cima ou fica no chão; apontando para baixo
  /// além disso, a pessoa está em pé ou ajoelhada.
  static const _maxThighSlope = 45.0;

  /// Com os pés perto do quadril, deitado ele mede menos que o limiar de
  /// estendido. Vale o tronco quase tão baixo quanto já esteve, em graus: assim
  /// o celular torto não atrapalha...
  static const _restMargin = 15.0;

  /// ...perto do chão mesmo com o celular torto...
  static const _maxRestInclination = 30.0;

  /// ...e com o quadril aberto: joelhos no peito não é descanso.
  static const _minRestHip = 90.0;

  /// O ponto mais baixo do tronco sobe devagar, em graus por segundo, para uma
  /// leitura errada não valer para sempre.
  static const _restDrift = 2.0;

  /// Largura dos ombros, perto da altura deles até as mãos, para contar como
  /// de frente.
  static const _minFacingWidth = 0.3;

  /// Ângulo mínimo entre tronco e coxa na flexão. De quatro no chão, se
  /// ajeitando, ele fica perto de 90.
  static const _minStraightBody = 125.0;

  /// De frente, com os braços dobrados, quanto o joelho pode ficar abaixo do
  /// quadril, em larguras de ombro. Em vídeo real, embaixo na flexão dá até
  /// 0,2; de quatro, 0,5 ou mais.
  static const _maxThighDrop = 0.35;

  /// Bem de frente, o quadril aparece atrás dos ombros: o desvio lateral, em
  /// larguras de ombro, é menor que isso.
  static const _maxFrontalOffset = 0.6;

  /// Só troca entre lado e frente se a mudança durar isso.
  static const _viewHold = Duration(milliseconds: 300);

  /// Só troca de braço se o outro estiver bem mais visível: alternar a cada
  /// imagem parece movimento.
  static const _sideMargin = 0.15;

  /// Falhas mais curtas que isso não cancelam a repetição em andamento.
  static const lostTolerance = Duration(milliseconds: 1500);

  /// Fora da posição por mais que isso não é falha da detecção: a pessoa está
  /// se ajeitando ou se levantando, e o que vinha antes não fecha repetição.
  static const _outTolerance = Duration(milliseconds: 400);

  /// Suaviza por tempo, não por quantidade: em celular lento, três imagens
  /// já apagariam o fundo da repetição.
  static const _smoothing = Duration(milliseconds: 120);

  static const _leftTorso = [BodyPoint.leftShoulder, BodyPoint.leftHip];
  static const _rightTorso = [BodyPoint.rightShoulder, BodyPoint.rightHip];

  final Exercise exercise;
  final RepCounter counter;
  final List<({Duration at, double angle, double effort})> _recent = [];
  final _arm = ArmReach();
  final _hands = PlantedHands();
  bool _usesLeft = true;
  Duration? _lastTracked;
  Duration? _outSince;

  /// Descanso e ponto mais distante dele, na medida de [_effort]. No
  /// agachamento o descanso é o último; no abdominal, o mais baixo.
  double? _rest;
  double _peak = 0;

  /// Vista atual: de frente, de lado ou, nulo, ainda sem saber.
  bool? _facing;
  Duration? _viewChangeSince;

  ExerciseReading analyze(PoseFrame frame) {
    // De frente o peito encobre o quadril: bastam os braços.
    final facing = exercise == Exercise.pushUp && _holdView(frame);
    final left = _confidence(
      frame,
      exercise.left,
      facing ? const [] : _leftTorso,
    );
    final right = _confidence(
      frame,
      exercise.right,
      facing ? const [] : _rightTorso,
    );
    if (max(left, right) < minLikelihood) {
      return _lost(frame, PoseStatus.notVisible);
    }

    // De um dos lados o corpo fica encoberto: usa o mais visível.
    final useLeft = _usesLeft
        ? left >= minLikelihood && right - left < _sideMargin
        : right < minLikelihood || left - right >= _sideMargin;
    final switched = useLeft != _usesLeft;
    _usesLeft = useLeft;
    var raw = _angle(frame, useLeft ? exercise.left : exercise.right);
    // O cotovelo aberto aponta para a câmera e engana o ângulo.
    if (exercise == Exercise.pushUp) {
      final [shoulder, elbow, wrist] = [
        for (final p in useLeft ? exercise.left : exercise.right)
          frame.points[p]!,
      ];
      if (switched) _arm.reset();
      raw = _arm.elbow(raw, shoulder, elbow, wrist, frame);
    }
    // Agachar dobra as duas pernas. Com ambas à vista vale a mais esticada,
    // para não contar quem levanta só um joelho.
    if (exercise == Exercise.squat && min(left, right) >= minLikelihood) {
      raw = max(raw, _angle(frame, useLeft ? exercise.right : exercise.left));
    }

    final [shoulder, hip] = useLeft ? _leftTorso : _rightTorso;
    final torso = facing
        ? 0.0
        : inclination(
            frame.points[shoulder]!,
            frame.points[hip]!,
            frame.aspectRatio,
          );
    final inPosition = switch (exercise.posture) {
      Posture.lying =>
        torso <= maxLyingInclination &&
            (facing && !_kneeling(frame, raw) ||
                !facing &&
                    _straightBody(frame, useLeft) &&
                    _onHands(frame, useLeft)),
      Posture.lyingAtStart =>
        (torso <= maxLyingInclination || raw <= exercise.thresholds.extended) &&
            _thighUp(frame, useLeft),
      Posture.standing =>
        torso >= minStandingInclination && !_legsForward(frame, useLeft),
    };
    if (!inPosition) {
      // Com o tronco muito à frente embaixo, a descida ainda aconteceu.
      if (exercise == Exercise.squat) {
        _peak = max(_peak, frame.points[hip]!.y);
      }
      return _lost(frame, PoseStatus.notInPosition);
    }
    _outSince = null;

    var handAway = false;
    if (exercise == Exercise.pushUp) {
      final wrist = (useLeft ? exercise.left : exercise.right).last;
      final wasAway = _hands.away;
      if (_hands.moved(wrist, _arm.length, frame)) {
        // Braço esticado continua valendo: a descida já pode ter começado.
        if (counter.phase == RepPhase.bent) counter.interrupt();
      } else if (wasAway && !_hands.away) {
        // Voltou ao lugar: o que se viu nesse meio-tempo não era o braço.
        _recent.clear();
      }
      handAway = _hands.away;
    }

    final step = frame.timestamp - (_lastTracked ?? frame.timestamp);
    _lastTracked = frame.timestamp;
    final (effort: seen, :needed) = _effort(frame, useLeft);
    _recent
      ..removeWhere((r) => frame.timestamp - r.at > _smoothing)
      ..add((at: frame.timestamp, angle: raw, effort: seen));
    final angle = _recent.fold(0.0, (sum, r) => sum + r.angle) / _recent.length;
    // Mão no rosto ou pontos em outra pessoa também "dobram" o braço.
    if (handAway) return ExerciseReading(PoseStatus.tracking, angle: angle);

    if (exercise == Exercise.pushUp) {
      return ExerciseReading(
        PoseStatus.tracking,
        angle: angle,
        rep: counter.update(
          angle,
          frame.timestamp,
          valid: _hands.settledAt(frame.timestamp),
        ),
      );
    }

    // O ângulo sozinho não diz qual parte do corpo se moveu.
    final effort =
        _recent.fold(0.0, (sum, r) => sum + r.effort) / _recent.length;
    var resting = angle > exercise.thresholds.extended;
    if (exercise == Exercise.sitUp) {
      final low = max(effort, -_maxRestInclination);
      final drift = _restDrift * step.inMicroseconds / 1e6;
      final rest = _rest = min(low, (_rest ?? low) + drift);
      resting |=
          angle >= _minRestHip &&
          effort <= min(rest + _restMargin, _maxRestInclination);
    }
    _peak = max(_peak, effort);
    final rep = counter.update(
      angle,
      frame.timestamp,
      extended: resting,
      valid: _peak - min(_rest ?? effort, effort) >= needed,
    );
    if (resting) {
      _peak = effort;
      if (exercise == Exercise.squat) _rest = effort;
    }
    return ExerciseReading(PoseStatus.tracking, angle: angle, rep: rep);
  }

  /// O que tem de mudar na repetição, e quanto: a inclinação do tronco no
  /// abdominal, em graus, ou a descida do quadril no agachamento, na imagem.
  /// Nenhum dos dois depende do ângulo medido.
  ({double effort, double needed}) _effort(PoseFrame frame, bool left) {
    final [shoulder, hip] = [
      for (final p in left ? _leftTorso : _rightTorso) frame.points[p]!,
    ];
    if (exercise == Exercise.sitUp) {
      return (
        effort: _elevation(hip, shoulder, frame.aspectRatio),
        needed: _minTorsoRise,
      );
    }
    final [_, knee, ankle] = [
      for (final p in left ? exercise.left : exercise.right) frame.points[p]!,
    ];
    final leg =
        distance(hip, knee, frame.aspectRatio) +
        distance(knee, ankle, frame.aspectRatio);
    return (effort: hip.y, needed: leg * _minHipDrop);
  }

  /// Quanto [to] está acima de [from]: -90 a 90 graus.
  double _elevation(Keypoint from, Keypoint to, double aspectRatio) =>
      atan2(from.y - to.y, ((to.x - from.x) * aspectRatio).abs()) * 180 / pi;

  bool _thighUp(PoseFrame frame, bool left) {
    final [_, hip, knee] = [
      for (final p in left ? exercise.left : exercise.right) frame.points[p]!,
    ];
    return _elevation(hip, knee, frame.aspectRatio) >= -_maxThighSlope;
  }

  /// Perna esticada para a frente: sentado, não em pé.
  bool _legsForward(PoseFrame frame, bool left) {
    final leg = left ? exercise.left : exercise.right;
    if (_angle(frame, leg) <= exercise.thresholds.extended) return false;
    final hip = frame.points[leg.first]!, ankle = frame.points[leg.last]!;
    return _elevation(ankle, hip, frame.aspectRatio) < _minLegInclination;
  }

  ExerciseReading _lost(PoseFrame frame, PoseStatus status) {
    final last = _lastTracked;
    final now = frame.timestamp;
    final out =
        exercise == Exercise.pushUp && status == PoseStatus.notInPosition;
    if (last == null ||
        now - last > lostTolerance ||
        out && now - (_outSince ??= now) >= _outTolerance) {
      counter.interrupt();
      _recent.clear();
      _rest = null;
      _arm.reset();
      _hands.reset();
      _facing = null;
      _viewChangeSince = null;
    }
    return ExerciseReading(status);
  }

  /// Tronco e coxas em linha. Sem ver o joelho, vale o resto do corpo.
  bool _straightBody(PoseFrame frame, bool left) {
    final joints = left ? Exercise.sitUp.left : Exercise.sitUp.right;
    if ((frame.points[joints.last]?.likelihood ?? 0) < minLikelihood) {
      return true;
    }
    return _angle(frame, joints) >= _minStraightBody;
  }

  /// Apoiado, a mão fica sempre abaixo do ombro.
  bool _onHands(PoseFrame frame, bool left) {
    final [shoulder, _, wrist] = left ? exercise.left : exercise.right;
    return frame.points[wrist]!.y > frame.points[shoulder]!.y;
  }

  /// De frente o ângulo do quadril não diz nada, mas de quatro a coxa segue em
  /// pé quando os braços dobram. Na flexão, até de joelhos, o quadril desce.
  bool _kneeling(PoseFrame frame, double elbow) {
    if (elbow > exercise.thresholds.bent) return false;
    final [ls, rs, lh, rh, lk, rk] = [
      for (final p in const [
        BodyPoint.leftShoulder,
        BodyPoint.rightShoulder,
        BodyPoint.leftHip,
        BodyPoint.rightHip,
        BodyPoint.leftKnee,
        BodyPoint.rightKnee,
      ])
        frame.points[p],
    ];
    if (ls == null || rs == null || lh == null || rh == null) return false;
    if (lk == null || rk == null) return false;
    // De quatro os joelhos aparecem; na flexão ficam encobertos, e o palpite
    // sobre eles não pode custar uma repetição.
    if (max(lk.likelihood, rk.likelihood) < minLikelihood) return false;
    // De costas para a câmera (ombros trocados) o joelho perto engana.
    final width = (ls.x - rs.x) * frame.aspectRatio;
    if (width <= 0) return false;
    // Na diagonal os ombros parecem estreitos: ali a medida é o braço.
    final offset = (ls.x + rs.x - lh.x - rh.x).abs() / 2 * frame.aspectRatio;
    final unit = offset < width * _maxFrontalOffset ? width : _arm.length;
    return (lk.y + rk.y - lh.y - rh.y) / 2 > unit * _maxThighDrop;
  }

  /// Vista da câmera, sem trocar no meio da repetição nem por uma falha.
  bool _holdView(PoseFrame frame) {
    final seen = _facingPushUp(frame);
    final facing = _facing ??= seen;
    if (seen == facing || counter.phase == RepPhase.bent) {
      _viewChangeSince = null;
      return facing;
    }
    final now = frame.timestamp;
    if (now - (_viewChangeSince ??= now) < _viewHold) return facing;
    _viewChangeSince = null;
    return _facing = seen;
  }

  /// Em flexão, de frente para o celular no chão: os ombros abertos e as mãos
  /// mais embaixo na imagem que os joelhos. Em pé ou sentado, os joelhos ficam
  /// abaixo das mãos. Uma das mãos pode estar fora do quadro.
  bool _facingPushUp(PoseFrame frame) {
    bool visible(BodyPoint p) =>
        (frame.points[p]?.likelihood ?? 0) >= minLikelihood;
    final left = Exercise.pushUp.left, right = Exercise.pushUp.right;
    if (!visible(left.first) || !visible(right.first)) return false;
    final hands = [
      for (final arm in [left, right])
        if (arm.every(visible)) frame.points[arm.last]!.y,
    ];
    // Os joelhos podem estar encobertos: vale a posição estimada.
    final knees = [
      ?frame.points[BodyPoint.leftKnee]?.y,
      ?frame.points[BodyPoint.rightKnee]?.y,
    ];
    if (hands.isEmpty || knees.length < 2) return false;
    // Encoberto, o joelho às vezes é chutado longe: não desfaz a vista.
    final kneesSeen =
        visible(BodyPoint.leftKnee) || visible(BodyPoint.rightKnee);
    final ls = frame.points[left.first]!, rs = frame.points[right.first]!;
    final width = (ls.x - rs.x).abs() * frame.aspectRatio;
    final hand = hands.reduce(min);
    final height = hand - max(ls.y, rs.y);
    return height > 0 &&
        width > height * _minFacingWidth &&
        (hand > knees.reduce(max) || _facing == true && !kneesSeen);
  }

  double _angle(PoseFrame frame, List<BodyPoint> joints) {
    final [a, vertex, b] = [for (final p in joints) frame.points[p]!];
    return angleAt(a, vertex, b, frame.aspectRatio);
  }

  double _confidence(
    PoseFrame frame,
    List<BodyPoint> joints,
    List<BodyPoint> torso,
  ) => [
    ...joints,
    ...torso,
  ].map((p) => frame.points[p]?.likelihood ?? 0).reduce(min);
}
