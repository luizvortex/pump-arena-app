import 'package:flutter/material.dart';

/// "18:05", a partir dos minutos desde a meia-noite.
String timeLabel(int minutes) =>
    '${'${minutes ~/ 60}'.padLeft(2, '0')}:'
    '${'${minutes % 60}'.padLeft(2, '0')}';

/// Escolhe uma hora, em minutos desde a meia-noite. Nulo se cancelar.
Future<int?> pickTime(
  BuildContext context,
  int minutes, {
  required String help,
}) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    initialEntryMode: TimePickerEntryMode.dialOnly,
    helpText: help,
    cancelText: 'Cancelar',
    confirmText: 'Salvar',
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  return picked == null ? null : picked.hour * 60 + picked.minute;
}
