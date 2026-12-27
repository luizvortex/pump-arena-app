import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../duel/presentation/widgets/hex_avatar.dart';
import '../../domain/clan.dart';
import '../../domain/clan_hall.dart';
import '../clan_words.dart';
import 'clan_parts.dart';

/// Fôlego pedido e doado, frases prontas e o que aconteceu no clã.
class WallSection extends StatelessWidget {
  const WallSection({
    super.key,
    required this.hall,
    required this.clan,
    required this.me,
  });

  final ClanHall hall;
  final Clan clan;
  final ClanMe me;

  Future<void> _say(BuildContext context) async {
    final phrase = await showClanSheet<int>(context, (context) {
      final text = Theme.of(context).textTheme;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'FALAR NO MURAL',
            style: text.displayLarge?.copyWith(fontSize: 28),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 2,
            children: [
              for (final (i, phrase) in clanPhrases.indexed)
                ActionChip(
                  label: Text(phrase),
                  onPressed: () => Navigator.of(context).pop(i),
                ),
            ],
          ),
        ],
      );
    });
    if (phrase == null || !context.mounted) return;
    await actOnClan(context, hall, (gateway) => gateway.say(phrase));
  }

  Future<void> _ask(BuildContext context) async {
    final amount = await showClanSheet<int>(context, (context) {
      final text = Theme.of(context).textTheme;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'PEDIR FÔLEGO',
            style: text.displayLarge?.copyWith(fontSize: 28),
          ),
          Text(
            'Cada fôlego é um duelo da ranqueada. O pedido fica no mural por '
            '8 horas, e quem puder doa.',
            style: text.bodyLarge?.copyWith(fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 1; i <= ClanAsk.most; i++) ...[
                if (i > 1) const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 78,
                    child: GameButton(
                      title: '$i',
                      detail: 'de fôlego',
                      onTap: () => Navigator.of(context).pop(i),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      );
    });
    if (amount == null || !context.mounted) return;
    await actOnClan(
      context,
      hall,
      (gateway) => gateway.ask(amount),
      done: 'Pedido no mural',
    );
  }

  @override
  Widget build(BuildContext context) {
    final asking = clan.asks.any((ask) => ask.mine);
    final people = {for (final m in clan.members) m.id: m};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ClanClock(
                me.askAt,
                builder: (context, left) => _WallKey(
                  icon: Icons.air,
                  title: 'PEDIR FÔLEGO',
                  detail: asking
                      ? 'Já está no mural'
                      : left == null
                      ? 'Até ${ClanAsk.most} por pedido'
                      : 'De novo em $left',
                  color: AppColors.jade,
                  onTap: asking || left != null || hall.busy
                      ? null
                      : () => unawaited(_ask(context)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _WallKey(
                icon: Icons.chat_bubble_outline,
                title: 'FALAR',
                detail: 'Frases prontas',
                color: AppColors.ice,
                onTap: hall.busy ? null : () => unawaited(_say(context)),
              ),
            ),
          ],
        ),
        if (clan.asks.isNotEmpty) ...[
          const ClanHeading('Fôlego pedido', color: AppColors.jade),
          for (final ask in clan.asks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _AskRow(ask, hall: hall, me: me),
            ),
          Text(
            me.giftsLeft == 0
                ? 'Suas doações de hoje já foram. Obrigado!'
                : 'Doar passa 1 do seu fôlego e rende ${ClanAsk.giftGold} de '
                      'ouro.\nRestam ${me.giftsLeft} hoje.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontSize: 13, height: 1.35),
          ),
        ],
        const ClanHeading('Mural do clã'),
        if (clan.wall.isEmpty)
          const ClanNote(
            'O mural está em branco. Que tal um olá?',
            icon: Icons.forum_outlined,
          ),
        for (final line in clan.wall)
          line.event == ClanEvent.phrase
              ? _Speech(
                  line,
                  member: people[line.member],
                  mine: line.member != null && line.member == me.member,
                )
              : _News(line),
      ],
    );
  }
}

class _WallKey extends StatelessWidget {
  const _WallKey({
    required this.icon,
    required this.title,
    required this.detail,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final active = onTap != null;
    return SizedBox(
      height: 72,
      child: GameKey(
        onTap: onTap,
        face: Color.lerp(AppColors.raised, color, active ? 0.16 : 0)!,
        border: active ? color : AppColors.line,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  Icon(icon, size: 28, color: active ? color : AppColors.muted),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: text.displayLarge?.copyWith(
                          fontSize: 21,
                          color: active ? AppColors.text : AppColors.muted,
                        ),
                      ),
                      Text(
                        detail,
                        style: text.bodyLarge?.copyWith(
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Um pedido de fôlego, com o botão de doar.
class _AskRow extends StatelessWidget {
  const _AskRow(this.ask, {required this.hall, required this.me});

  final ClanAsk ask;
  final ClanHall hall;
  final ClanMe me;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final open = !ask.mine && !ask.given && ask.got < ask.want;
    final can = open && me.giftsLeft > 0 && !hall.busy;
    // Com letra bem grande, ao lado não sobra largura para o nome.
    final below = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final status = ClanClock(
      ask.endsAt,
      builder: (context, left) => ClanFact.icon(
        ask.given ? Icons.check : Icons.schedule,
        label: ask.given ? 'Você doou' : left ?? 'Encerrado',
        color: ask.given ? AppColors.jade : AppColors.muted,
      ),
    );
    return ClanPanel(
      color: AppColors.jade,
      padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
      child: Row(
        children: [
          HexAvatar(avatar: ask.card.avatar, color: AppColors.jade, size: 54),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ask.mine ? 'Seu pedido' : ask.card.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge,
                ),
                const SizedBox(height: 4),
                Semantics(
                  label: '${ask.got} de ${ask.want} de fôlego',
                  excludeSemantics: true,
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (var i = 0; i < ask.want; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.air,
                            size: 20,
                            color: i < ask.got
                                ? AppColors.jade
                                : const Color(0xFF4A5670),
                          ),
                        ),
                      const SizedBox(width: 4),
                      Text(
                        '${ask.got}/${ask.want}',
                        style: text.labelLarge?.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (!open && below) status,
              ],
            ),
          ),
          if (open) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 104,
              height: 54,
              child: GameButton(
                title: 'DOAR',
                color: AppColors.jade,
                onTap: can
                    ? () => unawaited(
                        actOnClan(
                          context,
                          hall,
                          (gateway) => gateway.give(ask.id),
                          done:
                              'Fôlego doado a ${ask.card.name}. '
                              '+${ClanAsk.giftGold} de ouro',
                        ),
                      )
                    : null,
              ),
            ),
          ] else if (!below) ...[
            const SizedBox(width: 8),
            status,
          ],
        ],
      ),
    );
  }
}

/// Frase pronta em um balão; a minha vem do lado direito.
class _Speech extends StatelessWidget {
  const _Speech(this.line, {required this.member, required this.mine});

  final ClanLine line;

  /// Nulo se quem falou já saiu.
  final ClanMember? member;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = member?.role.color ?? AppColors.muted;
    const corner = Radius.circular(16);
    final bubble = Flexible(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        decoration: BoxDecoration(
          color: mine ? AppColors.chosen : AppColors.raised,
          border: Border.all(
            color: mine ? AppColors.ice.withValues(alpha: 0.5) : AppColors.line,
          ),
          borderRadius: BorderRadius.only(
            topLeft: mine ? corner : const Radius.circular(3),
            topRight: mine ? const Radius.circular(3) : corner,
            bottomLeft: corner,
            bottomRight: corner,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  mine ? 'Você' : line.who ?? 'Um Caçador',
                  style: text.labelLarge?.copyWith(
                    fontSize: 13,
                    color: mine ? AppColors.ice : color,
                  ),
                ),
                Text(
                  agoText(line.ago),
                  style: text.bodyLarge?.copyWith(fontSize: 12),
                ),
              ],
            ),
            Text(
              wallText(line),
              style: text.bodyLarge?.copyWith(
                fontSize: 15,
                height: 1.35,
                color: AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(
        bottom: 10,
        left: mine ? 56 : 0,
        right: mine ? 0 : 40,
      ),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!mine) ...[
            if (member case final member?)
              HexAvatar(avatar: member.card.avatar, color: color, size: 46)
            else
              const SizedBox.square(
                dimension: 46,
                child: Icon(Icons.person_outline, color: AppColors.muted),
              ),
            const SizedBox(width: 8),
          ],
          bubble,
        ],
      ),
    );
  }
}

/// Um acontecimento do clã.
class _News extends StatelessWidget {
  const _News(this.line);

  final ClanLine line;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (icon, color) = switch (line.event) {
      ClanEvent.goal => (Icons.emoji_events, AppColors.gold),
      ClanEvent.leader => (Icons.workspace_premium, AppColors.gold),
      ClanEvent.founded => (Icons.flag, AppColors.gold),
      ClanEvent.gift => (Icons.air, AppColors.jade),
      ClanEvent.joined => (Icons.login, AppColors.good),
      ClanEvent.promoted => (Icons.keyboard_double_arrow_up, AppColors.ice),
      ClanEvent.demoted => (Icons.swap_vert, AppColors.muted),
      ClanEvent.war => (Icons.sports_mma, AppColors.ice),
      ClanEvent.warWon => (Icons.military_tech, AppColors.gold),
      ClanEvent.warLost ||
      ClanEvent.warDraw => (Icons.sports_mma, AppColors.muted),
      _ => (Icons.logout, AppColors.muted),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MergeSemantics(
        child: Row(
          children: [
            SizedBox(width: 46, child: Icon(icon, color: color, size: 22)),
            const SizedBox(width: 8),
            Expanded(
              child: WholeWords(
                child: Text(
                  wallText(line),
                  style: text.labelLarge?.copyWith(
                    fontSize: 14,
                    color:
                        line.event == ClanEvent.goal ||
                            line.event == ClanEvent.warWon
                        ? AppColors.gold
                        : AppColors.text,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              agoText(line.ago),
              style: text.bodyLarge?.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
