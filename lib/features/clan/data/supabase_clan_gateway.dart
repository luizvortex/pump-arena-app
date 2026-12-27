import 'package:supabase_flutter/supabase_flutter.dart';

import '../../duel/data/supabase_duel_gateway.dart';
import '../../duel/domain/duel.dart';
import '../../duel/domain/duel_gateway.dart';
import '../../pose/domain/exercise.dart';
import '../domain/clan.dart';
import '../domain/clan_gateway.dart';
import '../domain/clan_war.dart';

/// Clãs no Supabase. As regras ficam em supabase/migrations.
class SupabaseClanGateway implements ClanGateway {
  SupabaseClanGateway({
    DuelRpc rpc = SupabaseDuelGateway.supabase,
    DateTime Function()? now,
  }) : _rpc = rpc,
       _now = now ?? DateTime.now;

  /// Mais que isso em um dia o servidor recusa.
  static const maxReps = 2000;

  final DuelRpc _rpc;
  final DateTime Function() _now;

  @override
  Future<ClanHome> home() => _change('clan_home');

  @override
  Future<List<ClanBrief>> search(String query, {bool openOnly = false}) => _ask(
    'clan_search',
    {'query': query.trim(), 'open_only': openOnly},
    (reply) => [
      for (final clan in reply as List<Object?>)
        ClanBrief.fromJson(clan as Map<String, Object?>),
    ],
  );

  @override
  Future<ClanPreview> view(String clan) => _ask('clan_view', {
    'id': clan,
  }, (reply) => ClanPreview.fromJson(reply as Map<String, Object?>));

  @override
  Future<ClanHome> create(ClanDraft draft, DuelCard card) =>
      _change('clan_create', {...draft.toJson(), 'card': card.toJson()});

  @override
  Future<ClanHome> edit(ClanDraft draft) =>
      _change('clan_edit', draft.toJson());

  @override
  Future<ClanHome> join(String clan, DuelCard card) =>
      _change('clan_join', {'id': clan, 'card': card.toJson()});

  @override
  Future<ClanHome> cancel(String clan) => _change('clan_cancel', {'id': clan});

  @override
  Future<ClanHome> answer(String request, {required bool accept}) =>
      _change('clan_answer', {'request': request, 'accept': accept});

  @override
  Future<ClanHome> leave() => _change('clan_leave');

  @override
  Future<ClanHome> kick(String member) =>
      _change('clan_kick', {'member': member});

  @override
  Future<ClanHome> changeRole(String member, {required bool up}) =>
      _change('clan_role', {'member': member, 'up': up});

  @override
  Future<ClanHome> disband() => _change('clan_disband');

  @override
  Future<ClanHome> say(int phrase) => _change('clan_say', {'phrase': phrase});

  @override
  Future<ClanHome> ask(int amount) => _change('clan_ask', {'amount': amount});

  @override
  Future<ClanHome> give(String ask) => _change('clan_give', {'ask': ask});

  @override
  Future<ClanHome> strike(Map<Exercise, int> reps) => _change('clan_strike', {
    'reps': {
      for (final e in Exercise.values) e.name: (reps[e] ?? 0).clamp(0, maxReps),
    },
  });

  @override
  Future<ClanWarRoom> war() => _war('clan_war');
  @override
  Future<ClanWarRoom> findWar() => _war('clan_war_find');
  @override
  Future<ClanWarRoom> cancelWar() => _war('clan_war_cancel');

  Future<ClanWarRoom> _war(String function) => _ask(
    function,
    const {},
    (reply) => ClanWarRoom.fromJson(reply as Map<String, Object?>, _now()),
  );

  @override
  Future<ClanHome> updateCard(DuelCard card) =>
      _change('clan_card', {'card': card.toJson()});

  @override
  Future<void> report(
    ClanReport reason, {
    required String clan,
    String? member,
  }) => _ask('clan_report', {
    'clan': clan,
    'member': member,
    'reason': reason.name,
  }, (_) {});

  Future<ClanHome> _change(
    String function, [
    Map<String, Object?> params = const {},
  ]) => _ask(
    function,
    params,
    (reply) => ClanHome.fromJson(reply as Map<String, Object?>, _now()),
  );

  Future<T> _ask<T>(
    String function,
    Map<String, Object?> params,
    T Function(Object? reply) read,
  ) async {
    try {
      return read(
        await _rpc(function, params).timeout(SupabaseDuelGateway.timeout),
      );
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(ClanFailure(_errorOf(error)), stack);
    }
  }

  static ClanError _errorOf(Object error) => switch (error) {
    PostgrestException(code: 'PC001', :final message) => switch (message) {
      'in_clan' => ClanError.inClan,
      'no_clan' => ClanError.noClan,
      'not_found' => ClanError.notFound,
      'full' => ClanError.full,
      'closed' => ClanError.closed,
      'runes' => ClanError.runes,
      'wait' => ClanError.wait,
      'name' => ClanError.name,
      'forbidden' => ClanError.forbidden,
      'limit' => ClanError.limit,
      'no_breath' => ClanError.noBreath,
      'breath_full' => ClanError.breathFull,
      'already' => ClanError.already,
      'few' => ClanError.few,
      _ => ClanError.unknown,
    },
    PostgrestException(code: '22023') => ClanError.invalid,
    // Conta e rede falham do mesmo jeito que nos duelos.
    _ => switch (SupabaseDuelGateway.errorOf(error)) {
      DuelError.offline => ClanError.offline,
      DuelError.signedOut => ClanError.signedOut,
      _ => ClanError.unknown,
    },
  };
}
