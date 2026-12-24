import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/duel.dart';
import 'versus_art.dart';

/// O momento em que o rival aparece.
class VersusView extends StatefulWidget {
  const VersusView({super.key, required this.duel});

  final Duel duel;

  @override
  State<VersusView> createState() => _VersusViewState();
}

class _VersusViewState extends State<VersusView>
    with SingleTickerProviderStateMixin {
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _enter.value = 1;
    } else if (!_enter.isCompleted) {
      _enter.forward();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duel = widget.duel;
    final display = Theme.of(context).textTheme.displayLarge;
    return Semantics(
      liveRegion: true,
      label: 'Rival encontrado: ${duel.rival.card.name}',
      child: AnimatedBuilder(
        animation: _enter,
        builder: (context, _) {
          final t = _enter.value;
          final names = ((t - 0.5) / 0.3).clamp(0.0, 1.0);
          final hit = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
          return LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= box.maxHeight;
              return Stack(
                fit: StackFit.expand,
                children: [
                  VersusArt(
                    me: duel.me.card.avatar,
                    rival: duel.rival.card.avatar,
                    progress: t,
                    boltWidth: 11,
                  ),
                  // Escurece onde ficam os nomes.
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, 0.2, 0.7, 1],
                          colors: [
                            Color(0xB007090F),
                            Color(0x0007090F),
                            Color(0x0007090F),
                            Color(0xF007090F),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    minimum: const EdgeInsets.all(20),
                    child: Opacity(
                      opacity: names,
                      child: Stack(
                        children: [
                          Align(
                            alignment: wide
                                ? Alignment.bottomLeft
                                : Alignment.topLeft,
                            child: _Name(duel.me, AppColors.ice, first: true),
                          ),
                          Align(
                            alignment: Alignment.bottomRight,
                            child: _Name(
                              duel.rival,
                              AppColors.danger,
                              first: false,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: Opacity(
                      opacity: hit,
                      child: Transform.scale(
                        scale: 2.2 - 1.2 * Curves.easeOutBack.transform(hit),
                        child: Text(
                          'VS',
                          textScaler: TextScaler.noScaling,
                          style: display?.copyWith(
                            fontSize: 108,
                            height: 1,
                            color: AppColors.gold,
                            shadows: const [
                              Shadow(color: Colors.black, blurRadius: 4),
                              Shadow(color: Colors.black, offset: Offset(4, 5)),
                              Shadow(color: AppColors.fire, blurRadius: 30),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _Name extends StatelessWidget {
  const _Name(this.player, this.color, {required this.first});

  final DuelPlayer player;
  final Color color;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FractionallySizedBox(
      widthFactor: 0.52,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: first
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Text(
            first ? 'VOCÊ' : 'RIVAL',
            style: text.labelLarge?.copyWith(
              fontSize: 13,
              letterSpacing: 2,
              color: color,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              player.card.name.toUpperCase(),
              maxLines: 1,
              style: text.displayLarge?.copyWith(
                fontSize: 42,
                shadows: const [Shadow(color: Colors.black, blurRadius: 10)],
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${player.card.hunterClass.label} · ${player.rating} pontos',
              style: text.labelLarge?.copyWith(
                fontSize: 15,
                shadows: const [Shadow(color: Colors.black, blurRadius: 8)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
