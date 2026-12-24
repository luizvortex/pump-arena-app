import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_icons.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../duel/domain/duel_gateway.dart';
import '../../../pose/domain/exercise.dart';
import '../../../ranked/domain/ranked.dart';
import '../../../ranked/presentation/pages/ranked_path_page.dart';
import '../../../ranked/presentation/widgets/prize_icon.dart';
import '../pages/play_page.dart';
import 'play_parts.dart';

/// A torre contra outros Caçadores.
class RankedPanel extends StatelessWidget {
  const RankedPanel({
    super.key,
    required this.frame,
    required this.ranked,
    required this.exercise,
    required this.onExercise,
    required this.onDuel,
    required this.online,
    required this.onRetry,
    this.error,
    this.onSignIn,
  });

  final PlayFrame frame;

  /// Nula sem conta ou enquanto o servidor não responde.
  final Ranked? ranked;

  /// Existe servidor de duelos.
  final bool online;
  final DuelError? error;
  final VoidCallback onRetry;
  final VoidCallback? onSignIn;
  final Exercise exercise;
  final ValueChanged<Exercise> onExercise;
  final VoidCallback onDuel;

  static String _name(Exercise exercise) =>
      '${exercise.singular[0].toUpperCase()}${exercise.singular.substring(1)}';

  Future<void> _pick(BuildContext context) async {
    final text = Theme.of(context).textTheme;
    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Exercício do duelo', style: text.titleLarge),
              const SizedBox(height: 8),
              for (final option in Exercise.values)
                ListTile(
                  title: Text(_name(option), style: text.labelLarge),
                  trailing: option == exercise
                      ? const Icon(Icons.check, color: AppColors.ice)
                      : null,
                  onTap: () => Navigator.of(sheet).pop(option),
                ),
              const SizedBox(height: 12),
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
    final known = this.ranked;
    final ranked = known ?? const Ranked();
    final next = ranked.next;
    final signIn = error == DuelError.signedOut ? onSignIn : null;
    final (title, detail, action) = switch (known) {
      _ when !online => ('TREINAR', 'Rival simulado', onDuel),
      _ when signIn != null => ('ENTRAR', 'Sua conta guarda as runas', signIn),
      Ranked(duelsLeft: 0, :final weekOver) => (
        'TREINAR',
        weekOver ? 'A cota da semana acabou' : 'A cota de hoje acabou',
        onDuel,
      ),
      Ranked(:final duelsLeft) => (
        'BATALHAR',
        '${duelsLeft == 1 ? 'Resta' : 'Restam'} $duelsLeft de ${Ranked.duelsPerDay} hoje',
        onDuel,
      ),
      null => ('BATALHAR', '60 segundos', onDuel),
    };
    return frame.build(
      context,
      background: Image.asset(
        'assets/game/story/4-torre.webp',
        fit: BoxFit.cover,
        alignment: const Alignment(0, -0.6),
      ),
      bottom: [
        PlayTitle(above: 'TORRE RANQUEADA', title: 'ANDAR ${ranked.floor}'),
        const SizedBox(height: 12),
        SurfaceCard(
          border: AppColors.line,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          child: Column(
            children: [
              Row(
                children: [
                  const GameIcon(GameSymbol.rune, size: 32),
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
                        _StageBar(ranked.climbed),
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
                            color: AppColors.ice,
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
            icon: const Icon(
              Icons.fitness_center,
              color: AppColors.fire,
              size: 30,
            ),
            label: _name(exercise),
            onTap: () => unawaited(_pick(context)),
          ),
          main: GameButton(title: title, detail: detail, onTap: action),
          right: GameTile(
            icon: const Icon(
              Icons.stairs_outlined,
              color: AppColors.ice,
              size: 30,
            ),
            label: 'Andares',
            onTap: () => unawaited(
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => RankedPathPage(ranked)),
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
  const _StageBar(this.value);

  final double value;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Meter(value, height: 12),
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
