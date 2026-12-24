import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/pose/domain/exercise.dart';
import 'package:pump_arena/features/pose/presentation/widgets/exercise_figure.dart';

void main() {
  double depth(WidgetTester tester) =>
      tester.widget<ExerciseFigure>(find.byType(ExerciseFigure)).depth!;

  Widget figure(Exercise exercise, {bool still = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: MovingExerciseFigure(exercise, color: Colors.cyan),
  );

  testWidgets('a figura faz a repetição e volta ao começo', (tester) async {
    await tester.pumpWidget(figure(Exercise.pushUp));
    expect(depth(tester), 0);
    await tester.pump(MovingExerciseFigure.cycle * 0.525);
    expect(depth(tester), closeTo(1, 0.01));

    await tester.pumpWidget(figure(Exercise.squat));
    expect(depth(tester), 0);
  });

  testWidgets('fica parada sem animações no aparelho', (tester) async {
    await tester.pumpWidget(figure(Exercise.sitUp, still: true));
    await tester.pumpAndSettle();
    expect(depth(tester), 0);
  });
}
