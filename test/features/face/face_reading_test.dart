import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/face/domain/face_reading.dart';
import 'package:pump_arena/features/hunter/domain/avatar.dart';

/// Foto de mentira: fundo, cabelo, rosto e queixo em blocos de cor.
Avatar read({
  required int skin,
  int hair = 0xFF1B1D26,
  int? chin,
  bool long = false,
  bool bald = false,
  double jawWidth = 156,
  double eyeOpening = 0.32,
  double? lips,
  double lift = 0,
}) {
  const width = 400;
  const height = 500;
  final rgba = Uint8List(width * height * 4);
  void block(int x0, int y0, int x1, int y1, int color) {
    for (var y = y0; y < y1; y++) {
      for (var x = x0; x < x1; x++) {
        final i = (y * width + x) * 4;
        rgba[i] = color >> 16 & 0xFF;
        rgba[i + 1] = color >> 8 & 0xFF;
        rgba[i + 2] = color & 0xFF;
        rgba[i + 3] = 0xFF;
      }
    }
  }

  block(0, 0, width, height, 0xFF6F8FA8);
  block(80, 60, 320, 200, bald ? skin : hair);
  if (long) block(40, 100, 360, 420, hair);
  block(100, 125, 300, 375, skin);
  if (chin != null) block(100, 300, 300, 375, chin);
  return avatarFromFace(
    FacePhoto(rgba, width, height),
    FaceGeometry(
      left: 100,
      top: 125,
      right: 300,
      bottom: 375,
      jawWidth: jawWidth,
      eyeOpening: eyeOpening,
      lipFullness: lips,
      cornerLift: lift,
    ),
  );
}

void main() {
  test('reconhece cada tom de pele e cor natural de cabelo', () {
    for (final (i, skin) in Avatar.skins.indexed) {
      expect(read(skin: skin).skin, i);
    }
    for (var i = 0; i < Avatar.naturalHairColors; i++) {
      final avatar = read(skin: Avatar.skins[0], hair: Avatar.hairColors[i]);
      expect(avatar.hairColor, i);
    }
  });

  test('cabelo curto, longo e careca', () {
    final skin = Avatar.skins[2];
    expect(read(skin: skin).hair, HairStyle.swept);
    expect(read(skin: skin, long: true).hair, HairStyle.long);
    expect(read(skin: skin, bald: true).hair, HairStyle.bald);
  });

  test('boca: sorriso, cheia, séria e sem leitura', () {
    final skin = Avatar.skins[2];
    expect(read(skin: skin).mouth, MouthStyle.neutral);
    expect(read(skin: skin, lips: 0.3).mouth, MouthStyle.neutral);
    expect(read(skin: skin, lips: 0.5).mouth, MouthStyle.full);
    expect(read(skin: skin, lips: 0.5, lift: 0.1).mouth, MouthStyle.smile);
    expect(read(skin: skin, lips: 0.3, lift: -0.05).mouth, MouthStyle.serious);
  });

  test('queixo escuro vira barba', () {
    final skin = Avatar.skins[2];
    expect(read(skin: skin).beard, Beard.none);
    expect(read(skin: skin, chin: 0xFF2A1C16).beard, Beard.full);
  });

  test('formato do rosto e abertura dos olhos', () {
    final skin = Avatar.skins[2];
    expect(read(skin: skin).face, FaceShape.oval);
    expect(read(skin: skin, jawWidth: 140).face, FaceShape.sharp);
    expect(read(skin: skin, jawWidth: 172).face, FaceShape.square);
    expect(read(skin: skin, eyeOpening: 0.2).eyes, EyeStyle.narrow);
    expect(read(skin: skin, eyeOpening: 0.5).eyes, EyeStyle.bright);
  });
}
