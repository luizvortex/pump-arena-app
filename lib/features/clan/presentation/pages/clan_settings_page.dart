import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../duel/domain/duel.dart';
import '../../domain/clan.dart';
import '../../domain/clan_gateway.dart';
import '../../domain/clan_hall.dart';
import '../widgets/clan_card.dart';
import '../widgets/clan_parts.dart';
import '../widgets/clan_sheets.dart';
import '../widgets/crest_view.dart';
import 'clan_form_page.dart';

/// Ajustes do clã: o que cada cargo pode mudar, e a saída.
class ClanSettingsPage extends StatelessWidget {
  const ClanSettingsPage({super.key, required this.hall});

  final ClanHall hall;

  void _edit(BuildContext context, Clan clan, DuelCard card) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClanFormPage(hall: hall, editing: clan, card: card),
      ),
    ),
  );

  Future<void> _pickLeader(BuildContext context, List<ClanMember> vices) async {
    final member = await showClanSheet<ClanMember>(
      context,
      (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'QUEM ASSUME O CLÃ?',
            style: Theme.of(
              context,
            ).textTheme.displayLarge?.copyWith(fontSize: 26),
          ),
          const SizedBox(height: 10),
          for (final vice in vices)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MemberRow(
                vice,
                onTap: () => Navigator.of(context).pop(vice),
              ),
            ),
        ],
      ),
    );
    if (member != null && context.mounted) {
      await passLead(context, hall, member);
    }
  }

  Future<void> _leave(BuildContext context, Clan clan, ClanMe me) async {
    final alone = clan.members.length == 1;
    final sure = await sureAbout(
      context,
      title: 'Sair do ${clan.brief.name}?',
      detail: [
        if (alone)
          'Você é a única pessoa aqui: o clã deixa de existir.'
        else if (me.role == ClanRole.leader)
          'A liderança passa sozinha para o cargo mais alto que está há mais '
              'tempo no clã.',
        'O ouro que você ganhou continua seu. Para entrar em outro clã, a '
            'espera é de 1 hora.',
      ].join('\n\n'),
      action: 'Sair do clã',
    );
    if (!sure || !context.mounted) return;
    await _end(context, (gateway) => gateway.leave(), 'Você saiu do clã');
  }

  Future<void> _disband(BuildContext context, Clan clan) async {
    final sure = await sureAbout(
      context,
      title: 'Desfazer o ${clan.brief.name}?',
      detail:
          'O clã, o nível e o mural somem para todos, e isso não tem volta. '
          'O ouro já ganho continua com cada um. Só você espera 1 hora para '
          'entrar em outro clã.',
      action: 'Desfazer o clã',
    );
    if (!sure || !context.mounted) return;
    await _end(context, (gateway) => gateway.disband(), 'O clã foi desfeito');
  }

  Future<void> _end(
    BuildContext context,
    Future<ClanHome> Function(ClanGateway gateway) action,
    String done,
  ) async {
    final ok = await actOnClan(context, hall, action, done: done);
    if (ok && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: hall,
    builder: (context, _) {
      final home = hall.home;
      final clan = home?.clan;
      final me = home?.me;
      if (clan == null || me == null) {
        return const ClanScreen(
          title: 'AJUSTES',
          children: [
            ClanNote(
              'Você não está mais neste clã.',
              icon: Icons.shield_outlined,
            ),
          ],
        );
      }
      final text = Theme.of(context).textTheme;
      final leader = me.role == ClanRole.leader;
      final vices = [
        for (final m in clan.members)
          if (m.role == ClanRole.vice) m,
      ];
      final card = clan.members
          .where((m) => m.id == me.member)
          .firstOrNull
          ?.card;
      return ClanScreen(
        title: 'AJUSTES',
        story: '4-torre.webp',
        strength: 0.7,
        children: [
          Center(child: CrestView(clan.brief.crest, size: 132)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              clan.brief.name,
              style: text.displayLarge?.copyWith(fontSize: 36),
            ),
          ),
          Center(child: ClanTag(clan.brief.tag)),
          if (clan.description.isNotEmpty)
            Text(
              clan.description,
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(
                fontSize: 15,
                color: AppColors.text,
              ),
            ),
          const SizedBox(height: 12),
          ClanNumbers(clan.brief),
          const SizedBox(height: 12),
          Center(
            child: ClanFact(
              icon: RoleMark(me.role),
              label: 'Seu cargo: ${me.role.label}',
              color: me.role.color,
            ),
          ),
          const SizedBox(height: 4),
          if (me.role.canEdit)
            ClanAction(
              icon: Icons.edit_outlined,
              title: 'Editar clã e brasão',
              detail: 'Nome, descrição, entrada e runas',
              onTap: () =>
                  _edit(context, clan, card ?? const DuelCard(name: '')),
            ),
          if (leader && clan.members.length > 1)
            ClanAction(
              icon: Icons.workspace_premium_outlined,
              title: 'Passar a liderança',
              detail: vices.isEmpty
                  ? 'Promova alguém a Vice-Mestre primeiro'
                  : 'Escolha um Vice-Mestre',
              color: AppColors.gold,
              onTap: () => vices.isEmpty
                  ? tellClan(
                      context,
                      'A liderança passa para um Vice-Mestre. Promova alguém '
                      'na lista de membros.',
                    )
                  : unawaited(_pickLeader(context, vices)),
            ),
          if (!leader)
            ClanAction(
              icon: Icons.flag_outlined,
              title: 'Denunciar clã',
              color: AppColors.muted,
              onTap: () => unawaited(
                reportClan(
                  context,
                  hall,
                  clan: clan.brief.id,
                  name: clan.brief.name,
                ),
              ),
            ),
          ClanAction(
            icon: Icons.logout,
            title: 'Sair do clã',
            color: AppColors.danger,
            onTap: () => unawaited(_leave(context, clan, me)),
          ),
          if (leader)
            ClanAction(
              icon: Icons.delete_forever_outlined,
              title: 'Desfazer o clã',
              detail: 'Acaba para todos e não tem volta',
              color: AppColors.danger,
              onTap: () => unawaited(_disband(context, clan)),
            ),
        ],
      );
    },
  );
}
