import '../../pose/domain/exercise.dart';
import 'duel.dart';

enum DuelError {
  offline('Sem internet agora. Tente de novo em instantes.'),
  signedOut('Entre na sua conta para duelar.'),
  breathless(
    'Seu fôlego acabou. Descanse: um duelo volta a cada 15 minutos. '
    'O treino continua livre.',
  ),
  unknown('Não deu certo agora. Tente de novo mais tarde.');

  const DuelError(this.message);
  final String message;
}

class DuelFailure implements Exception {
  const DuelFailure(this.error);
  final DuelError error;

  @override
  String toString() => 'DuelFailure(${error.name})';
}

/// De onde vêm os rivais. Todas as falhas chegam como [DuelFailure].
abstract interface class DuelGateway implements DuelReferee {
  /// Verdadeiro quando os rivais são simulados.
  bool get training;

  Future<DuelRecord> record();

  /// Entra na fila de [exercise] e espera um rival. Nulo se [leave] for
  /// chamado antes de achar alguém.
  Future<Duel?> find(Exercise exercise, DuelCard card);

  /// Sai da fila.
  Future<void> leave();
}

/// Quem conta uma partida já combinada. As falhas são [DuelFailure].
abstract interface class DuelReferee {
  /// Informa o total de repetições até agora e recebe o placar. O app chama
  /// de tempos em tempos durante o duelo, mesmo sem repetição nova.
  Future<DuelScore> report(Duel duel, int reps);

  /// Total final. Espera o rival terminar, ou o prazo dele acabar.
  Future<DuelResult> finish(Duel duel, int reps);
}
