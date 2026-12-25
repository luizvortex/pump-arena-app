import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/reminders/data/device_reminders.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <String>[];

  /// Quanto cada chamada ao celular demora.
  var wait = Duration.zero;
  Object? Function(String method) answer = (_) => null;

  setUp(() {
    calls.clear();
    wait = Duration.zero;
    answer = (method) => method == 'initialize' ? true : null;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async {
        calls.add(call.method);
        await Future<void>.delayed(wait);
        return answer(call.method);
      },
    );
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  int scheduled() => calls.where((c) => c == 'zonedSchedule').length;

  test('aviso que vence durante o agendamento não derruba os outros', () async {
    wait = const Duration(milliseconds: 30);
    final reminders = DeviceReminders();
    final now = DateTime.now();
    await reminders.replace([
      (at: now.add(const Duration(milliseconds: 40)), title: 'a', body: 'a'),
      (at: now.add(const Duration(hours: 1)), title: 'b', body: 'b'),
    ]);
    expect(scheduled(), 1);
    await reminders.replace([
      (at: now.add(const Duration(hours: 2)), title: 'c', body: 'c'),
    ]);
    expect(scheduled(), 2);
  });

  test('uma falha ao começar não impede o próximo plano', () async {
    final reminders = DeviceReminders();
    final plan = [
      (at: DateTime.now().add(const Duration(hours: 1)), title: 'a', body: 'a'),
    ];
    // Resposta do tipo errado: vira um [Error], e não uma [Exception].
    answer = (_) => 'x';
    await reminders.replace(plan);
    expect(scheduled(), 0);
    answer = (method) => method == 'initialize' ? true : null;
    await reminders.replace(plan);
    expect(scheduled(), 1);
  });

  test('ler a permissão não abre o pedido', () async {
    answer = (method) => method == 'initialize';
    expect(await DeviceReminders().allowed(), isFalse);
    expect(calls, contains('areNotificationsEnabled'));
    expect(calls, isNot(contains('requestNotificationsPermission')));
  });
}
