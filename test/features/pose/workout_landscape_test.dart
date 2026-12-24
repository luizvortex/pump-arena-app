import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/core/theme/app_theme.dart';
import 'package:pump_arena/features/pose/data/simulated_pose_source.dart';
import 'package:pump_arena/features/pose/presentation/pages/workout_page.dart';
import 'package:pump_arena/features/pose/presentation/widgets/rep_gauge.dart';
import 'package:pump_arena/features/pose/presentation/widgets/skeleton_painter.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  final skeleton = find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is SkeletonPainter,
  );

  void resize(WidgetTester tester, Size size) => tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;

  Future<void> advance(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> open(WidgetTester tester, double aspectRatio) async {
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: WorkoutPage(
          source: SimulatedPoseSource(aspectRatio: aspectRatio),
          record: false,
        ),
      ),
    );
    await advance(tester, 3000);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  /// Parte da tela ocupada pelo corpo desenhado.
  Rect body(WidgetTester tester) {
    final frame =
        (tester.widget<CustomPaint>(skeleton).painter! as SkeletonPainter)
            .frame!;
    final area = tester.getRect(skeleton);
    final points = [
      for (final p in frame.points.values)
        area.topLeft + Offset(p.x * area.width, p.y * area.height),
    ];
    return points
        .map((p) => Rect.fromCircle(center: p, radius: 1))
        .reduce((a, b) => a.expandToInclude(b));
  }

  testWidgets('deitado, corpo e contador cabem lado a lado', (tester) async {
    const screen = Size(800, 360);
    resize(tester, screen);
    await open(tester, 3 / 2);

    // O quadro mantém a proporção da câmera e ocupa toda a altura.
    expect(tester.getRect(skeleton), const Rect.fromLTWH(0, 0, 540, 360));
    final gauge = tester.getRect(find.byType(RepGauge));
    final exit = tester.getRect(find.byType(OutlinedButton));
    for (final rect in [gauge, exit]) {
      expect((Offset.zero & screen).expandToInclude(rect).size, screen);
      expect(rect.overlaps(body(tester)), isFalse);
    }
    expect(gauge.overlaps(exit), isFalse);
    await close(tester);
  });

  testWidgets('girar com o treino aberto mantém o total e a proporção', (
    tester,
  ) async {
    resize(tester, const Size(360, 800));
    await open(tester, 2 / 3);
    expect(tester.widget<RepGauge>(find.byType(RepGauge)).reps, hasLength(1));
    expect(tester.getSize(skeleton).aspectRatio, closeTo(2 / 3, 0.01));

    // Por um instante a tela já girou e a imagem ainda não.
    resize(tester, const Size(800, 360));
    await advance(tester, 100);
    expect(tester.widget<RepGauge>(find.byType(RepGauge)).reps, hasLength(1));
    expect(tester.getSize(skeleton).aspectRatio, closeTo(2 / 3, 0.01));
    expect(tester.getSize(skeleton).height, 360);
    await close(tester);
  });
}
