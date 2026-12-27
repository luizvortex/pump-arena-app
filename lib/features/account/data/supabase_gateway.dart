import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/account_gateway.dart';
import '../domain/save_data.dart';

/// Conta no Supabase. As regras de acesso ficam em supabase/migrations.
class SupabaseGateway implements AccountGateway {
  SupabaseGateway._(this._url, this._key, this._leaving);

  static const _envUrl = String.fromEnvironment('SUPABASE_URL');
  static const _envKey = String.fromEnvironment('SUPABASE_KEY');

  static const _guests = bool.fromEnvironment('GUEST_ACCOUNTS');

  /// Nulo enquanto o projeto não estiver configurado: o app segue sem conta.
  /// [leaving] roda antes de a conta sair, ainda com a sessão aberta.
  static AccountGateway? fromEnvironment({Future<void> Function()? leaving}) =>
      _envUrl.isEmpty || _envKey.isEmpty
      ? null
      : SupabaseGateway._(_envUrl, _envKey, leaving);

  final String _url;

  /// Chave pública: quem protege os dados são as regras do banco.
  final String _key;
  final Future<void> Function()? _leaving;
  SupabaseClient? _client;
  Future<Supabase>? _starting;

  @override
  Future<void> start() => _guard(() async => _ready());

  Future<SupabaseClient> _ready() async {
    if (_client case final client?) return client;
    try {
      final supabase = await (_starting ??= Supabase.initialize(
        url: _url,
        publishableKey: _key,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.implicit,
          // Entra-se com código digitado, não por link.
          detectSessionInUri: false,
        ),
      ));
      return _client = supabase.client;
    } on Object {
      _starting = null;
      rethrow;
    }
  }

  @override
  AccountUser? get user => switch (_client?.auth.currentUser) {
    final user? => (id: user.id, email: user.email ?? ''),
    null => null,
  };

  @override
  Future<void> sendCode(String email) =>
      _guard(() async => (await _ready()).auth.signInWithOtp(email: email));

  @override
  Future<void> confirm(String email, String code) => _guard(
    () async => (await _ready()).auth.verifyOTP(
      email: email,
      token: code,
      type: OtpType.email,
    ),
  );

  @override
  bool get guests => _guests;

  @override
  Future<void> enterAsGuest() =>
      _guard(() async => (await _ready()).auth.signInAnonymously());

  @override
  Future<void> signOut() async {
    await _leaving?.call();
    try {
      await _client?.auth.signOut();
    } on Object {
      // A sessão já saiu do aparelho; avisar o servidor é só cortesia.
    }
  }

  @override
  Future<RemoteSave?> fetch() => _guard(() async {
    final row = await (await _ready())
        .from('saves')
        .select('revision, data')
        .maybeSingle();
    return row == null
        ? null
        : (
            revision: row['revision'] as int,
            data: SaveData.fromJson(row['data'] as Map<String, Object?>),
          );
  });

  @override
  Future<int?> save(int expected, SaveData data) => _guard(
    () async => (await _ready()).rpc<int?>(
      'save_progress',
      params: {'expected': expected, 'payload': data.toJson()},
    ),
  );

  @override
  Future<void> delete() => _guard(() async {
    await (await _ready()).rpc<void>('delete_account');
    await signOut();
  });

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(const Duration(seconds: 20));
    } on AuthRetryableFetchException {
      throw const AccountFailure(AccountError.offline);
    } on AuthException catch (error) {
      throw AccountFailure(switch (error.code) {
        'otp_expired' || 'invalid_credentials' => AccountError.code,
        'validation_failed' ||
        'email_address_invalid' ||
        'email_address_not_authorized' => AccountError.email,
        'anonymous_provider_disabled' ||
        'signup_disabled' => AccountError.guests,
        'over_email_send_rate_limit' ||
        'over_request_rate_limit' => AccountError.tooMany,
        _ when error.statusCode == '429' => AccountError.tooMany,
        _ => AccountError.unknown,
      });
    } on SocketException {
      throw const AccountFailure(AccountError.offline);
    } on TimeoutException {
      throw const AccountFailure(AccountError.offline);
    } on PostgrestException {
      throw const AccountFailure(AccountError.unknown);
    } on Exception catch (error) {
      // O cliente de rede embrulha a falta de conexão de vários jeitos.
      throw AccountFailure(
        '$error'.contains('SocketException') ||
                '$error'.contains('ClientException')
            ? AccountError.offline
            : AccountError.unknown,
      );
    }
  }
}
