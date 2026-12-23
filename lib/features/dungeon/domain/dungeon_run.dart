import 'dart:math';

import '../../combat/domain/combat_engine.dart';
import '../../combat/domain/enemy.dart';
import '../../combat/domain/hunter_power.dart';
import '../../pose/domain/exercise.dart';
import 'dungeon.dart';

enum RunPhase {
  /// Apresentação do andar ou do chefe; nada conta ainda.
  intro,
  fighting,

  /// O chefe passou a exigir outro exercício: tempo de trocar de posição.
  switching,

  /// O inimigo está caindo.
  cleared,
}

/// Situação de um andar em um instante.
class DungeonState {
  const DungeonState({
    required this.dungeon,
    required this.floorIndex,
    required this.enemyIndex,
    required this.companions,
    required this.phase,
    required this.battle,
    required this.previousHits,
    required this.completed,
  });

  final Dungeon dungeon;
  final int floorIndex;
  final int enemyIndex;

  /// Os outros inimigos em cena, na ordem em que assumem a frente.
  final List<Enemy> companions;
  final RunPhase phase;
  final BattleState battle;

  /// Golpes nos inimigos anteriores desta sessão.
  final List<Hit> previousHits;
  final bool completed;

  DungeonFloor get floor => dungeon.floors[floorIndex];
  Enemy get enemy => battle.enemy;

  bool get isLastFloor => floorIndex == dungeon.floors.length - 1;
  int get defeated => enemyIndex + (battle.defeated ? 1 : 0);
  List<Hit> get allHits => [...previousHits, ...battle.hits];
}

/// Enfrenta os inimigos de um andar em sequência. A passagem é automática:
/// durante o treino o usuário está longe da tela.
class DungeonRun {
  /// [groups] fixa quantos aparecem por vez; sem ele, é sorteado.
  /// [startAt] é quantos inimigos do andar já caíram em outra sessão.
  DungeonRun(
    this.dungeon, {
    this.floorIndex = 0,
    int startAt = 0,
    this.power = const HunterPower(),
    List<int>? groups,
    Random? random,
  }) : _random = random ?? Random(),
       _enemyIndex = startAt {
    _engine = CombatEngine(
      _enemies[_enemyIndex],
      power: power,
      random: _random,
    );
    var end = startAt;
    _groupEnds = [
      for (final size
          in groups ?? dungeon.floors[floorIndex].rollGroups(startAt, _random))
        end += size,
    ];
  }

  static const switchTime = Duration(milliseconds: 6000);
  static const introTime = Duration(milliseconds: 3500);

  /// Tempo da queda antes de o próximo entrar.
  static const clearedTime = Duration(milliseconds: 1200);

  /// O último do andar cai por inteiro antes do resultado.
  static const finalClearedTime = Duration(milliseconds: 1900);

  final Dungeon dungeon;
  final int floorIndex;
  final HunterPower power;
  final Random _random;
  final List<Hit> _previousHits = [];

  /// Repetições feitas enquanto o inimigo caía; atingem o próximo.
  final List<double> _queued = [];

  late CombatEngine _engine;

  /// Índice do primeiro inimigo depois de cada grupo.
  late final List<int> _groupEnds;
  int _enemyIndex;
  int _combo = 0;
  RunPhase _phase = RunPhase.intro;
  Duration? _phaseStart;
  Duration _now = Duration.zero;
  bool _completed = false;

  List<Enemy> get _enemies => dungeon.floors[floorIndex].enemies;
  bool get _isLast => _enemyIndex == _enemies.length - 1;

  /// O chefe tem apresentação; os demais entram direto.
  bool get _nextEntersNow => !_isLast && !_enemies[_enemyIndex + 1].isBoss;

  /// O exercício que vale agora.
  Exercise get exercise => _engine.stateAt(_now).exercise;

  bool get acceptsReps => switch (_phase) {
    RunPhase.intro || RunPhase.switching => false,
    RunPhase.fighting => true,
    RunPhase.cleared => _nextEntersNow,
  };

  /// Avança o relógio; chamar a cada quadro.
  void update(Duration now) {
    _now = now;
    final elapsed = now - (_phaseStart ??= now);
    switch (_phase) {
      case RunPhase.intro:
        if (elapsed >= introTime) _fight();
      case RunPhase.switching:
        if (elapsed >= switchTime) _fight();
      case RunPhase.fighting:
        _engine.update(now);
      case RunPhase.cleared:
        if (elapsed >= (_isLast ? finalClearedTime : clearedTime)) _next();
    }
  }

  void attack(double amplitude) {
    if (!acceptsReps) return;
    if (_phase == RunPhase.cleared) {
      _queued.add(amplitude);
      return;
    }
    final before = exercise;
    _engine.attack(amplitude, _now);
    final battle = _engine.stateAt(_now);
    if (battle.defeated) {
      _combo = battle.combo;
      _enter(RunPhase.cleared);
    } else if (battle.exercise != before) {
      _combo = battle.combo;
      _enter(RunPhase.switching);
    }
  }

  void _enter(RunPhase phase) {
    _phase = phase;
    _phaseStart = _now;
  }

  void _fight() {
    // A troca de inimigo não quebra o combo.
    _engine.resumeCombo(_combo, _now);
    _enter(RunPhase.fighting);
    final queued = [..._queued];
    _queued.clear();
    queued.forEach(attack);
  }

  void _next() {
    if (_isLast) {
      _completed = true;
      return;
    }
    _previousHits.addAll(_engine.stateAt(_now).hits);
    _enemyIndex++;
    _engine = CombatEngine(
      _enemies[_enemyIndex],
      power: power,
      random: _random,
    );
    if (_enemies[_enemyIndex].isBoss) {
      _enter(RunPhase.intro);
    } else {
      _fight();
    }
  }

  DungeonState get state => DungeonState(
    dungeon: dungeon,
    floorIndex: floorIndex,
    enemyIndex: _enemyIndex,
    companions: _enemies.sublist(
      _enemyIndex + 1,
      _groupEnds.firstWhere((end) => end > _enemyIndex),
    ),
    phase: _phase,
    battle: _engine.stateAt(_now),
    previousHits: List.unmodifiable(_previousHits),
    completed: _completed,
  );
}
