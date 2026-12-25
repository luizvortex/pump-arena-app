import 'save_data.dart';

typedef AccountUser = ({String id, String email});

extension Visitor on AccountUser {
  /// Entrou sem e-mail: só este aparelho abre a conta.
  bool get guest => email.isEmpty;
}

typedef RemoteSave = ({int revision, SaveData data});

enum AccountError {
  offline('Sem internet agora. Tente de novo em instantes.'),
  email('Confira o e-mail e tente de novo.'),
  code('Código errado ou vencido.'),
  tooMany('Muitas tentativas. Espere um pouco e tente de novo.'),
  guests('A entrada sem conta ainda não está ligada no servidor.'),
  unknown('Não deu certo agora. Tente de novo mais tarde.');

  const AccountError(this.message);
  final String message;
}

class AccountFailure implements Exception {
  const AccountFailure(this.error);
  final AccountError error;

  @override
  String toString() => 'AccountFailure(${error.name})';
}

/// O servidor da conta. Todas as falhas chegam como [AccountFailure].
abstract interface class AccountGateway {
  static const codeLength = 6;

  /// Recupera quem já tinha entrado neste aparelho.
  Future<void> start();
  AccountUser? get user;

  /// Manda o código; cria a conta se o e-mail for novo.
  Future<void> sendCode(String email);
  Future<void> confirm(String email, String code);

  /// Dá para entrar sem e-mail. Só nas versões de teste.
  bool get guests;
  Future<void> enterAsGuest();
  Future<void> signOut();

  Future<RemoteSave?> fetch();

  /// Revisão nova, ou nulo se outro aparelho gravou depois de [expected].
  Future<int?> save(int expected, SaveData data);

  /// Apaga a conta e tudo o que ela guarda.
  Future<void> delete();
}
