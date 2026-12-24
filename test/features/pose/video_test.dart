import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/pose/domain/camera_view.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/exercise_analyzer.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';

/// Confere a contagem com um vídeo real, já transformado em pontos do corpo.
/// Os vídeos são de pessoas e não ficam no repositório.
///
///     flutter test test/features/pose/video_test.dart \
///       --dart-define=POSES=pontos.json --dart-define=REPS=7
///
/// O arquivo é uma lista de imagens: {"ms", "ratio", "points": [[x, y,
/// confiança]]}, com os 33 pontos na ordem do MediaPipe.
const _file = String.fromEnvironment('POSES');
const _reps = int.fromEnvironment('REPS');
const _exercise = String.fromEnvironment('EXERCISE', defaultValue: 'pushUp');

/// `side`, `front` ou vazio, para descobrir pela imagem.
const _view = String.fromEnvironment('VIEW');

const _order = {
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

void main() {
  test('conta as repetições do vídeo', () {
    final frames = jsonDecode(File(_file).readAsStringSync()) as List<Object?>;
    // De todas as imagens até uma a cada três: celular rápido e lento.
    for (final step in [1, 2, 3]) {
      final analyzer = ExerciseAnalyzer(
        Exercise.values.byName(_exercise),
        view: _view.isEmpty ? null : CameraView.values.byName(_view),
      );
      for (var i = 0; i < frames.length; i += step) {
        final frame = frames[i]! as Map<String, Object?>;
        final marks = frame['points']! as List<Object?>;
        final reading = analyzer.analyze(
          PoseFrame(
            aspectRatio: (frame['ratio']! as num).toDouble(),
            timestamp: Duration(milliseconds: frame['ms']! as int),
            points: {
              if (marks.isNotEmpty)
                for (final MapEntry(:key, :value) in _order.entries)
                  key: switch (marks[value]! as List<Object?>) {
                    [final num x, final num y, final num seen] => Keypoint(
                      x.toDouble(),
                      y.toDouble(),
                      seen.toDouble(),
                    ),
                    _ => throw const FormatException('ponto inválido'),
                  },
            },
          ),
        );
        if (reading.rep case final rep?) {
          // ignore: avoid_print
          print(
            '1 a cada $step: ${(frame['ms']! as int) / 1000} s, '
            'nº ${rep.number}, ângulo ${rep.minAngle.round()}, '
            'amplitude ${(rep.amplitude * 100).round()}%',
          );
        }
      }
      expect(analyzer.counter.reps, _reps, reason: '1 a cada $step');
    }
  }, skip: _file.isEmpty);
}
