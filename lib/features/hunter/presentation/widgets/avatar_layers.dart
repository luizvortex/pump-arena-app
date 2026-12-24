import 'package:flutter/painting.dart';

import '../../../../core/widgets/image_layers.dart';
import '../../domain/avatar.dart';

/// As artes que formam o retrato. As pintáveis guardam só luz e ganham cor
/// aqui; os recortes são os de tool/prepare_avatar.py.
abstract final class AvatarLayers {
  static const grid = Size(1024, 1024);

  /// Só o rosto, para miniaturas.
  static const closeUp = Rect.fromLTWH(162, 70, 700, 700);

  static const _full = Rect.fromLTRB(0, 0, 1024, 1024);
  static const _head = Rect.fromLTRB(292, 80, 732, 720);
  static const _eyes = Rect.fromLTRB(340, 324, 684, 460);
  static const _mouth = Rect.fromLTRB(404, 516, 620, 632);
  static const _beard = Rect.fromLTRB(320, 380, 704, 740);
  static const _glasses = Rect.fromLTRB(320, 352, 704, 484);

  /// Grade do corpo inteiro, e onde a do retrato fica dentro dela.
  static const bodyGrid = Size(1260, 2100);
  static const faceInBody = Rect.fromLTWH(339.9, 4.6, 582.9, 582.9);

  /// Retrato, da camada de trás para a da frente.
  static List<ImageLayer> of(Avatar avatar) {
    final outfit = 'outfit/${_own(avatar, avatar.outfit)}';
    return [
      _layer('$outfit-skin', _full, _skin(avatar)),
      _layer(outfit, _full),
      ..._headOf(avatar),
    ];
  }

  /// Corpo inteiro, com o mesmo rosto do retrato.
  static List<ImageLayer> body(Avatar avatar, {required bool armed}) {
    final area = Offset.zero & bodyGrid;
    final skin = _skin(avatar);
    final outfit = 'body/${_own(avatar, avatar.outfit)}';
    final hand = 'body/${avatar.body == BodyType.female ? 'f-' : ''}';
    final scale = faceInBody.width / grid.width;
    return [
      _layer('$outfit-skin', area, skin),
      if (!armed) _layer('${hand}hand', area, skin),
      _layer(outfit, area),
      if (armed) ...[
        _layer('${hand}sword', area),
        _layer('${hand}sword-hand', area, skin),
      ],
      for (final ImageLayer(:asset, :rect, :filter) in _headOf(avatar))
        ImageLayer(
          asset,
          Rect.fromLTWH(
            faceInBody.left + rect.left * scale,
            faceInBody.top + rect.top * scale,
            rect.width * scale,
            rect.height * scale,
          ),
          filter: filter,
        ),
    ];
  }

  /// Arte de cada corpo; cabelo, barba e óculos servem aos dois.
  static String _own(Avatar avatar, Enum part) =>
      avatar.body == BodyType.female ? 'f-${part.name}' : part.name;

  static ColorFilter _skin(Avatar avatar) =>
      tint(Color(Avatar.skins[avatar.skin]), warm: true);

  static List<ImageLayer> _headOf(Avatar avatar) {
    final skin = _skin(avatar);
    final hairColor = Color(Avatar.hairColors[avatar.hairColor]);
    final hair = tint(hairColor);
    final eyes = 'eyes/${_own(avatar, avatar.eyes)}';
    return [
      _layer('face/${_own(avatar, avatar.face)}', _head, skin),
      _layer(eyes, _eyes, skin),
      _layer('$eyes-white', _eyes),
      _layer(
        '$eyes-iris',
        _eyes,
        tint(Color(Avatar.eyeColors[avatar.eyeColor])),
      ),
      _layer(
        '$eyes-brow',
        _eyes,
        tint(Color.lerp(hairColor, const Color(0xFF0A0B12), 0.4)!),
      ),
      _layer('mouth/${_own(avatar, avatar.mouth)}', _mouth, skin),
      if (avatar.hasBeard) _layer('beard/${avatar.beard.name}', _beard, hair),
      if (avatar.extra == Extra.glasses) _layer('extra/glasses', _glasses),
      if (avatar.hair != HairStyle.bald)
        _layer('hair/${avatar.hair.name}', _full, hair),
    ];
  }

  static ImageLayer _layer(String name, Rect rect, [ColorFilter? filter]) =>
      ImageLayer('assets/game/avatar/$name.webp', rect, filter: filter);

  /// Vermelho é a sombra, verde é o brilho e azul é o calor da meia sombra.
  static ColorFilter tint(Color color, {bool warm = false}) {
    const shine = 0.55;
    final Color(:r, :g, :b) = color;
    final heat = warm ? 1 / 6 : 0.0;
    return ColorFilter.matrix([
      r, (1 - r) * shine, r * heat, 0, 0, //
      g, (1 - g) * shine, 0, 0, 0, //
      b, (1 - b) * shine, -0.66 * b * heat, 0, 0, //
      0, 0, 0, 1, 0, //
    ]);
  }
}
