import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../duel/domain/duel.dart';
import 'friend_gateway.dart';
import 'friends.dart';

/// Amigos, convites e a sala deste aparelho, divididos por todas as telas.
/// Vive na casca do app e pergunta ao servidor de tempos em tempos.
class FriendHall extends ChangeNotifier {
  FriendHall(this.gateway);

  static const _every = Duration(seconds: 2);

  /// De quantas em quantas batidas vão a lista aberta e os avisos.
  static const _listBeats = 4;
  static const _pulseBeats = 5;

  final FriendGateway gateway;

  Friends? _home;
  FriendError? _error;
  FriendPulse _pulse = const FriendPulse();
  Room? _room;
  bool _offline = false;
  bool _busy = false;
  bool _disposed = false;
  bool _playing = false;
  bool _asking = false;

  Timer? _timer;
  int _beat = 0;

  /// Quantas telas com a lista estão abertas, e com que cartão.
  int _watchers = 0;
  DuelCard _card = const DuelCard(name: '');

  /// Muda a cada conta e a cada ação: o que foi perguntado antes não vale.
  int _account = 0;
  int _turn = 0;

  /// Nulo enquanto não chega.
  Friends? get home => _home;
  FriendError? get error => _error;
  FriendPulse get pulse => _pulse;
  Room? get room => _room;

  /// A última pergunta sobre a sala falhou.
  bool get offline => _offline;

  /// Uma ação de cada vez.
  bool get busy => _busy;

  /// Durante a partida quem fala com o servidor é o placar.
  set playing(bool value) => _playing = value;

  /// O app está à vista: a pessoa aparece como online.
  void wake() {
    _timer ??= Timer.periodic(_every, (_) => unawaited(_tick()));
    _beat = 0;
    unawaited(_tick());
    if (_watchers > 0) unawaited(refresh());
  }

  void sleep() {
    _timer?.cancel();
    _timer = null;
  }

  void watch(DuelCard card) {
    _watchers++;
    _card = card;
    unawaited(refresh());
  }

  void unwatch() => _watchers--;

  /// A conta mudou: nada da anterior fica, nem o que ainda ia chegar.
  void forget() {
    _account++;
    _turn++;
    _busy = false;
    _home = null;
    _error = null;
    _pulse = const FriendPulse();
    _room = null;
    if (_timer != null) unawaited(_tick());
    _notify();
  }

  Future<void> _tick() async {
    final beat = _beat++;
    if (_asking || _playing || _busy) return;
    _asking = true;
    try {
      if (_room != null) await _askRoom();
      if (_watchers > 0 && beat > 0 && beat % _listBeats == 0) {
        await refresh();
      } else if (_room == null && beat % _pulseBeats == 0) {
        await _askPulse();
      }
    } finally {
      _asking = false;
    }
  }

  Future<void> _askRoom() async {
    final turn = _turn;
    try {
      final room = await gateway.room();
      // Saiu, mudou algo ou a partida começou enquanto a resposta vinha.
      if (turn != _turn || _playing) return;
      _room = room;
      _offline = false;
    } on Object catch (failure) {
      if (turn != _turn || _playing) return;
      _offline = true;
      if (_errorOf(failure) == FriendError.signedOut) _room = null;
    }
    _notify();
  }

  Future<void> _askPulse() async {
    final turn = _turn;
    try {
      final pulse = await gateway.pulse();
      if (turn != _turn) return;
      _pulse = pulse;
      _notify();
    } on Object catch (failure) {
      // Sem internet ou sem conta: tenta na próxima.
      if (turn != _turn || _errorOf(failure) != FriendError.signedOut) return;
      _pulse = const FriendPulse();
      _notify();
    }
  }

  Future<void> refresh() async {
    final turn = _turn;
    try {
      final home = await gateway.home(_card);
      if (turn != _turn) return;
      _home = home;
      _error = null;
      _pulse = FriendPulse(
        requests: home.received.length,
        online: home.friends.where((friend) => friend.online).length,
        invites: _pulse.invites,
      );
    } on Object catch (failure) {
      if (turn != _turn) return;
      _error = _errorOf(failure);
      // Sem internet, continua valendo o que já se sabia.
      if (_error == FriendError.signedOut) _home = null;
    }
    _notify();
  }

  /// Muda algo na lista. Devolve o que deu errado, ou nulo.
  Future<FriendError?> act(Future<void> Function() action) async {
    final error = await _do(action);
    if (_watchers > 0) await refresh();
    return error;
  }

  /// Entra em uma sala ou muda algo nela.
  Future<FriendError?> enter(Future<Room> Function() action) => _do(() async {
    final account = _account;
    final room = await action();
    if (account != _account) return;
    _room = room;
    _offline = false;
    _pulse = FriendPulse(
      requests: _pulse.requests,
      online: _pulse.online,
      invites: [
        for (final invite in _pulse.invites)
          if (invite.room != room.id) invite,
      ],
    );
  });

  Future<FriendError?> _do(Future<void> Function() action) async {
    if (_busy) return null;
    final account = _account;
    _busy = true;
    _turn++;
    _notify();
    FriendError? error;
    try {
      await action();
    } on Object catch (failure) {
      error = _errorOf(failure);
    }
    if (account != _account) return error;
    _busy = false;
    _notify();
    return error;
  }

  void decline(RoomInvite invite) {
    _turn++;
    _pulse = FriendPulse(
      requests: _pulse.requests,
      online: _pulse.online,
      invites: [
        for (final other in _pulse.invites)
          if (other.room != invite.room) other,
      ],
    );
    _notify();
    unawaited(_quietly(gateway.decline(invite.room)));
  }

  /// Sai da sala. Sem conexão, o servidor tira a pessoa sozinho.
  void leave() {
    _turn++;
    _playing = false;
    if (_room == null) return;
    _room = null;
    _notify();
    unawaited(_quietly(gateway.leave()));
  }

  Future<void> _quietly(Future<void> asked) async {
    try {
      await asked;
    } on Object catch (failure) {
      debugPrint('Amigos: $failure');
    }
  }

  static FriendError _errorOf(Object failure) {
    if (failure is FriendFailure) return failure.error;
    debugPrint('Amigos: $failure');
    return FriendError.unknown;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
