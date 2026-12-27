import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/meter.dart';
import '../../../duel/presentation/widgets/duel_scoreboard.dart';
import '../../../duel/presentation/widgets/hex_avatar.dart';
import '../../../duel/presentation/widgets/versus_bolt.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../domain/clan.dart';
import '../../domain/clan_gateway.dart';
import '../../domain/clan_hall.dart';
import '../../domain/clan_war.dart';
import '../clan_words.dart';
import 'clan_parts.dart';
import 'crest_view.dart';

/// Clã contra clã: a procura, o placar e o resultado.
class WarSection extends StatelessWidget {
  const WarSection({
    super.key,
    required this.hall,
    required this.role,
    required this.members,
    required this.onTrain,
  });

  final ClanHall hall;
  final ClanRole role;

  /// Quantas pessoas o clã tem.
  final int members;
  final VoidCallback onTrain;

  Future<void> _act(
    BuildContext context,
    Future<ClanWarRoom> Function(ClanGateway gateway) action,
  ) async {
    if (hall.busy) return;
    final error = await hall.actOnWar(action);
    if (error != null && context.mounted) tellClan(context, error.message);
  }

  @override
  Widget build(BuildContext context) {
    final room = hall.war;
    final war = room?.war;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        if (room == null && hall.warError == null)
          const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (room == null)
          ClanNote(
            hall.warError!.message,
            icon: Icons.cloud_off,
            action: 'Tentar de novo',
            onTap: () => unawaited(hall.refreshWar()),
          )
        else ...[
          if (war != null) ...[
            _Arena(war),
            const SizedBox(height: 12),
            if (war.result case final result?)
              _Outcome(war, result)
            else
              _Mine(war, onTrain: onTrain),
          ],
          if (room.searching) _searching(context),
          if (room.free) ...[
            if (war != null) const SizedBox(height: 12),
            _start(context, again: war != null),
          ],
          if (war != null) ...[
            ClanHeading(war.mine.name, color: DuelScoreboard.myColor),
            _Fighters(war.mine, war.size, color: DuelScoreboard.myColor),
            ClanHeading(war.rival.name, color: DuelScoreboard.rivalColor),
            _Fighters(war.rival, war.size, color: DuelScoreboard.rivalColor),
          ],
        ],
        const SizedBox(height: 6),
        Center(
          child: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.muted),
            onPressed: () => unawaited(_explain(context)),
            icon: const Icon(Icons.help_outline, size: 18),
            label: const Text('Como funciona a guerra'),
          ),
        ),
      ],
    );
  }

  Widget _start(BuildContext context, {required bool again}) {
    final text = Theme.of(context).textTheme;
    final note = members < ClanWar.leastMembers
        ? 'A guerra pede pelo menos ${ClanWar.leastMembers} Caçadores. '
              'Chame mais gente com a etiqueta do clã.'
        : !role.canEdit
        ? 'O Mestre ou um Vice-Mestre começa a guerra.'
        : null;
    return ClanPanel(
      color: AppColors.gold,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            again ? 'OUTRA GUERRA?' : 'GUERRA DE CLÃS',
            textAlign: TextAlign.center,
            style: text.displayLarge?.copyWith(fontSize: 34),
          ),
          const SizedBox(height: 6),
          Text(
            'Seu clã contra outro, por ${ClanWar.days} dias. O treino de cada '
            'um vira golpe, e quem somar mais leva o ouro.',
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final (label, result) in const [
                ('Vitória', WarResult.won),
                ('Empate', WarResult.draw),
                ('Derrota', WarResult.lost),
              ])
                Column(
                  children: [
                    Text(
                      label,
                      style: text.labelLarge?.copyWith(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    GoldAmount(result.gold, size: 18),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (note != null)
            Text(
              note,
              textAlign: TextAlign.center,
              style: text.labelLarge?.copyWith(fontSize: 14, height: 1.4),
            )
          else
            SizedBox(
              height: 68,
              child: GameButton(
                title: 'PROCURAR RIVAL',
                color: AppColors.gold,
                onTap: hall.busy
                    ? null
                    : () => unawaited(_act(context, (g) => g.findWar())),
              ),
            ),
        ],
      ),
    );
  }

  Widget _searching(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClanPanel(
      color: AppColors.ice,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.travel_explore, color: AppColors.ice, size: 52),
          const SizedBox(height: 8),
          Text(
            'PROCURANDO RIVAL',
            textAlign: TextAlign.center,
            style: text.displayLarge?.copyWith(fontSize: 30),
          ),
          const SizedBox(height: 4),
          Text(
            'Pode sair do app: a guerra começa assim que outro clã aparecer. '
            'Sem ninguém em 2 dias, a procura para.',
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(fontSize: 14, height: 1.4),
          ),
          if (role.canEdit)
            TextButton(
              onPressed: hall.busy
                  ? null
                  : () => unawaited(_act(context, (g) => g.cancelWar())),
              child: const Text('Parar de procurar'),
            ),
        ],
      ),
    );
  }

  Future<void> _explain(BuildContext context) => explainClan(
    context,
    title: 'COMO FUNCIONA A GUERRA',
    rules: [
      (
        Icons.bolt,
        'O mesmo golpe vale duas vezes',
        'Cada repetição contada pela câmera acerta a Fenda e soma na guerra: '
            '${blowsText()}. São até ${ClanRift.dailyBlows} golpes por dia.',
      ),
      (
        Icons.balance,
        'Clãs de tamanhos diferentes',
        'Contam só os melhores de cada lado, na quantidade do clã menor. Quem '
            'entrou no clã depois do começo participa da próxima.',
      ),
      (
        Icons.self_improvement,
        'Com descanso incluído',
        'São ${ClanWar.days} dias, contando o do começo, e valem os seus '
            '${ClanWar.bestDays} melhores.',
      ),
      (
        Icons.emoji_events_outlined,
        'Ouro para quem ajudou',
        'Com ${ClanWar.enoughBlows} golpes na guerra você recebe '
            '${WarResult.won.gold} na vitória, ${WarResult.draw.gold} no '
            'empate e ${WarResult.lost.gold} na derrota.',
      ),
    ],
  );
}

/// Os dois brasões, um de cada lado do raio, e o placar.
class _Arena extends StatelessWidget {
  const _Arena(this.war);

  final ClanWar war;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = max(1, war.mine.points + war.rival.points);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: ColoredBox(
          color: AppColors.ink,
          child: Column(
            children: [
              SizedBox(
                height: 252,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    for (final first in const [true, false])
                      ClipPath(
                        clipper: BoltClipper(
                          first: first,
                          shape: BoltShape.columns,
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: first
                                  ? const [Color(0xFF1B5A6E), Color(0xFF0A1A2A)]
                                  : const [
                                      Color(0xFF7A2A2E),
                                      Color(0xFF240D14),
                                    ],
                            ),
                          ),
                        ),
                      ),
                    const CustomPaint(
                      painter: BoltPainter(shape: BoltShape.columns, width: 7),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 42, 10, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: _Side(
                              war.mine,
                              color: DuelScoreboard.myColor,
                            ),
                          ),
                          const SizedBox(width: 44),
                          Expanded(
                            child: _Side(
                              war.rival,
                              color: DuelScoreboard.rivalColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Center(
                      child: ExcludeSemantics(
                        child: Text(
                          'VS',
                          style: text.displayLarge?.copyWith(
                            fontSize: 44,
                            color: AppColors.gold,
                            shadows: const [
                              Shadow(color: AppColors.ink, blurRadius: 10),
                              Shadow(
                                color: Color(0xFF6B3A00),
                                offset: Offset(2, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _Clock(war),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                child: ExcludeSemantics(
                  child: TugOfWar(
                    mine: war.mine.points,
                    rival: war.rival.points,
                    pull: 0.5 / total,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Text(
                  'Contam os ${war.size} melhores de cada clã',
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side(this.side, {required this.color});

  final WarSide side;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const shadows = [Shadow(color: AppColors.ink, blurRadius: 8)];
    return Semantics(
      label: '${side.name}: ${side.points} golpes',
      excludeSemantics: true,
      child: Column(
        children: [
          Expanded(child: FittedBox(child: CrestView(side.crest, size: 110))),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              side.name,
              style: text.labelLarge?.copyWith(fontSize: 15, shadows: shadows),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              grouped(side.points),
              style: text.displayLarge?.copyWith(
                fontSize: 46,
                height: 1.05,
                color: color,
                shadows: shadows,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Clock extends StatelessWidget {
  const _Clock(this.war);

  final ClanWar war;

  @override
  Widget build(BuildContext context) => ClanClock(
    war.result == null ? war.endsAt : null,
    builder: (context, left) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: ClanFact.icon(
        Icons.schedule,
        color: AppColors.text,
        label: war.result != null
            ? 'Guerra encerrada'
            : left == null
            ? 'Somando os golpes'
            : 'Termina em $left',
      ),
    ),
  );
}

/// O que o meu treino já fez nesta guerra.
class _Mine extends StatelessWidget {
  const _Mine(this.war, {required this.onTrain});

  final ClanWar war;
  final VoidCallback onTrain;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (!war.taking) {
      return const ClanNote(
        'Você entrou no clã depois do começo desta guerra. Seu treino vale na '
        'Fenda, e na próxima guerra você participa.',
        icon: Icons.hourglass_empty,
      );
    }
    return ClanPanel(
      color: AppColors.ice,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SUA PARTE',
                      style: text.labelLarge?.copyWith(
                        fontSize: 12,
                        letterSpacing: 2,
                        color: AppColors.ice,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                          text: '${war.blows}',
                          children: [
                            TextSpan(
                              text: war.blows == 1 ? '  golpe' : '  golpes',
                              style: text.labelLarge?.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                        style: text.displayLarge?.copyWith(fontSize: 44),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 148,
                height: 62,
                child: GameButton(title: 'TREINAR', onTap: onTrain),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Meter(
            war.blows / ClanWar.enoughBlows,
            height: 10,
            color: war.enough ? AppColors.gold : AppColors.ice,
          ),
          const SizedBox(height: 10),
          Text(
            war.enough
                ? 'Sua parte do ouro está garantida: ${WarResult.won.gold} na '
                      'vitória, ${WarResult.draw.gold} no empate ou '
                      '${WarResult.lost.gold} na derrota.'
                : 'Com ${ClanWar.enoughBlows} golpes você também recebe ouro '
                      'no fim.',
            style: text.bodyLarge?.copyWith(
              fontSize: 13,
              height: 1.35,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome(this.war, this.result);

  final ClanWar war;
  final WarResult result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (title, color) = switch (result) {
      WarResult.won => ('VITÓRIA', AppColors.gold),
      WarResult.draw => ('EMPATE', AppColors.ice),
      WarResult.lost => ('DERROTA', DuelScoreboard.rivalColor),
    };
    return ClanPanel(
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: text.displayLarge?.copyWith(fontSize: 48, color: color),
          ),
          if (war.enough) ...[
            const SizedBox(height: 4),
            Center(child: GoldAmount(result.gold, size: 26)),
          ],
          const SizedBox(height: 6),
          Text(
            war.enough
                ? 'Você deu ${war.blows} golpes. O ouro já está com você.'
                : 'O ouro vai para quem deu ${ClanWar.enoughBlows} golpes ou '
                      'mais.',
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(fontSize: 14, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// Quem já deu golpe; os que contam no placar vêm acesos.
class _Fighters extends StatelessWidget {
  const _Fighters(this.side, this.size, {required this.color});

  final WarSide side;
  final int size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (side.people.isEmpty) {
      return const ClanNote('Ninguém deu golpe ainda.', icon: Icons.bolt);
    }
    final text = Theme.of(context).textTheme;
    return ClanPanel(
      padding: const EdgeInsets.fromLTRB(10, 4, 14, 4),
      child: Column(
        children: [
          for (final (i, fighter) in side.people.indexed)
            Opacity(
              opacity: i < size ? 1 : 0.5,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: MergeSemantics(
                  child: Row(
                    children: [
                      HexAvatar(
                        avatar: fighter.card.avatar,
                        color: color,
                        size: 42,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          fighter.me
                              ? '${fighter.card.name} · você'
                              : fighter.card.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelLarge?.copyWith(fontSize: 14),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${fighter.blows}',
                        semanticsLabel: '${fighter.blows} golpes',
                        style: text.displayLarge?.copyWith(fontSize: 22),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
