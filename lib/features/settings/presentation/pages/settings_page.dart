import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../account/domain/account.dart';
import '../../../account/domain/account_gateway.dart';
import '../../../account/presentation/widgets/account_actions.dart';
import '../../../account/presentation/widgets/account_tile.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../missions/domain/routine.dart';
import '../../domain/legal_text.dart';
import 'legal_page.dart';
import 'reminders_page.dart';

/// Conta, privacidade, termos e o que se ajusta no jogo.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.account,
    required this.onRoutine,
    required this.onRemindersAllowed,
    required this.onAllowReminders,
    required this.onReplayIntro,
  });

  /// Nulo enquanto o app não tem servidor.
  final Account? account;
  final ValueChanged<Routine Function(Routine routine)> onRoutine;
  final Future<bool> Function() onRemindersAllowed;
  final Future<bool> Function() onAllowReminders;
  final VoidCallback onReplayIntro;

  void _open(BuildContext context, Widget page) => unawaited(
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)),
  );

  @override
  Widget build(BuildContext context) => GamePage(
    title: 'Configurações',
    children: [
      const SectionTitle('Conta'),
      const SizedBox(height: 12),
      if (account case final account?)
        _AccountSection(account)
      else
        const _NoServer(),
      const SectionTitle('Privacidade'),
      const SizedBox(height: 12),
      ListenableBuilder(
        listenable: Listenable.merge([account]),
        builder: (context, _) => _PrivacyCard(
          hasServer: account != null,
          signedIn: account?.user != null,
          guest: account?.user?.guest ?? false,
        ),
      ),
      const SizedBox(height: 10),
      LinkCard(
        icon: Icons.shield_outlined,
        title: 'Política de privacidade',
        detail: 'O que é guardado, onde e como apagar',
        onTap: () => _open(context, LegalPage(LegalText.privacy)),
      ),
      const SizedBox(height: 10),
      LinkCard(
        icon: Icons.description_outlined,
        title: 'Termos de uso',
        detail: 'Saúde, respeito e regras do jogo',
        onTap: () => _open(context, const LegalPage(LegalText.terms)),
      ),
      const SectionTitle('Seu jogo'),
      const SizedBox(height: 12),
      LinkCard(
        icon: Icons.notifications_none,
        title: 'Lembretes',
        detail: 'Treino, água e hora de dormir',
        onTap: () => _open(
          context,
          RemindersPage(
            onRoutine: onRoutine,
            onAllowed: onRemindersAllowed,
            onAllow: onAllowReminders,
          ),
        ),
      ),
      const SizedBox(height: 10),
      LinkCard(
        icon: Icons.replay,
        title: 'Refazer registro',
        detail: 'Mude nome, avatar, corpo e objetivo',
        onTap: () {
          // O registro troca a primeira tela, que está embaixo desta.
          Navigator.of(context).popUntil((route) => route.isFirst);
          onReplayIntro();
        },
      ),
    ],
  );
}

class _AccountSection extends StatefulWidget {
  const _AccountSection(this.account);

  final Account account;

  @override
  State<_AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends State<_AccountSection> with AccountActions {
  @override
  Account get account => widget.account;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: account,
    builder: (context, _) {
      final signedIn = account.user != null;
      final guest = account.user?.guest ?? false;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AccountTile(account),
          const SizedBox(height: 10),
          Text(
            guest
                ? 'Só este aparelho abre esta visita. Encerrar apaga do '
                      'servidor o que você criou.'
                : signedIn
                ? 'Toque na conta para copiar seus dados, escolher o que ela '
                      'guarda ou apagar a conta.'
                : 'Com uma conta, seu progresso vai junto quando você troca de '
                      'celular. Ela é opcional.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontSize: 13),
          ),
          if (signedIn) ...[
            const SizedBox(height: 12),
            LeaveButton(
              busy
                  ? 'Saindo…'
                  : guest
                  ? 'Encerrar visita'
                  : 'Sair da conta',
              onPressed: busy ? null : signOut,
            ),
          ],
        ],
      );
    },
  );
}

class _NoServer extends StatelessWidget {
  const _NoServer();

  @override
  Widget build(BuildContext context) => const SurfaceCard(
    padding: EdgeInsets.all(14),
    child: Row(
      children: [
        IconTile(Icons.phone_android),
        SizedBox(width: 12),
        Expanded(
          child: _TitleAndDetail(
            'Tudo fica neste aparelho',
            'Esta versão do app não tem conta. Se você apagar o app, o '
                'progresso vai junto.',
          ),
        ),
      ],
    ),
  );
}

class _TitleAndDetail extends StatelessWidget {
  const _TitleAndDetail(this.title, this.detail);

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WholeWords(
          child: Text(title, style: text.labelLarge?.copyWith(fontSize: 15)),
        ),
        const SizedBox(height: 2),
        Text(detail, style: text.bodyLarge?.copyWith(fontSize: 13)),
      ],
    );
  }
}

/// As promessas em poucas linhas. Cada uma vem de [LegalText.privacy].
class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard({
    required this.hasServer,
    required this.signedIn,
    required this.guest,
  });

  final bool hasServer;
  final bool signedIn;
  final bool guest;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    border: AppColors.ice,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: WholeWords(
            child: Text(
              LegalText.promise,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontSize: 18),
            ),
          ),
        ),
        const PromiseRow(
          Icons.videocam_off_outlined,
          'O vídeo do treino é lido no celular. Não é gravado nem enviado.',
        ),
        const PromiseRow(
          Icons.no_photography_outlined,
          'A foto do rosto e a do prato são apagadas logo depois da leitura.',
        ),
        PromiseRow(
          signedIn ? Icons.cloud_outlined : Icons.phone_android,
          guest
              ? 'O servidor guarda seu nome, avatar e treinos, sem e-mail. '
                    'Dados de saúde, só se você ligar.'
              : signedIn
              ? 'A conta guarda seu e-mail, nome, avatar e treinos. Dados de '
                    'saúde, só se você ligar.'
              : hasServer
              ? 'Fora da conta, seu progresso não sai deste aparelho.'
              : 'Seu progresso não sai deste aparelho.',
        ),
      ],
    ),
  );
}
