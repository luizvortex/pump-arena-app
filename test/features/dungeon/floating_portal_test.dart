import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/dungeon/domain/dungeon.dart';
import 'package:pump_arena/features/dungeon/presentation/widgets/floating_portal.dart';

void main() {
  setUp(() => FloatingPortal.still = false);

  Future<void> show(
    WidgetTester tester,
    Widget portal, {
    bool noAnimations = false,
  }) => tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: noAnimations),
        child: Center(child: portal),
      ),
    ),
  );

  test('cada dungeon tem a sua ilha', () {
    expect(PortalPlace.values, hasLength(Dungeon.all.length));
  });

  for (final place in PortalPlace.values) {
    testWidgets('${place.name}: aberto se move sem erro', (tester) async {
      await show(tester, FloatingPortal(place));
      for (var i = 0; i < 24; i++) {
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);
      }
      expect(tester.hasRunningAnimations, isTrue);
      expect(find.byIcon(Icons.lock_rounded), findsNothing);
    });

    testWidgets('${place.name}: fechado fica parado e com cadeado', (
      tester,
    ) async {
      await show(tester, FloatingPortal(place, open: false));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    });
  }

  testWidgets('sem animações no celular, a ilha fica parada', (tester) async {
    await show(
      tester,
      const FloatingPortal(PortalPlace.goblins),
      noAnimations: true,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('abrir um portal fechado o põe em movimento', (tester) async {
    await show(tester, const FloatingPortal(PortalPlace.crypt, open: false));
    await show(tester, const FloatingPortal(PortalPlace.crypt));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
  });
}
