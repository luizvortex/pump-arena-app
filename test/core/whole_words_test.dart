import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/core/widgets/whole_words.dart';

void main() {
  Future<RenderParagraph> show(
    WidgetTester tester,
    String text, {
    required double width,
    bool intrinsic = false,
  }) async {
    final words = WholeWords(
      child: Text(text, style: const TextStyle(fontSize: 20, height: 1)),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: width,
            child: intrinsic ? IntrinsicHeight(child: words) : words,
          ),
        ),
      ),
    );
    return tester.renderObject(find.byType(RichText));
  }

  // A fonte de teste faz cada letra um quadrado: 20 por letra.
  testWidgets('o que cabe fica como estava, quebrando entre palavras', (
    tester,
  ) async {
    final text = await show(tester, 'AAAA BBBB', width: 100);
    expect(text.size, const Size(100, 40));
    expect(tester.getSize(find.byType(WholeWords)), const Size(100, 40));
  });

  testWidgets('a palavra que não cabe encolhe só o que falta', (tester) async {
    final text = await show(tester, 'AAAAAAAAAA BB', width: 100);
    expect(text.size, const Size(200, 40), reason: 'duas linhas inteiras');
    expect(tester.getSize(find.byType(WholeWords)), const Size(100, 20));
    expect(tester.getRect(find.byType(RichText)).width, 100);
  });

  testWidgets('a altura calculada antes é a real', (tester) async {
    await show(tester, 'AAAAAAAAAA BB', width: 100, intrinsic: true);
    expect(tester.getSize(find.byType(IntrinsicHeight)), const Size(100, 20));
  });

  testWidgets('o toque chega ao texto encolhido', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 100,
            child: WholeWords(
              child: GestureDetector(
                onTap: () => taps++,
                child: const Text('AAAAAAAAAA', style: TextStyle(fontSize: 20)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(
      tester.getRect(find.byType(WholeWords)).centerRight - const Offset(2, 0),
    );
    expect(taps, 1);
  });
}
