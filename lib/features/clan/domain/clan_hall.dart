import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../duel/domain/duel.dart';
import '../../pose/domain/exercise.dart';
import 'clan.dart';
import 'clan_day.dart';
import 'clan_gateway.dart';
import 'clan_war.dart';

/// A situação do clã neste aparelho, dividida por todas as telas dele.
/// Vive na casca do app: trocar de aba não perde nada.
class ClanHall extends ChangeNotifier {
  ClanHall(this._gateway, {required this.onGold, this.now = DateTime.now});

  final ClanGateway _gateway;

  /// Relógio, para os testes.
  final DateTime Function() now;

  /// Todo o ouro que os clãs já deram, a cada resposta; zero sem conta.
  final ValueChanged<int> onGold;

  ClanHome? _home;
  ClanWarRoom? _war;
  ClanError? _warError;
  int _warRequest = 0;
  ClanError? _error;
  bool _busy = false;
  bool _disposed = false;

  /// Só a resposta do último pedido vale.
  int _request = 0;

  /// Muda a cada conta: o que era da anterior não vale mais.
  int _account = 0;

  /// O último total que o servidor recebeu, em que clã e de que dia.
  ({String? clan, DateTime day, Map<Exercise, int> reps})? _struck;
  String? _sentCard;

  /// Nulo enquanto não chega.
  ClanHome? get home => _home;
  ClanError? get error => _error;

  /// Nula enquanto não chega.
  ClanWarRoom? get war => _war;
  ClanError? get warError => _warError;

  /// Uma ação de cada vez.
  bool get busy => _busy;

  Future<List<ClanBrief>> search(String query, {bool openOnly = false}) =>
      _gateway.search(query, openOnly: openOnly);
  Future<ClanPreview> view(String clan) => _gateway.view(clan);
  Future<void> report(
    ClanReport reason, {
    required String clan,
    String? member,
  }) => _gateway.report(reason, clan: clan, member: member);

  /// A conta mudou: nada da anterior fica, nem o que ainda ia chegar.
  void forget() {
    _account++;
    _request++;
    _busy = false;
    _error = null;
    _clear();
    _notify();
  }

  void _clear() {
    _home = null;
    _war = null;
    _warError = null;
    _warRequest++;
    _struck = null;
    _sentCard = null;
    onGold(0);
  }

  /// Abriu a aba: lê a situação e manda o que falta.
  Future<void> open(DuelCard card, Map<Exercise, int> reps) async {
    await refresh();
    if (_home?.clan == null || _error != null) return;
    await strike(reps);
    await _showCard(card);
    await refreshWar();
  }

  Future<void> refresh() async {
    if (_busy) return;
    final request = ++_request;
    try {
      final home = await _gateway.home();
      if (request == _request) _show(home);
    } on Object catch (failure) {
      if (request == _request) _fail(_errorOf(failure));
    }
  }

  /// Manda os golpes de hoje, pelo dia de [clanDay]. Falhar não atrapalha:
  /// vão na próxima vez.
  Future<void> strike(Map<Exercise, int> reps) async {
    if (_busy || reps.isEmpty) return;
    final day = clanDay(now());
    final struck = _struck;
    if (struck != null &&
        struck.clan == _home?.clan?.brief.id &&
        struck.day == day &&
        mapEquals(struck.reps, reps)) {
      return;
    }
    final account = _account;
    final request = ++_request;
    try {
      final home = await _gateway.strike(reps);
      if (account != _account) return;
      _struck = (clan: home.clan?.brief.id, day: day, reps: {...reps});
      if (request == _request) _show(home);
    } on Object catch (failure) {
      if (account != _account) return;
      switch (_errorOf(failure)) {
        // Sem clã, o treino segue valendo tudo no resto do app.
        case ClanError.noClan:
          _struck = (clan: _home?.clan?.brief.id, day: day, reps: {...reps});
        // Saiu da conta: nada do clã de antes vale.
        case ClanError.signedOut:
          if (request == _request) _fail(ClanError.signedOut);
        case final error:
          debugPrint('Golpes não enviados: ${error.name}');
      }
    }
  }

  /// Depois dos golpes, para o placar já contar com eles.
  Future<void> refreshWar() async {
    if (_busy) return;
    final request = ++_warRequest;
    try {
      final war = await _gateway.war();
      if (request == _warRequest) _showWar(war);
    } on Object catch (failure) {
      if (request != _warRequest) return;
      _warError = _errorOf(failure);
      _notify();
    }
  }

  /// Procura uma guerra ou desiste. Devolve o que deu errado, ou nulo.
  Future<ClanError?> actOnWar(
    Future<ClanWarRoom> Function(ClanGateway gateway) action,
  ) async {
    if (_busy) return null;
    final account = _account;
    final request = ++_warRequest;
    _busy = true;
    _notify();
    ClanError? error;
    try {
      final war = await action(_gateway);
      if (request == _warRequest) _showWar(war);
    } on Object catch (failure) {
      error = _errorOf(failure);
    }
    if (account != _account) return error;
    _busy = false;
    _notify();
    // A situação era outra: mostra a de agora.
    if (error
        case ClanError.noClan ||
            ClanError.forbidden ||
            ClanError.already ||
            ClanError.few ||
            ClanError.signedOut) {
      await refresh();
      if (_home?.clan != null) await refreshWar();
    }
    return error;
  }

  void _showWar(ClanWarRoom war) {
    _war = war;
    _warError = null;
    onGold(war.gold);
    _notify();
  }

  Future<void> _showCard(DuelCard card) async {
    final home = _home;
    final mine = home?.clan?.members
        .where((m) => m.id == home.me?.member)
        .firstOrNull;
    final text = jsonEncode(card.toJson());
    if (mine == null ||
        _busy ||
        text == _sentCard ||
        text == jsonEncode(mine.card.toJson())) {
      return;
    }
    final account = _account;
    final request = ++_request;
    try {
      final home = await _gateway.updateCard(card);
      if (account != _account) return;
      _sentCard = text;
      if (request == _request) _show(home);
    } on Object catch (failure) {
      debugPrint('Aparência não enviada: $failure');
    }
  }

  /// Faz algo que muda o clã. Devolve o que deu errado, ou nulo.
  Future<ClanError?> act(
    Future<ClanHome> Function(ClanGateway gateway) action,
  ) async {
    if (_busy) return null;
    final account = _account;
    _busy = true;
    _request++;
    _notify();
    ClanError? error;
    try {
      final home = await action(_gateway);
      if (account == _account) _show(home);
    } on Object catch (failure) {
      error = _errorOf(failure);
    }
    if (account != _account) return error;
    _busy = false;
    _notify();
    // A situação era outra: mostra a de agora.
    if (error
        case ClanError.inClan ||
            ClanError.noClan ||
            ClanError.notFound ||
            ClanError.forbidden ||
            ClanError.already ||
            ClanError.breathFull ||
            ClanError.wait ||
            ClanError.signedOut) {
      await refresh();
    }
    return error;
  }

  void _show(ClanHome home) {
    // Outro clã, outra guerra.
    if (home.clan?.brief.id != _home?.clan?.brief.id) {
      _war = null;
      _warError = null;
      _warRequest++;
    }
    _home = home;
    _error = null;
    onGold(home.gold);
    _notify();
  }

  void _fail(ClanError error) {
    _error = error;
    // Sem internet, continua valendo o que já se sabia.
    if (error == ClanError.signedOut) _clear();
    _notify();
  }

  static ClanError _errorOf(Object failure) {
    if (failure is ClanFailure) return failure.error;
    debugPrint('Clã: $failure');
    return ClanError.unknown;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
