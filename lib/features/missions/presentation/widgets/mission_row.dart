import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../domain/mission.dart';

/// Missão com barra de progresso, que avança sozinha.
class MissionRow extends StatelessWidget {
  const MissionRow(this.mission, {super.key});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final complete = mission.complete;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: MergeSemantics(
        child: SurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconTile(
                complete ? Icons.check : mission.icon,
                color: complete ? AppColors.good : mission.color,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: WholeWords(
                            child: Text(
                              mission.title,
                              style: text.labelLarge?.copyWith(fontSize: 15),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Prize(xp: mission.xp, earned: complete),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Meter(
                            mission.done / mission.goal,
                            color: complete ? AppColors.good : AppColors.ice,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${mission.done} de ${mission.goal}',
                          style: text.bodyLarge?.copyWith(
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Algo que a própria pessoa marca. Com meta maior que 1, soma e tira;
/// senão, marca e desmarca.
class CheckCard extends StatelessWidget {
  const CheckCard({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.done,
    required this.goal,
    required this.onChange,
    this.onEdit,
    this.editTooltip,
  });

  final IconData icon;
  final String title;
  final String detail;
  final int done;
  final int goal;

  /// Recebe 1 para somar e -1 para tirar.
  final ValueChanged<int> onChange;
  final VoidCallback? onEdit;
  final String? editTooltip;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final complete = done >= goal;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            IconTile(icon, color: complete ? AppColors.good : AppColors.ice),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WholeWords(
                    child: Text(
                      title,
                      style: text.labelLarge?.copyWith(fontSize: 15),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: text.bodyLarge?.copyWith(
                      fontSize: 13,
                      height: 1.3,
                      color: complete ? AppColors.good : null,
                    ),
                  ),
                ],
              ),
            ),
            if (onEdit case final edit?)
              IconButton(
                tooltip: editTooltip,
                onPressed: edit,
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: AppColors.muted,
              ),
            if (goal > 1 && done > 0)
              IconButton(
                tooltip: 'Tirar de $title',
                onPressed: () => onChange(-1),
                icon: const Icon(Icons.remove),
                color: AppColors.muted,
              ),
            const SizedBox(width: 4),
            _main(complete),
          ],
        ),
      ),
    );
  }

  Widget _main(bool complete) {
    final counting = goal > 1;
    return IconButton(
      tooltip: complete
          ? (counting ? '$title: completo' : 'Desmarcar $title')
          : (counting ? 'Somar em $title' : 'Marcar $title'),
      onPressed: complete
          ? (counting ? null : () => onChange(-1))
          : () => onChange(1),
      icon: Icon(complete || !counting ? Icons.check : Icons.add),
      style: IconButton.styleFrom(
        foregroundColor: complete ? AppColors.ink : AppColors.ice,
        minimumSize: const Size.square(48),
        backgroundColor: complete ? AppColors.good : null,
        disabledBackgroundColor: AppColors.good,
        disabledForegroundColor: AppColors.ink,
        side: complete
            ? null
            : const BorderSide(color: AppColors.ice, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class Prize extends StatelessWidget {
  const Prize({super.key, required this.xp, required this.earned});

  final int xp;
  final bool earned;

  @override
  Widget build(BuildContext context) => Text(
    '+$xp XP',
    style: Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: 13,
      color: earned ? AppColors.good : AppColors.gold,
    ),
  );
}
