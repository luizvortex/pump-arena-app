import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/domain/exercise_analyzer.dart';
import 'package:pump_arena/features/pose/domain/pose_frame.dart';
import 'package:pump_arena/features/pose/domain/rep_counter.dart';
import 'package:pump_arena/features/pose/domain/session_recorder.dart';
import 'package:pump_arena/features/pose/presentation/pages/workout_summary_page.dart';

/// [reps] flexões de dois segundos, a 20 imagens por segundo.
List<PoseFrame> _session(int reps) => [
  for (var ms = 0; ms <= reps * 2000 + 200; ms += 50)
    pushUpFrame(
      depth: switch ((ms % 2000) / 2000) {
        _ when ms > reps * 2000 => 0,
        < 0.4 => 0,
        final t => 1 - ((t - 0.7) / 0.3).abs(),
      },
      timestamp: Duration(milliseconds: ms),
    ),
];

/// Grava como o treino faz e devolve quantas foram contadas.
int _record(SessionRecorder recorder, List<PoseFrame> frames) {
  final analyzer = ExerciseAnalyzer(Exercise.pushUp);
  for (final frame in frames) {
    final reading = analyzer.analyze(frame);
    recorder.add(
      frame,
      reading,
      exercise: Exercise.pushUp,
      phase: analyzer.counter.phase,
      reps: analyzer.counter.reps,
      accepted: reading.rep != null,
    );
  }
  return analyzer.counter.reps;
}

/// Lê como test/features/pose/video_test.dart.
int _replay(String json) {
  final analyzer = ExerciseAnalyzer(Exercise.pushUp);
  for (final frame
      in (jsonDecode(json) as List<Object?>).cast<Map<String, Object?>>()) {
    final marks = (frame['points']! as List<Object?>).cast<List<Object?>>();
    analyzer.analyze(
      PoseFrame(
        aspectRatio: (frame['ratio']! as num).toDouble(),
        timestamp: Duration(milliseconds: frame['ms']! as int),
        points: {
          if (marks.isNotEmpty)
            for (final MapEntry(:key, :value)
                in SessionRecorder.mediaPipeIndex.entries)
              key: Keypoint(
                (marks[value][0]! as num).toDouble(),
                (marks[value][1]! as num).toDouble(),
                (marks[value][2]! as num).toDouble(),
              ),
        },
      ),
    );
  }
  return analyzer.counter.reps;
}

void main() {
  test('os lugares dos pontos são os do ML Kit', () {
    for (final point in BodyPoint.values) {
      expect(
        SessionRecorder.mediaPipeIndex[point],
        PoseLandmarkType.values.byName(point.name).index,
      );
    }
  });

  test('o JSON repete a mesma contagem', () {
    final recorder = SessionRecorder();
    expect(_record(recorder, _session(3)), 3);
    final json = recorder.toJson();
    expect(_replay(json), 3);

    final frames = (jsonDecode(json) as List<Object?>)
        .cast<Map<String, Object?>>();
    expect(frames.first['points'], hasLength(33));
    expect((frames.first['points']! as List<Object?>)[1], [0, 0, 0]);
    expect(frames.where((f) => f['rep'] == true), hasLength(3));
    expect(frames.first, contains('session'));
    expect(frames[1], isNot(contains('session')));
  });

  test('o texto copiado volta a ser o JSON e respeita o limite', () {
    final recorder = SessionRecorder();
    _record(recorder, _session(5));
    String open(String text) => utf8.decode(gzip.decode(base64.decode(text)));

    final whole = recorder.toText();
    expect(whole.cut, isFalse);
    expect(open(whole.text), recorder.toJson());

    final short = recorder.toText(maxLength: whole.text.length ~/ 2);
    expect(short.cut, isTrue);
    expect(short.text.length, lessThanOrEqualTo(whole.text.length ~/ 2));
    final last = (jsonDecode(open(short.text)) as List<Object?>).last;
    expect((last! as Map<String, Object?>)['ms'], 10200);
  });

  test('mede o ritmo e quanto o corpo apareceu', () {
    final recorder = SessionRecorder(maxFrames: 40);
    expect(recorder.fps, 0);
    expect(recorder.visible, 0);
    _record(recorder, [
      for (var i = 0; i < 60; i++)
        i < 50
            ? pushUpFrame(depth: 0, timestamp: Duration(milliseconds: i * 50))
            : PoseFrame(
                aspectRatio: 1,
                timestamp: Duration(milliseconds: i * 50),
                points: const {},
              ),
    ]);
    expect(recorder.fps, closeTo(20, 0.01));
    expect(recorder.visible, 0.75, reason: 'só as 40 últimas ficam');
    expect(_replay(recorder.toJson()), 0);
  });

  testWidgets('o resumo copia o diagnóstico só quando a pessoa pede', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    final recorder = SessionRecorder();
    _record(recorder, _session(2));

    Future<void> open(SessionRecorder? diagnostic) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: WorkoutSummaryPage(
          reps: const [
            RepEvent(
              exercise: Exercise.pushUp,
              number: 1,
              minAngle: 70,
              duration: Duration(seconds: 2),
              amplitude: 0.8,
            ),
          ],
          gain: Future.value(),
          diagnostic: diagnostic,
        ),
      ),
    );

    await open(null);
    await tester.pumpAndSettle();
    expect(find.text('Copiar diagnóstico'), findsNothing);

    await open(recorder);
    await tester.pumpAndSettle();
    expect(find.textContaining('20 imagens por segundo'), findsOneWidget);
    expect(copied, isNull);
    await tester.tap(find.text('Copiar diagnóstico'));
    await tester.pumpAndSettle();
    expect(copied, recorder.toText().text);
    expect(find.text('Copiado. Cole em uma conversa.'), findsOneWidget);
  });
}
