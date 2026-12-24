import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/game_icons.dart';

/// Lugar reservado: o clã vem depois da ranqueada.
class ClanPage extends StatelessWidget {
  const ClanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/game/story/5-portal.webp',
            fit: BoxFit.cover,
            opacity: const AlwaysStoppedAnimation(0.35),
            excludeFromSemantics: true,
          ),
        ),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  const GameIcon(GameSymbol.clan, size: 96),
                  const SizedBox(height: 18),
                  Text('CLÃ', style: text.displayLarge?.copyWith(fontSize: 52)),
                  const SizedBox(height: 6),
                  Text(
                    'EM BREVE',
                    style: text.labelLarge?.copyWith(
                      letterSpacing: 3,
                      color: AppColors.gold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Aqui você vai treinar junto com outros Caçadores.',
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(color: AppColors.text),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
