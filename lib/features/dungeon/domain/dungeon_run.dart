import 'dart:math';

import '../../combat/domain/combat_engine.dart';
import 'dungeon.dart';

enum RoomPhase {
  /// Apresentação da sala; nada conta ainda.
  intro,
  fighting,

  /// O inimigo está caindo.
  cleared,
}

/// Situação da dungeon em um instante.
class DungeonState {
  const DungeonState({
    required this.dungeon,
    required this.roomIndex,
    required this.phase,
    required this.battle,
    required this.previousHits,
    required this.completed,
  });

  final Dungeon dungeon;
  final int roomIndex;
  final RoomPhase phase;
  final BattleState battle;

  /// Golpes das salas anteriores.
  final List<Hit> previousHits;
  final bool completed;

  Room get room => dungeon.rooms[roomIndex];
  List<Hit> get allHits => [...previousHits, ...battle.hits];
}

/// Percorre as salas em sequência. A passagem é automática: durante o treino
/// o usuário está longe da tela.
class DungeonRun {
  DungeonRun(this.dungeon, {Random? random})
    : _random = random ?? Random(),
      _engine = CombatEngine(dungeon.rooms.first.enemy, random: random);

  static const introTime = Duration(milliseconds: 3500);
  static const clearedTime = Duration(milliseconds: 1900);

  final Dungeon dungeon;
  final Random _random;
  final List<Hit> _previousHits = [];

  CombatEngine _engine;
  int _roomIndex = 0;
  RoomPhase _phase = RoomPhase.intro;
  Duration? _phaseStart;
  Duration _now = Duration.zero;
  bool _completed = false;

  bool get acceptsReps => _phase == RoomPhase.fighting;

  /// Avança o relógio; chamar a cada quadro.
  void update(Duration now) {
    _now = now;
    final elapsed = now - (_phaseStart ??= now);
    switch (_phase) {
      case RoomPhase.intro:
        if (elapsed >= introTime) _enter(RoomPhase.fighting);
      case RoomPhase.fighting:
        _engine.update(now);
      case RoomPhase.cleared:
        if (elapsed >= clearedTime) _nextRoom();
    }
  }

  void attack(double amplitude) {
    if (!acceptsReps) return;
    _engine.attack(amplitude, _now);
    if (_engine.stateAt(_now).defeated) _enter(RoomPhase.cleared);
  }

  void _enter(RoomPhase phase) {
    _phase = phase;
    _phaseStart = _now;
  }

  void _nextRoom() {
    if (_roomIndex == dungeon.rooms.length - 1) {
      _completed = true;
      return;
    }
    _previousHits.addAll(_engine.stateAt(_now).hits);
    _roomIndex++;
    _engine = CombatEngine(dungeon.rooms[_roomIndex].enemy, random: _random);
    _enter(RoomPhase.intro);
  }

  DungeonState get state => DungeonState(
    dungeon: dungeon,
    roomIndex: _roomIndex,
    phase: _phase,
    battle: _engine.stateAt(_now),
    previousHits: List.unmodifiable(_previousHits),
    completed: _completed,
  );
}
