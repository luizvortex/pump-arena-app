import 'dart:ui';

/// O que se passa entre a travessia do portal e o título da dungeon.
abstract interface class Reveal {
  /// Segundos, desde a travessia, até o cenário e o título aparecerem.
  double get end;

  /// [t] são os segundos desde a travessia; pode ser negativo.
  void render(Canvas canvas, Size size, double t);
}
