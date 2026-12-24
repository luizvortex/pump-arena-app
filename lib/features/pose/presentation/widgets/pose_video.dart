import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../data/camera_pose_source.dart';
import '../../domain/exercise_analyzer.dart';
import '../../domain/pose_source.dart';
import '../cubit/workout_cubit.dart';
import 'skeleton_painter.dart';

/// Vídeo de ponta a ponta, que se dissolve no fundo atrás do contador.
///
/// Em pé ocupa toda a largura; deitado, toda a altura. Assim o corpo nunca é
/// cortado nas laterais e o usuário vê exatamente o que a câmera enxerga.
class PoseVideo extends StatelessWidget {
  const PoseVideo({
    super.key,
    required this.source,
    required this.state,
    required this.landscape,
    this.scene = 'caverna-goblins.webp',
    this.behind,
  });

  final PoseSource source;
  final WorkoutState state;
  final bool landscape;

  /// Fundo da demonstração, quando não há câmera.
  final String scene;

  /// O que aparece entre o vídeo e o esqueleto, para o tamanho do quadro.
  final Widget Function(Size frame)? behind;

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
                ?behind?.call(size),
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
      Image.asset('assets/game/scenes/$scene', fit: BoxFit.cover),
    );
  }
}
