import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/account/domain/account.dart';
import 'package:pump_arena/features/account/domain/account_gateway.dart';
import 'package:pump_arena/features/account/domain/save_data.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/missions/domain/day_log.dart';
import 'package:pump_arena/features/missions/domain/habit.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../fake_accounts.dart';

/// Um celular, com a própria memória, ligado ao mesmo servidor.
class _Phone {
  _Phone(FakeAccounts server) : gateway = FakeAccounts(server: server) {
    use();
    account = Account(
      gateway,
      onRestored: ({required complete}) async => restored.add(complete),
    );
  }

  final _memory = InMemorySharedPreferencesAsync.empty();
  final FakeAccounts gateway;
  final List<bool> restored = [];
  late final Account account;

  void use() => SharedPreferencesAsyncPlatform.instance = _memory;

  Future<void> enter([String email = 'a@b.co']) async {
    use();
    await account.confirm(email, '123456');
  }

  Future<void> sync() async {
    use();
    await account.sync();
  }

  Future<void> rename(String name, {int weight = 91}) {
    use();
    return HunterStore().save(Hunter(name: name, weightKg: weight));
  }

  Future<Hunter?> hunter() {
    use();
    return HunterStore().load();
  }
}

void main() {
  late FakeAccounts server;
  final today = DateTime(2026, 12, 24, 10);
  DayLog slept(DayLog day) =>
      day.copyWith(workoutDone: true).change(Habit.water, 5);

  setUp(() => server = FakeAccounts());

  test('sem permissão, nada de saúde sai do aparelho', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    await ProgressStore().log(today, slept);
    await ProgressStore().saveRoutine((await ProgressStore().load()).routine);
    await phone.enter();
    expect(phone.account.state, SyncState.saved);
    final sent = server.saved!.data;
    expect(sent.name, 'Ana');
    expect(sent.hasBody, isFalse);
    for (final word in ['91', 'weight', 'height', 'goal', 'water', 'meals']) {
      expect(sent.text, isNot(contains(word)), reason: word);
    }
    expect(sent.values, isNot(contains('rotina')));
    // O dia treinado vai: a sequência depende dele.
    expect(sent.values['dias'], contains('workout'));
  });

  test('ligar envia a saúde e desligar apaga da conta', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    await phone.enter();
    await phone.account.setHealth(true);
    expect(server.saved!.data.hasBody, isTrue);
    await phone.account.setHealth(false);
    expect(server.saved!.data.hasBody, isFalse);
    expect((await phone.hunter())!.weightKg, 91);
  });

  test('celular novo recebe tudo e diz se falta o corpo', () async {
    final old = _Phone(server);
    await old.rename('Ana');
    await old.enter();
    final fresh = _Phone(server);
    await fresh.enter();
    expect((await fresh.hunter())!.name, 'Ana');
    expect(fresh.restored, [false]);

    await old.enter();
    await old.account.setHealth(true);
    final other = _Phone(server);
    await other.enter();
    expect((await other.hunter())!.weightKg, 91);
    expect(other.restored, [true]);
    expect(other.account.health, isTrue);
  });

  test('o dia de cada treino vai junto, mesmo em outro fuso', () async {
    // Guardado longe daqui: lá já era dia 25.
    final line = jsonEncode({
      'at': DateTime(2026, 12, 24, 23, 30).millisecondsSinceEpoch,
      'day': '2026-12-25',
      'reps': {'pushUp': 10},
    });
    final old = _Phone(server);
    await old.rename('Luiz');
    await SharedPreferencesAsync().setStringList('treinos', [line]);
    await old.enter();
    final fresh = _Phone(server);
    await fresh.enter();
    expect(
      (await ProgressStore().load()).workouts.single.day,
      DateTime.utc(2026, 12, 25),
    );
  });

  test('mudança de um chega ao outro sem apagar a saúde dele', () async {
    final a = _Phone(server);
    await a.rename('Ana');
    await ProgressStore().log(today, slept);
    await a.enter();
    final b = _Phone(server);
    await b.enter();
    await b.rename('Bia', weight: 60);
    await b.sync();
    await a.sync();
    expect(a.account.state, SyncState.saved);
    final hunter = await a.hunter();
    expect((hunter!.name, hunter.weightKg), ('Bia', 91));
    final day = (await ProgressStore().load()).day(today);
    expect((day.workoutDone, day.count(Habit.water)), (true, 5));
  });

  test('os dois mudaram: nada se perde até a pessoa escolher', () async {
    final a = _Phone(server);
    await a.rename('Ana');
    await a.enter();
    final b = _Phone(server);
    await b.enter();
    await b.rename('Bia');
    await b.sync();
    await a.rename('Caio');
    await a.sync();
    expect(a.account.state, SyncState.conflict);
    expect(server.saved!.data.name, 'Bia');
    expect((await a.hunter())!.name, 'Caio');

    await a.account.choose(keepLocal: true);
    expect(a.account.state, SyncState.saved);
    expect(server.saved!.data.name, 'Caio');
    await b.sync();
    expect((await b.hunter())!.name, 'Caio');
  });

  test('ficar com o da conta troca o aparelho', () async {
    server.saved = (
      revision: 4,
      data: SaveData({
        SaveData.hunterKey: jsonEncode(const Hunter(name: 'Bia').toJson()),
      }),
    );
    final phone = _Phone(server);
    await phone.rename('Ana');
    await ProgressStore().log(today, slept);
    await phone.enter();
    expect(phone.account.state, SyncState.conflict);
    await phone.account.choose(keepLocal: false);
    expect((await phone.hunter())!.name, 'Bia');
    expect((await ProgressStore().load()).days, isEmpty);
    expect(server.writes, 0);
  });

  test('gravação de outro aparelho no meio vira escolha', () async {
    final a = _Phone(server);
    await a.rename('Ana');
    await a.enter();
    final other = SaveData({
      SaveData.hunterKey: jsonEncode(const Hunter(name: 'Bia').toJson()),
    }, health: false);
    a.gateway.beforeSave = () async =>
        server.saved = (revision: 2, data: other);
    await a.rename('Caio');
    await a.sync();
    expect(a.account.state, SyncState.conflict);
    expect(server.saved!.data.name, 'Bia');
  });

  test('sem internet espera, e depois envia', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    await phone.enter();
    phone.gateway.error = AccountError.offline;
    await phone.rename('Bia');
    await phone.sync();
    expect(phone.account.state, SyncState.waiting);
    phone.gateway.error = null;
    await phone.sync();
    expect(server.saved!.data.name, 'Bia');
  });

  test('nada mudou: não grava de novo', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    await phone.enter();
    await phone.sync();
    await phone.sync();
    expect(phone.gateway.writes, 1);
  });

  test('sem registro, a conta nova fica vazia', () async {
    final phone = _Phone(server);
    await phone.enter();
    expect(phone.account.state, SyncState.empty);
    expect(server.saved, isNull);
  });

  test('a cópia da pessoa traz os dados de saúde', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    final json = jsonDecode(await phone.account.export());
    expect('$json', contains('91'));
  });

  test('o servidor não escreve chaves que não são do progresso', () {
    final data = SaveData.fromJson(const {
      'health': true,
      'values': {'conta': 'x', 'cacador-2': '{}', 'treinos': 7},
    });
    expect(data.values.keys, ['cacador-2']);
  });
}
