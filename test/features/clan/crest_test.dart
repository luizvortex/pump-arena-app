import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/clan/domain/crest.dart';

void main() {
  test('as contagens que o servidor valida batem com as peças', () {
    expect(CrestShape.values, hasLength(Crest.shapeCount));
    expect(CrestField.values, hasLength(Crest.fieldCount));
    expect(CrestSymbol.values, hasLength(Crest.symbolCount));
    expect(CrestFrame.values, hasLength(Crest.frameCount));
    expect(CrestColor.values, hasLength(Crest.colorCount));
  });

  test('json vai e volta, só com inteiros', () {
    final random = Random(1);
    for (var i = 0; i < 200; i++) {
      final crest = Crest.random(random);
      final text = jsonEncode(crest.toJson());
      expect(Crest.fromJson(jsonDecode(text)), crest);
    }
    expect(const Crest().toJson(), {
      'shape': 0,
      'field': 1,
      'symbol': 0,
      'frame': 0,
      'colorA': 7,
      'colorB': 6,
      'colorC': 0,
    });
  });

  test('valor quebrado ou de versão futura cai no padrão', () {
    for (final json in [null, 'x', 3, <Object>[], <String, Object?>{}]) {
      expect(Crest.fromJson(json), const Crest());
    }
    expect(
      Crest.fromJson(const {
        'shape': 8,
        'field': -1,
        'symbol': '3',
        'frame': null,
        'colorA': 1.5,
        'colorB': 999,
        'colorC': 1,
        'novidade': 4,
      }),
      const Crest(colorC: CrestColor.gold),
    );
  });

  test('sorteio sempre destaca o símbolo das duas cores do campo', () {
    // Toda cor de símbolo precisa de pelo menos duas cores de campo.
    for (final symbol in CrestColor.values) {
      final behind = CrestColor.values.where(
        (color) => color.contrast(symbol) >= Crest.minContrast,
      );
      expect(behind.length, greaterThanOrEqualTo(2), reason: symbol.label);
    }
    final random = Random(7);
    final symbols = <CrestSymbol>{};
    for (var i = 0; i < 2000; i++) {
      final crest = Crest.random(random);
      symbols.add(crest.symbol);
      for (final color in [crest.colorA, crest.colorB]) {
        expect(
          color.contrast(crest.colorC),
          greaterThanOrEqualTo(Crest.minContrast),
        );
      }
      expect(crest.colorA, isNot(crest.colorB));
    }
    expect(symbols, hasLength(Crest.symbolCount));
  });
}
