import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/keep_screen_on.dart';
import '../../../dungeon/domain/dungeon_run.dart';
import '../../../dungeon/presentation/widgets/enemy_pips.dart';
import '../../../dungeon/presentation/widgets/exercise_switch.dart';
import '../../../dungeon/presentation/widgets/floor_intro.dart';
import '../../../dungeon/presentation/widgets/strike_flash.dart';
import '../../../combat/domain/combat_engine.dart';
import '../../../combat/presentation/widgets/enemy_health_bar.dart';
import '../../../combat/presentation/widgets/enemy_view.dart';
import '../../../combat/presentation/widgets/hunter_health_bar.dart';
import '../../../progress/data/progress_store.dart';
import '../../../progress/domain/change.dart';
import '../../../progress/domain/workout.dart';
import '../../data/camera_pose_source.dart';
import '../../domain/exercise.dart';
import '../../domain/heat_meter.dart';
import '../../domain/pose_source.dart';
import '../../domain/exercise_analyzer.dart';
import '../../domain/rep_counter.dart';
import '../cubit/workout_cubit.dart';
import '../widgets/rep_gauge.dart';
import '../widgets/skeleton_painter.dart';
import 'workout_summary_page.dart';

class WorkoutPage extends StatefulWidget {
  const WorkoutPage({
    super.key,
    required this.source,
    this.exercise = Exercise.pushUp,
    this.run,
    this.onDefeated,
    this.record = true,
  });

  /// A página assume o controle e libera a fonte ao fechar.
  final PoseSource source;

  /// Do treino livre; na dungeon, cada inimigo pede o seu.
  final Exercise exercise;

  /// Nulo no treino livre.
  final DungeonRun? run;

  /// Recebe quantos inimigos do andar já caíram, a cada queda.
  final ValueChanged<int>? onDefeated;

  /// Falso na demonstração: ela não conta como treino.
  final bool record;

  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  late final WorkoutCubit _cubit = WorkoutCubit(
    widget.source,
    run: widget.run,
    exercise: widget.exercise,
  );
  late final AppLifecycleListener _lifecycle;
  final _progress = ProgressStore();
  final _startedAt = DateTime.now();
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    // onHide, e não onInactive: o pedido de permissão deixa o app inativo.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        // O sistema pode encerrar o app em segundo plano.
        if (!_finished) unawaited(_save());
        unawaited(_cubit.pause());
      },
      onShow: _cubit.start,
    );
    unawaited(keepScreenOn(true));
    unawaited(_cubit.start());
  }

  @override
  void dispose() {
    // Voltar pelo sistema também não perde o treino.
    if (!_finished) unawaited(_save());
    _lifecycle.dispose();
    unawaited(keepScreenOn(false));
    unawaited(_cubit.close());
    super.dispose();
  }

  static bool _over(DungeonState? dungeon) => dungeon?.finished ?? false;

  static int _strikes(WorkoutState state) => state.dungeon?.strikes.length ?? 0;

  /// Guarda o que foi feito até agora. Chamar de novo só atualiza.
  Future<Gain?> _save() async {
    final WorkoutState(:reps, :dungeon) = _cubit.state;
    if (!widget.record || reps.isEmpty) return null;
    final counts = <Exercise, int>{};
    for (final rep in reps) {
      counts[rep.exercise] = (counts[rep.exercise] ?? 0) + 1;
    }
    try {
      return await _progress.record(
        Workout(
          startedAt: _startedAt,
          reps: counts,
          portal: dungeon?.dungeon.day,
          cleared:
              dungeon != null &&
              dungeon.defeated == dungeon.floor.enemies.length,
        ),
      );
    } on Object catch (error) {
      debugPrint('Treino não guardado: $error');
      return null;
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    final reps = _cubit.state.reps;
    if (reps.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    final dungeon = _cubit.state.dungeon;
    final gain = _save();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutSummaryPage(
          reps: reps,
          dungeon: dungeon,
          gain: gain,
          recorded: widget.record,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MultiBlocListener(
        listeners: [
          BlocListener<WorkoutCubit, WorkoutState>(
            bloc: _cubit,
            listenWhen: (a, b) => b.reps.length > a.reps.length,
            listener: (_, _) => SystemSound.play(SystemSoundType.click),
          ),
          BlocListener<WorkoutCubit, WorkoutState>(
            bloc: _cubit,
            listenWhen: (a, b) =>
                (b.dungeon?.defeated ?? 0) > (a.dungeon?.defeated ?? 0),
            listener: (_, state) =>
                widget.onDefeated?.call(state.dungeon?.defeated ?? 0),
          ),
          BlocListener<WorkoutCubit, WorkoutState>(
            bloc: _cubit,
            listenWhen: (a, b) => _over(b.dungeon) && !_over(a.dungeon),
            listener: (_, _) => _finish(),
          ),
          BlocListener<WorkoutCubit, WorkoutState>(
            bloc: _cubit,
            listenWhen: (a, b) => _strikes(b) > _strikes(a),
            // Com o celular no chão, a vibração também se ouve.
            listener: (_, _) => HapticFeedback.heavyImpact(),
          ),
        ],
        child: BlocBuilder<WorkoutCubit, WorkoutState>(
          bloc: _cubit,
          builder: (context, state) {
            final error = state.error;
            if (error != null) {
              return _ErrorView(error: error, onRetry: _cubit.start);
            }
            final landscape =
                MediaQuery.orientationOf(context) == Orientation.landscape;
            return Stack(
              fit: StackFit.expand,
              children: [
                _VideoArea(
                  source: widget.source,
                  state: state,
                  landscape: landscape,
                ),
                _TopOverlay(
                  state: state,
                  demo: widget.source is! CameraPoseSource,
                  rightInset: landscape ? 300 : 0,
                ),
                Align(
                  alignment: landscape
                      ? Alignment.centerRight
                      : Alignment.bottomCenter,
                  child: SafeArea(
                    child: SizedBox(
                      width: landscape ? 300 : null,
                      child: _Panel(
                        state: state,
                        fireSpace: landscape ? 72 : 0,
                        onFinish: _finish,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: StrikeFlash(
                    strikes: state.dungeon?.strikes ?? const [],
                  ),
                ),
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: switch (state.dungeon) {
                      final run? when run.phase == RunPhase.intro => FloorIntro(
                        key: ValueKey(run.enemyIndex),
                        run: run,
                      ),
                      final run? when run.phase == RunPhase.switching =>
                        ExerciseSwitch(
                          key: const ValueKey('troca'),
                          exercise: run.battle.exercise,
                        ),
                      final run? when run.phase == RunPhase.fallen =>
                        const HunterFall(key: ValueKey('queda')),
                      _ => const SizedBox.shrink(),
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Vídeo de ponta a ponta, que se dissolve no fundo atrás do contador.
///
/// Em pé ocupa toda a largura; deitado, toda a altura. Assim o corpo nunca é
/// cortado nas laterais e o usuário vê exatamente o que a câmera enxerga.
class _VideoArea extends StatelessWidget {
  const _VideoArea({
    required this.source,
    required this.state,
    required this.landscape,
  });

  final PoseSource source;
  final WorkoutState state;
  final bool landscape;

  /// Os inimigos ficam ao fundo da cena, atrás do esqueleto do usuário.
  Widget _placeEnemies(BuildContext context, Size frame, DungeonState run) {
    final top = MediaQuery.paddingOf(context).top + (landscape ? 62 : 76);
    final left = landscape ? frame.width * 0.3 : 0.0;
    final width = frame.width - left;
    final height = frame.height * (landscape ? 0.62 : 0.66) - top;
    final companions = run.companions;

    // Frações da área: esquerda, largura e altura. Quem espera fica ao fundo.
    final (front, behind) = switch (companions.length) {
      0 => ((0.0, 1.0, 1.0), const <(double, double, double)>[]),
      1 => ((0.0, 0.68, 1.0), const [(0.46, 0.54, 0.86)]),
      _ => ((0.17, 0.66, 1.0), const [(0.55, 0.5, 0.82), (-0.05, 0.5, 0.82)]),
    };
    Rect area((double, double, double) f) =>
        Rect.fromLTWH(width * f.$1, 0, width * f.$2, height * f.$3);

    // A mesma chave acompanha o inimigo quando ele passa do fundo à frente.
    Widget place(
      int index,
      Rect rect,
      BattleState battle, {
      bool waiting = false,
    }) => AnimatedPositioned.fromRect(
      key: ValueKey(index),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      rect: rect,
      child: EnemyView(
        battle: battle,
        strikes: run.strikes.length,
        mirrored: index.isOdd,
        waiting: waiting,
      ),
    );

    return Positioned(
      top: top,
      height: height,
      left: left,
      width: width,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (i, enemy) in companions.indexed.toList().reversed)
            place(
              run.enemyIndex + 1 + i,
              area(behind[i]),
              BattleState(enemy: enemy, hp: enemy.hp),
              waiting: true,
            ),
          place(run.enemyIndex, area(front), run.battle),
        ],
      ),
    );
  }

  Widget _framed(BuildContext context, double aspectRatio, Widget video) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    final color = state.status == PoseStatus.tracking
        ? Theme.of(context).colorScheme.secondary
        : Colors.white54;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = landscape
            ? Size(constraints.maxHeight * aspectRatio, constraints.maxHeight)
            : Size(constraints.maxWidth, constraints.maxWidth / aspectRatio);
        return ClipRect(
          child: OverflowBox(
            alignment: landscape ? Alignment.centerLeft : Alignment.topCenter,
            minWidth: size.width,
            maxWidth: size.width,
            minHeight: size.height,
            maxHeight: size.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                video,
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: landscape
                          ? Alignment.centerLeft
                          : Alignment.topCenter,
                      end: landscape
                          ? Alignment.centerRight
                          : Alignment.bottomCenter,
                      stops: const [0.6, 0.98],
                      colors: [background.withValues(alpha: 0), background],
                    ),
                  ),
                ),
                if (state.dungeon case final run?)
                  _placeEnemies(context, size, run),
                CustomPaint(
                  painter: SkeletonPainter(frame: state.frame, color: color),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const spinner = Center(child: CircularProgressIndicator());
    if (state.loading) return spinner;

    final source = this.source;
    if (source is CameraPoseSource) {
      return ValueListenableBuilder(
        valueListenable: source.preview,
        builder: (context, camera, _) {
          if (camera == null) return spinner;
          final ratio = camera.value.aspectRatio;
          return _framed(
            context,
            landscape ? ratio : 1 / ratio,
            CameraPreview(camera),
          );
        },
      );
    }

    return _framed(
      context,
      state.frame?.aspectRatio ?? 2 / 3,
      Image.asset(
        'assets/game/scenes/'
        '${state.dungeon?.floor.scene ?? 'caverna-goblins.webp'}',
        fit: BoxFit.cover,
      ),
    );
  }
}

/// Vida do inimigo e aviso de demonstração, no alto da tela.
class _TopOverlay extends StatelessWidget {
  const _TopOverlay({
    required this.state,
    required this.demo,
    required this.rightInset,
  });

  final WorkoutState state;
  final bool demo;
  final double rightInset;

  @override
  Widget build(BuildContext context) {
    final run = state.dungeon;
    return Align(
      alignment: Alignment.topCenter,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xCC121212), Color(0x00121212)],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 14, 24 + rightInset, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (run != null) EnemyHealthBar(battle: run.battle),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [
                          if (demo) 'DEMONSTRAÇÃO',
                          ?run?.dungeon.rule?.title.toUpperCase(),
                        ].join('  ·  '),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white70,
                          fontSize: 11,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    if (run != null) EnemyPips(run: run),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.state,
    required this.fireSpace,
    required this.onFinish,
  });

  final WorkoutState state;

  /// Folga acima do contador, para as chamas não saírem da tela.
  final double fireSpace;
  final VoidCallback onFinish;

  String get _hint {
    if (state.loading) return 'Abrindo a câmera...';
    final battle = state.dungeon?.battle;
    if (battle != null) {
      if (battle.defeated) return 'DERROTADO!';
      final left = state.dungeon?.attackIn;
      if (left != null && left <= 2) return 'NÃO PARE! $left';
      if (battle.healing) return 'ELE ESTÁ SE CURANDO!';
    }
    return switch (state.status) {
      PoseStatus.notVisible =>
        state.exercise == Exercise.pushUp
            ? 'Apareça inteiro na câmera'
            : 'Apareça inteiro, de lado',
      PoseStatus.notInPosition => state.exercise.positionHint,
      PoseStatus.tracking => switch (state.phase) {
        RepPhase.waiting => state.exercise.startHint,
        RepPhase.extended => state.exercise.bendHint,
        RepPhase.bent => state.exercise.extendHint,
      },
    };
  }

  bool get _alert {
    final run = state.dungeon;
    return run != null && (run.battle.healing || (run.attackIn ?? 9) <= 2);
  }

  double get _minAmplitude => state.dungeon?.dungeon.rule?.minAmplitude ?? 0;

  /// A última repetição foi rasa demais para a regra do portal.
  bool get _missed =>
      state.reps.isNotEmpty && state.reps.last.amplitude < _minAmplitude;

  /// Retorno sobre a amplitude das últimas repetições.
  String get _praise {
    if (state.reps.isEmpty) return '';
    final percent = (state.reps.last.amplitude * 100).round();
    if (_missed) {
      return 'SEM DANO  ·  $percent% de ${(_minAmplitude * 100).round()}%';
    }
    final text = switch (state.heatLevel) {
      HeatLevel.fury => 'FÚRIA!',
      HeatLevel.burning => 'EM CHAMAS!',
      HeatLevel.warm => 'BOA AMPLITUDE',
      HeatLevel.cold => state.exercise.deeperHint,
    };
    final combo = state.dungeon?.battle.combo ?? 0;
    return [text, '$percent%', if (combo > 1) 'COMBO x$combo'].join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: FittedBox(
              clipBehavior: Clip.none,
              child: Column(
                children: [
                  SizedBox(height: fireSpace),
                  RepGauge(
                    reps: state.reps,
                    exercise: state.exercise,
                    angle: state.angle,
                    heat: state.heat,
                    level: state.heatLevel,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _hint,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 28,
                      color: _alert
                          ? const Color(0xFFFF5A36)
                          : state.status == PoseStatus.tracking
                          ? Colors.white
                          : Colors.amber,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _praise,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: switch (state.heatLevel) {
                        _ when _missed => AppColors.danger,
                        HeatLevel.cold => Colors.white60,
                        HeatLevel.fury => colors.secondary,
                        _ => const Color(0xFFFFA31A),
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (state.dungeon case final run?) ...[
            HunterHealthBar(health: run.health),
            const SizedBox(height: 14),
          ],
          OutlinedButton(
            onPressed: onFinish,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white38),
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              state.reps.isEmpty
                  ? 'Sair'
                  : state.dungeon == null
                  ? 'Encerrar treino'
                  : 'Sair e salvar',
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});

  final PoseSourceError error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, text) = switch (error) {
      PoseSourceError.permissionDenied => (
        'Sem acesso à câmera',
        'Libere a câmera para o Pump Arena nas configurações do celular e '
            'volte aqui.\n\nO vídeo é analisado no próprio aparelho: nada é '
            'gravado nem enviado.',
      ),
      PoseSourceError.noCamera => (
        'Nenhuma câmera encontrada',
        'Este aparelho não tem uma câmera que o app possa usar.',
      ),
      PoseSourceError.unavailable => (
        'A câmera não abriu',
        'Feche outros apps que estejam usando a câmera e tente de novo.',
      ),
    };

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.no_photography_outlined,
            size: 64,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('TENTAR DE NOVO'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Voltar',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}
