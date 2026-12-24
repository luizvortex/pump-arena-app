import 'package:flutter/material.dart';

import '../../domain/account.dart';
import '../widgets/account_panel.dart';
import '../widgets/conflict_view.dart';
import '../widgets/sign_in_form.dart';

/// Entrar, escolher o progresso ou cuidar da conta, conforme a situação.
class AccountPage extends StatelessWidget {
  const AccountPage(this.account, {super.key});

  final Account account;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(height: 56, child: BackButton()),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: ListenableBuilder(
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
                ),
              ),
            ],
          ),
        ),
      ),
    ),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.displayLarge?.copyWith(fontSize: 38)),
        const SizedBox(height: 6),
        Text(detail, style: text.bodyLarge),
        const SizedBox(height: 24),
      ],
    );
  }
}

void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
