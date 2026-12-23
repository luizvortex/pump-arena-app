import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../dungeon/domain/dungeon_run.dart';
import '../../domain/heat_meter.dart';
import '../../domain/pose_frame.dart';
import '../../domain/pose_source.dart';
import '../../domain/push_up_analyzer.dart';
import '../../domain/rep_counter.dart';

class WorkoutState {
  const WorkoutState({
    this.loading = true,
    this.error,
    this.frame,
    this.status = PoseStatus.notVisible,
    this.phase = RepPhase.waiting,
    this.elbowAngle,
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
  final double? elbowAngle;
  final List<RepEvent> reps;

  /// Intensidade do fogo, de 0 a 1.
  final double heat;
  final HeatLevel heatLevel;

  /// Nulo no treino livre.
  final DungeonState? dungeon;
}

class WorkoutCubit extends Cubit<WorkoutState> {
  WorkoutCubit(this.source, {this.run})
    : super(WorkoutState(dungeon: run?.state)) {
    _subscription = source.frames.listen(_onFrame);
  }

  final PoseSource source;
  final DungeonRun? run;
  final _analyzer = PushUpAnalyzer();
  final _heat = HeatMeter();
  late final StreamSubscription<PoseFrame> _subscription;
  Future<void> _pending = Future.value();

  Future<void> start() => _enqueue(() async {
    if (isClosed) return;
    emit(WorkoutState(reps: state.reps, dungeon: state.dungeon));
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
        elbowAngle: reading.elbowAngle,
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
