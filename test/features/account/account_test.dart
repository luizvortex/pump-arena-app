import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/account/data/local_save.dart';
import 'package:pump_arena/features/account/domain/account.dart';
import 'package:pump_arena/features/account/domain/account_gateway.dart';
import 'package:pump_arena/features/account/domain/save_data.dart';
import 'package:pump_arena/features/account/presentation/widgets/account_tile.dart';
import 'package:pump_arena/features/hunter/data/hunter_store.dart';
import 'package:pump_arena/features/hunter/domain/hunter.dart';
import 'package:pump_arena/features/missions/domain/day_log.dart';
import 'package:pump_arena/features/missions/domain/habit.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';
import 'package:pump_arena/features/progress/domain/workout.dart';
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

  Future<void> train(int day) async {
    use();
    await ProgressStore().record(
      Workout(
        startedAt: DateTime(2026, 12, day, 10),
        reps: const {Exercise.pushUp: 10},
      ),
    );
  }

  /// Um dia com copos de água, que são dado de saúde.
  Future<void> drink(int day) async {
    use();
    await ProgressStore().log(
      DateTime(2026, 12, day, 10),
      (log) => log.change(Habit.water, 5),
    );
  }

  Future<Set<int>> days() async {
    use();
    return {
      for (final day in (await ProgressStore().load()).days.keys) day.day,
    };
  }

  /// O que está gravado no aparelho sobre a última cópia.
  Future<Map<String, Object?>> mark() async {
    use();
    final text = await SharedPreferencesAsync().getString('conta');
    return jsonDecode(text!) as Map<String, Object?>;
  }

  Future<void> setMark(Map<String, Object?> mark) {
    use();
    return SharedPreferencesAsync().setString('conta', jsonEncode(mark));
  }

  Future<Hunter?> hunter() {
    use();
    return HunterStore().load();
  }
}

void main() {
  test(
    'treino guardado enquanto a cópia da conta entra não se perde',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      Workout at(int day) => Workout(
        startedAt: DateTime(2026, 12, day, 10),
        reps: const {Exercise.pushUp: 10},
      );
      await ProgressStore().record(at(20));
      final copy = await LocalSave().read(health: true);
      await ProgressStore().record(at(21));

      final entering = LocalSave().replace(copy);
      await ProgressStore().record(at(22));
      await entering;

      final days = [
        for (final w in (await ProgressStore().load()).workouts) w.day.day,
      ];
      expect(days, [20, 22]);
    },
  );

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

  group('escolha de guardar a saúde', () {
    test('desligar durante um envio vale', () async {
      final phone = _Phone(server);
      await phone.rename('Ana');
      await phone.enter();
      phone.gateway.gate = Completer();
      final on = phone.account.setHealth(true);
      await pumpEventQueue();
      // Arrependeu-se antes de a rede responder.
      final off = phone.account.setHealth(false);
      await pumpEventQueue();
      phone.gateway.gate!.complete();
      await Future.wait([on, off]);
      expect(phone.account.health, isFalse);
      expect(server.saved!.data.hasBody, isFalse);
      await phone.sync();
      expect(phone.account.health, isFalse);
    });

    test('desligar com a gravação já a caminho apaga em seguida', () async {
      final phone = _Phone(server);
      await phone.rename('Ana');
      await phone.enter();
      Future<void>? off;
      phone.gateway.beforeSave = () async {
        off = phone.account.setHealth(false);
        await pumpEventQueue();
      };
      await phone.account.setHealth(true);
      await off;
      expect(phone.account.health, isFalse);
      expect(server.saved!.data.hasBody, isFalse);
    });

    test('desligar sem internet vale depois de reabrir o app', () async {
      final phone = _Phone(server);
      await phone.rename('Ana');
      await phone.enter();
      await phone.account.setHealth(true);
      phone.gateway.error = AccountError.offline;
      await phone.account.setHealth(false);
      phone.gateway.error = null;
      // Outra abertura do app, sem nada na memória.
      final again = Account(
        phone.gateway,
        onRestored: ({required complete}) async {},
      );
      await again.start();
      expect(again.health, isFalse);
      expect(server.saved!.data.hasBody, isFalse);
    });

    test('desligar com o outro celular à frente não perde nada', () async {
      final a = _Phone(server);
      await a.rename('Ana');
      await a.enter();
      await a.account.setHealth(true);
      final b = _Phone(server);
      await b.enter();
      await b.train(20);
      await b.sync();
      a.use();
      await a.account.setHealth(false);
      expect(a.account.state, SyncState.saved);
      expect(a.account.health, isFalse);
      expect(server.saved!.data.hasBody, isFalse);
      expect(server.saved!.data.workouts, 1);
      expect((await a.hunter())!.weightKg, 91);
      expect((await ProgressStore().load()).workouts, hasLength(1));
      // O outro também deixa de mandar.
      await b.train(21);
      await b.sync();
      await b.account.choose(keepLocal: true);
      expect(b.account.health, isFalse);
      expect(server.saved!.data.hasBody, isFalse);
    });

    test('escolha pendente de uma versão anterior vale', () async {
      final phone = _Phone(server);
      await phone.rename('Ana');
      await phone.enter();
      await phone.account.setHealth(true);
      // A versão anterior anotava a escolha só na marca.
      await phone.setMark({...await phone.mark(), 'health': false});
      await phone.sync();
      expect(phone.account.health, isFalse);
      expect(server.saved!.data.hasBody, isFalse);
    });
  });

  group('um celular só não tem conflito', () {
    test('resposta perdida e mais um treino', () async {
      final phone = _Phone(server);
      await phone.rename('Ana');
      await phone.enter();
      await phone.train(22);
      phone.gateway.loseReply = true;
      await phone.sync();
      expect(phone.account.state, SyncState.waiting);
      await phone.train(23);
      await phone.sync();
      expect(phone.account.state, SyncState.saved);
      expect(server.saved!.data.workouts, 2);
    });

    test('primeira cópia com a resposta perdida', () async {
      final phone = _Phone(server);
      await phone.rename('Ana');
      phone.gateway.loseReply = true;
      await phone.enter();
      await phone.train(23);
      await phone.sync();
      expect(phone.account.state, SyncState.saved);
      expect(server.saved!.data.workouts, 1);
    });

    test('sair, treinar e entrar na mesma conta', () async {
      final phone = _Phone(server);
      await phone.rename('Ana');
      await phone.enter();
      await phone.account.signOut();
      await phone.train(23);
      await phone.enter();
      expect(phone.account.state, SyncState.saved);
      expect(server.saved!.data.workouts, 1);
    });

    test('marca de uma versão anterior, em outra ordem', () async {
      final phone = _Phone(server);
      await phone.rename('Ana');
      await phone.train(20);
      await phone.enter();
      final mark = await phone.mark();
      final saved = jsonDecode('${mark['text']}') as Map<String, Object?>;
      final values = saved['values']! as Map<String, Object?>;
      final hunter =
          jsonDecode('${values[SaveData.hunterKey]}') as Map<String, Object?>;
      values[SaveData.hunterKey] = jsonEncode({
        for (final key in hunter.keys.toList().reversed) key: hunter[key],
      });
      await phone.setMark({...mark, 'text': jsonEncode(saved)});
      await phone.sync();
      expect(phone.gateway.writes, 1);
      // Outro celular gravou, e aqui nada mudou: recebe sem perguntar.
      final other = _Phone(server);
      await other.enter();
      await other.train(21);
      await other.sync();
      await phone.setMark({...mark, 'text': jsonEncode(saved)});
      await phone.sync();
      expect(phone.account.state, SyncState.saved);
      expect((await ProgressStore().load()).workouts, hasLength(2));
    });
  });

  test('marca que não dá para ler: pergunta em vez de apagar', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    await phone.enter();
    final other = _Phone(server);
    await other.enter();
    await other.rename('Bia');
    await other.sync();
    await phone.setMark({...await phone.mark(), 'text': 'x'});
    await phone.sync();
    expect(phone.account.state, SyncState.conflict);
    expect(server.saved!.data.name, 'Bia');
  });

  test('a volta à conta não grava nela o progresso de outra', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    await phone.enter('ana@b.co');
    final ana = server.saved;
    await phone.account.signOut();
    // Outra pessoa entra e fica com o progresso da conta dela.
    server.saved = (
      revision: 7,
      data: SaveData({
        SaveData.hunterKey: jsonEncode(const Hunter(name: 'Bia').toJson()),
      }, health: false),
    );
    await phone.enter('bia@b.co');
    await phone.account.choose(keepLocal: false);
    await phone.account.signOut();
    server.saved = ana;
    await phone.enter('ana@b.co');
    expect(phone.account.state, SyncState.conflict);
    expect(server.saved!.data.name, 'Ana');
  });

  test('sair logo depois de treinar ainda envia o treino', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    await phone.enter();
    await phone.train(23);
    phone.account.changed();
    await phone.account.signOut();
    expect(phone.account.user, isNull);
    expect(server.saved!.data.workouts, 1);
  });

  test('sessão encerrada avisa a tela', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    await phone.enter();
    var told = 0;
    phone.account.addListener(() => told++);
    phone.gateway.user = null;
    await phone.sync();
    expect(told, greaterThan(0));
    expect(phone.account.savedAt, isNull);
  });

  test('recusa do servidor não é falta de internet', () async {
    final phone = _Phone(server);
    await phone.rename('Ana');
    await phone.enter();
    await phone.train(23);
    phone.gateway.error = AccountError.unknown;
    await phone.sync();
    expect(accountStatus(phone.account).text, AccountError.unknown.message);
    phone.gateway.error = AccountError.offline;
    await phone.sync();
    expect(accountStatus(phone.account).text, contains('internet'));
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

  group('ficar com o da conta entre dois celulares', () {
    late _Phone a, b;

    /// Os dois têm dias que o outro não tem, e A fica com o de B.
    setUp(() async {
      a = _Phone(server);
      await a.rename('Ana');
      await a.drink(20);
      await a.enter();
      b = _Phone(server);
      await b.enter();
      await a.train(23);
      await a.drink(22);
      await b.train(21);
      await b.train(24);
      await b.sync();
      await a.sync();
      expect(a.account.state, SyncState.conflict);
      a.use();
      await a.account.choose(keepLocal: false);
    });

    test('os dias do rejeitado saem, e a saúde dos outros fica', () async {
      expect(await a.days(), {20, 21, 24});
      final day = (await ProgressStore().load()).day(DateTime(2026, 12, 20));
      expect(day.count(Habit.water), 5);
    });

    test('sem ninguém jogar, nenhum grava de novo', () async {
      final revision = server.saved!.revision;
      for (var i = 0; i < 3; i++) {
        await b.sync();
        await a.sync();
      }
      expect(server.saved!.revision, revision);
    });

    test('um treino novo em um não vira conflito no outro', () async {
      await b.sync();
      await a.train(25);
      await a.sync();
      await b.sync();
      expect(b.account.state, SyncState.saved);
      expect(await b.days(), {20, 21, 24, 25});
    });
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
