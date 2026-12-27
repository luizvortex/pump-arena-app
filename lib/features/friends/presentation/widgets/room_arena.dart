import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/image_layers.dart';
import '../../../duel/presentation/widgets/duel_scoreboard.dart';
import '../../../duel/presentation/widgets/versus_bolt.dart';
import '../../../hunter/domain/avatar.dart';
import '../../../hunter/presentation/widgets/avatar_layers.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';
import '../../domain/friends.dart';
import 'friend_parts.dart';

/// Os dois lados da sala, separados por um raio. O de quem joga fica em cima
/// ou, com o celular deitado, à esquerda.
class RoomArena extends StatelessWidget {
  const RoomArena(this.room, {super.key, required this.onEmpty, this.onSeat});

  final Room room;

  /// Tocou em chamar alguém para o lugar vazio.
  final ValueChanged<int> onEmpty;

  /// Tocou em outra pessoa; nulo para quem não comanda a sala.
  final ValueChanged<RoomSeat>? onSeat;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: ClipRect(
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final wide = size.width > size.height * 1.25;
          return Stack(
            children: [
              for (final mine in const [true, false])
                Positioned.fill(child: _side(size, wide, mine: mine)),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: BoltPainter(
                      shape: wide ? BoltShape.columns : BoltShape.rows,
                      width: 10,
                    ),
                  ),
                ),
              ),
              for (final mine in const [true, false])
                _plates(context, size, wide, mine: mine),
              Center(child: _versus(context, min(size.height * 0.1, 64))),
            ],
          );
        },
      ),
    ),
  );

  Widget _side(Size size, bool wide, {required bool mine}) {
    final color = mine ? DuelScoreboard.myColor : DuelScoreboard.rivalColor;
    final seats = room.side(mine: mine);
    final alone = seats.length == 1;
    final cell = size.width * (wide ? 0.5 : 1) / seats.length;
    final portrait = wide
        ? min(cell * (alone ? 1 : 1.25), size.height * 0.95)
        : min(
            size.width * (alone ? 0.96 : 0.66),
            size.height * (alone ? 0.6 : 0.43),
          );
    return ClipPath(
      clipper: BoltClipper(
        first: mine,
        shape: wide ? BoltShape.columns : BoltShape.rows,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: wide
                ? mine
                      ? Alignment.centerLeft
                      : Alignment.centerRight
                : mine
                ? Alignment.topCenter
                : Alignment.bottomCenter,
            end: Alignment.center,
            colors: [
              Color.lerp(AppColors.ink, color, 0.42)!,
              Color.lerp(AppColors.ink, color, 0.14)!,
            ],
          ),
        ),
        child: Stack(
          children: [
            for (final (i, seat) in seats.indexed)
              Positioned(
                left:
                    cell * (i + 0.5) -
                    portrait / 2 +
                    (wide && !mine ? size.width / 2 : 0),
                top: wide
                    ? size.height - portrait
                    : size.height *
                          (mine
                              ? alone
                                    ? -0.03
                                    // O raio sobe da esquerda para a direita.
                                    : i == 0
                                    ? 0.05
                                    : 0.07
                              : alone
                              ? 0.5
                              : i == 0
                              ? 0.6
                              : 0.62),
                width: portrait,
                height: portrait,
                child: switch (room.at(seat)) {
                  final taken? => Opacity(
                    opacity: taken.away ? 0.45 : 1,
                    child: _Bust(taken.card.avatar, color),
                  ),
                  null => Icon(
                    Icons.person,
                    size: portrait * 0.8,
                    color: AppColors.ink.withValues(alpha: 0.5),
                  ),
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _plates(
    BuildContext context,
    Size size,
    bool wide, {
    required bool mine,
  }) {
    final half = size.width / 2;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final seat in room.side(mine: mine))
          Expanded(child: _plate(context, seat, mine: mine)),
      ],
    );
    if (wide) {
      return Positioned(
        left: mine ? 4 : half + 4,
        right: mine ? half + 4 : 4,
        bottom: 10,
        child: row,
      );
    }
    // Presa pela base: letra grande cresce para cima, e não sobre o raio.
    return Positioned(
      left: 8,
      right: 8,
      bottom: mine ? size.height * 0.56 : 12,
      child: row,
    );
  }

  Widget _plate(BuildContext context, int index, {required bool mine}) {
    final seat = room.at(index);
    if (seat == null) {
      return Center(
        child: SmallKey(
          'Chamar',
          icon: Icons.person_add_alt,
          onTap: () => onEmpty(index),
        ),
      );
    }
    final text = Theme.of(context).textTheme;
    final color = mine ? DuelScoreboard.myColor : DuelScoreboard.rivalColor;
    final (state, tone) = switch (seat) {
      RoomSeat(away: true) => ('Ausente', AppColors.gold),
      RoomSeat(ready: true) => ('Confirmou', AppColors.good),
      _ when room.seeking => ('Procurando', AppColors.ice),
      _ => ('Se preparando', AppColors.muted),
    };
    final onTap = seat.me ? null : onSeat;
    return Semantics(
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap == null ? null : () => onTap(seat),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 5),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.8), width: 1.5),
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  seat.me ? 'VOCÊ' : seat.card.name.toUpperCase(),
                  style: text.displayLarge?.copyWith(fontSize: 22),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  state,
                  style: text.labelLarge?.copyWith(fontSize: 13, color: tone),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _versus(BuildContext context, double size) => ExcludeSemantics(
    child: Text(
      'VS',
      textScaler: TextScaler.noScaling,
      style: Theme.of(context).textTheme.displayLarge?.copyWith(
        fontSize: size,
        height: 1,
        color: AppColors.gold,
        shadows: const [
          Shadow(blurRadius: 4),
          Shadow(offset: Offset(3, 4)),
          Shadow(color: AppColors.fire, blurRadius: 24),
        ],
      ),
    ),
  );
}

/// O retrato sem o fundo dele, direto sobre a cor do lado.
class _Bust extends StatelessWidget {
  const _Bust(this.avatar, this.accent);

  final Avatar avatar;
  final Color accent;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      // O desenho acaba reto embaixo: some aos poucos.
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0, 0.8, 1],
        ).createShader,
        child: CustomPaint(
          foregroundPainter: AvatarMarksPainter(avatar, accent),
          child: ImageLayers(AvatarLayers.of(avatar), grid: AvatarLayers.grid),
        ),
      ),
    ),
  );
}
