import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/whole_words.dart';

/// Corpo rolável das abas, com folga para o menu.
class TabBody extends StatelessWidget {
  const TabBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.paddingOf(context).bottom + 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ),
  );
}

/// Nome da aba e o ouro do jogador.
class TabTitle extends StatelessWidget {
  const TabTitle(this.title, {super.key, required this.gold});

  final String title;
  final int gold;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: WholeWords(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.displayLarge?.copyWith(fontSize: 32),
          ),
        ),
      ),
      GoldChip(gold),
    ],
  );
}

class GoldChip extends StatelessWidget {
  const GoldChip(this.gold, {super.key});

  final int gold;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: GoldAmount(gold),
  );
}

/// Moeda e valor em ouro.
class GoldAmount extends StatelessWidget {
  const GoldAmount(this.gold, {super.key, this.size = 14});

  final int gold;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$gold de ouro',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/game/market/moeda.webp',
          width: size * 1.35,
          height: size * 1.35,
          filterQuality: FilterQuality.medium,
        ),
        SizedBox(width: size * 0.4),
        Text(
          '$gold',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontSize: size,
            color: AppColors.gold,
          ),
        ),
      ],
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: WholeWords(
              child: Text(
                title.toUpperCase(),
                style: Theme.of(
                  context,
                ).textTheme.displayLarge?.copyWith(fontSize: 23),
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}
