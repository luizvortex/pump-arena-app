import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../domain/account.dart';
import '../../domain/account_gateway.dart';
import '../pages/account_page.dart';

/// Situação da conta, em uma linha.
typedef AccountStatus = ({IconData icon, Color color, String text});

AccountStatus accountStatus(Account account) => switch (account.state) {
  _ when account.user == null => (
    icon: Icons.cloud_off_outlined,
    color: AppColors.gold,
    text: 'Só neste aparelho',
  ),
  SyncState.empty => (
    icon: Icons.cloud_outlined,
    color: AppColors.muted,
    text: 'Nada guardado ainda',
  ),
  SyncState.syncing => (
    icon: Icons.cloud_sync_outlined,
    color: AppColors.ice,
    text: 'Guardando…',
  ),
  SyncState.saved => (
    icon: Icons.cloud_done_outlined,
    color: AppColors.good,
    text: 'Progresso guardado',
  ),
  SyncState.waiting => (
    icon: Icons.cloud_off_outlined,
    color: AppColors.gold,
    text: switch (account.problem) {
      final problem? when problem != AccountError.offline => problem.message,
      _ => 'Sobe quando a internet voltar',
    },
  ),
  SyncState.conflict => (
    icon: Icons.warning_amber_rounded,
    color: AppColors.gold,
    text: 'Escolha qual progresso manter',
  ),
};

/// Leva à conta.
class AccountTile extends StatelessWidget {
  const AccountTile(this.account, {super.key});

  final Account account;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: account,
    builder: (context, _) {
      final text = Theme.of(context).textTheme;
      final status = accountStatus(account);
      return Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => unawaited(
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => AccountPage(account)),
            ),
          ),
          child: SurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                IconTile(status.icon, color: status.color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        switch (account.user) {
                          null => 'Entrar ou criar conta',
                          final user when user.guest => 'Visitante',
                          final user => user.email,
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelLarge?.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        status.text,
                        style: text.bodyLarge?.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      );
    },
  );
}
