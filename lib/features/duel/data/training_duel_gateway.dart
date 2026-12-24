import 'dart:async';
import 'dart:math';

import '../../hunter/domain/avatar.dart';
import '../../hunter/domain/hunter_class.dart';
import '../../pose/domain/exercise.dart';
import '../domain/duel.dart';
import '../domain/duel_gateway.dart';

/// Duelo de treino: o rival é simulado no aparelho, sem internet, e não vale
/// pontos.
class TrainingDuelGateway implements DuelGateway {
  TrainingDuelGateway({
    Random? random,
    this.now = DateTime.now,
    this.myRecord = const DuelRecord(),
    this.startDelay = const Duration(seconds: 10),
  }) : _random = random ?? Random();

  final Random _random;
  final DateTime Function() now;

  /// O treino não muda o histórico.
  final DuelRecord myRecord;

  /// Tempo para apoiar o celular e entrar em posição.
  final Duration startDelay;

  static const _names = {
    BodyType.male: [
      'Rafael',
      'Diego',
      'Thiago',
      'Caio',
      'Bruno',
      'Matheus',
      'Igor',
      'Vitor',
    ],
    BodyType.female: [
      'Bruna',
      'Camila',
      'Júlia',
      'Larissa',
      'Marina',
      'Paula',
      'Renata',
      'Aline',
    ],
  };

  Timer? _search;
  Completer<Duel?>? _found;

  /// Instantes, a partir do início, em que o rival completa cada repetição.
  final _paces = <String, List<Duration>>{};

  @override
  bool get training => true;

  @override
  Future<DuelRecord> record() async => myRecord;

  @override
  Future<Duel?> find(Exercise exercise, DuelCard card) {
    _cancel();
    final found = _found = Completer<Duel?>();
    _search = Timer(Duration(milliseconds: 2000 + _random.nextInt(2001)), () {
      _found = null;
      final start = now().add(startDelay);
      final duel = Duel(
        id: 'treino-${start.microsecondsSinceEpoch}',
        exercise: exercise,
        me: DuelPlayer(card: card, rating: myRecord.rating),
        rival: _rival(card),
        startsAt: start,
        training: true,
      );
      _paces
        ..clear()
        ..[duel.id] = _pace(exercise);
      found.complete(duel);
    });
    return found.future;
  }

  @override
  Future<void> leave() async => _cancel();

  void _cancel() {
    _search?.cancel();
    _search = null;
    _found?.complete(null);
    _found = null;
  }

  @override
  Future<DuelScore> report(Duel duel, int reps) async => DuelScore(
    mine: reps,
    rival: _repsUntil(duel, now().difference(duel.startsAt)),
  );

  @override
  Future<DuelResult> finish(Duel duel, int reps) async {
    final rival = _repsUntil(duel, Duel.length);
    return DuelResult(
      score: DuelScore(mine: reps, rival: rival),
      outcome: switch (reps.compareTo(rival)) {
        > 0 => DuelOutcome.win,
        < 0 => DuelOutcome.loss,
        _ => DuelOutcome.draw,
      },
      rating: duel.me.rating,
      change: 0,
    );
  }

  int _repsUntil(Duel duel, Duration time) => _paces
      .putIfAbsent(duel.id, () => _pace(duel.exercise))
      .where((at) => at <= time)
      .length;

  DuelPlayer _rival(DuelCard me) {
    final body = _pick(BodyType.values);
    final names = [
      for (final name in _names[body]!)
        if (name.toLowerCase() != me.name.toLowerCase()) name,
    ];
    return DuelPlayer(
      card: DuelCard(
        name: _pick(names),
        avatar: Avatar(
          body: body,
          face: _pick(FaceShape.values),
          skin: _random.nextInt(Avatar.skins.length),
          hair: _pick(HairStyle.values),
          hairColor: _random.nextInt(Avatar.naturalHairColors),
          eyes: _pick(EyeStyle.values),
          eyeColor: _random.nextInt(Avatar.eyeColors.length),
          mouth: _pick(MouthStyle.values),
          beard: body == BodyType.male ? _pick(Beard.values) : Beard.none,
          extra: _pick(Extra.values),
          outfit: _pick(Outfit.values),
        ),
        hunterClass: _pick(HunterClass.values),
      ),
      rating: max(0, myRecord.rating - 80 + _random.nextInt(161)),
    );
  }

  T _pick<T>(List<T> values) => values[_random.nextInt(values.length)];

  /// Cada rival tem seu fôlego; o ritmo oscila um pouco e cai com o cansaço.
  List<Duration> _pace(Exercise exercise) {
    final seconds =
        switch (exercise) {
          Exercise.pushUp => 1.9,
          Exercise.sitUp => 2.3,
          Exercise.squat => 2.1,
        } *
        (0.85 + 0.4 * _random.nextDouble());
    final total = Duel.length.inMilliseconds / 1000;
    final reps = <Duration>[];
    // Reação ao "vai".
    var at = 0.4;
    while (true) {
      final tired = 1 + 0.45 * at / total;
      final swing = 0.88 + 0.24 * _random.nextDouble();
      at += seconds * tired * swing;
      if (at > total) return reps;
      reps.add(Duration(milliseconds: (at * 1000).round()));
    }
  }
}
