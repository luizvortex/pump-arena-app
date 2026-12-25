import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/pick_time.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../domain/account.dart';
import '../../domain/account_gateway.dart';
import '../pages/account_page.dart';
import 'account_actions.dart';
import 'account_tile.dart';

/// A conta de quem já entrou.
class AccountPanel extends StatefulWidget {
  const AccountPanel(this.account, {super.key});

  final Account account;

  @override
  State<AccountPanel> createState() => _AccountPanelState();
}

class _AccountPanelState extends State<AccountPanel> with AccountActions {
  @override
  Account get account => widget.account;

  Future<void> _export() async {
    await Clipboard.setData(ClipboardData(text: await account.export()));
    if (mounted) {
      showMessage(context, 'Dados copiados. Cole onde quiser guardar.');
    }
  }

  Future<void> _delete() async {
    final sure = await ask(
      title: 'Apagar a conta?',
      detail:
          'O e-mail e o progresso da conta são apagados agora, sem volta. Só os '
          'duelos já feitos ficam no servidor por mais um tempo. '
          'O progresso deste aparelho continua aqui.',
      action: 'Apagar conta',
      danger: true,
    );
    if (sure) await run(account.delete);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final status = accountStatus(account);
    final at = account.savedAt;
    final guest = account.user?.guest ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (guest)
          const AccountHeading(
            'Visitante',
            'Você entrou sem conta. Só este aparelho abre esta visita: se o app '
                'for desinstalado, ela se perde.',
          )
        else
          AccountHeading('Sua conta', account.user?.email ?? ''),
        SurfaceCard(
          child: Row(
            children: [
              IconTile(status.icon, color: status.color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.text,
                      style: text.labelLarge?.copyWith(fontSize: 15),
                    ),
                    if (at != null && account.state == SyncState.saved)
                      Text(
                        'Às ${timeLabel(at.hour * 60 + at.minute)}',
                        style: text.bodyLarge?.copyWith(fontSize: 13),
                      ),
                  ],
                ),
              ),
              if (account.state == SyncState.waiting)
                TextButton(
                  onPressed: () => unawaited(account.sync()),
                  child: const Text('Tentar'),
                ),
            ],
          ),
        ),
        if (account.state == SyncState.empty) ...[
          const SizedBox(height: 16),
          SizedBox(
            height: 76,
            child: GameButton(
              title: 'CRIAR MEU CAÇADOR',
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
        const SectionTitle('O que a conta guarda'),
        const SizedBox(height: 12),
        SurfaceCard(
          child: Text(
            'Nome, avatar, classe, treinos, rank, atributos e portais.',
            style: text.bodyLarge?.copyWith(fontSize: 15),
          ),
        ),
        const SizedBox(height: 10),
        SurfaceCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Guardar também dados de saúde',
                      style: text.labelLarge?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Peso, altura, idade, objetivo, sono, água, refeições e '
                      'sua rotina. Outros jogadores não veem. Desligar apaga da conta.',
                      style: text.bodyLarge?.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: 'Guardar dados de saúde na conta',
                child: Switch(
                  value: account.health,
                  activeThumbColor: AppColors.ink,
                  activeTrackColor: AppColors.ice,
                  inactiveThumbColor: AppColors.muted,
                  onChanged: (on) => unawaited(account.setHealth(on)),
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Seus dados'),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _export,
          child: const Text('Copiar todos os meus dados'),
        ),
        const SizedBox(height: 10),
        LeaveButton(
          guest ? 'Encerrar visita' : 'Sair da conta',
          onPressed: busy ? null : signOut,
        ),
        if (!guest) ...[
          const SizedBox(height: 10),
          TextButton(
            onPressed: busy ? null : _delete,
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Apagar conta'),
          ),
        ],
      ],
    );
  }
}
