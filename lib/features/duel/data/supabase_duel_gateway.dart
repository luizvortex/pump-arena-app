import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../pose/domain/exercise.dart';
import '../../ranked/domain/breath.dart';
import '../../ranked/domain/ranked.dart';
import '../../ranked/domain/season.dart';
import '../domain/duel.dart';
import '../domain/duel_gateway.dart';

/// Chama uma função do banco. Trocada por uma de mentira nos testes.
typedef DuelRpc =
    Future<Object?> Function(String function, Map<String, Object?> params);

/// Duelos no Supabase. As regras ficam em supabase/migrations.
class SupabaseDuelGateway implements DuelGateway, SeasonGateway {
  SupabaseDuelGateway({DuelRpc rpc = supabase, DateTime Function()? now})
    : _rpc = rpc,
      _now = now ?? DateTime.now;

  /// Entre uma pergunta e outra. O servidor tira da fila quem some por 5 s.
  static const poll = Duration(milliseconds: 1500);

  /// Quanto cada chamada pode demorar.
  static const timeout = Duration(seconds: 8);

  /// Quanto tempo seguido sem conexão até desistir.
  static const findPatience = Duration(seconds: 15);
  static const finishPatience = Duration(seconds: 30);

  final DuelRpc _rpc;
  final DateTime Function() _now;
  _Search? _search;
  Future<void> _leaving = Future.value();

  @override
  bool get training => false;

  @override
  Future<DuelRecord> record() => _ask('duel_record', const {}, (reply) {
    final modes = reply['modes'] as Map<String, Object?>;
    return DuelRecord(
      modes: {
        for (final mode in Exercise.values) mode: _ranked(modes[mode.name]),
      },
      breath: _breath(reply['breath']),
      seasonGold: reply['season_gold'] as int? ?? 0,
    );
  });

  @override
  Future<Season> season(Exercise mode) => _ask('season', {
    'mode': mode.name,
  }, (reply) => Season.fromJson(reply, _now()));

  @override
  Future<Duel?> find(Exercise exercise, DuelCard card) {
    // Uma procura por vez: a anterior, se houver, termina sem rival.
    final left = leave();
    final search = _search = _Search(exercise, card);
    // A saída anterior precisa chegar ao servidor antes da nova entrada.
    unawaited(left.then((_) => _look(search)));
    return search.found.future;
  }

  Future<void> _look(_Search search) async {
    if (search.over) return;
    final sent = _now();
    final asked = _ask(
      'duel_find',
      {'exercise': search.exercise.name, 'card': search.card.toJson()},
      (reply) => search.read(reply, sent, _now()),
      onLate: _leaveAgain,
    );
    search.asked = asked;
    try {
      final duel = await asked;
      if (search.over) return;
      search.failingSince = null;
      if (duel != null) return search.found.complete(duel);
    } on DuelFailure catch (failure, stack) {
      if (search.over) return;
      final since = search.failingSince ??= _now();
      if (failure.error != DuelError.offline ||
          _now().difference(since) >= findPatience) {
        return search.found.completeError(failure, stack);
      }
    }
    search.next = Timer(poll, () => _look(search));
  }

  /// Só avisa o servidor se havia uma procura: chamar depois de achar o rival
  /// não desiste do duelo.
  @override
  Future<void> leave() {
    final search = _search;
    _search = null;
    if (search == null || search.over) return _leaving;
    search.next?.cancel();
    search.found.complete(null);
    return _leaving = _leave(search, _leaving);
  }

  Future<void> _leave(_Search search, Future<void> previous) async {
    await previous;
    final asked = search.asked;
    if (asked == null) return;
    try {
      // Se a pergunta em andamento chegasse depois da saída, a pessoa
      // voltaria para a fila.
      await asked;
    } on DuelFailure {
      // Sem resposta, a saída vai do mesmo jeito.
    }
    try {
      await _ask('duel_leave', const {}, (_) {});
    } on DuelFailure {
      // Sem conexão, o servidor tira da fila sozinho em 5 s.
    }
  }

  /// Uma pergunta presa na rede chegou depois do prazo. Se já não há procura,
  /// ela pode ter posto a pessoa de volta na fila.
  void _leaveAgain() {
    if (_search case final search? when !search.over) return;
    unawaited(
      _ask(
        'duel_leave',
        const {},
        (_) {},
      ).catchError((_) {}, test: (error) => error is DuelFailure),
    );
  }

  @override
  Future<DuelScore> report(Duel duel, int reps) =>
      _ask('duel_report', {'id': duel.id, 'reps': reps}, _score);

  @override
  Future<DuelResult> finish(Duel duel, int reps) async {
    DateTime? failingSince;
    while (true) {
      try {
        final result = await _ask('duel_finish', {
          'id': duel.id,
          'reps': reps,
        }, _result);
        if (result != null) return result;
        failingSince = null;
      } on DuelFailure catch (failure) {
        failingSince ??= _now();
        if (failure.error != DuelError.offline ||
            _now().difference(failingSince) >= finishPatience) {
          rethrow;
        }
      }
      await Future<void>.delayed(poll);
    }
  }

  static DuelScore _score(Map<String, Object?> reply) => DuelScore(
    mine: reply['mine'] as int,
    rival: reply['rival'] as int,
    rivalLeft: reply['rival_left'] as bool,
  );

  static Ranked _ranked(Object? tower) =>
      Ranked.fromJson(tower as Map<String, Object?>);

  Breath _breath(Object? breath) {
    final seconds = (breath as Map<String, Object?>)['full_in'] as int;
    return Breath(seconds == 0 ? null : _now().add(Duration(seconds: seconds)));
  }

  /// Nulo enquanto o rival não termina.
  DuelResult? _result(Map<String, Object?> reply) => reply['settled'] == true
      ? DuelResult(
          score: _score(reply),
          outcome: DuelOutcome.values.byName(reply['outcome'] as String),
          change: reply['runes'] as int,
          stage: switch (reply['stage']) {
            final int stage => Ranked.stages[stage - 1],
            _ => null,
          },
          ranked: _ranked(reply['ranked']),
          breath: _breath(reply['breath']),
        )
      : null;

  Future<T> _ask<T>(
    String function,
    Map<String, Object?> params,
    T Function(Map<String, Object?> reply) read, {
    void Function()? onLate,
  }) async {
    Future<Object?>? asked;
    try {
      asked = _rpc(function, params);
      final reply = await asked.timeout(timeout);
      return read(reply as Map<String, Object?>);
    } on Object catch (error, stack) {
      if (error is TimeoutException && onLate != null) {
        asked?.then((_) => onLate(), onError: (_) {}).ignore();
      }
      Error.throwWithStackTrace(DuelFailure(errorOf(error)), stack);
    }
  }

  /// O que deu errado, dito para a pessoa.
  static DuelError errorOf(Object error) => switch (error) {
    DuelFailure(:final error) => error,
    TimeoutException() ||
    IOException() ||
    AuthRetryableFetchException() => DuelError.offline,
    AuthException() => DuelError.signedOut,
    PostgrestException(:final code) => switch (code) {
      // Sem conta, conta apagada ou sessão vencida.
      '42501' ||
      '23503' ||
      '401' ||
      'PGRST301' ||
      'PGRST302' ||
      'PGRST303' => DuelError.signedOut,
      'PA001' => DuelError.breathless,
      // Passageiros: servidor cheio, reiniciando ou duas transações travadas.
      '40001' ||
      '40P01' ||
      '53300' ||
      '57014' ||
      '57P01' ||
      '408' ||
      '429' ||
      'PGRST000' ||
      'PGRST001' ||
      'PGRST002' ||
      'PGRST003' => DuelError.offline,
      final String code when RegExp(r'^5\d\d$').hasMatch(code) =>
        DuelError.offline,
      _ => DuelError.unknown,
    },
    // O cliente de rede embrulha a falta de conexão de vários jeitos.
    _ when '$error'.contains('ClientException') => DuelError.offline,
    _ => DuelError.unknown,
  };

  /// Chama o servidor com a sessão da conta.
  static Future<Object?> supabase(
    String function,
    Map<String, Object?> params,
  ) async {
    final SupabaseClient client;
    try {
      client = Supabase.instance.client;
    } on Error {
      // A conta ainda não foi iniciada neste aparelho.
      throw const DuelFailure(DuelError.signedOut);
    }
    if (client.auth.currentSession == null) {
      throw const DuelFailure(DuelError.signedOut);
    }
    return client.rpc<Object?>(function, params: params);
  }
}

/// Uma ida à fila, do pedido até achar rival, sair ou falhar.
class _Search {
  _Search(this.exercise, this.card);

  final Exercise exercise;
  final DuelCard card;
  final found = Completer<Duel?>();
  Future<Duel?>? asked;
  Timer? next;
  DateTime? failingSince;

  Duration? _trip;
  Duration _ahead = Duration.zero;

  bool get over => found.isCompleted;

  Duel? read(Map<String, Object?> reply, DateTime sent, DateTime received) {
    final trip = received.difference(sent);
    // Quanto o servidor está adiantado, supondo que respondeu no meio do
    // caminho. Vale a ida e volta mais rápida, que erra menos.
    if (_trip == null || trip < _trip!) {
      _trip = trip;
      _ahead = _time(reply['now']).difference(sent.add(trip ~/ 2));
    }
    final duel = reply['duel'] as Map<String, Object?>?;
    return duel == null
        ? null
        : Duel(
            id: duel['id'] as String,
            exercise: Exercise.values.byName(duel['exercise'] as String),
            me: _player(duel['me']),
            rival: _player(duel['rival']),
            startsAt: _time(duel['starts_at']).subtract(_ahead).toLocal(),
          );
  }

  static DateTime _time(Object? value) => DateTime.parse(value as String);

  static DuelPlayer _player(Object? value) {
    final player = value as Map<String, Object?>;
    return DuelPlayer(
      DuelCard.fromJson(player['card'] as Map<String, Object?>),
    );
  }
}
