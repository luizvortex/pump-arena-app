import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/local_save.dart';
import 'account_gateway.dart';
import 'save_data.dart';

enum SyncState {
  /// Entrou, mas ainda não há nada para guardar.
  empty,
  syncing,
  saved,

  /// Está no aparelho e sobe quando der.
  waiting,

  /// Aparelho e conta mudaram separados: a pessoa escolhe.
  conflict,
}

/// A conta e a cópia do progresso. O aparelho manda: sem internet ou sem
/// conta, o jogo segue igual.
class Account extends ChangeNotifier {
  Account(this._gateway, {required this.onRestored});

  /// Junta mudanças seguidas em um envio só.
  static const delay = Duration(seconds: 4);

  final AccountGateway _gateway;

  /// O progresso do aparelho foi trocado pelo da conta.
  /// [complete] é falso quando faltam peso, altura e idade.
  final Future<void> Function({required bool complete}) onRestored;
  final _local = LocalSave();

  SyncState _state = SyncState.empty;
  DateTime? _savedAt;
  bool _health = false;
  ({SaveData local, RemoteSave remote})? _conflict;
  Timer? _timer;
  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;

  AccountUser? get user => _gateway.user;
  SyncState get state => _state;
  DateTime? get savedAt => _savedAt;

  /// A pessoa aceitou guardar também corpo, sono, alimentação e tarefas.
  bool get health => _health;
  ({SaveData local, RemoteSave remote})? get conflict => _conflict;

  Future<void> start() async {
    try {
      await _gateway.start();
    } on AccountFailure catch (failure) {
      debugPrint('Conta não iniciada: $failure');
      return;
    }
    await sync();
  }

  Future<void> sendCode(String email) => _gateway.sendCode(email);

  Future<void> confirm(String email, String code) async {
    await _gateway.confirm(email, code);
    await sync();
  }

  /// Algo mudou no aparelho.
  void changed() {
    if (user == null || _disposed) return;
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(sync()));
  }

  /// O app vai para o fundo: não espera o resto do prazo.
  void flush() {
    if (_timer?.isActive ?? false) unawaited(sync());
  }

  Future<void> setHealth(bool on) async {
    _health = on;
    _notify();
    final user = this.user;
    final mark = user == null ? null : await _local.mark(user.id);
    if (mark != null) {
      await _local.setMark((
        user: mark.user,
        revision: mark.revision,
        text: mark.text,
        health: on,
      ));
    }
    await sync();
  }

  /// Sai da conta; o progresso continua no aparelho.
  Future<void> signOut() async {
    _timer?.cancel();
    await _running;
    await _gateway.signOut();
    await _forget();
  }

  Future<void> delete() async {
    _timer?.cancel();
    await _running;
    await _gateway.delete();
    await _forget();
  }

  Future<void> _forget() async {
    await _local.clearMark();
    _conflict = null;
    _savedAt = null;
    _health = false;
    _set(SyncState.empty);
  }

  /// Tudo o que o app guarda, para a pessoa levar.
  Future<String> export() async => (await _local.read(health: true)).text;

  /// Resolve o conflito ficando com um dos lados.
  Future<void> choose({required bool keepLocal}) async {
    final conflict = _conflict;
    final user = this.user;
    if (conflict == null || user == null) return;
    _set(SyncState.syncing);
    try {
      if (keepLocal) {
        final local = await _local.read(health: _health);
        final revision = await _gateway.save(conflict.remote.revision, local);
        if (revision != null) await _settle(user, revision, local);
      } else {
        // Só completa com dados de saúde que já eram desta mesma conta.
        final mine = await _local.mark(user.id) != null;
        await _restore(
          user,
          conflict.remote,
          over: mine ? await _local.read(health: true) : null,
        );
      }
      _conflict = null;
    } on AccountFailure {
      _set(SyncState.conflict);
      rethrow;
    }
    await sync();
  }

  /// Deixa aparelho e conta iguais. Um de cada vez.
  Future<void> sync() {
    _timer?.cancel();
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      final user = this.user;
      if (user == null) return;
      _set(SyncState.syncing);
      try {
        // Repete se outro aparelho gravar no meio.
        for (var i = 0; i < 3; i++) {
          if (await _step(user)) break;
          if (i == 2) _set(SyncState.waiting);
        }
      } on Object catch (error) {
        debugPrint('Progresso não enviado: $error');
        _set(SyncState.waiting);
      }
    } while (_again && !_disposed);
  }

  /// Verdadeiro quando não há mais o que fazer.
  Future<bool> _step(AccountUser user) async {
    final mark = await _local.mark(user.id);
    final remote = await _gateway.fetch();
    _health = mark?.health ?? remote?.data.health ?? _health;
    final local = await _local.read(health: _health);
    _conflict = null;

    if (local.isEmpty) {
      if (remote == null || remote.data.isEmpty) {
        _set(SyncState.empty);
        return true;
      }
      await _restore(user, remote, over: null);
      return true;
    }
    if (remote != null && remote.data.text == local.text) {
      await _settle(user, remote.revision, local);
      return true;
    }
    final changedHere = mark == null || mark.text != local.text;
    final changedThere = remote != null && mark?.revision != remote.revision;
    if (changedThere) {
      if (changedHere) {
        _conflict = (local: local, remote: remote);
        _set(SyncState.conflict);
        return true;
      }
      // Um golpe pode ter sido gravado enquanto a cópia chegava.
      if ((await _local.read(health: _health)).text != local.text) return false;
      await _restore(user, remote, over: await _local.read(health: true));
      return true;
    }
    final revision = await _gateway.save(remote?.revision ?? 0, local);
    if (revision == null) return false;
    await _settle(user, revision, local);
    return true;
  }

  /// [over] é o progresso que já era desta conta, de onde saem os dados de
  /// saúde que ela não guarda.
  Future<void> _restore(
    AccountUser user,
    RemoteSave remote, {
    required SaveData? over,
  }) async {
    final data = remote.data.withHealthOf(over);
    await _local.replace(data);
    _health = remote.data.health;
    await _settle(user, remote.revision, remote.data);
    await onRestored(complete: data.hasBody);
  }

  Future<void> _settle(AccountUser user, int revision, SaveData data) async {
    await _local.setMark((
      user: user.id,
      revision: revision,
      text: data.text,
      health: _health,
    ));
    _savedAt = DateTime.now();
    _set(SyncState.saved);
  }

  void _set(SyncState state) {
    _state = state;
    _notify();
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
