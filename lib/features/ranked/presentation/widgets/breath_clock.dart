import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/breath.dart';

/// Refaz [builder] a cada segundo enquanto o fôlego volta.
class BreathClock extends StatefulWidget {
  const BreathClock(this.breath, {super.key, required this.builder});

  final Breath breath;

  /// Recebe quantos duelos restam e, se não está cheio, quanto falta para
  /// voltar mais um, como 12:34.
  final Widget Function(BuildContext context, int left, String? next) builder;

  @override
  State<BreathClock> createState() => _BreathClockState();
}

class _BreathClockState extends State<BreathClock> {
  late final Timer _timer;
  bool _full = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_full) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = widget.breath.next(now);
    _full = next == null;
    // Para cima: nunca mostra 0:00 antes da hora.
    final seconds = next == null ? 0 : (next.inMilliseconds / 1000).ceil();
    return widget.builder(
      context,
      widget.breath.left(now),
      next == null
          ? null
          : '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}',
    );
  }
}
