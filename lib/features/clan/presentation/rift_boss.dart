import 'package:flutter/material.dart';

/// O monstro da semana. Só o servidor sabe a vez de cada um; aqui ficam a
/// arte e o nome. Os nomes são próprios da Fenda, e os chefes da torre ficam
/// de fora, para nada dela ser revelado.
enum RiftBoss {
  fury('Fúria Rubra', 'goblin-berserker.webp', Color(0xFFFF5A3C)),
  oracle('Oráculo das Cinzas', 'esqueleto-mago.webp', Color(0xFF9B6BFF)),
  magma('Magma Faminto', 'slime-espinhos.webp', Color(0xFFFF9A2E)),
  wall('Quebra-Muralhas', 'goblin-tank.webp', Color(0xFF7FA8FF)),
  spear('Lança Esquecida', 'esqueleto-soldado.webp', Color(0xFF3FD8FF)),
  abyss('Abismo Vivo', 'slime-duplo.webp', Color(0xFFC05CFF));

  const RiftBoss(this.title, this._sprite, this.color);

  final String title;
  final String _sprite;

  /// Luz da Fenda nesta semana.
  final Color color;

  String get asset => 'assets/game/enemies/$_sprite';

  /// Um código novo do servidor cai em alguém daqui.
  static RiftBoss of(int code) => values[code.abs() % values.length];
}
