import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/keep_screen_on.dart';
import '../../../pose/data/camera_pose_source.dart';
import '../../../pose/domain/exercise.dart';
import '../../../pose/domain/exercise_analyzer.dart';
import '../../../pose/domain/heat_meter.dart';
import '../../../pose/domain/pose_source.dart';
import '../../../pose/domain/rep_counter.dart';
import '../../../pose/presentation/cubit/workout_cubit.dart';
import '../../../pose/presentation/widgets/pose_error_view.dart';
import '../../../pose/presentation/widgets/pose_video.dart';
import '../../../pose/presentation/widgets/rep_gauge.dart';
import '../../../progress/data/progress_store.dart';
import '../../../progress/domain/workout.dart';
import '../../domain/duel.dart';
import '../../domain/duel_gateway.dart';
import '../cubit/duel_cubit.dart';
import '../widgets/duel_scoreboard.dart';
import '../widgets/team_scoreboard.dart';

/// O duelo ao vivo. Do rival só chegam os números, nunca o vídeo.
class DuelMatchPage extends StatefulWidget {
  const DuelMatchPage({
    super.key,
    required this.gateway,
    required this.duel,
    required this.source,
    required this.onResult,
    this.record = true,
    this.now = DateTime.now,
  });

  final DuelReferee gateway;
  final Duel duel;

  /// A página assume o controle e libera a fonte ao fechar.
  final PoseSource source;

  /// Chamado uma vez, com as repetições já guardadas. Deve trocar esta página
  /// por outra ou fechá-la.
  final void Function(BuildContext context, DuelResult result) onResult;

  /// Falso na demonstração: ela não conta como treino.
  final bool record;

  /// Relógio, para os testes.
  final DateTime Function() now;

  @override
  State<DuelMatchPage> createState() => _DuelMatchPageState();
}

class _DuelMatchPageState extends State<DuelMatchPage> {
  late final WorkoutCubit _workout;
  late final DuelCubit _match;
  late final AppLifecycleListener _lifecycle;
  final _progress = ProgressStore();

  /// A câmera foi fechada ao sair do app.
  bool _paused = false;

  /// Preenchido quando o tempo acaba e o total não muda mais.
  Future<void>? _saved;

  bool get _over => switch (_match.state.phase) {
    DuelPhase.waiting || DuelPhase.running => false,
    DuelPhase.finishing || DuelPhase.done => true,
  };

  @override
  void initState() {
    super.initState();
    _workout = WorkoutCubit(widget.source, exercise: widget.duel.exercise);
    _match = DuelCubit(
      gateway: widget.gateway,
      duel: widget.duel,
      workout: _workout,
      now: widget.now,
    );
    // onHide, e não onInactive: o pedido de permissão deixa o app inativo.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        // O sistema pode encerrar o app em segundo plano.
        if (_saved == null) unawaited(_save());
        _paused = true;
        unawaited(_workout.pause());
      },
      onShow: () {
        // O relógio seguiu correndo: primeiro acerta a hora.
        _match.tick();
        if (_over) return;
        _paused = false;
        unawaited(_workout.start());
      },
    );
    unawaited(keepScreenOn(true));
    unawaited(_workout.start());
  }

  @override
  void dispose() {
    // Sair no meio também não perde as repetições.
    if (_saved == null) unawaited(_save());
    _lifecycle.dispose();
    unawaited(keepScreenOn(false));
    unawaited(_match.close());
    unawaited(_workout.close());
    super.dispose();
  }

  /// Guarda o que foi feito até agora. Chamar de novo só atualiza.
  Future<void> _save() async {
    final reps = _match.state.reps.length;
    if (!widget.record || reps == 0) return;
    try {
      await _progress.record(
        Workout(
          startedAt: widget.duel.startsAt,
          reps: {widget.duel.exercise: reps},
        ),
      );
    } on Object catch (error) {
      debugPrint('Duelo não guardado: $error');
    }
  }

  void _onPhase(DuelMatchState state) {
    switch (state.phase) {
      case DuelPhase.waiting:
        break;
      case DuelPhase.running:
        unawaited(HapticFeedback.heavyImpact());
      case DuelPhase.finishing:
        unawaited(HapticFeedback.heavyImpact());
        _saved = _save();
        _closeDialog();
      case DuelPhase.done:
        unawaited(_showResult(state.result!));
    }
  }

  Future<void> _showResult(DuelResult result) async {
    await _saved;
    if (!mounted) return;
    _closeDialog();
    widget.onResult(context, result);
  }

  /// A pergunta de saída perde o sentido quando o duelo muda de fase.
  void _closeDialog() {
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent && route.isActive) {
      Navigator.of(context).popUntil((other) => other == route);
    }
  }

  Future<void> _leave() async {
    final (title, detail) = switch (_match.state) {
      DuelMatchState(phase: DuelPhase.finishing || DuelPhase.done) => (
        'Sair sem ver o resultado?',
        widget.duel.training
            ? 'O treino já terminou e não vale runas.'
            : widget.duel.friendly
            ? 'Você também sai da sala.'
            : 'Vale o último placar que chegou ao servidor.',
      ),
      _ when widget.duel.training => (
        'Sair do treino?',
        'O duelo de treino termina aqui. Você não perde runas.',
      ),
      _ when widget.duel.friendly => (
        'Sair da partida?',
        'Vale só o que você já fez, e você sai da sala.',
      ),
      _ => (
        'Sair do duelo?',
        'Vale só o que você já fez, e o rival continua até o fim.',
      ),
    };
    final leave = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Ficar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) unawaited(_leave());
    },
    child: Scaffold(
      body: MultiBlocListener(
        listeners: [
          BlocListener<DuelCubit, DuelMatchState>(
            bloc: _match,
            listenWhen: (a, b) => a.phase != b.phase,
            listener: (_, state) => _onPhase(state),
          ),
          BlocListener<DuelCubit, DuelMatchState>(
            bloc: _match,
            // Um som por repetição e nos três últimos segundos da espera.
            listenWhen: (a, b) =>
                b.reps.length > a.reps.length ||
                (b.phase == DuelPhase.waiting &&
                    b.seconds <= 3 &&
                    b.seconds != a.seconds),
            listener: (_, _) => SystemSound.play(SystemSoundType.click),
          ),
        ],
        child: BlocBuilder<WorkoutCubit, WorkoutState>(
          bloc: _workout,
          builder: (context, workout) => BlocBuilder<DuelCubit, DuelMatchState>(
            bloc: _match,
            builder: (context, match) => _build(context, workout, match),
          ),
        ),
      ),
    ),
  );

  Widget _build(
    BuildContext context,
    WorkoutState workout,
    DuelMatchState match,
  ) {
    final size = MediaQuery.sizeOf(context);
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final error = workout.error;

    final top = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.duel.teams)
          TeamScoreboard(
            duel: widget.duel,
            score: match.score,
            seconds: match.clock,
            running: match.phase == DuelPhase.running,
            compact: landscape,
          )
        else
          DuelScoreboard(
            duel: widget.duel,
            mine: match.reps.length,
            rival: match.rivalReps,
            rivalLeft: match.rivalLeft,
            seconds: match.clock,
            running: match.phase == DuelPhase.running,
            compact: landscape,
          ),
        if (error != null && match.phase == DuelPhase.waiting)
          _Notice(
            icon: Icons.timer_outlined,
            text: 'COMEÇA EM ${match.seconds}',
            color: AppColors.gold,
          )
        else if (match.offline && match.phase == DuelPhase.running)
          const _Notice(
            icon: Icons.wifi_off,
            text: 'SEM CONEXÃO. CONTINUE!',
            color: AppColors.gold,
          )
        else if (match.rivalLeft &&
            (match.team?.rivalMateLeft ?? true) &&
            match.phase == DuelPhase.running)
          _Notice(
            icon: Icons.logout,
            text: widget.duel.teams
                ? 'OS RIVAIS SAÍRAM. VÁ ATÉ O FIM!'
                : 'O RIVAL SAIU. VÁ ATÉ O FIM!',
            color: AppColors.good,
          )
        else if (widget.source is! CameraPoseSource &&
            match.phase == DuelPhase.running)
          const _Notice(
            icon: Icons.smart_display_outlined,
            text: 'DEMONSTRAÇÃO',
            color: AppColors.muted,
          ),
      ],
    );
    final waiting = match.phase == DuelPhase.waiting;
    final exit = OutlinedButton(
      onPressed: _leave,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 48),
      ),
      child: const Text('SAIR'),
    );
    final side = min(300.0, size.width * 0.4);

    final Widget body;
    if (error != null) {
      body = SingleChildScrollView(
        child: PoseErrorView(
          error: error,
          onRetry: _workout.start,
          onBack: _leave,
        ),
      );
    } else if (waiting) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Center(
              child: _Countdown(
                seconds: match.seconds,
                exercise: widget.duel.exercise,
                ready: workout.status == PoseStatus.tracking,
                landscape: landscape,
              ),
            ),
          ),
          SizedBox(width: landscape ? side : null, child: exit),
        ],
      );
    } else {
      body = Align(
        alignment: Alignment.bottomRight,
        child: SizedBox(
          width: landscape ? side : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (match.phase == DuelPhase.running)
                Flexible(
                  child: ConstrainedBox(
                    // Em tela baixa o contador encolhe e deixa ver o corpo.
                    constraints: BoxConstraints(
                      maxHeight: landscape
                          ? double.infinity
                          : size.height * 0.32,
                    ),
                    child: _Counter(workout: workout, reps: match.reps),
                  ),
                ),
              const SizedBox(height: 10),
              exit,
            ],
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        if (error == null && !_paused)
          PoseVideo(
            source: widget.source,
            state: workout,
            landscape: landscape,
          ),
        if (error == null && waiting)
          ColoredBox(color: AppColors.ink.withValues(alpha: 0.6)),
        SafeArea(
          minimum: const EdgeInsets.all(10),
          child: Column(
            children: [
              top,
              Expanded(child: body),
            ],
          ),
        ),
        if (error == null && match.phase == DuelPhase.running)
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: match.seconds == Duel.length.inSeconds ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: const _Shout('VAI!', color: AppColors.ice),
            ),
          ),
        if (match.phase == DuelPhase.finishing || match.phase == DuelPhase.done)
          _Ending(
            match: match,
            landscape: landscape,
            onRetry: _match.retryFinish,
            onLeave: _leave,
          ),
      ],
    );
  }
}

/// Aviso curto logo abaixo do placar.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                text,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 14, color: color),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Contador e o que fazer agora.
class _Counter extends StatelessWidget {
  const _Counter({required this.workout, required this.reps});

  final WorkoutState workout;

  /// Só as que valem no duelo.
  final List<RepEvent> reps;

  String get _hint {
    if (workout.loading) return 'Abrindo a câmera...';
    final exercise = workout.exercise;
    return switch (workout.status) {
      PoseStatus.notVisible =>
        exercise == Exercise.pushUp
            ? 'Apareça inteiro na câmera'
            : 'Apareça inteiro, de lado',
      PoseStatus.notInPosition => exercise.positionHint,
      PoseStatus.tracking => switch (workout.phase) {
        RepPhase.waiting => exercise.startHint,
        RepPhase.extended => exercise.bendHint,
        RepPhase.bent => exercise.extendHint,
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    // O aquecimento antes do início não acende o fogo.
    final lit = reps.isNotEmpty;
    return FittedBox(
      fit: BoxFit.scaleDown,
      clipBehavior: Clip.none,
      child: Column(
        children: [
          // Folga para as chamas não baterem no placar.
          const SizedBox(height: 32),
          SizedBox.square(
            dimension: 210,
            child: FittedBox(
              clipBehavior: Clip.none,
              child: RepGauge(
                reps: reps,
                exercise: workout.exercise,
                angle: workout.angle,
                heat: lit ? workout.heat : 0,
                level: lit ? workout.heatLevel : HeatLevel.cold,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _hint,
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
              fontSize: 38,
              color: workout.status == PoseStatus.tracking
                  ? AppColors.text
                  : AppColors.gold,
            ),
          ),
        ],
      ),
    );
  }
}

/// Palavra ou número enorme, para ler do chão.
class _Shout extends StatelessWidget {
  const _Shout(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          textScaler: TextScaler.noScaling,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            fontSize: 220,
            height: 1,
            color: color,
            shadows: const [Shadow(color: AppColors.ink, blurRadius: 24)],
          ),
        ),
      ),
    ),
  );
}

/// Espera do início: quanto falta e como se posicionar.
class _Countdown extends StatelessWidget {
  const _Countdown({
    required this.seconds,
    required this.exercise,
    required this.ready,
    required this.landscape,
  });

  final int seconds;
  final Exercise exercise;

  /// O corpo já aparece em posição.
  final bool ready;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.displayLarge;
    final number = Text(
      '$seconds',
      semanticsLabel: 'Começa em $seconds segundos',
      textScaler: TextScaler.noScaling,
      style: style?.copyWith(
        fontSize: 240,
        height: 1,
        color: seconds <= 3 ? AppColors.ice : AppColors.text,
      ),
    );
    final hint = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'PREPARE-SE',
          textAlign: TextAlign.center,
          style: style?.copyWith(fontSize: 32, color: AppColors.muted),
        ),
        const SizedBox(height: 4),
        Text(
          ready ? 'EM POSIÇÃO!' : exercise.positionHint.toUpperCase(),
          textAlign: TextAlign.center,
          style: style?.copyWith(
            fontSize: 46,
            color: ready ? AppColors.good : AppColors.gold,
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.all(14),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: landscape
            ? Row(
                children: [
                  number,
                  const SizedBox(width: 32),
                  SizedBox(width: 340, child: hint),
                ],
              )
            : Column(
                children: [
                  number,
                  const SizedBox(height: 12),
                  SizedBox(width: 340, child: hint),
                ],
              ),
      ),
    );
  }
}

/// Fim do tempo: espera o resultado ou oferece enviar de novo.
class _Ending extends StatelessWidget {
  const _Ending({
    required this.match,
    required this.landscape,
    required this.onRetry,
    required this.onLeave,
  });

  final DuelMatchState match;
  final bool landscape;
  final VoidCallback onRetry;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final error = match.error;
    final score = FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: [
          Text(
            'TEMPO!',
            textScaler: TextScaler.noScaling,
            style: theme.displayLarge?.copyWith(fontSize: 110),
          ),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${match.score.ours}',
                  style: const TextStyle(color: DuelScoreboard.myColor),
                ),
                const TextSpan(text: '  x  '),
                TextSpan(
                  text: '${match.score.theirs}',
                  style: const TextStyle(color: DuelScoreboard.rivalColor),
                ),
              ],
            ),
            textScaler: TextScaler.noScaling,
            style: theme.displayLarge?.copyWith(fontSize: 64),
          ),
        ],
      ),
    );
    final next = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (error == null) ...[
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Conferindo o placar final...',
            textAlign: TextAlign.center,
            style: theme.bodyLarge,
          ),
        ] else ...[
          Text(
            error.message,
            textAlign: TextAlign.center,
            style: theme.bodyLarge?.copyWith(color: AppColors.text),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('ENVIAR DE NOVO'),
          ),
        ],
        const SizedBox(height: 8),
        TextButton(onPressed: onLeave, child: const Text('Sair')),
      ],
    );

    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.94),
      child: SafeArea(
        minimum: const EdgeInsets.all(24),
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: landscape ? 720 : 420),
              child: landscape
                  ? Row(
                      children: [
                        Expanded(child: score),
                        const SizedBox(width: 32),
                        Expanded(child: next),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [score, const SizedBox(height: 20), next],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
