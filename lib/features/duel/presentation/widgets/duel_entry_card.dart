import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../hunter/domain/avatar.dart';
import 'versus_art.dart';

/// Entrada do duelo, no alto da aba Portais.
class DuelEntryCard extends StatelessWidget {
  const DuelEntryCard({super.key, required this.onTap});

  final VoidCallback onTap;

  static const _me = Avatar();
  static const _rival = Avatar(
    skin: 6,
    hair: HairStyle.buzz,
    beard: Beard.full,
    outfit: Outfit.armor,
  );
  static const _artWidth = 128.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: AppColors.ice.withValues(alpha: 0.45),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              // A arte acompanha a altura do texto e some para a direita.
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: _artWidth,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (area) => const LinearGradient(
                    stops: [0.8, 1],
                    colors: [Colors.white, Colors.transparent],
                  ).createShader(area),
                  child: const VersusArt(me: _me, rival: _rival, boltWidth: 4),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 128),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    _artWidth + 10,
                    12,
                    14,
                    12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DUELO',
                              style: text.labelLarge?.copyWith(
                                fontSize: 13,
                                letterSpacing: 2,
                                color: AppColors.ice,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'ENFRENTE UM RIVAL',
                              style: text.displayLarge?.copyWith(
                                fontSize: 26,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '60 segundos. Mais repetições vence.',
                              style: text.bodyLarge?.copyWith(
                                fontSize: 14,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.muted),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
