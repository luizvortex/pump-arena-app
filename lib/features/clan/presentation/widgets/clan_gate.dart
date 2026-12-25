import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../domain/crest.dart';
import 'clan_parts.dart';
import 'crest_view.dart';

/// Brasões em leque, só de enfeite.
class CrestFan extends StatelessWidget {
  const CrestFan({super.key, this.size = 128});

  final double size;

  static const _left = Crest(
    shape: CrestShape.kite,
    field: CrestField.chevron,
    symbol: CrestSymbol.wolf,
    colorA: CrestColor.navy,
    colorB: CrestColor.violet,
  );
  static const _middle = Crest(
    field: CrestField.rays,
    symbol: CrestSymbol.dragon,
    frame: CrestFrame.gold,
    colorA: CrestColor.navy,
    colorB: CrestColor.blue,
    colorC: CrestColor.ice,
  );
  static const _right = Crest(
    shape: CrestShape.iberian,
    field: CrestField.bend,
    symbol: CrestSymbol.axe,
    colorA: CrestColor.crimson,
    colorB: CrestColor.coal,
    colorC: CrestColor.gold,
  );

  @override
  Widget build(BuildContext context) {
    Widget side(Crest crest, double way) => Transform.translate(
      offset: Offset(way * size * 0.56, size * 0.1),
      child: Transform.rotate(
        angle: way * 0.2,
        child: CrestView(crest, size: size * 0.74),
      ),
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: size * 2,
        height: size * 1.1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    AppColors.ice.withValues(alpha: 0.35),
                    AppColors.ice.withValues(alpha: 0),
                  ],
                ),
              ),
              child: SizedBox(width: size * 2, height: size * 1.1),
            ),
            side(_left, -1),
            side(_right, 1),
            CrestView(_middle, size: size),
          ],
        ),
      ),
    );
  }
}

/// Aba sem clã para mostrar: diz por quê e o que dá para fazer.
class ClanGate extends StatelessWidget {
  const ClanGate({
    super.key,
    required this.above,
    required this.detail,
    this.action,
    this.onTap,
    this.onGuest,
    this.loading = false,
  });

  final String above;
  final String detail;
  final String? action;
  final VoidCallback? onTap;

  /// Entrar sem conta; nulo quando não dá.
  final VoidCallback? onGuest;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Stack(
      children: [
        const Positioned.fill(
          child: ClanBackdrop('5-portal.webp', strength: 0.75),
        ),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    const CrestFan(size: 140),
                    const SizedBox(height: 14),
                    Text(
                      'CLÃ',
                      style: text.displayLarge?.copyWith(fontSize: 60),
                    ),
                    Text(
                      above,
                      textAlign: TextAlign.center,
                      style: text.labelLarge?.copyWith(
                        fontSize: 14,
                        letterSpacing: 2.5,
                        color: AppColors.ice,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      detail,
                      textAlign: TextAlign.center,
                      style: text.bodyLarge?.copyWith(color: AppColors.text),
                    ),
                    const SizedBox(height: 26),
                    if (loading)
                      const SizedBox.square(
                        dimension: 34,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    else if (action case final action?)
                      SizedBox(
                        height: 76,
                        width: double.infinity,
                        child: GameButton(title: action, onTap: onTap),
                      ),
                    if (onGuest case final onGuest? when !loading) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: onGuest,
                          child: const Text('Entrar sem conta'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
