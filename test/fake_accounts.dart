import 'dart:async';
import 'dart:convert';

import 'package:pump_arena/features/account/domain/account_gateway.dart';
import 'package:pump_arena/features/account/domain/save_data.dart';

/// Servidor de mentira, com a mesma regra de revisão do banco.
class FakeAccounts implements AccountGateway {
  FakeAccounts({FakeAccounts? server}) {
    _server = server ?? this;
  }

  late final FakeAccounts _server;
  RemoteSave? _saved;
  AccountError? error;
  int writes = 0;

  /// Roda uma vez, no meio de uma gravação.
  Future<void> Function()? beforeSave;

  /// A próxima gravação vale, mas a resposta se perde.
  bool loseReply = false;

  /// Se houver, a leitura espera por ele.
  Completer<void>? gate;

  RemoteSave? get saved => _server._saved;
  set saved(RemoteSave? value) => _server._saved = value;

  @override
  AccountUser? user;

  void _check() {
    if (error case final error?) throw AccountFailure(error);
  }

  @override
  Future<void> start() async {}
  @override
  Future<void> sendCode(String email) async => _check();
  @override
  Future<void> confirm(String email, String code) async {
    _check();
    if (code != '123456') throw const AccountFailure(AccountError.code);
    user = (id: email, email: email);
  }

  @override
  bool guests = false;

  @override
  Future<void> enterAsGuest() async {
    _check();
    user = (id: 'visitante', email: '');
  }

  @override
  Future<void> signOut() async => user = null;

  @override
  Future<RemoteSave?> fetch() async {
    await gate?.future;
    _check();
    return saved;
  }

  @override
  Future<int?> save(int expected, SaveData data) async {
    _check();
    final hook = beforeSave;
    beforeSave = null;
    await hook?.call();
    if ((saved?.revision ?? 0) != expected) return null;
    writes++;
    // Passa por texto, como na rede.
    final sent = jsonDecode(jsonEncode(data.toJson())) as Map<String, Object?>;
    saved = (revision: expected + 1, data: SaveData.fromJson(sent));
    if (loseReply) {
      loseReply = false;
      throw const AccountFailure(AccountError.offline);
    }
    return expected + 1;
  }

  @override
  Future<void> delete() async {
    _check();
    saved = null;
    user = null;
  }
}
