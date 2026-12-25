import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/pick_time.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/segments.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../progress/domain/progress.dart';
import '../../../progress/presentation/widgets/held_xp_card.dart';
import '../../../rank/presentation/widgets/first_missions_card.dart';
import '../../../reminders/presentation/widgets/reminders_panel.dart';
import '../../domain/day_log.dart';
import '../../domain/habit.dart';
import '../../domain/mission.dart';
import '../../domain/routine.dart';
import '../../domain/week.dart';
import '../widgets/mission_row.dart';
import '../widgets/new_task_dialog.dart';
import '../widgets/training_week.dart';

/// Treino, rotina e tarefas pessoais.
class MissionsPage extends StatefulWidget {
  const MissionsPage({
    super.key,
    required this.hunter,
    required this.progress,
    required this.onLog,
    required this.onRoutine,
    required this.onTrain,
    required this.onFood,
    required this.onRemindersAllowed,
    required this.onAllowReminders,
    this.now = DateTime.now,
  });

  final Hunter hunter;
  final Progress progress;
  final ValueChanged<DayLog Function(DayLog day)> onLog;
  final ValueChanged<Routine Function(Routine routine)> onRoutine;
  final VoidCallback onTrain;
  final VoidCallback onFood;
  final Future<bool> Function() onRemindersAllowed;
  final Future<bool> Function() onAllowReminders;
  final DateTime Function() now;

  @override
  State<MissionsPage> createState() => _MissionsPageState();
}

class _MissionsPageState extends State<MissionsPage> {
  int _part = 0;

  Progress get _progress => widget.progress;
  Routine get _routine => _progress.routine;

  @override
  Widget build(BuildContext context) {
    final now = widget.now();
    return GameBackground(
      child: TabBody(
        children: [
          TabTitle('MISSÕES', gold: _progress.gold),
          const SizedBox(height: 14),
          Segments(
            labels: const ['Hoje', 'Semana', 'Minhas'],
            selected: _part,
            onChanged: (part) => setState(() => _part = part),
          ),
          const SizedBox(height: 14),
          ...switch (_part) {
            0 => _today(now),
            1 => _week(_progress.week(now)),
            _ => _mine(),
          },
        ],
      ),
    );
  }

  List<Widget> _today(DateTime now) {
    final day = _progress.day(now);
    final resting = day.resting && !day.workoutDone;
    final restsLeft = _progress.restsLeft(widget.hunter, now);
    return [
      if (_progress.rank == null) ...[
        FirstMissionsCard(_progress),
        const SizedBox(height: 12),
      ],
      if (_progress.heldXp > 0) ...[
        HeldXpCard(_progress, onTrain: widget.onTrain),
        const SizedBox(height: 12),
      ],
      _Chest(
        title: 'Baú do dia',
        detail: [
          '+${DayLog.chestXp} XP',
          // No descanso não há prova da câmera, então não há ouro.
          if (!resting) '+${DayLog.chestGold} de ouro',
        ].join(' e '),
        done: day.chestCount,
        goal: DayLog.chestGoal,
      ),
      SectionTitle(resting ? 'Dia de descanso' : 'Treino'),
      if (resting) ...[
        const SizedBox(height: 4),
        _habit(Habit.stretch, day),
      ] else
        MissionRow(Mission.workout(_progress, widget.hunter, now)),
      if (!day.workoutDone)
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            if (!resting)
              TextButton(
                onPressed: widget.onTrain,
                child: const Text('Ir treinar', style: _link),
              ),
            if (resting)
              TextButton(
                onPressed: () => widget.onLog((day) => day.rest(false)),
                child: const Text('Prefiro treinar hoje', style: _link),
              )
            else if (restsLeft > 0)
              TextButton(
                onPressed: () => widget.onLog((day) => day.rest(true)),
                child: Text(
                  'Descansar hoje ($restsLeft na semana)',
                  style: _link.copyWith(color: AppColors.muted),
                ),
              ),
          ],
        ),
      const SectionTitle('Rotina'),
      const SizedBox(height: 4),
      for (final habit in Habit.routine)
        if (habit == Habit.protein)
          _ProteinCard(
            Mission.protein(_progress, widget.hunter, now),
            onTap: widget.onFood,
          )
        else
          _habit(habit, day),
      const SectionTitle('Pessoal'),
      const SizedBox(height: 4),
      for (final task in _routine.tasks)
        CheckCard(
          icon: Icons.star_outline,
          title: task,
          detail: '+${DayLog.taskXp} XP',
          done: day.tasks.contains(task) ? 1 : 0,
          goal: 1,
          onChange: (_) => widget.onLog((day) => day.toggleTask(task)),
        ),
      if (_routine.tasks.isEmpty) ...[const SizedBox(height: 10), _newTask()],
    ];
  }

  static const _link = TextStyle(fontSize: 14, color: AppColors.ice);

  Widget _habit(Habit habit, DayLog day) => CheckCard(
    icon: habit.icon,
    title: habit.label,
    detail: [
      if (habit == Habit.sleep)
        'Ontem, até ${_routine.bedtimeLabel}'
      else if (habit.unit case final unit?)
        '${day.count(habit)} de ${habit.goal} $unit',
      '+${habit.xp} XP',
    ].join(' · '),
    done: day.count(habit),
    goal: habit.goal,
    onChange: (by) => widget.onLog((day) => day.change(habit, by)),
    onEdit: habit == Habit.sleep ? () => unawaited(_pickBedtime()) : null,
    editTooltip: 'Mudar a hora de dormir',
  );

  Future<void> _pickBedtime() async {
    final picked = await pickTime(
      context,
      _routine.bedtime,
      help: 'Hora de dormir',
    );
    if (picked == null || !mounted) return;
    widget.onRoutine((routine) => routine.withBedtime(picked));
  }

  List<Widget> _week(Week week) => [
    TrainingWeek(goal: widget.hunter.daysPerWeek, progress: _progress),
    const SizedBox(height: 14),
    _Chest(
      title: 'Baú da semana',
      detail: '+${Week.chestGold} de ouro',
      done: week.chestCount,
      goal: Week.chestGoal,
    ),
    const SizedBox(height: 10),
    for (final mission in Mission.weekly(week)) MissionRow(mission),
    const SizedBox(height: 18),
    Text(
      'Recomeça toda segunda-feira.',
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
    ),
  ];

  List<Widget> _mine() => [
    Text(
      'Até ${DayLog.maxTasks} tarefas suas, que se repetem todo dia.',
      style: Theme.of(context).textTheme.bodyLarge,
    ),
    const SizedBox(height: 6),
    for (final task in _routine.tasks)
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: SurfaceCard(
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  task,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(fontSize: 15),
                ),
              ),
              IconButton(
                tooltip: 'Apagar $task',
                onPressed: () =>
                    widget.onRoutine((routine) => routine.removeTask(task)),
                icon: const Icon(Icons.delete_outline),
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    if (!_routine.isFull) ...[const SizedBox(height: 16), _newTask()],
    const SectionTitle('Lembretes'),
    const SizedBox(height: 4),
    RemindersPanel(
      routine: _routine,
      onChanged: (change) => widget.onRoutine(
        (routine) => routine.withReminders(change(routine.reminders)),
      ),
      onAllowed: widget.onRemindersAllowed,
      onAllow: widget.onAllowReminders,
    ),
  ];

  Widget _newTask() => OutlinedButton.icon(
    onPressed: () async {
      final name = await showNewTask(context);
      if (name == null || !mounted) return;
      widget.onRoutine((routine) => routine.addTask(name));
    },
    icon: const Icon(Icons.add),
    label: const Text('Nova tarefa'),
  );
}

/// Leva à alimentação, onde a proteína é somada.
class _ProteinCard extends StatelessWidget {
  const _ProteinCard(this.mission, {required this.onTap});

  final Mission mission;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = mission.complete ? AppColors.good : AppColors.ice;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SurfaceCard(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                IconTile(mission.icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WholeWords(
                        child: Text(
                          mission.title,
                          style: text.labelLarge?.copyWith(fontSize: 15),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${mission.done} de ${mission.goal} g · '
                        '+${mission.xp} XP',
                        style: text.bodyLarge?.copyWith(
                          fontSize: 13,
                          height: 1.3,
                          color: mission.complete ? AppColors.good : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Meter(mission.done / mission.goal, color: color),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox.square(
                  dimension: 48,
                  child: Icon(
                    mission.complete
                        ? Icons.check
                        : Icons.photo_camera_outlined,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chest extends StatelessWidget {
  const _Chest({
    required this.title,
    required this.detail,
    required this.done,
    required this.goal,
  });

  final String title;
  final String detail;
  final int done;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final open = done >= goal;
    return SurfaceCard(
      prize: true,
      child: Row(
        children: [
          IconTile(
            open ? Icons.inventory_2 : Icons.inventory_2_outlined,
            color: AppColors.gold,
            size: 56,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: WholeWords(
                        child: Text(
                          title.toUpperCase(),
                          style: text.displayLarge?.copyWith(fontSize: 26),
                        ),
                      ),
                    ),
                    Text(
                      open ? 'Aberto' : '$done de $goal',
                      style: text.labelLarge?.copyWith(
                        fontSize: 14,
                        color: AppColors.gold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
                ),
                const SizedBox(height: 9),
                Meter(done / goal, color: AppColors.gold),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
