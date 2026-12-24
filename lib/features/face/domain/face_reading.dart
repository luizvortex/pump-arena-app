import 'dart:math';
import 'dart:typed_data';

import '../../hunter/domain/avatar.dart';

/// Medidas do rosto na foto, em pixels da imagem em pé.
class FaceGeometry {
  const FaceGeometry({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.jawWidth,
    required this.eyeOpening,
    this.lipFullness,
    this.cornerLift = 0,
  });

  /// Contorno do rosto, da testa ao queixo.
  final double left;
  final double top;
  final double right;
  final double bottom;

  /// Largura na altura da boca.
  final double jawWidth;

  /// Altura do olho dividida pela largura.
  final double eyeOpening;

  /// Altura dos lábios dividida pela largura; nula se a boca não foi lida.
  final double? lipFullness;

  /// Quanto os cantos da boca sobem em relação ao meio, pela largura.
  final double cornerLift;

  double get width => right - left;
  double get height => bottom - top;
  double get centerX => (left + right) / 2;
}

/// Foto aberta em memória, com quatro bytes (RGBA) por ponto.
class FacePhoto {
  const FacePhoto(this.rgba, this.width, this.height);

  final Uint8List rgba;
  final int width;
  final int height;

  /// Cor mediana de uma área; nula se ela cai fora da foto.
  _Lab? _median(double x, double y, double w, double h) {
    final samples = <_Lab>[];
    final step = max(1.0, min(w, h) / 12);
    for (var py = y; py <= y + h; py += step) {
      for (var px = x; px <= x + w; px += step) {
        final ix = px.round();
        final iy = py.round();
        if (ix < 0 || iy < 0 || ix >= width || iy >= height) continue;
        final i = (iy * width + ix) * 4;
        samples.add(_Lab.fromRgb(rgba[i], rgba[i + 1], rgba[i + 2]));
      }
    }
    if (samples.length < 6) return null;
    double middle(double Function(_Lab) of) {
      final sorted = samples.map(of).toList()..sort();
      return sorted[sorted.length ~/ 2];
    }

    return _Lab(middle((c) => c.l), middle((c) => c.a), middle((c) => c.b));
  }
}

/// Traduz a foto em peças do avatar. É um ponto de partida: a pessoa ajusta
/// o que quiser depois. A foto não é guardada.
Avatar avatarFromFace(FacePhoto photo, FaceGeometry face) {
  final w = face.width;
  final h = face.height;
  _Lab? area(double x, double y, double width, double height) =>
      photo._median(face.left + x * w, face.top + y * h, width * w, height * h);

  // Bochechas e testa; a mais clara das três foge de sombra e franja.
  final patches = [
    area(0.2, 0.52, 0.14, 0.1),
    area(0.66, 0.52, 0.14, 0.1),
    area(0.4, 0.16, 0.2, 0.08),
  ].nonNulls.toList()..sort((a, b) => b.l.compareTo(a.l));
  final skin = patches.isEmpty ? null : patches.first;

  // Cabelo logo acima da testa e ao lado da mandíbula.
  final above = area(0.35, -0.16, 0.3, 0.07);
  final beside = [area(-0.17, 0.78, 0.1, 0.18), area(1.07, 0.78, 0.1, 0.18)];
  final chin = area(0.4, 0.9, 0.2, 0.05);

  final bald = skin != null && above != null && skin.distance(above) < 10;
  final long =
      !bald &&
      above != null &&
      beside.every((side) => side != null && side.distance(above) < 14);
  final darkChin = skin == null || chin == null ? 0.0 : skin.l - chin.l;

  final ratio = w / h;
  final jaw = face.jawWidth / w;
  return Avatar(
    face: switch (jaw) {
      > 0.86 when ratio > 0.8 => FaceShape.round,
      > 0.84 => FaceShape.square,
      < 0.74 => FaceShape.sharp,
      _ => FaceShape.oval,
    },
    skin: skin == null ? 3 : skin.nearest(Avatar.skins),
    hair: bald
        ? HairStyle.bald
        : long
        ? HairStyle.long
        : HairStyle.swept,
    hairColor: bald || above == null
        ? 0
        : above.nearest(Avatar.hairColors.sublist(0, Avatar.naturalHairColors)),
    eyes: switch (face.eyeOpening) {
      > 0.42 => EyeStyle.bright,
      < 0.24 => EyeStyle.narrow,
      _ => EyeStyle.steady,
    },
    mouth: switch ((face.lipFullness ?? 0, face.cornerLift)) {
      (_, > 0.07) => MouthStyle.smile,
      (> 0.42, _) => MouthStyle.full,
      (_, < -0.03) => MouthStyle.serious,
      _ => MouthStyle.neutral,
    },
    beard: long
        ? Beard.none
        : switch (darkChin) {
            > 26 => Beard.full,
            > 13 => Beard.stubble,
            _ => Beard.none,
          },
  );
}

/// Cor em que distância parece com diferença vista.
class _Lab {
  const _Lab(this.l, this.a, this.b);

  factory _Lab.fromRgb(int r, int g, int b) {
    double linear(int c) {
      final v = c / 255;
      return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) as double;
    }

    double f(double t) =>
        t > 0.008856 ? pow(t, 1 / 3) as double : 7.787 * t + 16 / 116;
    final (lr, lg, lb) = (linear(r), linear(g), linear(b));
    final x = f((0.4124 * lr + 0.3576 * lg + 0.1805 * lb) / 0.95047);
    final y = f(0.2126 * lr + 0.7152 * lg + 0.0722 * lb);
    final z = f((0.0193 * lr + 0.1192 * lg + 0.9505 * lb) / 1.08883);
    return _Lab(116 * y - 16, 500 * (x - y), 200 * (y - z));
  }

  final double l;
  final double a;
  final double b;

  double distance(_Lab other) =>
      sqrt(pow(l - other.l, 2) + pow(a - other.a, 2) + pow(b - other.b, 2));

  int nearest(List<int> palette) {
    var best = 0;
    var bestDistance = double.infinity;
    for (final (i, c) in palette.indexed) {
      final d = distance(_Lab.fromRgb(c >> 16 & 0xFF, c >> 8 & 0xFF, c & 0xFF));
      if (d < bestDistance) (best, bestDistance) = (i, d);
    }
    return best;
  }
}
