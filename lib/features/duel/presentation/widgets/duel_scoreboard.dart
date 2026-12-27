import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/duel.dart';
import 'hex_avatar.dart';

/// Placar do duelo: os dois Caçadores, o tempo e o cabo de guerra.
class DuelScoreboard extends StatelessWidget {
  const DuelScoreboard({
    super.key,
    required this.duel,
    required this.mine,
    required this.rival,
    required this.seconds,
    this.rivalLeft = false,
    this.running = true,
    this.compact = false,
  });

  static const myColor = AppColors.ice;
  static const rivalColor = AppColors.danger;

  final Duel duel;
  final int mine;
  final int rival;

  /// O que falta no relógio.
  final int seconds;
  final bool rivalLeft;

  /// Só durante o duelo o fim do tempo fica em destaque.
  final bool running;

  /// Faixa baixa, para o celular deitado.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final last = running && seconds <= 10;
    final small = theme.labelLarge?.copyWith(
      fontSize: 12,
      letterSpacing: 1,
      color: AppColors.muted,
    );
    final title = Text(
      duel.training
          ? 'TREINO'
          : duel.friendly
          ? 'AMISTOSO'
          : 'DUELO',
      style: small?.copyWith(
        fontSize: compact ? 12 : 14,
        letterSpacing: 2,
        color: AppColors.gold,
      ),
    );
    final exercise = Text(duel.exercise.plural.toUpperCase(), style: small);
    final clock = Text(
      '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}',
      semanticsLabel: 'Faltam $seconds segundos',
      style: theme.displayLarge?.copyWith(
        fontSize: compact ? 46 : 60,
        height: 1,
        color: last ? AppColors.danger : AppColors.text,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    final middle = Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: compact
                ? [
                    Row(children: [title, const SizedBox(width: 10), exercise]),
                    clock,
                  ]
                : [title, clock, exercise],
          ),
        ),
      ),
    );
    final me = _Player(player: duel.me, color: myColor, compact: compact);
    final other = _Player(
      player: duel.rival,
      color: rivalColor,
      left: rivalLeft,
      compact: compact,
      mirrored: true,
    );
    final myScore = _Score(value: mine, color: myColor, label: 'Você');
    final otherScore = _Score(value: rival, color: rivalColor, label: 'Rival');
    final tug = TugOfWar(mine: mine, rival: rival);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line, width: 1.5),
      ),
      child: Padding(
        padding: compact
            ? const EdgeInsets.fromLTRB(12, 6, 12, 4)
            : const EdgeInsets.fromLTRB(12, 10, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: compact
              ? [
                  Row(children: [me, myScore, middle, otherScore, other]),
                  const SizedBox(height: 2),
                  tug,
                ]
              : [
                  Row(children: [me, middle, other]),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      myScore,
                      const SizedBox(width: 8),
                      Expanded(child: tug),
                      const SizedBox(width: 8),
                      otherScore,
                    ],
                  ),
                ],
        ),
      ),
    );
  }
}

class _Player extends StatelessWidget {
  const _Player({
    required this.player,
    required this.color,
    required this.compact,
    this.left = false,
    this.mirrored = false,
  });

  final DuelPlayer player;
  final Color color;

  /// Nome ao lado do retrato, e não embaixo.
  final bool compact;
  final bool left;

  /// Na faixa baixa, o retrato do rival fica na ponta direita.
  final bool mirrored;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    final portrait = Opacity(
      opacity: left ? 0.4 : 1,
      child: HexAvatar(
        avatar: player.card.avatar,
        color: color,
        size: compact ? 52 : 62,
      ),
    );
    final texts = Column(
      crossAxisAlignment: !compact
          ? CrossAxisAlignment.center
          : mirrored
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          player.card.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style?.copyWith(fontSize: 14, height: 1.2),
        ),
        Text(
          left ? 'SAIU' : player.card.hunterClass.label,
          maxLines: 1,
          style: style?.copyWith(
            fontSize: 12,
            height: 1.25,
            color: left ? color : AppColors.muted,
          ),
        ),
      ],
    );
    if (!compact) {
      return SizedBox(
        width: 92,
        child: Column(children: [portrait, const SizedBox(height: 4), texts]),
      );
    }
    final parts = [portrait, const SizedBox(width: 8), Expanded(child: texts)];
    return SizedBox(
      width: 160,
      child: Row(children: mirrored ? parts.reversed.toList() : parts),
    );
  }
}

class _Score extends StatelessWidget {
  const _Score({required this.value, required this.color, required this.label});

  final int value;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 48,
    height: 42,
    child: FittedBox(
      child: Text(
        '$value',
        semanticsLabel: '$label: $value',
        style: Theme.of(
          context,
        ).textTheme.displayLarge?.copyWith(height: 1, color: color),
      ),
    ),
  );
}

/// Quem está na frente empurra a divisa para o lado do outro.
class TugOfWar extends StatelessWidget {
  const TugOfWar({
    super.key,
    required this.mine,
    required this.rival,
    this.pull = 0.05,
  });

  final int mine;
  final int rival;

  /// Quanto a divisa anda por repetição de vantagem.
  final double pull;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: (0.5 + (mine - rival) * pull).clamp(0.08, 0.92)),
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOutCubic,
    builder: (_, share, _) => CustomPaint(
      size: const Size(double.infinity, 16),
      painter: _TugPainter(share),
    ),
  );
}

class _TugPainter extends CustomPainter {
  const _TugPainter(this.share);

  final double share;

  @override
  void paint(Canvas canvas, Size size) {
    final split = size.width * share;
    final bar = Rect.fromLTWH(0, 2, size.width, size.height - 4);
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(bar, const Radius.circular(6)))
      ..drawRect(bar, Paint()..color = DuelScoreboard.rivalColor)
      ..drawRect(
        Rect.fromLTRB(0, bar.top, split, bar.bottom),
        Paint()..color = DuelScoreboard.myColor,
      )
      ..restore()
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(split, size.height / 2),
            width: 5,
            height: size.height,
          ),
          const Radius.circular(2.5),
        ),
        Paint()..color = AppColors.text,
      );
  }

  @override
  bool shouldRepaint(_TugPainter old) => old.share != share;
}
