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

  /// Quanto a saída espera pelo último envio.
  static const leaveWait = Duration(seconds: 5);

  final AccountGateway _gateway;

  /// O progresso do aparelho foi trocado pelo da conta.
  /// [complete] é falso quando faltam peso, altura e idade.
  final Future<void> Function({required bool complete}) onRestored;
  final _local = LocalSave();

  SyncState _state = SyncState.empty;
  DateTime? _savedAt;
  bool _ready = false;

  /// De quem são os campos abaixo.
  String? _owner;
  bool _health = false;

  /// O que a pessoa escolheu e a conta ainda não atendeu. Vale mais que a
  /// marca e que a conta.
  bool? _choice;
  AccountError? _problem;
  ({SaveData local, RemoteSave remote})? _conflict;
  Timer? _timer;
  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;

  /// Já se sabe se há alguém na conta.
  bool get ready => _ready;
  AccountUser? get user => _gateway.user;
  SyncState get state => _state;

  /// Por que o envio espera, em [SyncState.waiting].
  AccountError? get problem => _problem;
  DateTime? get savedAt => _savedAt;

  /// A pessoa aceitou guardar também corpo, sono, alimentação e tarefas.
  bool get health => _health;
  ({SaveData local, RemoteSave remote})? get conflict => _conflict;

  Future<void> start() async {
    try {
      await _gateway.start();
    } on AccountFailure catch (failure) {
      debugPrint('Conta não iniciada: $failure');
      _ready = true;
      _notify();
      return;
    }
    _ready = true;
    await sync();
  }

  Future<void> sendCode(String email) => _gateway.sendCode(email);

  Future<void> confirm(String email, String code) async {
    await _gateway.confirm(email, code);
    await sync();
  }

  bool get guests => _gateway.guests;

  /// Entra sem e-mail. Quem já está em uma conta continua nela.
  Future<void> enterAsGuest() async {
    if (user == null) await _gateway.enterAsGuest();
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
    _choice = on;
    _notify();
    if (user case final user?) await _local.setChoice(user.id, health: on);
    await sync();
  }

  /// Sai da conta; o progresso continua no aparelho. A marca da cópia também,
  /// para quem voltar seguir de onde parou.
  Future<void> signOut() async {
    // O que ainda não subiu tem uma última chance.
    final late = (_timer?.isActive ?? false) || _state == SyncState.waiting;
    await (late ? sync() : _running)?.timeout(leaveWait, onTimeout: () {});
    _timer?.cancel();
    await _gateway.signOut();
    _forget();
  }

  Future<void> delete() async {
    _timer?.cancel();
    await _running;
    await _gateway.delete();
    _forget();
    await _local.clearMark();
    await _local.clearChoice();
  }

  /// Deixa de mostrar a conta anterior.
  void _forget([String? owner]) {
    _owner = owner;
    _conflict = null;
    _savedAt = null;
    _health = false;
    _choice = null;
    _set(SyncState.empty);
  }

  /// A conta mudou enquanto a rede respondia.
  bool _left(AccountUser user) => this.user?.id != user.id;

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
        await _upload(user, conflict.remote.revision, local);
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
      if (user == null) return _forget();
      if (user.id != _owner) _forget(user.id);
      _set(SyncState.syncing);
      try {
        // Repete se outro aparelho gravar no meio.
        for (var i = 0; i < 3; i++) {
          if (await _step(user)) break;
          if (i == 2) _wait(AccountError.unknown);
        }
      } on Object catch (error) {
        debugPrint('Progresso não enviado: $error');
        if (_left(user)) continue;
        _wait(error is AccountFailure ? error.error : AccountError.unknown);
      }
    } while (_again && !_disposed);
  }

  /// Verdadeiro quando não há mais o que fazer.
  Future<bool> _step(AccountUser user) async {
    var mark = await _local.mark(user.id);
    final choice = await _local.choice(user.id);
    if (_left(user)) return true;
    _choice ??= choice;
    _health = _choice ?? mark?.health ?? _health;
    final remote = await _gateway.fetch();
    if (_left(user)) return true;
    if (remote != null &&
        remote.revision != mark?.revision &&
        remote.data.text == await _local.sent(user.id)) {
      // O envio chegou e só a resposta se perdeu: a cópia é deste aparelho.
      mark = (
        user: user.id,
        revision: remote.revision,
        text: remote.data.text,
        health: remote.data.health,
      );
      await _local.setMark(mark);
    }
    // Sem escolha nova aqui, vale a mais recente, que está na conta.
    _health = _choice ?? remote?.data.health ?? _health;
    final local = await _local.read(health: _health);
    _conflict = null;

    if (local.isEmpty) {
      if (remote == null || remote.data.isEmpty) {
        _set(SyncState.empty);
        return true;
      }
      return _restore(user, remote, over: null);
    }
    if (remote != null && remote.data.text == local.text) {
      await _settle(user, remote.revision, local);
      return true;
    }
    // Ligar ou desligar a saúde não é mudança no progresso.
    final changedHere =
        mark == null ||
        mark.text != (await _local.read(health: mark.health)).text;
    final changedThere = remote != null && mark?.revision != remote.revision;
    if (changedThere) {
      if (changedHere) {
        _conflict = (local: local, remote: remote);
        _set(SyncState.conflict);
        return true;
      }
      // Um golpe pode ter sido gravado enquanto a cópia chegava.
      final over = await _local.read(health: true);
      if (SaveData(over.values, health: mark.health).text != mark.text) {
        return false;
      }
      return _restore(user, remote, over: over);
    }
    return _upload(user, remote?.revision ?? 0, local);
  }

  /// Falso se outro aparelho gravou antes ou a escolha de saúde mudou.
  Future<bool> _upload(AccountUser user, int expected, SaveData data) async {
    await _local.setSent(user.id, data.text);
    if (_left(user)) return true;
    if (data.health != _health) return false;
    final revision = await _gateway.save(expected, data);
    // Se a pessoa saiu, [LocalSave.sent] ainda prova que a cópia é daqui.
    if (_left(user)) return true;
    if (revision == null) return false;
    await _settle(user, revision, data);
    return true;
  }

  /// [over] é o progresso que já era desta conta, de onde saem os dados de
  /// saúde que ela não guarda. Falso se ainda falta atender à escolha.
  Future<bool> _restore(
    AccountUser user,
    RemoteSave remote, {
    required SaveData? over,
  }) async {
    final data = remote.data.withHealthOf(over);
    // A marca de outra conta não vale para o progresso que vai entrar.
    if (await _local.mark(user.id) == null) await _local.clearMark();
    await _local.replace(data);
    _health = _choice ?? remote.data.health;
    await _settle(user, remote.revision, remote.data);
    await onRestored(complete: data.hasBody);
    return _health == remote.data.health;
  }

  Future<void> _settle(AccountUser user, int revision, SaveData data) async {
    await _local.setMark((
      user: user.id,
      revision: revision,
      text: data.text,
      health: data.health,
    ));
    await _local.clearSent();
    if (_left(user)) return;
    if (_choice == data.health) {
      _choice = null;
      await _local.clearChoice();
    }
    _savedAt = DateTime.now();
    _set(SyncState.saved);
  }

  void _wait(AccountError problem) {
    _problem = problem;
    _set(SyncState.waiting);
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
