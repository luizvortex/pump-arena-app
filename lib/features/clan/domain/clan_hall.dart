import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../duel/domain/duel.dart';
import '../../pose/domain/exercise.dart';
import 'clan.dart';
import 'clan_gateway.dart';

/// A situação do clã neste aparelho, dividida por todas as telas dele.
/// Vive na casca do app: trocar de aba não perde nada.
class ClanHall extends ChangeNotifier {
  ClanHall(this._gateway, {required this.onGold});

  final ClanGateway _gateway;

  /// Todo o ouro que os clãs já deram, a cada resposta; zero sem conta.
  final ValueChanged<int> onGold;

  ClanHome? _home;
  ClanError? _error;
  bool _busy = false;
  bool _disposed = false;

  /// Só a resposta do último pedido vale.
  int _request = 0;

  /// O último total de repetições que o servidor recebeu, e em que clã.
  ({String? clan, Map<Exercise, int> reps})? _struck;
  String? _sentCard;

  /// Nulo enquanto não chega.
  ClanHome? get home => _home;
  ClanError? get error => _error;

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

  /// Abriu a aba: lê a situação e manda o que falta.
  Future<void> open(DuelCard card, Map<Exercise, int> reps) async {
    await refresh();
    if (_home?.clan == null || _error != null) return;
    await strike(reps);
    await _showCard(card);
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

  /// Manda os golpes de hoje. Falhar não atrapalha: vão na próxima vez.
  Future<void> strike(Map<Exercise, int> reps) async {
    if (_busy || reps.isEmpty) return;
    final struck = _struck;
    if (struck != null &&
        struck.clan == _home?.clan?.brief.id &&
        mapEquals(struck.reps, reps)) {
      return;
    }
    final request = ++_request;
    try {
      final home = await _gateway.strike(reps);
      _struck = (clan: home.clan?.brief.id, reps: {...reps});
      if (request == _request) _show(home);
    } on Object catch (failure) {
      switch (_errorOf(failure)) {
        // Sem clã, o treino segue valendo tudo no resto do app.
        case ClanError.noClan:
          _struck = (clan: _home?.clan?.brief.id, reps: {...reps});
        // Saiu da conta: nada do clã de antes vale.
        case ClanError.signedOut:
          if (request == _request) _fail(ClanError.signedOut);
        case final error:
          debugPrint('Golpes não enviados: ${error.name}');
      }
    }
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
    final request = ++_request;
    try {
      final home = await _gateway.updateCard(card);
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
    _busy = true;
    _request++;
    _notify();
    ClanError? error;
    try {
      _show(await action(_gateway));
    } on Object catch (failure) {
      error = _errorOf(failure);
    } finally {
      _busy = false;
      _notify();
    }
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
    _home = home;
    _error = null;
    onGold(home.gold);
    _notify();
  }

  void _fail(ClanError error) {
    _error = error;
    // Sem internet, continua valendo o que já se sabia.
    if (error == ClanError.signedOut) {
      _home = null;
      _struck = null;
      _sentCard = null;
      onGold(0);
    }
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
