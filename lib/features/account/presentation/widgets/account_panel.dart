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
import 'account_tile.dart';

/// A conta de quem já entrou.
class AccountPanel extends StatefulWidget {
  const AccountPanel(this.account, {super.key});

  final Account account;

  @override
  State<AccountPanel> createState() => _AccountPanelState();
}

class _AccountPanelState extends State<AccountPanel> {
  bool _busy = false;

  Account get _account => widget.account;

  Future<bool> _ask({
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

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on AccountFailure catch (failure) {
      if (mounted) showMessage(context, failure.error.message);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _export() async {
    await Clipboard.setData(ClipboardData(text: await _account.export()));
    if (mounted) {
      showMessage(context, 'Dados copiados. Cole onde quiser guardar.');
    }
  }

  Future<void> _signOut() async {
    final sure = await _ask(
      title: 'Sair da conta?',
      detail:
          'Seu progresso continua neste aparelho, mas deixa de ser guardado '
          'na conta.',
      action: 'Sair',
    );
    if (sure) await _run(_account.signOut);
  }

  /// Sem e-mail não há como voltar: sair é apagar.
  Future<void> _endVisit() async {
    final sure = await _ask(
      title: 'Encerrar a visita?',
      detail:
          'Seu lugar no clã, suas runas e a cópia no servidor são apagados '
          'agora, sem volta. O progresso deste aparelho continua aqui.',
      action: 'Encerrar',
      danger: true,
    );
    if (sure) await _run(_account.delete);
  }

  Future<void> _delete() async {
    final sure = await _ask(
      title: 'Apagar a conta?',
      detail:
          'O e-mail e tudo o que a conta guarda são apagados agora, sem volta. '
          'O progresso deste aparelho continua aqui.',
      action: 'Apagar conta',
      danger: true,
    );
    if (sure) await _run(_account.delete);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final status = accountStatus(_account);
    final at = _account.savedAt;
    final guest = _account.user?.guest ?? false;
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
          AccountHeading('Sua conta', _account.user?.email ?? ''),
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
                    if (at != null && _account.state == SyncState.saved)
                      Text(
                        'Às ${timeLabel(at.hour * 60 + at.minute)}',
                        style: text.bodyLarge?.copyWith(fontSize: 13),
                      ),
                  ],
                ),
              ),
              if (_account.state == SyncState.waiting)
                TextButton(
                  onPressed: () => unawaited(_account.sync()),
                  child: const Text('Tentar'),
                ),
            ],
          ),
        ),
        if (_account.state == SyncState.empty) ...[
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
                      'sua rotina. Só você vê. Desligar apaga da conta.',
                      style: text.bodyLarge?.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: 'Guardar dados de saúde na conta',
                child: Switch(
                  value: _account.health,
                  activeThumbColor: AppColors.ink,
                  activeTrackColor: AppColors.ice,
                  inactiveThumbColor: AppColors.muted,
                  onChanged: (on) => unawaited(_account.setHealth(on)),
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
        if (!guest) ...[
          OutlinedButton(
            onPressed: _busy ? null : _signOut,
            child: const Text('Sair da conta'),
          ),
          const SizedBox(height: 10),
        ],
        TextButton(
          onPressed: _busy ? null : (guest ? _endVisit : _delete),
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          child: Text(guest ? 'Encerrar visita' : 'Apagar conta'),
        ),
      ],
    );
  }
}
