import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/theme/app_theme.dart';
import '../domain/reminder_plan.dart';
import '../domain/reminder_scheduler.dart';

/// Avisos do próprio aparelho: nada passa por servidor.
class DeviceReminders implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;
  Future<void> _pending = Future.value();
  List<PlannedReminder>? _current;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'lembretes',
      'Lembretes',
      channelDescription: 'Treino, água e hora de dormir',
      color: AppColors.ice,
    ),
    iOS: DarwinNotificationDetails(presentBadge: false),
  );

  Future<void> _start() => _ready ??= _plugin
      .initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_reminder'),
          // A permissão só é pedida quando a pessoa liga um aviso.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
      )
      .then(
        (_) {},
        onError: (Object error, StackTrace trace) {
          // Para o próximo uso tentar de novo.
          _ready = null;
          Error.throwWithStackTrace(error, trace);
        },
      );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> allowed() async {
    try {
      await _start();
      if (_android case final android?) {
        return await android.areNotificationsEnabled() ?? true;
      }
      return (await _ios?.checkPermissions())?.isEnabled ?? true;
    } on Object catch (error) {
      debugPrint('Permissão de avisos não lida: $error');
      return true;
    }
  }

  @override
  Future<bool> allow() async {
    try {
      await _start();
      if (_android case final android?) {
        return await android.requestNotificationsPermission() ?? false;
      }
      return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
    } on Exception catch (error) {
      debugPrint('Permissão de avisos não pedida: $error');
      return false;
    }
  }

  @override
  Future<void> replace(List<PlannedReminder> plan) =>
      // Um de cada vez, para dois planos não se misturarem.
      _pending = _pending.then((_) => _replace(plan));

  Future<void> _replace(List<PlannedReminder> plan) async {
    if (listEquals(plan, _current)) return;
    try {
      await _start();
      await _plugin.cancelAllPendingNotifications();
      for (final (id, reminder) in plan.indexed) {
        // Venceu enquanto os outros eram agendados: o plugin o recusaria.
        if (!reminder.at.isAfter(DateTime.now())) continue;
        await _plugin.zonedSchedule(
          id: id,
          title: reminder.title,
          body: reminder.body,
          // O instante já sai na hora local; o fuso aqui não muda nada.
          scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
          notificationDetails: _details,
          // Alguns minutos de folga dispensam a permissão de alarme exato.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
      _current = plan;
    } on Object catch (error) {
      // Também [Error]: solto, ele prenderia a fila e nenhum plano sairia.
      // Sem avisos o app continua funcionando; tenta de novo no próximo uso.
      _current = null;
      debugPrint('Avisos não agendados: $error');
    }
  }
}
