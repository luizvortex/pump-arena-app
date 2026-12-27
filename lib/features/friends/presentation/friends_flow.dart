import 'dart:async';

import 'package:flutter/material.dart';

import '../../account/presentation/pages/account_page.dart';
import '../../duel/domain/duel.dart';
import '../../duel/presentation/duel_flow.dart';
import '../../duel/presentation/pages/duel_match_page.dart';
import '../../pose/data/simulated_pose_source.dart';
import '../../pose/domain/exercise.dart';
import '../../pose/domain/pose_source.dart';
import '../domain/friend_hall.dart';
import '../domain/friends.dart';
import '../domain/room_referee.dart';
import 'pages/friends_page.dart';
import 'pages/room_page.dart';
import 'pages/room_result_page.dart';

/// Costura as telas de amigos: lista, sala, partida e resultado.
class FriendsFlow {
  const FriendsFlow({
    required this.hall,
    required this.card,
    this.openSource = DuelFlow.camera,
    this.onSignIn,
    this.onGuest,
    this.now = DateTime.now,
  });

  final FriendHall hall;
  final DuelCard card;
  final PoseSource Function(Exercise exercise) openSource;
  final VoidCallback? onSignIn;

  /// Entrar sem conta; nulo quando não dá.
  final VoidCallback? onGuest;

  /// Relógio, para os testes.
  final DateTime Function() now;

  void openList(BuildContext context, {required Exercise exercise}) =>
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => FriendsPage(flow: this, exercise: exercise),
          ),
        ),
      );

  /// Entra na sala que [ask] devolver, ou avisa por que não deu.
  Future<bool> enter(BuildContext context, Future<Room> Function() ask) async {
    if (hall.busy) return false;
    final error = await hall.enter(ask);
    if (!context.mounted) return false;
    if (error != null) {
      showMessage(context, error.message);
      return false;
    }
    if (hall.room == null) return false;
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => RoomPage(flow: this))),
    );
    return true;
  }

  Future<void> accept(BuildContext context, RoomInvite invite) async {
    final entered = await enter(
      context,
      () => hall.gateway.joinInvite(invite.room, card),
    );
    // Encheu ou acabou: o convite não serve mais.
    if (!entered) hall.decline(invite);
  }

  /// A partida marcada em [room]. Verdadeiro se quer revanche.
  Future<bool> play(BuildContext context, Room room, Duel duel) async {
    final source = openSource(duel.exercise);
    Future<bool?>? answer;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DuelMatchPage(
          gateway: RoomReferee(hall.gateway, room, now: now),
          duel: duel,
          source: source,
          now: now,
          record: source is! SimulatedPoseSource,
          onResult: (context, result) {
            // De volta à sala: os outros veem que a pessoa continua aqui.
            hall.playing = false;
            answer = Navigator.of(context).pushReplacement(
              MaterialPageRoute<bool>(
                builder: (_) => RoomResultPage(duel: duel, result: result),
              ),
            );
          },
        ),
      ),
    );
    // Trocar a partida pelo resultado encerra a espera de cima; quem responde
    // é o resultado.
    return await answer ?? false;
  }
}
