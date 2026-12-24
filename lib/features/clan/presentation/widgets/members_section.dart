import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../duel/presentation/widgets/hex_avatar.dart';
import '../../domain/clan.dart';
import '../../domain/clan_hall.dart';
import 'clan_card.dart';
import 'clan_parts.dart';
import 'clan_sheets.dart';

/// Quem faz parte e, para quem pode responder, quem quer entrar.
class MembersSection extends StatelessWidget {
  const MembersSection({
    super.key,
    required this.hall,
    required this.clan,
    required this.me,
  });

  final ClanHall hall;
  final Clan clan;
  final ClanMe me;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (clan.requests.isNotEmpty) ...[
        const ClanHeading('Querem entrar', color: AppColors.gold),
        for (final request in clan.requests)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _RequestRow(request, hall: hall),
          ),
      ],
      ClanHeading('${clan.brief.count} de ${clan.brief.max} Caçadores'),
      for (final member in clan.members)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: MemberRow(
            member,
            me: member.id == me.member,
            onTap: member.id == me.member
                ? null
                : () => unawaited(
                    showMember(
                      context,
                      hall,
                      clan: clan.brief.id,
                      member: member,
                      mine: me.role,
                    ),
                  ),
          ),
        ),
    ],
  );
}

class _RequestRow extends StatelessWidget {
  const _RequestRow(this.request, {required this.hall});

  final ClanRequest request;
  final ClanHall hall;

  Future<void> _answer(BuildContext context, {required bool accept}) =>
      actOnClan(
        context,
        hall,
        (gateway) => gateway.answer(request.id, accept: accept),
        done: accept ? '${request.card.name} entrou no clã' : null,
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget key(IconData icon, String label, Color color, {required bool yes}) =>
        SizedBox(
          width: 50,
          height: 48,
          child: GameKey(
            onTap: hall.busy
                ? null
                : () => unawaited(_answer(context, accept: yes)),
            label: '$label ${request.card.name}',
            face: yes ? color : AppColors.raised,
            edge: yes
                ? Color.lerp(color, AppColors.ink, 0.35)!
                : const Color(0xFF0C1019),
            border: yes ? null : AppColors.line,
            radius: 12,
            depth: 4,
            child: Center(
              child: Icon(icon, color: yes ? AppColors.ink : color),
            ),
          ),
        );
    return ClanPanel(
      color: AppColors.gold,
      padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
      child: Row(
        children: [
          HexAvatar(
            avatar: request.card.avatar,
            color: request.card.hunterClass.color,
            size: 56,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.card.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge,
                ),
                const SizedBox(height: 3),
                ClanFact.runes(request.runes),
              ],
            ),
          ),
          const SizedBox(width: 8),
          key(Icons.close, 'Recusar', AppColors.muted, yes: false),
          const SizedBox(width: 8),
          key(Icons.check, 'Aceitar', AppColors.good, yes: true),
        ],
      ),
    );
  }
}
