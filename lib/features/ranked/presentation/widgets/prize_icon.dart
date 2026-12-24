import 'package:flutter/material.dart';

import '../../../../core/widgets/game_icons.dart';
import '../../domain/ranked.dart';

class PrizeIcon extends StatelessWidget {
  const PrizeIcon(this.prize, {super.key, this.size = 44});

  final StagePrize prize;
  final double size;

  @override
  Widget build(BuildContext context) => switch (prize) {
    StagePrize.coins || StagePrize.manyCoins => Image.asset(
      'assets/game/market/moeda.webp',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    ),
    StagePrize.chest => GameIcon(
      GameSymbol.chest,
      size: size,
      color: const Color(0xFFA9B2C6),
    ),
    StagePrize.bigChest => GameIcon(
      GameSymbol.chest,
      size: size,
      color: const Color(0xFFB87BFF),
    ),
    StagePrize.floor => GameIcon(GameSymbol.shield, size: size),
  };
}
