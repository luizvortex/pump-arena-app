import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/pick_time.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../missions/domain/habit.dart';
import '../../../missions/domain/routine.dart';
import '../../domain/reminder_plan.dart';
import '../../domain/reminders.dart';

/// Liga e desliga os avisos do celular.
class RemindersPanel extends StatefulWidget {
  const RemindersPanel({
    super.key,
    required this.routine,
    required this.onChanged,
    required this.onAllowed,
    required this.onAllow,
  });

  final Routine routine;

  /// Recebe a mudança, para valer sobre o que estiver guardado.
  final ValueChanged<Reminders Function(Reminders reminders)> onChanged;

  /// Diz se o celular deixa avisar, sem pedir nada.
  final Future<bool> Function() onAllowed;

  /// Pede a permissão do celular antes de ligar um aviso.
  final Future<bool> Function() onAllow;

  @override
  State<RemindersPanel> createState() => _RemindersPanelState();
}

class _RemindersPanelState extends State<RemindersPanel> {
  late final AppLifecycleListener _lifecycle;

  /// Falta a permissão: vale para lembretes que vieram da conta e para quem
  /// a tirou nas configurações.
  bool _blocked = false;

  Reminders get _reminders => widget.routine.reminders;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_check()));
    unawaited(_check());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final allowed = await widget.onAllowed();
    if (mounted) setState(() => _blocked = !allowed);
  }

  /// Pede a permissão; se ela não vier, diz onde resolver.
  Future<bool> _allow() async {
    final allowed = await widget.onAllow();
    if (!mounted) return allowed;
    setState(() => _blocked = !allowed);
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Libere as notificações do Pump Arena nas configurações do celular.',
          ),
        ),
      );
    }
    return allowed;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_blocked && _reminders.any)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: SurfaceCard(
            border: AppColors.gold,
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Falta a permissão para avisar neste celular.',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => unawaited(_allow()),
                    child: const Text('Permitir avisos'),
                  ),
                ),
              ],
            ),
          ),
        ),
      _row(
        context,
        icon: Icons.fitness_center,
        title: 'Treino',
        detail: 'Às ${timeLabel(_reminders.workoutAt)}, se faltar treinar',
        value: _reminders.workout,
        change: (saved, on) => saved.copyWith(workout: on),
        onEdit: () => unawaited(_pickWorkout(context)),
      ),
      _row(
        context,
        icon: Habit.water.icon,
        title: 'Água',
        detail: '10h, 14h e 17h, até completar',
        value: _reminders.water,
        change: (saved, on) => saved.copyWith(water: on),
      ),
      _row(
        context,
        icon: Habit.sleep.icon,
        title: 'Dormir',
        detail: '$sleepAhead min antes das ${widget.routine.bedtimeLabel}',
        value: _reminders.sleep,
        change: (saved, on) => saved.copyWith(sleep: on),
      ),
    ],
  );

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String detail,
    required bool value,
    required Reminders Function(Reminders saved, bool on) change,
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
                  WholeWords(
                    child: Text(
                      title,
                      style: text.labelLarge?.copyWith(fontSize: 15),
                    ),
                  ),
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
                onChanged: (on) => unawaited(_toggle(on, change)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggle(
    bool on,
    Reminders Function(Reminders saved, bool on) change,
  ) async {
    if (on && !await _allow()) return;
    widget.onChanged((saved) => change(saved, on));
  }

  Future<void> _pickWorkout(BuildContext context) async {
    final picked = await pickTime(
      context,
      _reminders.workoutAt,
      help: 'Hora do treino',
    );
    if (picked == null) return;
    widget.onChanged((saved) => saved.copyWith(workoutAt: picked));
  }
}
