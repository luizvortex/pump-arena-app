import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/account.dart';
import '../../domain/account_gateway.dart';
import '../pages/account_page.dart';

/// Botão vermelho de sair da conta ou encerrar a visita.
class LeaveButton extends StatelessWidget {
  const LeaveButton(this.label, {super.key, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.danger,
      backgroundColor: AppColors.danger.withValues(alpha: 0.14),
      side: const BorderSide(color: AppColors.danger, width: 1.5),
    ),
    child: Text(label),
  );
}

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

  /// Sem e-mail não há como voltar: para o visitante, sair é apagar.
  Future<void> _endVisit() async {
    final sure = await ask(
      title: 'Encerrar a visita?',
      detail:
          'Seu lugar no clã, suas runas e a cópia no servidor são apagados '
          'agora, sem volta. O progresso deste aparelho continua aqui.',
      action: 'Encerrar',
      danger: true,
    );
    if (sure) await run(account.delete);
  }

  Future<void> signOut() async {
    if (account.user?.guest ?? false) return _endVisit();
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
