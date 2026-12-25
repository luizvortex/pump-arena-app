import 'package:flutter/material.dart';

import '../../../../core/widgets/choice_tile.dart';
import '../../../../core/widgets/game_button.dart';
import '../../domain/account.dart';
import '../../domain/account_gateway.dart';
import '../../domain/save_data.dart';
import '../pages/account_page.dart';

/// Aparelho e conta têm progressos diferentes: fica um dos dois.
class ConflictView extends StatefulWidget {
  const ConflictView(
    this.account, {
    super.key,
    required this.local,
    required this.remote,
  });

  final Account account;
  final SaveData local;
  final SaveData remote;

  @override
  State<ConflictView> createState() => _ConflictViewState();
}

class _ConflictViewState extends State<ConflictView> {
  bool? _keepLocal;
  bool _busy = false;

  static String _describe(SaveData save) {
    final workouts = switch (save.workouts) {
      0 => 'nenhum treino',
      1 => '1 treino',
      final n => '$n treinos',
    };
    return '${save.name} · $workouts';
  }

  Future<void> _choose() async {
    setState(() => _busy = true);
    try {
      await widget.account.choose(keepLocal: _keepLocal!);
    } on AccountFailure catch (failure) {
      if (mounted) showMessage(context, failure.error.message);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AccountHeading(
        'Dois caminhos',
        'Este aparelho e a sua conta guardam progressos diferentes. Escolha '
            'qual continua: o outro será apagado.',
      ),
      ChoiceTile.text(
        title: 'O deste aparelho',
        detail: _describe(widget.local),
        selected: _keepLocal == true,
        onTap: () => setState(() => _keepLocal = true),
      ),
      const SizedBox(height: 12),
      ChoiceTile.text(
        title: 'O da conta',
        detail: _describe(widget.remote),
        selected: _keepLocal == false,
        onTap: () => setState(() => _keepLocal = false),
      ),
      const SizedBox(height: 24),
      SizedBox(
        height: 76,
        child: GameButton(
          title: 'CONTINUAR COM ESTE',
          onTap: _busy || _keepLocal == null ? null : _choose,
        ),
      ),
    ],
  );
}
