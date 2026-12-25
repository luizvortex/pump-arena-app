import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../account/domain/account.dart';
import '../../../account/presentation/widgets/account_tile.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../items/presentation/widgets/bag_view.dart';
import '../../../progress/domain/attribute.dart';
import '../../../progress/domain/progress.dart';
import '../../../progress/presentation/widgets/attributes_panel.dart';
import '../../domain/hunter.dart';
import '../widgets/hunter_stage.dart';
import '../widgets/plan_charts.dart';

/// Partes da aba, na ordem em que aparecem.
enum HunterPart {
  attributes('Atributos', Icons.trending_up),
  bag('Mochila', Icons.backpack_outlined),
  forge('Forja', Icons.hardware_outlined),
  numbers('Treinos', Icons.bar_chart);

  const HunterPart(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// O Caçador: equipamento, atributos, mochila, forja e treinos.
class HunterPage extends StatefulWidget {
  const HunterPage({
    super.key,
    required this.hunter,
    required this.progress,
    required this.onSpend,
    required this.onReplayIntro,
    this.account,
  });

  final Hunter hunter;
  final Progress progress;
  final ValueChanged<Map<Attribute, int>> onSpend;
  final VoidCallback onReplayIntro;

  /// Nulo enquanto o app não tem servidor.
  final Account? account;

  @override
  State<HunterPage> createState() => _HunterPageState();
}

class _HunterPageState extends State<HunterPage> {
  HunterPart _part = HunterPart.attributes;

  @override
  Widget build(BuildContext context) {
    final HunterPage(:hunter, :progress) = widget;
    return Stack(
      children: [
        Positioned.fill(child: _Backdrop(hunter.hunterClass.color)),
        TabBody(
          children: [
            HunterStage(hunter: hunter, progress: progress),
            const SizedBox(height: 12),
            _PartPicker(
              selected: _part,
              notice: progress.points > 0 ? HunterPart.attributes : null,
              onChanged: (part) => setState(() => _part = part),
            ),
            ...switch (_part) {
              HunterPart.attributes => [
                const SizedBox(height: 14),
                AttributesPanel(
                  progress: progress,
                  hunterClass: hunter.hunterClass,
                  onSpend: widget.onSpend,
                ),
              ],
              HunterPart.bag => const [BagView()],
              HunterPart.forge => const [_Forge()],
              HunterPart.numbers => _numbers(context),
            },
          ],
        ),
      ],
    );
  }

  List<Widget> _numbers(BuildContext context) {
    final HunterPage(:hunter, :progress, :onReplayIntro) = widget;
    final text = Theme.of(context).textTheme;
    return [
      const SectionTitle('Seus números'),
      const SizedBox(height: 12),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, (value, label)) in [
              ('${progress.totalReps}', 'repetições'),
              ('${progress.workouts.length}', 'treinos'),
              ('${progress.record}', 'recorde'),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: SurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 6,
                  ),
                  child: Column(
                    children: [
                      WholeWords(
                        child: Text(
                          value,
                          style: text.displayLarge?.copyWith(fontSize: 32),
                        ),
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
      _LastWorkouts(progress),
      if (widget.account case final account?) ...[
        const SectionTitle('Sua conta'),
        const SizedBox(height: 12),
        AccountTile(account),
      ],
      const SectionTitle('Seu caminho'),
      const SizedBox(height: 12),
      PlanCharts(hunter: hunter),
      const SizedBox(height: 20),
      OutlinedButton(
        onPressed: onReplayIntro,
        child: const Text('Refazer registro'),
      ),
    ];
  }
}

/// Fundo escuro com a luz da classe atrás do Caçador.
class _Backdrop extends StatelessWidget {
  const _Backdrop(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: const Alignment(0, -0.35),
        radius: 0.95,
        colors: [
          color.withValues(alpha: 0.34),
          color.withValues(alpha: 0.1),
          color.withValues(alpha: 0),
        ],
        stops: const [0, 0.5, 1],
      ),
    ),
  );
}

class _PartPicker extends StatelessWidget {
  const _PartPicker({
    required this.selected,
    required this.onChanged,
    this.notice,
  });

  final HunterPart selected;
  final ValueChanged<HunterPart> onChanged;

  /// Parte com algo esperando pela pessoa.
  final HunterPart? notice;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        for (final part in HunterPart.values) ...[
          if (part.index > 0) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: part == selected,
              child: Material(
                color: part == selected ? AppColors.raised : AppColors.surface,
                shape: BeveledRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                  side: BorderSide(
                    color: part == selected ? AppColors.ice : AppColors.line,
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  onTap: () => onChanged(part),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 6,
                    ),
                    child: Column(
                      children: [
                        Badge(
                          isLabelVisible: part == notice,
                          backgroundColor: AppColors.gold,
                          smallSize: 9,
                          child: Icon(
                            part.icon,
                            size: 26,
                            color: part == selected
                                ? AppColors.ice
                                : AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            part.label,
                            style: text.labelLarge?.copyWith(
                              fontSize: 13,
                              color: part == selected
                                  ? AppColors.ice
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Ainda não existe.
class _Forge extends StatelessWidget {
  const _Forge();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          const IconTile(Icons.hardware_outlined, size: 72),
          const SizedBox(height: 16),
          Text(
            'Junte materiais e feitos para criar e melhorar itens.',
            textAlign: TextAlign.center,
            style: text.bodyLarge,
          ),
          const SizedBox(height: 10),
          Text(
            'Em breve',
            style: text.labelLarge?.copyWith(color: AppColors.ice),
          ),
        ],
      ),
    );
  }
}

/// Repetições dos últimos treinos, uma barra por treino.
class _LastWorkouts extends StatelessWidget {
  const _LastWorkouts(this.progress);

  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final workouts = progress.workouts;
    if (workouts.isEmpty) {
      return const ChartCard(
        title: 'Últimos treinos',
        detail: 'O primeiro aparece aqui.',
        child: SizedBox.shrink(),
      );
    }
    final reps = [
      for (final w in workouts.skip(max(0, workouts.length - 7))) w.total,
    ];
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
                      constraints: const BoxConstraints(maxWidth: 44),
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
