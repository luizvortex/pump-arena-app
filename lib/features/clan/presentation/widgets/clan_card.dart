import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../duel/presentation/widgets/hex_avatar.dart';
import '../../domain/clan.dart';
import '../clan_words.dart';
import 'clan_parts.dart';
import 'crest_view.dart';

/// Um clã na lista de quem procura.
class ClanCard extends StatelessWidget {
  const ClanCard(
    this.clan, {
    super.key,
    required this.onTap,
    this.asked = false,
  });

  final ClanBrief clan;
  final VoidCallback onTap;

  /// Há um pedido de entrada esperando resposta.
  final bool asked;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: ClanPanel(
        color: asked ? AppColors.gold : null,
        padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
        onTap: onTap,
        child: Row(
          children: [
            SizedBox(
              width: 70,
              height: 74,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CrestView(clan.crest, size: 66),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: LevelSeal(clan.level, size: 28),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    clan.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.displayLarge?.copyWith(
                      fontSize: 24,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 14,
                    runSpacing: 5,
                    children: [
                      ClanFact.icon(
                        Icons.groups,
                        label: '${clan.count}/${clan.max}',
                        semantics: '${clan.count} de ${clan.max} membros',
                        color: clan.full ? AppColors.danger : AppColors.text,
                      ),
                      if (clan.minRunes > 0)
                        ClanFact.runes(clan.minRunes, prefix: 'desde '),
                      if (asked)
                        ClanFact.icon(
                          Icons.hourglass_top,
                          label: 'Pedido enviado',
                          color: AppColors.gold,
                        )
                      else
                        ClanFact.icon(
                          clan.entry.icon,
                          label: clan.entry.label,
                          color: clan.entry.color,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// Uma pessoa do clã.
class MemberRow extends StatelessWidget {
  const MemberRow(this.member, {super.key, this.me = false, this.onTap});

  final ClanMember member;
  final bool me;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final role = member.role;
    return Semantics(
      button: onTap != null,
      child: ClanPanel(
        color: me
            ? AppColors.ice
            : role == ClanRole.leader
            ? AppColors.gold
            : null,
        padding: const EdgeInsets.fromLTRB(8, 7, 12, 7),
        onTap: onTap,
        child: Row(
          children: [
            HexAvatar(avatar: member.card.avatar, color: role.color, size: 56),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    me ? '${member.card.name} · você' : member.card.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge,
                  ),
                  const SizedBox(height: 3),
                  ClanFact(
                    icon: RoleMark(role, size: 16),
                    label: role.label,
                    color: role.color,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ClanFact.runes(member.runes),
            if (onTap != null)
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(Icons.more_vert, color: AppColors.muted, size: 20),
              ),
          ],
        ),
      ),
    );
  }
}

/// Números de um clã, lado a lado.
class ClanNumbers extends StatelessWidget {
  const ClanNumbers(this.clan, {super.key});

  final ClanBrief clan;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget cell(String value, String label, Color color) => Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: text.displayLarge?.copyWith(fontSize: 26, color: color),
            ),
          ),
          WholeWords(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(fontSize: 12, height: 1.3),
            ),
          ),
        ],
      ),
    );
    return ClanPanel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          cell('${clan.count}/${clan.max}', 'membros', AppColors.text),
          cell(
            clan.minRunes == 0 ? 'livre' : grouped(clan.minRunes),
            'runas para entrar',
            AppColors.ice,
          ),
          cell(clan.entry.label, 'entrada', clan.entry.color),
        ],
      ),
    );
  }
}
