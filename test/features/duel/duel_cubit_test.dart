import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/duel/domain/duel.dart';
import 'package:pump_arena/features/duel/domain/duel_gateway.dart';
import 'package:pump_arena/features/duel/presentation/cubit/duel_cubit.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/presentation/cubit/workout_cubit.dart';

/// Servidor de mentira, que falha ou demora quando o teste pede.
class _Gateway implements DuelGateway {
  final reports = <int>[];
  final finishes = <int>[];
  DuelScore score = const DuelScore(mine: 0, rival: 4);
  Object? reportError;
  Object? finishError;
  Duration delay = Duration.zero;
  Completer<void>? hang;
  int active = 0;
  int mostActive = 0;

  @override
  bool get training => false;
  @override
  Future<DuelRecord> record() async => const DuelRecord();
  @override
  Future<Duel?> find(Exercise exercise, DuelCard card) async => null;
  @override
  Future<void> leave() async {}

  @override
  Future<DuelScore> report(Duel duel, int reps) async {
    reports.add(reps);
    active++;
    if (active > mostActive) mostActive = active;
    try {
      await hang?.future;
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      if (reportError case final error?) throw error;
      return score;
    } finally {
      active--;
    }
  }

  @override
  Future<DuelResult> finish(Duel duel, int reps) async {
    if (active > 0) mostActive = 99;
    finishes.add(reps);
    if (finishError case final error?) throw error;
    return DuelResult(
      score: DuelScore(mine: reps, rival: 9),
      outcome: DuelOutcome.win,
      rating: 1016,
      change: 16,
    );
  }
}

void main() {
  late _Gateway gateway;
  late WorkoutCubit workout;
  late DuelCubit cubit;

  /// O atleta faz uma repetição a cada 2,4 s, já durante a espera.
  Future<void> open(
    WidgetTester tester, {
    Duration wait = const Duration(seconds: 6),
  }) async {
    gateway = _Gateway();
    workout = WorkoutCubit(SimulatedPoseSource());
    const player = DuelPlayer(card: DuelCard(name: 'A'), rating: 1000);
    cubit = DuelCubit(
      gateway: gateway,
      duel: Duel(
        id: '1',
        exercise: Exercise.pushUp,
        me: player,
        rival: player,
        startsAt: tester.binding.clock.now().add(wait),
      ),
      workout: workout,
      now: tester.binding.clock.now,
    );
    await workout.start();
  }

  Future<void> advance(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> close(WidgetTester tester) async {
    unawaited(cubit.close());
    unawaited(workout.close());
    await tester.pump();
  }

  testWidgets('só conta entre o início e o fim', (tester) async {
    await open(tester);
    expect(cubit.state.phase, DuelPhase.waiting);
    expect(cubit.state.seconds, 6);
    expect(cubit.state.clock, 60);
    await advance(tester, 5900);
    final before = workout.state.reps.length;
    expect(before, greaterThan(0));
    expect(cubit.state.reps, isEmpty);
    expect(gateway.reports, isEmpty);

    await advance(tester, 200);
    expect(cubit.state.phase, DuelPhase.running);
    expect(cubit.state.seconds, 60);
    await advance(tester, 30000);
    expect(cubit.state.seconds, 30);
    expect(cubit.state.reps.length, workout.state.reps.length - before);

    await advance(tester, 30100);
    expect(cubit.state.phase, DuelPhase.finishing);
    final total = cubit.state.reps.length;
    expect(total, inInclusiveRange(24, 26));
    await advance(tester, 6000);
    expect(cubit.state.phase, DuelPhase.done);
    expect(cubit.state.reps.length, total);
    expect(workout.state.reps.length, greaterThan(before + total));
    expect(gateway.finishes, [total]);
    expect(cubit.state.result!.change, 16);
    expect(cubit.state.rivalReps, 9);
    await close(tester);
  });

  testWidgets('informa a cada 800 ms, um envio por vez', (tester) async {
    await open(tester, wait: Duration.zero);
    await advance(tester, 8000);
    expect(gateway.reports.length, inInclusiveRange(9, 11));
    expect(gateway.reports.last, cubit.state.reps.length);
    expect(cubit.state.rivalReps, 4);

    gateway
      ..delay = const Duration(milliseconds: 2000)
      ..reports.clear();
    await advance(tester, 8000);
    expect(gateway.reports.length, inInclusiveRange(3, 5));
    expect(gateway.mostActive, 1);
    await advance(tester, 60000);
    expect(gateway.finishes, hasLength(1));
    expect(gateway.mostActive, 1);
    await close(tester);
  });

  testWidgets('sem conexão segue contando e volta sozinho', (tester) async {
    await open(tester, wait: Duration.zero);
    await advance(tester, 3000);
    gateway.reportError = const DuelFailure(DuelError.offline);
    await advance(tester, 1000);
    expect(cubit.state.offline, isTrue);
    expect(cubit.state.rivalReps, 4);
    final reps = cubit.state.reps.length;
    // Qualquer outra falha também é tolerada.
    gateway.reportError = StateError('x');
    await advance(tester, 6000);
    expect(cubit.state.reps.length, greaterThan(reps));
    gateway
      ..reportError = null
      ..score = const DuelScore(mine: 3, rival: 6, rivalLeft: true);
    await advance(tester, 1000);
    expect(cubit.state.offline, isFalse);
    expect(cubit.state.rivalReps, 6);
    expect(cubit.state.rivalLeft, isTrue);

    // Um envio que não responde também é falta de conexão.
    gateway.hang = Completer();
    await advance(tester, 5000);
    expect(cubit.state.offline, isTrue);
    gateway.hang!.complete();
    gateway.hang = null;
    await advance(tester, 1000);
    expect(cubit.state.offline, isFalse);
    await close(tester);
  });

  testWidgets('falha no fim deixa enviar de novo', (tester) async {
    await open(tester, wait: Duration.zero);
    gateway.finishError = const DuelFailure(DuelError.offline);
    await advance(tester, 62000);
    expect(cubit.state.phase, DuelPhase.finishing);
    expect(cubit.state.error, DuelError.offline);
    final total = cubit.state.reps.length;
    await advance(tester, 5000);
    expect(gateway.finishes, [total]);

    gateway.finishError = null;
    cubit.retryFinish();
    await advance(tester, 300);
    expect(gateway.finishes, [total, total]);
    expect(cubit.state.phase, DuelPhase.done);
    await close(tester);
  });

  testWidgets('com a câmera parada, o tempo não para', (tester) async {
    await open(tester, wait: Duration.zero);
    await advance(tester, 6000);
    await workout.pause();
    final reps = cubit.state.reps.length;
    // O sistema pode congelar os relógios internos: um salto só.
    await tester.pump(const Duration(seconds: 20));
    expect(cubit.state.reps.length, reps);
    expect(cubit.state.seconds, inInclusiveRange(33, 35));
    await workout.start();
    await advance(tester, 6000);
    expect(cubit.state.reps.length, greaterThan(reps));
    await close(tester);
  });
}
