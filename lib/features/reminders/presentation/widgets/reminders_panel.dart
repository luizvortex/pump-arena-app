import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/pick_time.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../missions/domain/habit.dart';
import '../../../missions/domain/routine.dart';
import '../../domain/reminder_plan.dart';
import '../../domain/reminders.dart';

/// Liga e desliga os avisos do celular.
class RemindersPanel extends StatelessWidget {
  const RemindersPanel({
    super.key,
    required this.routine,
    required this.onChanged,
    required this.onAllow,
  });

  final Routine routine;
  final ValueChanged<Reminders> onChanged;

  /// Pede a permissão do celular antes de ligar um aviso.
  final Future<bool> Function() onAllow;

  Reminders get _reminders => routine.reminders;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _row(
        context,
        icon: Icons.fitness_center,
        title: 'Treino',
        detail: 'Às ${timeLabel(_reminders.workoutAt)}, se faltar treinar',
        value: _reminders.workout,
        change: (on) => _reminders.copyWith(workout: on),
        onEdit: () => unawaited(_pickWorkout(context)),
      ),
      _row(
        context,
        icon: Habit.water.icon,
        title: 'Água',
        detail: '10h, 14h e 17h, até completar',
        value: _reminders.water,
        change: (on) => _reminders.copyWith(water: on),
      ),
      _row(
        context,
        icon: Habit.sleep.icon,
        title: 'Dormir',
        detail: '$sleepAhead min antes das ${routine.bedtimeLabel}',
        value: _reminders.sleep,
        change: (on) => _reminders.copyWith(sleep: on),
      ),
    ],
  );

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String detail,
    required bool value,
    required Reminders Function(bool on) change,
    VoidCallback? onEdit,
  }) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            IconTile(icon, color: value ? AppColors.ice : AppColors.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.labelLarge?.copyWith(fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
                  ),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: 'Mudar a hora do treino',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: AppColors.muted,
              ),
            Semantics(
              label: 'Lembrete: $title',
              child: Switch(
                value: value,
                activeThumbColor: AppColors.ink,
                activeTrackColor: AppColors.ice,
                inactiveThumbColor: AppColors.muted,
                trackOutlineColor: WidgetStatePropertyAll(
                  value ? AppColors.ice : AppColors.muted,
                ),
                onChanged: (on) => unawaited(_toggle(context, on, change)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    bool on,
    Reminders Function(bool on) change,
  ) async {
    if (on && !await onAllow()) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Libere as notificações do Pump Arena nas configurações do celular.',
          ),
        ),
      );
      return;
    }
    onChanged(change(on));
  }

  Future<void> _pickWorkout(BuildContext context) async {
    final picked = await pickTime(
      context,
      _reminders.workoutAt,
      help: 'Hora do treino',
    );
    if (picked != null) onChanged(_reminders.copyWith(workoutAt: picked));
  }
}
