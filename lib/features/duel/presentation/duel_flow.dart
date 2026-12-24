import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../hunter/domain/hunter.dart';
import '../../pose/data/camera_pose_source.dart';
import '../../pose/data/simulated_pose_source.dart';
import '../../pose/domain/exercise.dart';
import '../../pose/domain/pose_source.dart';
import '../data/training_duel_gateway.dart';
import '../domain/duel.dart';
import '../domain/duel_gateway.dart';
import 'pages/duel_lobby_page.dart';
import 'pages/duel_match_page.dart';
import 'pages/duel_result_page.dart';
import 'pages/duel_search_page.dart';

/// Costura as telas do duelo: escolha, busca, partida e resultado.
class DuelFlow {
  DuelFlow({
    required this.hunter,
    this.online,
    DuelGateway? training,
    this.openSource = _camera,
    this.onSignIn,
    this.now = DateTime.now,
  }) : training = training ?? TrainingDuelGateway();

  final Hunter hunter;

  /// Nulo enquanto o app não tem servidor.
  final DuelGateway? online;
  final DuelGateway training;
  final PoseSource Function(Exercise exercise) openSource;
  final VoidCallback? onSignIn;

  /// Relógio, para os testes.
  final DateTime Function() now;

  // O ML Kit não existe na web, então lá só há a simulação.
  static PoseSource _camera(Exercise exercise) => kIsWeb
      ? SimulatedPoseSource(exercise: () => exercise)
      : CameraPoseSource();

  DuelCard get _card => DuelCard(
    name: hunter.name,
    avatar: hunter.avatar,
    hunterClass: hunter.hunterClass,
  );

  /// [exercise] é o modo escolhido na tela Jogar.
  void open(BuildContext context, {required Exercise exercise}) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DuelLobbyPage(
          online: online,
          training: training,
          card: _card,
          exercise: exercise,
          onMatch: _match,
          onSignIn: onSignIn,
        ),
      ),
    ),
  );

  // Cada tela toma o lugar da anterior: voltar leva sempre à escolha.
  void _replace(BuildContext context, Widget page) => unawaited(
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: (_) => page)),
  );

  void _match(BuildContext context, DuelGateway gateway, Duel duel) {
    final source = openSource(duel.exercise);
    _replace(
      context,
      DuelMatchPage(
        gateway: gateway,
        duel: duel,
        source: source,
        now: now,
        record: source is! SimulatedPoseSource,
        onResult: (context, result) => _result(context, gateway, duel, result),
      ),
    );
  }

  void _result(
    BuildContext context,
    DuelGateway gateway,
    Duel duel,
    DuelResult result,
  ) => _replace(
    context,
    Builder(
      builder: (context) => DuelResultPage(
        duel: duel,
        result: result,
        onAgain: () => _replace(
          context,
          DuelSearchPage(
            // Sem fôlego, o próximo é treino.
            gateway: result.breath?.left(DateTime.now()) == 0
                ? training
                : gateway,
            training: training,
            exercise: duel.exercise,
            card: _card,
            onMatch: _match,
          ),
        ),
        onClose: () => Navigator.of(context).pop(),
      ),
    ),
  );
}
