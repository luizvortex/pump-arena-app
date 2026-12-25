import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/account.dart';
import '../../domain/account_gateway.dart';
import '../pages/account_page.dart';

/// O que se faz com a conta em mais de uma tela: perguntar antes, uma coisa
/// de cada vez, e dizer o que deu errado.
mixin AccountActions<T extends StatefulWidget> on State<T> {
  Account get account;

  bool busy = false;

  Future<bool> ask({
    required String title,
    required String detail,
    required String action,
    bool danger = false,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(detail),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: danger
                  ? TextButton.styleFrom(foregroundColor: AppColors.danger)
                  : null,
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } on AccountFailure catch (failure) {
      if (mounted) showMessage(context, failure.error.message);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> signOut() async {
    final sure = await ask(
      title: 'Sair da conta?',
      detail:
          'Seu progresso continua neste aparelho, mas deixa de ser guardado '
          'na conta.',
      action: 'Sair',
    );
    if (sure) await run(account.signOut);
  }
}
