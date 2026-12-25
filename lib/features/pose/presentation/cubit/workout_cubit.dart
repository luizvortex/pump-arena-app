import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../dungeon/domain/dungeon_run.dart';
import '../../domain/exercise.dart';
import '../../domain/heat_meter.dart';
import '../../domain/pose_frame.dart';
import '../../domain/pose_source.dart';
import '../../domain/exercise_analyzer.dart';
import '../../domain/rep_counter.dart';
import '../../domain/session_recorder.dart';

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
  WorkoutCubit(this.source, {this.run, Exercise exercise = Exercise.pushUp})
    : _analyzer = ExerciseAnalyzer(run?.exercise ?? exercise),
      super(
        WorkoutState(exercise: run?.exercise ?? exercise, dungeon: run?.state),
      ) {
    if (kDebugMode) SessionRecorder.last = _recorder = SessionRecorder();
    _subscription = source.frames.listen(_onFrame);
  }

  final PoseSource source;
  final DungeonRun? run;
  ExerciseAnalyzer _analyzer;
  final _heat = HeatMeter();

  /// Nulo fora da versão de teste.
  SessionRecorder? _recorder;
  late final StreamSubscription<PoseFrame> _subscription;
  Future<void> _pending = Future.value();

  /// Segundos sem nenhuma imagem analisada até reabrir a câmera. Mais que o
  /// tempo de uma análise presa, que segue sozinha para a imagem seguinte.
  static const maxSilence = 7;

  Timer? _watch;
  int _silent = 0;

  /// Já reabriu desde a última imagem: na próxima falta, avisa.
  bool _reopened = false;

  /// Falso com o app em segundo plano: ali ninguém reabre a câmera.
  bool _wanted = false;

  Future<void> start() {
    _wanted = true;
    _reopened = false;
    return _enqueue(_open);
  }

  Future<void> _open() async {
    if (isClosed || !_wanted) return;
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
    // Só agora: o pedido de permissão pode demorar o quanto for.
    if (error == null && _wanted) _watchFrames();
    emit(
      WorkoutState(
        loading: false,
        error: error,
        exercise: state.exercise,
        reps: state.reps,
        dungeon: state.dungeon,
      ),
    );
  }

  Future<void> pause() {
    _wanted = false;
    _watch?.cancel();
    return _enqueue(_stop);
  }

  Future<void> _stop() async {
    _watch?.cancel();
    await source.stop();
    // Na volta o celular pode estar em outro lugar: as medidas do braço e das
    // mãos não valem mais. O total fica no estado.
    _analyzer = ExerciseAnalyzer(_analyzer.exercise);
  }

  /// O sistema ou outro app pode tomar a câmera sem avisar: ela só para de
  /// mandar imagens.
  void _watchFrames() {
    _watch?.cancel();
    _silent = 0;
    // Conta de segundo em segundo: uma travada do app vale um só.
    _watch = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (++_silent < maxSilence) return;
      timer.cancel();
      unawaited(_enqueue(_recover));
    });
  }

  Future<void> _recover() async {
    if (isClosed || !_wanted) return;
    final retry = !_reopened;
    _reopened = true;
    try {
      await _stop();
    } on Object catch (error) {
      debugPrint('Câmera não fechou: $error');
    }
    if (retry) return _open();
    if (isClosed || !_wanted) return;
    emit(
      WorkoutState(
        loading: false,
        error: PoseSourceError.unavailable,
        exercise: state.exercise,
        reps: state.reps,
        dungeon: state.dungeon,
      ),
    );
  }

  /// Uma operação por vez: abrir e fechar a câmera ao mesmo tempo falha.
  /// Uma falha não pode impedir as seguintes.
  Future<void> _enqueue(Future<void> Function() action) =>
      _pending = _pending.then((_) => action()).catchError((Object error) {
        debugPrint('Falha na câmera: $error');
      });

  void _onFrame(PoseFrame frame) {
    _silent = 0;
    _reopened = false;
    final wanted = run?.exercise ?? _analyzer.exercise;
    // Ao girar o celular, as medidas anteriores ficam em outra escala.
    final last = state.frame;
    final turned =
        last != null && (last.aspectRatio > 1) != (frame.aspectRatio > 1);
    if (turned || wanted != _analyzer.exercise) {
      _analyzer = ExerciseAnalyzer(wanted);
    }
    final reading = _analyzer.analyze(frame);
    run?.update(frame.timestamp);
    // Entre uma luta e outra nada conta.
    final rep = run?.acceptsReps ?? true ? reading.rep : null;
    if (rep != null) {
      _heat.register(rep, frame.timestamp);
      run?.attack(rep.amplitude);
    }
    final reps = rep == null ? state.reps : [...state.reps, rep];
    _recorder?.add(
      frame,
      reading,
      exercise: _analyzer.exercise,
      phase: _analyzer.counter.phase,
      reps: reps.length,
      accepted: rep != null,
    );
    emit(
      WorkoutState(
        loading: false,
        frame: frame,
        status: reading.status,
        phase: _analyzer.counter.phase,
        exercise: _analyzer.exercise,
        angle: reading.angle,
        reps: reps,
        heat: _heat.intensityAt(frame.timestamp),
        heatLevel: _heat.levelAt(frame.timestamp),
        dungeon: run?.state,
      ),
    );
  }

  @override
  Future<void> close() async {
    _wanted = false;
    _watch?.cancel();
    unawaited(_subscription.cancel());
    await _enqueue(source.dispose);
    return super.close();
  }
}
