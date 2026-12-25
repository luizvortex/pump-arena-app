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
    builder: (context, child) => Theme(
      data: _roomyDial(context),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    ),
  );
  return picked == null ? null : picked.hour * 60 + picked.minute;
}

/// O mostrador tem tamanho fixo: com letra maior que isto, as 24 horas ficam
/// umas sobre as outras. Só os números dele param de crescer.
const _dialScale = 1.3;

ThemeData _roomyDial(BuildContext context) {
  final theme = Theme.of(context);
  final scale = MediaQuery.textScalerOf(context).scale(1);
  if (scale <= _dialScale) return theme;
  return theme.copyWith(
    timePickerTheme: theme.timePickerTheme.copyWith(
      dialTextStyle: theme.textTheme.bodyLarge?.apply(
        fontSizeFactor: _dialScale / scale,
      ),
    ),
  );
}
