import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../dungeon/presentation/widgets/floating_portal.dart';
import '../../../duel/domain/duel.dart';
import '../../../duel/domain/duel_gateway.dart';
import '../../../duel/presentation/widgets/mode_card.dart';
import '../../../pose/domain/exercise.dart';
import '../../../ranked/domain/breath.dart';
import '../../../ranked/domain/ranked.dart';
import '../../../ranked/presentation/mode_style.dart';
import '../../../ranked/presentation/pages/ranked_path_page.dart';
import '../../../ranked/presentation/widgets/breath_clock.dart';
import '../../../ranked/presentation/widgets/prize_icon.dart';
import '../pages/play_page.dart';
import 'play_parts.dart';

/// A torre contra outros Caçadores.
class RankedPanel extends StatelessWidget {
  const RankedPanel({
    super.key,
    required this.frame,
    required this.towers,
    required this.exercise,
    required this.onExercise,
    required this.onDuel,
    required this.online,
    required this.onRetry,
    this.error,
    this.onSignIn,
  });

  final PlayFrame frame;

  /// Nulas sem conta ou enquanto o servidor não responde.
  final DuelRecord? towers;

  /// Existe servidor de duelos.
  final bool online;
  final DuelError? error;
  final VoidCallback onRetry;
  final VoidCallback? onSignIn;

  /// O modo escolhido.
  final Exercise exercise;
  final ValueChanged<Exercise> onExercise;
  final VoidCallback onDuel;

  Future<void> _pick(BuildContext context) async {
    final text = Theme.of(context).textTheme;
    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      backgroundColor: AppColors.ink,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Modo da ranqueada', style: text.titleLarge),
              const SizedBox(height: 4),
              const PlayCaption('Cada modo tem a sua torre e as suas runas'),
              const SizedBox(height: 14),
              for (final mode in Exercise.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ModeCard(
                    exercise: mode,
                    ranked: towers?[mode],
                    selected: mode == exercise,
                    onTap: () => Navigator.of(sheet).pop(mode),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) onExercise(picked);
  }

  /// O que vale agora, ou por que as runas não aparecem.
  Widget _note(BuildContext context) => switch (error) {
    _ when !online => const PlayCaption(
      'Este aplicativo ainda não está ligado ao servidor: só treino',
    ),
    DuelError.signedOut => const PlayCaption(
      'Entre na conta para acender runas',
    ),
    null => const PlayCaption(
      'Vitória +${Ranked.winRunes} · Derrota -${Ranked.lossRunes} · Empate 0',
    ),
    final error => TextButton(
      onPressed: onRetry,
      child: Text(
        '${error.message} Tocar para atualizar.',
        textAlign: TextAlign.center,
      ),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Sem resposta do servidor, a torre aparece no começo, sem número.
    final known = towers?[exercise];
    final color = exercise.color;
    final ranked = known ?? const Ranked();
    final next = ranked.next;
    final signIn = error == DuelError.signedOut ? onSignIn : null;
    (String, String, VoidCallback) main(int left, String? next) =>
        switch (known) {
          _ when !online => ('TREINAR', 'Rival simulado', onDuel),
          _ when signIn != null => (
            'ENTRAR',
            'Sua conta guarda as runas',
            signIn,
          ),
          null => ('BATALHAR', '60 segundos', onDuel),
          _ when left == 0 => ('TREINAR', 'Fôlego volta em $next', onDuel),
          _ when next != null => (
            'BATALHAR',
            'Fôlego $left de ${Breath.max} · +1 em $next',
            onDuel,
          ),
          _ => ('BATALHAR', 'Fôlego $left de ${Breath.max}', onDuel),
        };
    // Só os primeiros andares já têm a sua ilha.
    final place = PortalPlace.values.elementAtOrNull(ranked.floor - 1);
    return frame.build(
      context,
      background: place == null
          ? Image.asset(
              'assets/game/story/4-torre.webp',
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.6),
            )
          : PortalBackdrop(place),
      stage: place == null ? null : Center(child: FloatingPortal(place)),
      bottom: [
        PlayTitle(
          above: 'TORRE · ${exercise.singular.toUpperCase()}',
          title: 'ANDAR ${ranked.floor}',
          color: color,
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          border: AppColors.line,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          child: Column(
            children: [
              Row(
                children: [
                  GameIcon(GameSymbol.rune, size: 32, color: color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          children: [
                            Text(
                              known == null ? 'Runas' : '${ranked.runes} runas',
                              style: text.labelLarge?.copyWith(fontSize: 14),
                            ),
                            Text(
                              'Etapa ${ranked.stage} de '
                              '${Ranked.stagesPerFloor}',
                              style: text.bodyLarge?.copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        _StageBar(ranked.climbed, color: color),
                      ],
                    ),
                  ),
                  if (next != null) ...[
                    const SizedBox(width: 12),
                    Column(
                      children: [
                        PrizeIcon(next.prize, size: 34),
                        Text(
                          'faltam ${next.runes - ranked.runes}',
                          style: text.labelLarge?.copyWith(
                            fontSize: 12,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              _note(context),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PlayActions(
          left: GameTile(
            icon: Icon(Icons.fitness_center, color: color, size: 30),
            label: exercise.title,
            border: color,
            opens: true,
            onTap: () => unawaited(_pick(context)),
          ),
          main: BreathClock(
            towers?.breath ?? const Breath(),
            builder: (context, left, next) {
              final (title, detail, action) = main(left, next);
              return GameButton(
                title: title,
                detail: detail,
                color: color,
                onTap: action,
              );
            },
          ),
          right: GameTile(
            icon: Icon(Icons.stairs_outlined, color: color, size: 30),
            label: 'Andares',
            onTap: () => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RankedPathPage(ranked, mode: exercise),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const PlayCaption('Itens e atributos não contam na ranqueada'),
      ],
    );
  }
}

/// O andar, dividido em etapas.
class _StageBar extends StatelessWidget {
  const _StageBar(this.value, {required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Meter(value, height: 12, color: color),
      Positioned.fill(
        child: Row(
          children: [
            for (var i = 1; i < Ranked.stagesPerFloor; i++) ...[
              const Spacer(),
              const SizedBox(
                width: 2,
                height: 12,
                child: ColoredBox(color: AppColors.ink),
              ),
            ],
            const Spacer(),
          ],
        ),
      ),
    ],
  );
}
