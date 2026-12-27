import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/duel.dart';
import 'duel_scoreboard.dart';
import 'hex_avatar.dart';

/// Placar do 2 contra 2: quanto cada um fez e a soma das duplas.
class TeamScoreboard extends StatelessWidget {
  const TeamScoreboard({
    super.key,
    required this.duel,
    required this.score,
    required this.seconds,
    this.running = true,
    this.compact = false,
  });

  final Duel duel;
  final DuelScore score;
  final int seconds;
  final bool running;

  /// Faixa baixa, para o celular deitado.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.labelLarge?.copyWith(
      fontSize: 12,
      letterSpacing: 1,
      color: AppColors.muted,
    );
    final team = score.team;

    Widget one(
      String name,
      DuelPlayer player,
      int reps,
      Color color,
      bool left,
    ) {
      final portrait = Opacity(
        opacity: left ? 0.4 : 1,
        child: HexAvatar(
          avatar: player.card.avatar,
          color: color,
          size: compact ? 42 : 54,
        ),
      );
      final label = Text(
        left ? 'Saiu' : name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: small?.copyWith(
          letterSpacing: 0,
          color: left ? AppColors.danger : AppColors.text,
        ),
      );
      final count = Text(
        '$reps',
        style: text.displayLarge?.copyWith(
          fontSize: 21,
          height: 1.1,
          color: color,
        ),
      );
      return Expanded(
        child: Semantics(
          label: '$name: ${duel.exercise.count(reps)}',
          excludeSemantics: true,
          child: compact
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    portrait,
                    const SizedBox(width: 6),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [label, count],
                      ),
                    ),
                  ],
                )
              : Column(children: [portrait, label, count]),
        ),
      );
    }

    Widget sum(int value, Color color, String label) => SizedBox(
      width: 46,
      height: 40,
      child: FittedBox(
        child: Text(
          '$value',
          semanticsLabel: '$label: $value',
          style: text.displayLarge?.copyWith(height: 1, color: color),
        ),
      ),
    );

    final clock = SizedBox(
      width: compact ? 120 : 100,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          children: [
            Text('2 CONTRA 2', style: small?.copyWith(color: AppColors.gold)),
            Text(
              '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}',
              semanticsLabel: 'Faltam $seconds segundos',
              style: text.displayLarge?.copyWith(
                fontSize: compact ? 40 : 54,
                height: 1,
                color: running && seconds <= 10
                    ? AppColors.danger
                    : AppColors.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (!compact)
              Text(duel.exercise.plural.toUpperCase(), style: small),
          ],
        ),
      ),
    );

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.ink.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line, width: 1.5),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(10, compact ? 6 : 10, 10, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  one(
                    'Você',
                    duel.me,
                    score.mine,
                    DuelScoreboard.myColor,
                    false,
                  ),
                  one(
                    duel.mate!.card.name,
                    duel.mate!,
                    team?.mate ?? 0,
                    DuelScoreboard.myColor,
                    team?.mateLeft ?? false,
                  ),
                  clock,
                  one(
                    duel.rival.card.name,
                    duel.rival,
                    score.rival,
                    DuelScoreboard.rivalColor,
                    score.rivalLeft,
                  ),
                  one(
                    duel.rivalMate!.card.name,
                    duel.rivalMate!,
                    team?.rivalMate ?? 0,
                    DuelScoreboard.rivalColor,
                    team?.rivalMateLeft ?? false,
                  ),
                ],
              ),
              SizedBox(height: compact ? 0 : 4),
              Row(
                children: [
                  sum(score.ours, DuelScoreboard.myColor, 'Sua dupla'),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TugOfWar(mine: score.ours, rival: score.theirs),
                  ),
                  const SizedBox(width: 8),
                  sum(score.theirs, DuelScoreboard.rivalColor, 'Rivais'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
