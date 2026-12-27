import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../clan/presentation/widgets/clan_parts.dart';
import '../../../duel/domain/duel.dart';
import '../../../duel/presentation/widgets/duel_scoreboard.dart';
import '../../../duel/presentation/widgets/hex_avatar.dart';
import '../../../duel/presentation/widgets/result_rays.dart';

/// Fim da partida entre amigos. Fecha com verdadeiro para a revanche.
class RoomResultPage extends StatelessWidget {
  const RoomResultPage({super.key, required this.duel, required this.result});

  final Duel duel;
  final DuelResult result;

  String get _line {
    final score = result.score;
    final apart = duel.exercise.count((score.ours - score.theirs).abs());
    return switch (result.outcome) {
      DuelOutcome.draw => 'Os dois lados fizeram a mesma marca.',
      DuelOutcome.win when duel.teams => 'Sua dupla venceu por $apart.',
      DuelOutcome.win => 'Você venceu por $apart.',
      DuelOutcome.loss when score.mine == 0 =>
        'Nenhuma repetição sua contou. Confira se a câmera vê seu corpo '
            'inteiro.',
      DuelOutcome.loss when duel.teams => 'A outra dupla venceu por $apart.',
      DuelOutcome.loss => '${duel.rival.card.name} venceu por $apart.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (title, color) = switch (result.outcome) {
      DuelOutcome.win => ('VITÓRIA', AppColors.gold),
      DuelOutcome.loss => ('DERROTA', AppColors.danger),
      DuelOutcome.draw => ('EMPATE', AppColors.ice),
    };
    final score = result.score;
    final wide = MediaQuery.sizeOf(context).aspectRatio > 1;
    final headline = Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            textScaler: TextScaler.noScaling,
            style: text.displayLarge?.copyWith(
              fontSize: 78,
              height: 1.05,
              color: color,
              shadows: [
                const Shadow(offset: Offset(3, 4)),
                Shadow(color: color.withValues(alpha: 0.7), blurRadius: 32),
              ],
            ),
          ),
        ),
        Text(
          _line,
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: AppColors.text),
        ),
      ],
    );
    final sides = Column(
      children: [
        _Side(
          name: duel.teams ? 'SUA DUPLA' : 'VOCÊ',
          sum: score.ours,
          color: DuelScoreboard.myColor,
          players: [
            (duel.me, 'Você', score.mine),
            if (duel.mate case final mate?)
              (mate, mate.card.name, score.team?.mate ?? 0),
          ],
        ),
        const SizedBox(height: 12),
        _Side(
          name: duel.teams ? 'RIVAIS' : 'RIVAL',
          sum: score.theirs,
          color: DuelScoreboard.rivalColor,
          players: [
            (duel.rival, duel.rival.card.name, score.rival),
            if (duel.rivalMate case final mate?)
              (mate, mate.card.name, score.team?.rivalMate ?? 0),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Amistoso: as runas não mudam',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(fontSize: 13),
        ),
      ],
    );
    final buttons = SizedBox(
      height: 76,
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            flex: 2,
            child: GameKey(
              onTap: () => Navigator.of(context).pop(false),
              border: AppColors.line,
              depth: 7,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'SAIR',
                    style: text.displayLarge?.copyWith(fontSize: 28),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: GameButton(
              title: 'REVANCHE',
              detail: 'Volta para a sala',
              onTap: () => Navigator.of(context).pop(true),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      body: CustomPaint(
        painter: ResultRays(color),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 860 : 460),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: wide
                            ? Row(
                                spacing: 24,
                                children: [
                                  Expanded(child: headline),
                                  Expanded(child: sides),
                                ],
                              )
                            : Column(
                                children: [
                                  headline,
                                  const SizedBox(height: 22),
                                  sides,
                                ],
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  buttons,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Um dos lados: quem jogou, quanto fez e a soma.
class _Side extends StatelessWidget {
  const _Side({
    required this.name,
    required this.sum,
    required this.color,
    required this.players,
  });

  final String name;
  final int sum;
  final Color color;
  final List<(DuelPlayer, String, int)> players;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ClanPanel(
        color: color,
        child: Row(
          children: [
            for (final (player, name, reps) in players)
              Expanded(
                child: Column(
                  children: [
                    HexAvatar(
                      avatar: player.card.avatar,
                      color: color,
                      size: 82,
                    ),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelLarge?.copyWith(fontSize: 15),
                    ),
                    if (players.length > 1)
                      Text(
                        '$reps',
                        style: text.displayLarge?.copyWith(
                          fontSize: 26,
                          color: color,
                        ),
                      ),
                  ],
                ),
              ),
            SizedBox(
              width: 96,
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$sum',
                      style: text.displayLarge?.copyWith(
                        fontSize: 68,
                        height: 1,
                        color: color,
                      ),
                    ),
                  ),
                  if (players.length > 1)
                    Text(name, style: text.bodyLarge?.copyWith(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
