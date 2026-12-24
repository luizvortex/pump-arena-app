import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';
import 'package:pump_arena/features/hunter/presentation/widgets/avatar_layers.dart';

void main() {
  test('toda combinação de peças tem arte, nos dois corpos', () {
    final assets = <String>{};
    for (final body in BodyType.values) {
      void use(Avatar avatar) {
        for (final layer in [
          ...AvatarLayers.of(avatar),
          ...AvatarLayers.body(avatar, armed: true),
          ...AvatarLayers.body(avatar, armed: false),
        ]) {
          assets.add(layer.asset);
        }
      }

      final base = Avatar(body: body);
      FaceShape.values.map((v) => base.copyWith(face: v)).forEach(use);
      HairStyle.values.map((v) => base.copyWith(hair: v)).forEach(use);
      EyeStyle.values.map((v) => base.copyWith(eyes: v)).forEach(use);
      MouthStyle.values.map((v) => base.copyWith(mouth: v)).forEach(use);
      Beard.values.map((v) => base.copyWith(beard: v)).forEach(use);
      Extra.values.map((v) => base.copyWith(extra: v)).forEach(use);
      Outfit.values.map((v) => base.copyWith(outfit: v)).forEach(use);
    }
    final missing = assets.where((asset) => !File(asset).existsSync());
    expect(missing, isEmpty);
  });
}
