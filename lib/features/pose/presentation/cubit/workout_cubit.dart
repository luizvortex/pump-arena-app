import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../dungeon/domain/dungeon_run.dart';
import '../../domain/camera_view.dart';
import '../../domain/exercise.dart';
import '../../domain/heat_meter.dart';
import '../../domain/pose_frame.dart';
import '../../domain/pose_source.dart';
import '../../domain/exercise_analyzer.dart';
import '../../domain/rep_counter.dart';

class WorkoutState {
  const WorkoutState({
    this.loading = true,
    this.error,
    this.frame,
    this.status = PoseStatus.notVisible,
    this.phase = RepPhase.waiting,
    this.exercise = Exercise.pushUp,
    this.angle,
    this.reps = const [],
    this.heat = 0,
    this.heatLevel = HeatLevel.cold,
    this.dungeon,
  });

  final bool loading;
  final PoseSourceError? error;
  final PoseFrame? frame;
  final PoseStatus status;
  final RepPhase phase;
  final Exercise exercise;

  /// Ângulo medido pelo exercício; nulo sem o corpo em posição.
  final double? angle;
  final List<RepEvent> reps;

  /// Intensidade do fogo, de 0 a 1.
  final double heat;
  final HeatLevel heatLevel;

  /// Nulo no treino livre.
  final DungeonState? dungeon;
}

class WorkoutCubit extends Cubit<WorkoutState> {
  /// Em uma dungeon, quem manda no exercício é o inimigo.
  WorkoutCubit(
    this.source, {
    this.run,
    Exercise exercise = Exercise.pushUp,
    this.view,
  }) : _analyzer = ExerciseAnalyzer(run?.exercise ?? exercise, view: view),
       super(
         WorkoutState(exercise: run?.exercise ?? exercise, dungeon: run?.state),
       ) {
    _subscription = source.frames.listen(_onFrame);
  }

  final PoseSource source;
  final DungeonRun? run;
  final CameraView? view;
  ExerciseAnalyzer _analyzer;
  final _heat = HeatMeter();
  late final StreamSubscription<PoseFrame> _subscription;
  Future<void> _pending = Future.value();

  Future<void> start() => _enqueue(() async {
    if (isClosed) return;
    emit(
      WorkoutState(
        exercise: state.exercise,
        reps: state.reps,
        dungeon: state.dungeon,
      ),
    );
    PoseSourceError? error;
    try {
      await source.start();
    } on PoseSourceException catch (e) {
      error = e.error;
    }
    if (isClosed) return;
    emit(
      WorkoutState(
        loading: false,
        error: error,
        exercise: state.exercise,
        reps: state.reps,
        dungeon: state.dungeon,
      ),
    );
  });

  Future<void> pause() => _enqueue(() async {
    _analyzer.counter.interrupt();
    await source.stop();
  });

  /// Uma operação por vez: abrir e fechar a câmera ao mesmo tempo falha.
  Future<void> _enqueue(Future<void> Function() action) =>
      _pending = _pending.then((_) => action());

  void _onFrame(PoseFrame frame) {
    final wanted = run?.exercise ?? _analyzer.exercise;
    if (wanted != _analyzer.exercise) {
      _analyzer = ExerciseAnalyzer(wanted, view: view);
    }
    final reading = _analyzer.analyze(frame);
    run?.update(frame.timestamp);
    // Entre uma luta e outra nada conta.
    final rep = run?.acceptsReps ?? true ? reading.rep : null;
    if (rep != null) {
      _heat.register(rep, frame.timestamp);
      run?.attack(rep.amplitude);
    }
    emit(
      WorkoutState(
        loading: false,
        frame: frame,
        status: reading.status,
        phase: _analyzer.counter.phase,
        exercise: _analyzer.exercise,
        angle: reading.angle,
        reps: rep == null ? state.reps : [...state.reps, rep],
        heat: _heat.intensityAt(frame.timestamp),
        heatLevel: _heat.levelAt(frame.timestamp),
        dungeon: run?.state,
      ),
    );
  }

  @override
  Future<void> close() async {
    unawaited(_subscription.cancel());
    await _enqueue(source.dispose);
    return super.close();
  }
}
