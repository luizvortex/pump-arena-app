import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/widgets/game_page.dart';
import '../../../missions/domain/routine.dart';
import '../../../progress/data/progress_store.dart';
import '../../../reminders/presentation/widgets/reminders_panel.dart';

/// Os mesmos lembretes da aba Missões, para quem procura nas configurações.
class RemindersPage extends StatefulWidget {
  const RemindersPage({
    super.key,
    required this.onRoutine,
    required this.onAllowed,
    required this.onAllow,
  });

  final ValueChanged<Routine Function(Routine routine)> onRoutine;
  final Future<bool> Function() onAllowed;
  final Future<bool> Function() onAllow;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  /// Nula só até a primeira leitura.
  Routine? _routine;

  @override
  void initState() {
    super.initState();
    ProgressStore.saves.addListener(_load);
    unawaited(_load());
  }

  @override
  void dispose() {
    ProgressStore.saves.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final progress = await ProgressStore().load();
    if (mounted) setState(() => _routine = progress.routine);
  }

  @override
  Widget build(BuildContext context) => GamePage(
    title: 'Lembretes',
    children: [
      if (_routine case final routine?)
        RemindersPanel(
          routine: routine,
          onChanged: (change) => widget.onRoutine(
            (routine) => routine.withReminders(change(routine.reminders)),
          ),
          onAllowed: widget.onAllowed,
          onAllow: widget.onAllow,
        ),
    ],
  );
}
