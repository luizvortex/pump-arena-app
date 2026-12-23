import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/routine.dart';

/// Pede o nome da tarefa. Nulo se a pessoa desistir.
Future<String?> showNewTask(BuildContext context) => showDialog<String>(
  context: context,
  builder: (_) => const _NewTaskDialog(),
);

class _NewTaskDialog extends StatefulWidget {
  const _NewTaskDialog();

  @override
  State<_NewTaskDialog> createState() => _NewTaskDialogState();
}

class _NewTaskDialogState extends State<_NewTaskDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) return;
    Navigator.of(context).pop(_name.text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Nova tarefa'),
    content: TextField(
      controller: _name,
      autofocus: true,
      style: Theme.of(context).textTheme.labelLarge,
      maxLength: Routine.maxTaskLength,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _save(),
      decoration: const InputDecoration(hintText: 'Estudar 30 minutos'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancelar', style: TextStyle(color: AppColors.muted)),
      ),
      ValueListenableBuilder(
        valueListenable: _name,
        builder: (context, value, _) => TextButton(
          onPressed: value.text.trim().isEmpty ? null : _save,
          child: const Text('Criar'),
        ),
      ),
    ],
  );
}
