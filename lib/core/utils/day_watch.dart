import 'dart:async';

import 'package:flutter/widgets.dart';

/// Avisa quando o dia pode ter virado: à meia-noite, com o app aberto, e ao
/// voltar do segundo plano.
class DayWatch {
  DayWatch(this._onChanged, {this.now = DateTime.now}) {
    _lifecycle = AppLifecycleListener(onResume: _changed);
    _wait();
  }

  final VoidCallback _onChanged;
  final DateTime Function() now;
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  void _changed() {
    _wait();
    _onChanged();
  }

  void _wait() {
    final at = now();
    _midnight?.cancel();
    _midnight = Timer(
      DateTime(at.year, at.month, at.day + 1).difference(at),
      _changed,
    );
  }

  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
  }
}
