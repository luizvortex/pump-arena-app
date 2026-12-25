import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pump_arena/features/progress/data/progress_store.dart';

/// Vale para todos os testes: a fila de gravações é uma só no app, e um teste
/// não pode esperar pelo que o anterior deixou pela metade.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(ProgressStore.reset);
  await testMain();
}
