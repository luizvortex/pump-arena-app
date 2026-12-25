import 'package:flutter/material.dart';

import '../../duel/domain/duel.dart';
import '../domain/clan_gateway.dart';
import '../domain/clan_hall.dart';
import 'widgets/clan_gate.dart';
import 'widgets/my_clan_view.dart';
import 'widgets/no_clan_view.dart';

/// A aba do clã: o meu, a procura por um, ou por que ainda não dá.
class ClanPage extends StatelessWidget {
  const ClanPage({
    super.key,
    required this.hall,
    required this.card,
    required this.gold,
    required this.onRetry,
    required this.onTrain,
    this.onSignIn,
    this.onGuest,
  });

  /// Nulo enquanto o app não tem servidor.
  final ClanHall? hall;

  /// Como os outros veem quem joga.
  final DuelCard card;
  final int gold;
  final VoidCallback onRetry;
  final VoidCallback onTrain;
  final VoidCallback? onSignIn;

  /// Entrar sem conta; nulo quando não dá.
  final VoidCallback? onGuest;

  @override
  Widget build(BuildContext context) {
    final hall = this.hall;
    if (hall == null) {
      return const ClanGate(
        above: 'AINDA SEM SERVIDOR',
        detail:
            'Este aplicativo ainda não está ligado ao servidor. Quando '
            'estiver, seu clã aparece aqui.',
      );
    }
    return ListenableBuilder(
      listenable: hall,
      builder: (context, _) => switch ((hall.home, hall.error)) {
        (null, null) => const ClanGate(
          above: 'REUNINDO OS CAÇADORES',
          detail: 'Só um instante.',
          loading: true,
        ),
        (null, ClanError.signedOut) => ClanGate(
          above: 'JUNTE-SE A OUTROS CAÇADORES',
          detail:
              'Um clã reúne até 30 pessoas contra o monstro da semana. Entre '
              'na conta para guardar o seu lugar.',
          action: 'ENTRAR NA CONTA',
          onTap: onSignIn,
          onGuest: onGuest,
        ),
        (null, final error?) => ClanGate(
          above: error == ClanError.offline
              ? 'SEM INTERNET'
              : 'O CLÃ NÃO RESPONDEU',
          detail: error.message,
          action: 'TENTAR DE NOVO',
          onTap: onRetry,
        ),
        (final home?, _) when home.clan != null && home.me != null =>
          MyClanView(
            hall: hall,
            clan: home.clan!,
            me: home.me!,
            onTrain: onTrain,
            onRetry: onRetry,
          ),
        (final home?, _) => NoClanView(
          hall: hall,
          home: home,
          card: card,
          gold: gold,
        ),
      },
    );
  }
}
