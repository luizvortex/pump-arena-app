import 'package:flutter/material.dart';

import '../../../../core/widgets/game_page.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../domain/account.dart';
import '../widgets/account_panel.dart';
import '../widgets/conflict_view.dart';
import '../widgets/sign_in_form.dart';

/// Entrar, escolher o progresso ou cuidar da conta, conforme a situação.
class AccountPage extends StatelessWidget {
  const AccountPage(this.account, {super.key});

  final Account account;

  @override
  Widget build(BuildContext context) => GamePage(
    title: 'Conta',
    children: [
      ListenableBuilder(
        listenable: account,
        builder: (context, _) => switch (account.conflict) {
          _ when account.user == null => SignInForm(account),
          final conflict? => ConflictView(
            account,
            local: conflict.local,
            remote: conflict.remote.data,
          ),
          null => AccountPanel(account),
        },
      ),
    ],
  );
}

/// Título e explicação no alto de cada parte.
class AccountHeading extends StatelessWidget {
  const AccountHeading(this.title, this.detail, {super.key});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WholeWords(
          child: Text(
            title.toUpperCase(),
            textAlign: TextAlign.center,
            style: text.displayLarge?.copyWith(fontSize: 32),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(fontSize: 15),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
