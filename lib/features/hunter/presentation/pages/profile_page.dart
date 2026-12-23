import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../domain/hunter.dart';
import '../widgets/avatar_view.dart';
import '../widgets/plan_charts.dart';

/// Carta, atributos e treinos do Caçador.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.hunter,
    required this.onReplayIntro,
  });

  final Hunter hunter;
  final VoidCallback onReplayIntro;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return TabBody(
      children: [
        _Card(hunter: hunter),
        const SectionTitle('Atributos'),
        const SizedBox(height: 4),
        for (final (name, value) in Sample.attributes)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    name,
                    style: text.bodyLarge?.copyWith(fontSize: 15, height: 1.3),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Meter(
                    value / Sample.maxAttribute,
                    color: AppColors.fire,
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    '$value',
                    textAlign: TextAlign.right,
                    style: text.labelLarge?.copyWith(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        const SectionTitle('Seus números'),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (value, label)) in Sample.totals.indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: SurfaceCard(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 6,
                    ),
                    child: Column(
                      children: [
                        Text(
                          value,
                          style: text.displayLarge?.copyWith(fontSize: 32),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: text.bodyLarge?.copyWith(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _LastWorkouts(),
        const SizedBox(height: 14),
        const SampleNotice(),
        const SectionTitle('Seu caminho'),
        const SizedBox(height: 12),
        PlanCharts(hunter: hunter),
        const SizedBox(height: 20),
        OutlinedButton(
          onPressed: onReplayIntro,
          child: const Text('Refazer registro'),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.hunter});

  final Hunter hunter;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.bodyLarge?.copyWith(fontSize: 13, height: 1.3);
    final hunterClass = hunter.hunterClass;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      // Por cima, para a borda não ser coberta pelo retrato.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: hunterClass.color, width: 2),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 210,
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.75),
              clipBehavior: Clip.hardEdge,
              child: AvatarView(
                avatar: hunter.avatar,
                radius: 0,
                accent: hunterClass.color,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    hunter.name.toUpperCase(),
                    style: text.displayLarge?.copyWith(fontSize: 38),
                  ),
                ),
                const SizedBox(height: 4),
                _pair(
                  Text(
                    hunterClass.label,
                    style: text.labelLarge?.copyWith(color: hunterClass.color),
                  ),
                  Text('Rank ainda não revelado', style: small),
                ),
                const SizedBox(height: 16),
                _pair(
                  Text(
                    'Nível ${Sample.level}',
                    style: text.labelLarge?.copyWith(fontSize: 14),
                  ),
                  Text('${Sample.xp} de ${Sample.levelXp} XP', style: small),
                ),
                const SizedBox(height: 7),
                const Meter(Sample.xp / Sample.levelXp),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Um em cada ponta; com letra grande, um embaixo do outro.
  static Widget _pair(Widget left, Widget right) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [left, right],
    ),
  );
}

/// Repetições dos últimos treinos, uma barra por treino.
class _LastWorkouts extends StatelessWidget {
  const _LastWorkouts();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const reps = Sample.lastWorkouts;
    final top = reps.reduce(max);
    return Semantics(
      label: 'Repetições nos últimos treinos: ${reps.join(', ')}',
      excludeSemantics: true,
      child: ChartCard(
        title: 'Últimos treinos',
        detail: 'Repetições em cada um',
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, n) in reps.indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '$n',
                      textScaler: TextScaler.noScaling,
                      style: text.labelLarge?.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      height: 84 * n / top,
                      decoration: const BoxDecoration(
                        color: AppColors.fire,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
