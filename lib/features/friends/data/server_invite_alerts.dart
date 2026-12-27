import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../duel/data/supabase_duel_gateway.dart';
import '../domain/invite_alerts.dart';

/// O celular visto pelo Firebase.
abstract interface class PushDevice {
  /// O endereço deste celular; nulo sem permissão.
  Future<String?> open();
  Stream<String> get renewed;
  Future<void> close();
}

/// Avisos pelo Firebase. O endereço do celular fica no banco e quem envia é a
/// função "avisa-convite", em supabase/functions.
class ServerInviteAlerts implements InviteAlerts {
  ServerInviteAlerts(
    this._device, {
    DuelRpc rpc = SupabaseDuelGateway.supabase,
    Future<void> Function()? call,
  }) : _rpc = rpc,
       _call = call ?? _function;

  static const _options = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_APP_ID'),
    messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
  );

  /// O app foi compilado com um projeto do Firebase.
  static const configured =
      bool.hasEnvironment('FIREBASE_API_KEY') &&
      bool.hasEnvironment('FIREBASE_APP_ID') &&
      bool.hasEnvironment('FIREBASE_SENDER_ID') &&
      bool.hasEnvironment('FIREBASE_PROJECT_ID');

  /// Nulo enquanto não há Firebase: o convite só aparece com o app aberto.
  static InviteAlerts? fromEnvironment() =>
      configured ? ServerInviteAlerts(_FirebaseDevice(_options)) : null;

  static const _wait = Duration(seconds: 5);

  final PushDevice _device;
  final DuelRpc _rpc;
  final Future<void> Function() _call;

  String? _token;
  bool _joined = false;
  StreamSubscription<String>? _renewals;

  static Future<void> _function() async {
    await Supabase.instance.client.functions.invoke('avisa-convite');
  }

  @override
  Future<void> join() async {
    if (_joined) return;
    _joined = true;
    final done = await _quietly(() async {
      final token = await _device.open();
      // A conta saiu enquanto a pessoa respondia, ou ela não quis avisos.
      if (token == null || !_joined) return;
      await _save(token);
      _renewals ??= _device.renewed.listen((token) {
        if (_joined && token != _token) unawaited(_quietly(() => _save(token)));
      });
    });
    // Sem internet: tenta na próxima visita aos amigos.
    if (!done) _joined = false;
  }

  Future<void> _save(String token) async {
    await _rpc('push_save', {'token': token});
    _token = token;
  }

  @override
  Future<void> leave() async {
    _joined = false;
    unawaited(_renewals?.cancel());
    _renewals = null;
    final token = _token;
    _token = null;
    if (token == null) return;
    await _quietly(() => _rpc('push_drop', {'token': token}).timeout(_wait));
    // O endereço antigo deixa de valer mesmo que o banco não tenha ouvido.
    await _quietly(() => _device.close().timeout(_wait));
  }

  @override
  Future<void> send() => _quietly(_call);

  static Future<bool> _quietly(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on Object catch (error) {
      debugPrint('Aviso de convite: $error');
      return false;
    }
  }
}

class _FirebaseDevice implements PushDevice {
  _FirebaseDevice(this._options);

  final FirebaseOptions _options;

  /// O mesmo nome que a função "avisa-convite" usa.
  static const _channel = AndroidNotificationChannel(
    'convites',
    'Convites',
    description: 'Quando um amigo chama você para a Arena',
    importance: Importance.high,
  );

  @override
  Future<String?> open() async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: _options);
    final messaging = FirebaseMessaging.instance;
    final answer = await messaging.requestPermission(badge: false);
    if (answer.authorizationStatus == AuthorizationStatus.denied) return null;
    await FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
    // O endereço chega pelo canal, e não como resposta do registro.
    final address = messaging.onRegistered.first;
    await messaging.register();
    return address.timeout(const Duration(seconds: 30));
  }

  @override
  Stream<String> get renewed => FirebaseMessaging.instance.onRegistered;

  @override
  Future<void> close() => FirebaseMessaging.instance.unregister();
}
