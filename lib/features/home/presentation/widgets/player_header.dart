import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../../core/widgets/meter.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/widgets/avatar_layers.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';
import '../../../progress/domain/progress.dart';
import 'tab_scaffold.dart';

/// Quem joga: rosto, nível, ouro e, na ranqueada, runas.
class PlayerHeader extends StatelessWidget {
  const PlayerHeader({
    super.key,
    required this.hunter,
    required this.progress,
    required this.onTap,
    this.runes,
    this.runeColor,
  });

  final Hunter hunter;
  final Progress progress;
  final VoidCallback onTap;

  /// Runas do modo escolhido, e a cor dele.
  final int? runes;
  final Color? runeColor;

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    final text = Theme.of(context).textTheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Abrir perfil',
            excludeSemantics: true,
            onTap: onTap,
            child: GestureDetector(
              onTap: onTap,
              child: AvatarView(
                avatar: hunter.avatar,
                size: 48,
                radius: 13,
                zoom: AvatarLayers.closeUp,
                accent: hunter.hunterClass.color,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hunter.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    [
                      if (progress.rank case final rank?) 'Rank ${rank.letter}',
                      'Nível ${level.number}',
                    ].join(' · '),
                    style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
                  ),
                ),
                const SizedBox(height: 4),
                Meter(level.xp / level.needed, height: 6),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _Chip(child: GoldAmount(progress.gold)),
          if (runes case final runes?) ...[
            const SizedBox(width: 6),
            _Chip(child: RuneAmount(runes, color: runeColor)),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.surface.withValues(alpha: 0.93),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.line),
    ),
    child: child,
  );
}

/// Runa e quantidade.
class RuneAmount extends StatelessWidget {
  const RuneAmount(this.runes, {super.key, this.color});

  final int runes;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$runes runas',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GameIcon(GameSymbol.rune, size: 19, color: color),
        const SizedBox(width: 5),
        Text(
          '$runes',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 14),
        ),
      ],
    ),
  );
}
