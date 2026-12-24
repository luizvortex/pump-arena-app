import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../hunter/domain/avatar.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';
import 'versus_bolt.dart';

/// Os dois Caçadores frente a frente, separados por um raio. Preenche a área.
class VersusArt extends StatelessWidget {
  const VersusArt({
    super.key,
    required this.me,
    required this.rival,
    this.progress = 1,
    this.boltWidth = 9,
  });

  final Avatar me;
  final Avatar rival;

  /// 0 = os dois fora da tela, 1 = no lugar.
  final double progress;
  final double boltWidth;

  @override
  Widget build(BuildContext context) {
    final enter = Curves.easeOutCubic.transform((progress / 0.6).clamp(0, 1));
    final strike = ((progress - 0.45) / 0.35).clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            final wide = size.width >= size.height;
            // Cada retrato é grande o bastante para passar do raio.
            final portrait = wide
                ? max(size.width * 0.62, size.height * 1.05)
                : max(size.height * 0.7, size.width * 1.25);
            final away = (1 - enter) * size.longestSide * 0.6;

            Widget half(Avatar avatar, Color color, {required bool first}) {
              final left = wide
                  ? size.width * (first ? 0.24 : 0.76) - portrait / 2
                  : size.width * (first ? 0.62 : 0.38) - portrait / 2;
              final top = wide
                  ? (size.height - portrait) * 0.3
                  : first
                  ? 0.0
                  // Desce um pouco, para o raio não cobrir os olhos.
                  : size.height - portrait * 0.9;
              return ClipPath(
                clipper: BoltClipper(first: first),
                child: ColoredBox(
                  color: AppColors.surface,
                  child: Stack(
                    children: [
                      Positioned(
                        left: left + (first ? -away : away),
                        top: top,
                        child: AvatarView(
                          avatar: avatar,
                          size: portrait,
                          accent: color,
                          radius: 0,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                half(me, AppColors.ice, first: true),
                half(rival, AppColors.danger, first: false),
                CustomPaint(
                  painter: BoltPainter(width: boltWidth, progress: strike),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
