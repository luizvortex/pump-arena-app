import 'package:flutter/material.dart';

/// Todos começam no E; é o nível que faz o rank subir.
enum Rank {
  e('E', 1, Color(0xFFB9C3D9)),
  d('D', 10, Color(0xFF6BE58E)),
  c('C', 20, Color(0xFF3FD8FF)),
  b('B', 35, Color(0xFFB98CFF)),
  a('A', 50, Color(0xFFFFD54A)),
  s('S', 70, Color(0xFFFF5A4E));

  const Rank(this.letter, this.level, this.color);

  final String letter;

  /// Nível em que se chega a ele.
  final int level;
  final Color color;

  static Rank at(int level) => values.lastWhere((r) => level >= r.level);

  /// Nulo no último.
  Rank? get next => index + 1 < values.length ? values[index + 1] : null;
}
