import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/segments.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../hunter/domain/hunter.dart';
import '../widgets/mission_row.dart';

/// Treino, rotina e tarefas pessoais.
class MissionsPage extends StatefulWidget {
  const MissionsPage({super.key, required this.hunter});

  final Hunter hunter;

  @override
  State<MissionsPage> createState() => _MissionsPageState();
}

class _MissionsPageState extends State<MissionsPage> {
  int _part = 0;

  @override
  Widget build(BuildContext context) => TabBody(
    children: [
      const TabTitle('MISSÕES'),
      const SizedBox(height: 14),
      Segments(
        labels: const ['Hoje', 'Semana', 'Minhas'],
        selected: _part,
        onChanged: (part) => setState(() => _part = part),
      ),
      const SizedBox(height: 14),
      ...switch (_part) {
        0 => _today(),
        1 => _week(),
        _ => _mine(),
      },
      const SizedBox(height: 24),
      const SampleNotice(),
    ],
  );

  List<Widget> _today() {
    final workout = Sample.workout(widget.hunter.hunterClass);
    final daily = [workout, ...Sample.routine];
    return [
      _Chest(
        title: 'Baú do dia',
        detail: 'Complete as ${daily.length} missões para abrir',
        done: daily.where((m) => m.complete).length,
        goal: daily.length,
      ),
      const SectionTitle('Treino'),
      MissionRow(workout),
      const SectionTitle('Rotina'),
      const SizedBox(height: 4),
      for (final habit in Sample.routine)
        HabitCard(habit, onMark: () => SampleNotice.tell(context)),
      const SectionTitle('Pessoal'),
      for (final mission in Sample.personal) MissionRow(mission),
    ];
  }

  List<Widget> _week() => [
    _Chest(
      title: 'Baú da semana',
      detail: 'Item incomum ou melhor',
      done: Sample.week.where((m) => m.complete).length,
      goal: Sample.week.length,
    ),
    const SizedBox(height: 10),
    for (final mission in Sample.week) MissionRow(mission),
  ];

  List<Widget> _mine() => [
    Text(
      'Crie até 3 tarefas suas por dia.',
      style: Theme.of(context).textTheme.bodyLarge,
    ),
    for (final mission in Sample.personal) MissionRow(mission),
    const SizedBox(height: 22),
    OutlinedButton.icon(
      onPressed: () => SampleNotice.tell(context),
      icon: const Icon(Icons.add),
      label: const Text('Nova tarefa'),
    ),
  ];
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
    return SurfaceCard(
      border: AppColors.gold.withValues(alpha: 0.45),
      child: Row(
        children: [
          const IconTile(
            Icons.inventory_2_outlined,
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
                    Expanded(child: Text(title, style: text.labelLarge)),
                    Text(
                      '$done de $goal',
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
