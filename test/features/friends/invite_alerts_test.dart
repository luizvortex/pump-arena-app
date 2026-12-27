import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/friends/data/server_invite_alerts.dart';
import 'package:pump_arena/features/friends/data/supabase_friend_gateway.dart';
import 'package:pump_arena/features/friends/domain/friend_gateway.dart';
import 'package:pump_arena/features/friends/domain/invite_alerts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../fake_friends.dart';

class _Device implements PushDevice {
  String? token = 'celular';
  int opened = 0;
  int closed = 0;
  final renewals = StreamController<String>.broadcast();

  @override
  Future<String?> open() async {
    opened++;
    return token;
  }

  @override
  Stream<String> get renewed => renewals.stream;

  @override
  Future<void> close() async => closed++;
}

class _Alerts implements InviteAlerts {
  final log = <String>[];

  @override
  Future<void> join() async => log.add('join');
  @override
  Future<void> leave() async => log.add('leave');
  @override
  Future<void> send() async => log.add('send');
}

void main() {
  late _Device device;
  late List<String> calls;
  late bool offline;
  late ServerInviteAlerts alerts;

  setUp(() {
    device = _Device();
    calls = [];
    offline = false;
    alerts = ServerInviteAlerts(
      device,
      rpc: (function, params) async {
        if (offline) throw TimeoutException('sem internet');
        calls.add('$function ${params['token']}');
        return null;
      },
      call: () async => throw StateError('função fora do ar'),
    );
  });

  test('sem Firebase no app, não há avisos', () {
    expect(ServerInviteAlerts.fromEnvironment(), isNull);
  });

  test('guarda o endereço uma vez, e de novo quando ele muda', () async {
    await alerts.join();
    await alerts.join();
    expect(device.opened, 1);
    device.renewals.add('novo');
    await pumpEventQueue();
    expect(calls, ['push_save celular', 'push_save novo']);

    // Saiu da conta: some do banco e o endereço deixa de valer.
    await alerts.leave();
    expect(calls.last, 'push_drop novo');
    expect(device.closed, 1);
    device.renewals.add('outro');
    await pumpEventQueue();
    expect(calls, hasLength(3));

    // A próxima conta começa do zero.
    await alerts.join();
    expect(calls.last, 'push_save celular');
  });

  test('sem permissão não insiste nem guarda nada', () async {
    device.token = null;
    await alerts.join();
    await alerts.join();
    await alerts.leave();
    expect(device.opened, 1);
    expect(calls, isEmpty);
    expect(device.closed, 0);
  });

  test('sem internet tenta na próxima, e nada disso vira erro', () async {
    offline = true;
    await alerts.join();
    offline = false;
    await alerts.join();
    expect(calls, ['push_save celular']);
    offline = true;
    await alerts.leave();
    expect(device.closed, 1);
    await alerts.send();
  });

  test('a lista de amigos liga os avisos; só convite aceito avisa', () async {
    final sample =
        jsonDecode(File('test/fixtures/friends.json').readAsStringSync())
            as Map<String, Object?>;
    final log = _Alerts();
    Object? refuse;
    final gateway = SupabaseFriendGateway(
      alerts: log,
      rpc: (function, params) async {
        if (refuse case final refuse?) throw refuse;
        return function == 'friend_home' ? sample['home'] : sample['room'];
      },
    );
    await gateway.home(myCard);
    expect(log.log, ['join']);
    await gateway.invite('a');
    expect(log.log, ['join', 'send']);
    refuse = const PostgrestException(message: 'not_found', code: 'PF001');
    await expectLater(gateway.invite('a'), throwsA(isA<FriendFailure>()));
    expect(log.log, ['join', 'send']);
  });
}
