import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/keep_screen_on.dart';
import '../../data/camera_pose_source.dart';
import '../../domain/pose_source.dart';
import '../../domain/push_up_analyzer.dart';
import '../../domain/rep_counter.dart';
import '../cubit/workout_cubit.dart';
import '../widgets/depth_meter.dart';
import '../widgets/skeleton_painter.dart';
import 'workout_summary_page.dart';

class WorkoutPage extends StatefulWidget {
  const WorkoutPage({super.key, required this.source});

  /// A página assume o controle e libera a fonte ao fechar.
  final PoseSource source;

  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  late final WorkoutCubit _cubit = WorkoutCubit(widget.source);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // onHide, e não onInactive: o pedido de permissão deixa o app inativo.
    _lifecycle = AppLifecycleListener(
      onHide: _cubit.pause,
      onShow: _cubit.start,
    );
    unawaited(keepScreenOn(true));
    unawaited(_cubit.start());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(keepScreenOn(false));
    unawaited(_cubit.close());
    super.dispose();
  }

  void _finish() {
    final reps = _cubit.state.reps;
    if (reps.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => WorkoutSummaryPage(reps: reps)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<WorkoutCubit, WorkoutState>(
          bloc: _cubit,
          listenWhen: (a, b) => b.reps.length > a.reps.length,
          listener: (_, _) => SystemSound.play(SystemSoundType.click),
          builder: (context, state) {
            final error = state.error;
            if (error != null) {
              return _ErrorView(error: error, onRetry: _cubit.start);
            }
            final video = _VideoArea(source: widget.source, state: state);
            final panel = _Panel(state: state, onFinish: _finish);
            final landscape =
                MediaQuery.orientationOf(context) == Orientation.landscape;
            return landscape
                ? Row(
                    children: [
                      Expanded(child: video),
                      SizedBox(width: 280, child: panel),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: video),
                      panel,
                    ],
                  );
          },
        ),
      ),
    );
  }
}

class _VideoArea extends StatelessWidget {
  const _VideoArea({required this.source, required this.state});

  final PoseSource source;
  final WorkoutState state;

  @override
  Widget build(BuildContext context) {
    final source = this.source;
    final color = state.status == PoseStatus.tracking
        ? Theme.of(context).colorScheme.secondary
        : Colors.white54;

    // O quadro aparece inteiro, sem corte: o usuário precisa ver se cabe nele.
    Widget framed(double aspectRatio, Widget background) => Center(
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            background,
            CustomPaint(
              painter: SkeletonPainter(frame: state.frame, color: color),
            ),
          ],
        ),
      ),
    );

    const spinner = Center(child: CircularProgressIndicator());
    if (state.loading) return spinner;

    if (source is CameraPoseSource) {
      return ValueListenableBuilder(
        valueListenable: source.preview,
        builder: (context, camera, _) {
          if (camera == null) return spinner;
          final landscape =
              MediaQuery.orientationOf(context) == Orientation.landscape;
          final ratio = camera.value.aspectRatio;
          return framed(landscape ? ratio : 1 / ratio, CameraPreview(camera));
        },
      );
    }

    return framed(
      state.frame?.aspectRatio ?? 9 / 16,
      Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/game/scenes/caverna-goblins.webp',
            fit: BoxFit.cover,
          ),
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'DEMONSTRAÇÃO',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white70,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.state, required this.onFinish});

  final WorkoutState state;
  final VoidCallback onFinish;

  String get _hint {
    if (state.loading) return 'Abrindo a câmera...';
    return switch (state.status) {
      PoseStatus.notVisible => 'Apareça inteiro, de lado',
      PoseStatus.notInPosition => 'Fique em posição de flexão',
      PoseStatus.tracking => switch (state.phase) {
        RepPhase.waiting => 'Estenda os braços',
        RepPhase.up => 'DESÇA',
        RepPhase.down => 'SUBA',
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = state.reps.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            child: Text(
              _hint,
              style: theme.textTheme.titleLarge?.copyWith(
                color: state.status == PoseStatus.tracking
                    ? theme.colorScheme.secondary
                    : Colors.amber,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Grande para ser lido a 2 metros.
              Flexible(
                child: FittedBox(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(count),
                    tween: Tween(begin: count == 0 ? 1 : 1.35, end: 1),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutBack,
                    builder: (_, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Text(
                      '$count',
                      semanticsLabel: '$count flexões',
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: 136,
                        height: 1.15,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 28),
              DepthMeter(
                angle: state.elbowAngle,
                thresholds: RepThresholds.pushUp,
              ),
            ],
          ),
          const SizedBox(height: 12),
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
            child: Text(count == 0 ? 'Sair' : 'Encerrar treino'),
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
