import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../pose/domain/rep_counter.dart';
import '../../../pose/presentation/cubit/workout_cubit.dart';
import '../../domain/duel.dart';
import '../../domain/duel_gateway.dart';

enum DuelPhase { waiting, running, finishing, done }

class DuelMatchState {
  const DuelMatchState({
    this.phase = DuelPhase.waiting,
    this.seconds = 0,
    this.reps = const [],
    this.rivalReps = 0,
    this.rivalLeft = false,
    this.team,
    this.offline = false,
    this.error,
    this.result,
  });

  final DuelPhase phase;

  /// Segundos que faltam para começar ou, durante o duelo, para acabar.
  final int seconds;

  /// Só as feitas dentro do tempo do duelo.
  final List<RepEvent> reps;
  final int rivalReps;
  final bool rivalLeft;

  /// Os outros dois, no 2 contra 2.
  final TeamScore? team;

  /// O último envio falhou; a contagem segue e o app tenta de novo.
  final bool offline;

  /// O resultado não pôde ser enviado; veja [DuelCubit.retryFinish].
  final DuelError? error;
  final DuelResult? result;

  /// O placar de agora: as próprias repetições não esperam o servidor.
  DuelScore get score => DuelScore(
    mine: reps.length,
    rival: rivalReps,
    rivalLeft: rivalLeft,
    team: team,
  );

  /// Segundos no relógio do duelo.
  int get clock => switch (phase) {
    DuelPhase.waiting => Duel.length.inSeconds,
    DuelPhase.running => seconds,
    _ => 0,
  };

  DuelMatchState copyWith({
    DuelPhase? phase,
    int? seconds,
    List<RepEvent>? reps,
    int? rivalReps,
    bool? rivalLeft,
    TeamScore? team,
    bool? offline,
    DuelError? Function()? error,
    DuelResult? result,
  }) => DuelMatchState(
    phase: phase ?? this.phase,
    seconds: seconds ?? this.seconds,
    reps: reps ?? this.reps,
    rivalReps: rivalReps ?? this.rivalReps,
    rivalLeft: rivalLeft ?? this.rivalLeft,
    team: team ?? this.team,
    offline: offline ?? this.offline,
    error: error == null ? this.error : error(),
    result: result ?? this.result,
  );
}

/// Conduz um duelo combinado. Quem manda é o relógio, não a contagem de
/// tiques: voltar do segundo plano cai no instante certo.
class DuelCubit extends Cubit<DuelMatchState> {
  DuelCubit({
    required this.gateway,
    required this.duel,
    required WorkoutCubit workout,
    this.now = DateTime.now,
  }) : _seen = workout.state.reps.length,
       super(const DuelMatchState()) {
    _reps = workout.stream.listen(_onWorkout);
    _timer = Timer.periodic(_tickEvery, (_) => tick());
    tick();
  }

  static const _tickEvery = Duration(milliseconds: 100);
  static const _ticksPerReport = 8;

  /// Envio sem resposta por este tempo já conta como sem conexão.
  static const _slowTicks = 40;

  /// O "TEMPO!" fica na tela ao menos isto antes do resultado.
  static const _endPause = Duration(milliseconds: 1200);

  final DuelReferee gateway;
  final Duel duel;
  final DateTime Function() now;

  late final StreamSubscription<WorkoutState> _reps;
  late final Timer _timer;

  /// Repetições do treino já vistas, contadas ou não.
  int _seen;
  int _sinceReport = _ticksPerReport;
  bool _reporting = false;
  bool _sending = false;
  DuelResult? _result;

  void _onWorkout(WorkoutState workout) {
    final fresh = workout.reps.skip(_seen).toList();
    if (fresh.isEmpty) return;
    _seen = workout.reps.length;
    if (state.phase.index > DuelPhase.running.index) return;
    final at = now();
    if (at.isBefore(duel.startsAt) || !at.isBefore(duel.endsAt)) return;
    emit(state.copyWith(reps: [...state.reps, ...fresh]));
  }

  /// Põe a tela no instante atual. O relógio interno chama sozinho.
  void tick() {
    if (isClosed || state.phase == DuelPhase.done) return;
    final at = now();
    if (state.phase == DuelPhase.finishing || !at.isBefore(duel.endsAt)) {
      _tickEnd(at);
    } else if (at.isBefore(duel.startsAt)) {
      _show(DuelPhase.waiting, duel.startsAt.difference(at));
    } else {
      _show(DuelPhase.running, duel.endsAt.difference(at));
      _sinceReport++;
      if (_reporting) {
        if (_sinceReport >= _slowTicks && !state.offline) {
          emit(state.copyWith(offline: true));
        }
      } else if (_sinceReport >= _ticksPerReport) {
        unawaited(_report());
      }
    }
  }

  void _show(DuelPhase phase, Duration left) {
    final seconds = (left.inMilliseconds / 1000).ceil();
    if (phase == state.phase && seconds == state.seconds) return;
    emit(state.copyWith(phase: phase, seconds: seconds));
  }

  Future<void> _report() async {
    _reporting = true;
    _sinceReport = 0;
    DuelScore? score;
    try {
      score = await gateway.report(duel, state.reps.length);
    } on Object {
      // Tenta de novo no próximo envio.
    }
    _reporting = false;
    // Resposta atrasada não mexe no placar final.
    if (isClosed || _result != null) return;
    emit(
      state.copyWith(
        offline: score == null,
        rivalReps: score?.rival,
        rivalLeft: score?.rivalLeft,
        team: score?.team,
      ),
    );
  }

  void _tickEnd(DateTime at) {
    if (state.phase != DuelPhase.finishing) {
      _sinceReport = 0;
      emit(state.copyWith(phase: DuelPhase.finishing, seconds: 0));
    }
    if (_result case final result?) {
      if (at.isBefore(duel.endsAt.add(_endPause))) return;
      emit(state.copyWith(phase: DuelPhase.done, result: result));
      _timer.cancel();
      return;
    }
    // Espera o envio em andamento, mas não para sempre.
    if (_sending || state.error != null) return;
    if (_reporting && ++_sinceReport < _slowTicks) return;
    unawaited(_finish());
  }

  Future<void> _finish() async {
    _sending = true;
    DuelResult? result;
    DuelError? error;
    try {
      result = await gateway.finish(duel, state.reps.length);
    } on DuelFailure catch (failure) {
      error = failure.error;
    } on Object {
      error = DuelError.unknown;
    }
    _sending = false;
    if (isClosed) return;
    _result = result;
    emit(
      state.copyWith(
        error: () => error,
        rivalReps: result?.score.rival,
        rivalLeft: result?.score.rivalLeft,
        team: result?.score.team,
      ),
    );
  }

  /// Envia o total de novo depois de uma falha.
  void retryFinish() {
    if (state.error == null) return;
    emit(state.copyWith(error: () => null));
    tick();
  }

  @override
  Future<void> close() async {
    _timer.cancel();
    await _reps.cancel();
    return super.close();
  }
}
