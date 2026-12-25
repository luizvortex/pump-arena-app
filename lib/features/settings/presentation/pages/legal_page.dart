import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../domain/legal_text.dart';

/// Um texto longo do app, em partes curtas.
class LegalPage extends StatelessWidget {
  const LegalPage(this.legal, {super.key});

  final LegalText legal;

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 15);
    return GamePage(
      title: legal.title,
      children: [
        Text(legal.intro, style: body),
        const SizedBox(height: 16),
        SurfaceCard(
          border: AppColors.ice,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  legal.highlight,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontSize: 18),
                ),
              ),
              for (final (icon, text) in legal.promises) PromiseRow(icon, text),
            ],
          ),
        ),
        for (final section in legal.sections) ...[
          SectionTitle(section.title),
          const SizedBox(height: 12),
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, line) in section.lines.indexed) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Text(line, style: body),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Ícone e uma frase, no cartão em destaque.
class PromiseRow extends StatelessWidget {
  const PromiseRow(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: AppColors.ice),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontSize: 15,
              color: AppColors.text,
            ),
          ),
        ),
      ],
    ),
  );
}
