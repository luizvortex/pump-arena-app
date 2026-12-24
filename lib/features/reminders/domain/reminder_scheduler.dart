import 'reminder_plan.dart';

/// Entrega os avisos pelo sistema do celular.
abstract interface class ReminderScheduler {
  /// Pede a permissão, se ainda faltar, e diz se ela foi dada.
  Future<bool> allow();

  /// Troca tudo o que estava agendado por [plan].
  Future<void> replace(List<PlannedReminder> plan);
}
