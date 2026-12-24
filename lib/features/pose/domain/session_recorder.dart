import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'exercise.dart';
import 'exercise_analyzer.dart';
import 'pose_frame.dart';
import 'rep_counter.dart';

/// Guarda na memória os pontos do corpo da última sessão, para repetir no
/// computador uma contagem que falhou. Só na versão de teste, sem nenhuma
/// imagem, e nada sai do celular sozinho.
///
/// O JSON é o de test/features/pose/video_test.dart, com campos a mais que ele
/// ignora. O texto copiado volta a ser JSON com:
///
///     base64 -d copiado.txt | gunzip > pontos.json
class SessionRecorder {
  SessionRecorder({this.maxFrames = 20000});

  /// A sessão mais recente; sempre nula fora da versão de teste.
  static SessionRecorder? last;

  /// Lugar de cada ponto entre os 33 do MediaPipe, os mesmos do ML Kit.
  static const mediaPipeIndex = {
    BodyPoint.nose: 0,
    BodyPoint.leftShoulder: 11,
    BodyPoint.rightShoulder: 12,
    BodyPoint.leftElbow: 13,
    BodyPoint.rightElbow: 14,
    BodyPoint.leftWrist: 15,
    BodyPoint.rightWrist: 16,
    BodyPoint.leftHip: 23,
    BodyPoint.rightHip: 24,
    BodyPoint.leftKnee: 25,
    BodyPoint.rightKnee: 26,
    BodyPoint.leftAnkle: 27,
    BodyPoint.rightAnkle: 28,
  };

  /// Passando disso, as imagens mais antigas saem. São mais de 10 minutos.
  final int maxFrames;

  /// Dados da câmera aberta.
  final Map<String, Object?> camera = {};

  final Queue<_Entry> _entries = Queue();
  final Set<String> _sizes = {};
  final Set<int> _rotations = {};
  int _received = 0;
  int _replaced = 0;
  int _failed = 0;
  int _analyzed = 0;
  Duration _delay = Duration.zero;

  bool get isEmpty => _entries.isEmpty;

  /// Imagens analisadas por segundo.
  double get fps {
    if (_entries.length < 2) return 0;
    final time = _entries.last.frame.timestamp - _entries.first.frame.timestamp;
    if (time <= Duration.zero) return 0;
    return (_entries.length - 1) * 1e6 / time.inMicroseconds;
  }

  /// De 0 a 1: imagens com os pontos do exercício visíveis.
  double get visible => isEmpty
      ? 0
      : _entries.where((e) => e.status != PoseStatus.notVisible).length /
            _entries.length;

  /// Chegou uma imagem; com [replaced], ela tirou outra da espera.
  void onImage({required bool replaced}) {
    _received++;
    if (replaced) _replaced++;
  }

  void onFailure() => _failed++;

  void onAnalyzed({
    required Duration delay,
    required String size,
    required int rotation,
  }) {
    _analyzed++;
    _delay += delay;
    _sizes.add(size);
    _rotations.add(rotation);
  }

  void add(
    PoseFrame frame,
    ExerciseReading reading, {
    required Exercise exercise,
    required RepPhase phase,
    required int reps,
    required bool accepted,
  }) {
    _entries.add(
      _Entry(
        frame: frame,
        status: reading.status,
        angle: reading.angle,
        exercise: exercise,
        phase: phase,
        reps: reps,
        rep: reading.rep == null ? null : accepted,
      ),
    );
    if (_entries.length > maxFrames) _entries.removeFirst();
  }

  String toJson() => _encode(_entries);

  /// JSON compactado, para colar em uma conversa. Se passar de [maxLength],
  /// ficam só as imagens mais recentes que couberem.
  ({String text, bool cut}) toText({int maxLength = 300000}) {
    var kept = _entries.toList();
    while (true) {
      final text = base64.encode(gzip.encode(utf8.encode(_encode(kept))));
      if (text.length <= maxLength || kept.length < 2) {
        return (text: text, cut: kept.length < _entries.length);
      }
      kept = kept.sublist(kept.length ~/ 4 + 1);
    }
  }

  String _encode(Iterable<_Entry> entries) => jsonEncode([
    for (final (i, entry) in entries.indexed)
      {
        ...entry.toJson(),
        // Vai na primeira imagem: o arquivo é só a lista de imagens.
        if (i == 0)
          'session': {
            ...camera,
            'fps': _round(fps),
            'visible': _round(visible),
            'received': _received,
            'replaced': _replaced,
            'failed': _failed,
            'delayMs': _analyzed == 0
                ? null
                : _delay.inMilliseconds ~/ _analyzed,
            'sizes': _sizes.toList(),
            'rotations': _rotations.toList(),
          },
      },
  ]);
}

double _round(double value) => (value * 10000).roundToDouble() / 10000;

class _Entry {
  const _Entry({
    required this.frame,
    required this.status,
    required this.angle,
    required this.exercise,
    required this.phase,
    required this.reps,
    required this.rep,
  });

  final PoseFrame frame;
  final PoseStatus status;
  final double? angle;
  final Exercise exercise;
  final RepPhase phase;

  /// Total que apareceu na tela.
  final int reps;

  /// Nulo se nenhuma fechou nesta imagem; falso se fechou e não valeu.
  final bool? rep;

  Map<String, Object?> toJson() => {
    'ms': frame.timestamp.inMilliseconds,
    'ratio': frame.aspectRatio,
    'points': frame.points.isEmpty ? const <Object>[] : _points(),
    'exercise': exercise.name,
    'status': status.name,
    'phase': phase.name,
    'angle': ?(angle == null ? null : _round(angle!)),
    'reps': reps,
    'rep': ?rep,
  };

  List<List<num>> _points() {
    final marks = List<List<num>>.filled(33, const [0, 0, 0]);
    for (final MapEntry(:key, :value) in frame.points.entries) {
      marks[SessionRecorder.mediaPipeIndex[key]!] = [
        _round(value.x),
        _round(value.y),
        _round(value.likelihood),
      ];
    }
    return marks;
  }
}
