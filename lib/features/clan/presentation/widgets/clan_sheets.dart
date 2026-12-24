import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../duel/presentation/widgets/hex_avatar.dart';
import '../../domain/clan.dart';
import '../../domain/clan_gateway.dart';
import '../../domain/clan_hall.dart';
import 'clan_parts.dart';

enum _MemberAct { promote, demote, kick, lead, report }

/// O que dá para fazer com alguém do clã, conforme o meu cargo.
Future<void> showMember(
  BuildContext context,
  ClanHall hall, {
  required String clan,
  required ClanMember member,
  required ClanRole mine,
}) async {
  final role = member.role;
  final name = member.card.name;
  final act = await showClanSheet<_MemberAct>(context, (context) {
    final text = Theme.of(context).textTheme;
    void pick(_MemberAct act) => Navigator.of(context).pop(act);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: HexAvatar(
            avatar: member.card.avatar,
            color: role.color,
            size: 112,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          name,
          textAlign: TextAlign.center,
          style: text.displayLarge?.copyWith(fontSize: 32),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 18,
          runSpacing: 6,
          children: [
            ClanFact(
              icon: RoleMark(role, size: 16),
              label: role.label,
              color: role.color,
            ),
            ClanFact.icon(
              Icons.auto_awesome,
              label: member.card.hunterClass.label,
              color: member.card.hunterClass.color,
            ),
            ClanFact.runes(member.runes),
          ],
        ),
        const SizedBox(height: 8),
        if (mine.canPromote(role) && role != ClanRole.vice)
          ClanAction(
            icon: Icons.keyboard_double_arrow_up,
            title: 'Promover a ${role.above.label}',
            detail: _powers(role.above),
            onTap: () => pick(_MemberAct.promote),
          ),
        if (mine.canPromote(role) && role == ClanRole.vice)
          ClanAction(
            icon: Icons.workspace_premium_outlined,
            title: 'Passar a liderança',
            detail: '$name vira Mestre, e você, Vice-Mestre',
            color: AppColors.gold,
            onTap: () => pick(_MemberAct.lead),
          ),
        if (mine.canDemote(role))
          ClanAction(
            icon: Icons.keyboard_double_arrow_down,
            title: 'Rebaixar a ${role.below.label}',
            detail: _powers(role.below),
            color: AppColors.text,
            onTap: () => pick(_MemberAct.demote),
          ),
        if (mine.canKick(role))
          ClanAction(
            icon: Icons.person_remove_outlined,
            title: 'Expulsar do clã',
            detail: mine == ClanRole.captain
                ? 'Um Capitão pode expulsar 1 a cada 20 minutos'
                : null,
            color: AppColors.danger,
            onTap: () => pick(_MemberAct.kick),
          ),
        ClanAction(
          icon: Icons.flag_outlined,
          title: 'Denunciar',
          color: AppColors.muted,
          onTap: () => pick(_MemberAct.report),
        ),
      ],
    );
  });
  if (act == null || !context.mounted) return;
  switch (act) {
    case _MemberAct.promote:
      await actOnClan(
        context,
        hall,
        (gateway) => gateway.changeRole(member.id, up: true),
        done: '$name agora é ${role.above.label}',
      );
    case _MemberAct.demote:
      await actOnClan(
        context,
        hall,
        (gateway) => gateway.changeRole(member.id, up: false),
        done: '$name agora é ${role.below.label}',
      );
    case _MemberAct.lead:
      await passLead(context, hall, member);
    case _MemberAct.kick:
      final sure = await sureAbout(
        context,
        title: 'Expulsar $name?',
        detail:
            'A pessoa sai do clã agora. Os golpes que ela deu e o ouro que '
            'ganhou continuam valendo.',
        action: 'Expulsar',
      );
      if (!sure || !context.mounted) return;
      await actOnClan(
        context,
        hall,
        (gateway) => gateway.kick(member.id),
        done: '$name saiu do clã',
      );
    case _MemberAct.report:
      await reportClan(
        context,
        hall,
        clan: clan,
        name: name,
        member: member.id,
      );
  }
}

String _powers(ClanRole role) => switch (role) {
  ClanRole.leader => 'Decide tudo no clã',
  ClanRole.vice => 'Edita o clã, aceita, promove e expulsa',
  ClanRole.captain => 'Aceita quem pede e pode expulsar Caçador',
  ClanRole.hunter => 'Luta, doa fôlego e usa o mural',
};

/// Troca o Mestre com um Vice-Mestre, depois de confirmar.
Future<void> passLead(
  BuildContext context,
  ClanHall hall,
  ClanMember member,
) async {
  final name = member.card.name;
  final sure = await sureAbout(
    context,
    title: 'Passar a liderança?',
    detail:
        '$name vira Mestre e você vira Vice-Mestre. Só $name pode devolver.',
    action: 'Passar',
  );
  if (!sure || !context.mounted) return;
  await actOnClan(
    context,
    hall,
    (gateway) => gateway.changeRole(member.id, up: true),
    done: '$name é o novo Mestre',
  );
}

/// Denuncia com um motivo pronto: o clã ou, com [member], uma pessoa.
Future<void> reportClan(
  BuildContext context,
  ClanHall hall, {
  required String clan,
  required String name,
  String? member,
}) async {
  final reason = await showClanSheet<ClanReport>(context, (context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'DENUNCIAR ${name.toUpperCase()}',
          style: text.displayLarge?.copyWith(fontSize: 26),
        ),
        const SizedBox(height: 2),
        Text(
          'Escolha o motivo. Ninguém do clã fica sabendo.',
          style: text.bodyLarge?.copyWith(fontSize: 14),
        ),
        for (final reason in ClanReport.values)
          // Uma pessoa não tem descrição.
          if (member == null || reason != ClanReport.description)
            ClanAction(
              icon: switch (reason) {
                ClanReport.name => Icons.badge_outlined,
                ClanReport.description => Icons.notes,
                ClanReport.behavior => Icons.sentiment_dissatisfied_outlined,
                ClanReport.cheating => Icons.gpp_maybe_outlined,
              },
              title: reason.label,
              color: AppColors.text,
              onTap: () => Navigator.of(context).pop(reason),
            ),
      ],
    );
  });
  if (reason == null) return;
  String message;
  try {
    await hall.report(reason, clan: clan, member: member);
    message = 'Denúncia enviada. Obrigado por cuidar do jogo.';
  } on ClanFailure catch (failure) {
    message = failure.error == ClanError.already
        ? 'Você já avisou sobre isto hoje. Obrigado!'
        : failure.error.message;
  }
  if (context.mounted) tellClan(context, message);
}
