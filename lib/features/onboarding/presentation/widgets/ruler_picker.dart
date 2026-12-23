import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';

/// Escolhe um número arrastando uma régua ou tocando em − e +.
class RulerPicker extends StatefulWidget {
  const RulerPicker({
    super.key,
    required this.label,
    required this.unit,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String unit;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  State<RulerPicker> createState() => _RulerPickerState();
}

class _RulerPickerState extends State<RulerPicker>
    with SingleTickerProviderStateMixin {
  static const _gap = 10.0;

  /// Posição da régua, em unidades; fica entre dois números ao arrastar.
  late final _position = AnimationController.unbounded(
    vsync: this,
    value: widget.value.toDouble(),
  )..addListener(_report);
  late int _reported = widget.value;

  void _report() {
    final value = _position.value.round().clamp(widget.min, widget.max);
    if (value == _reported) return;
    _reported = value;
    HapticFeedback.selectionClick();
    widget.onChanged(value);
  }

  @override
  void didUpdateWidget(RulerPicker old) {
    super.didUpdateWidget(old);
    if (widget.value == _reported) return;
    _reported = widget.value;
    _position.value = widget.value.toDouble();
  }

  void _settle(double velocity) {
    final target = (_position.value - velocity / _gap * 0.18)
        .round()
        .clamp(widget.min, widget.max)
        .toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _position.value = target;
    } else {
      _position.animateTo(
        target,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _step(int by) {
    final next = _reported + by;
    if (next < widget.min || next > widget.max) return;
    _position.value = next.toDouble();
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    String spoken(int value) => '$value ${widget.unit}';
    return Semantics(
      container: true,
      slider: true,
      label: widget.label,
      value: spoken(widget.value),
      increasedValue: spoken((widget.value + 1).clamp(widget.min, widget.max)),
      decreasedValue: spoken((widget.value - 1).clamp(widget.min, widget.max)),
      onIncrease: () => _step(1),
      onDecrease: () => _step(-1),
      child: ExcludeSemantics(
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 14),
          child: Column(
            children: [
              Row(
                children: [
                  _button(Icons.remove, -1),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          widget.label,
                          style: text.bodyLarge?.copyWith(fontSize: 14),
                        ),
                        Text.rich(
                          TextSpan(
                            text: '${widget.value}',
                            children: [
                              TextSpan(
                                text: ' ${widget.unit}',
                                style: text.bodyLarge,
                              ),
                            ],
                          ),
                          style: text.displayLarge?.copyWith(
                            fontSize: 42,
                            fontStyle: FontStyle.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _button(Icons.add, 1),
                ],
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => _position.stop(),
                onHorizontalDragUpdate: (drag) =>
                    _position.value = (_position.value - drag.delta.dx / _gap)
                        .clamp(widget.min.toDouble(), widget.max.toDouble()),
                onHorizontalDragEnd: (drag) =>
                    _settle(drag.velocity.pixelsPerSecond.dx),
                child: CustomPaint(
                  size: const Size(double.infinity, 48),
                  painter: _RulerPainter(
                    _position,
                    min: widget.min,
                    max: widget.max,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(IconData icon, int by) => IconButton(
    onPressed: () => _step(by),
    icon: Icon(icon),
    color: AppColors.text,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
  );
}

class _RulerPainter extends CustomPainter {
  _RulerPainter(this.position, {required this.min, required this.max})
    : super(repaint: position);

  final Animation<double> position;
  final int min;
  final int max;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = _RulerPickerState._gap;
    final center = size.width / 2;
    final reach = (center / gap).ceil();
    final current = position.value.round();
    final line = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var v = current - reach; v <= current + reach; v++) {
      if (v < min || v > max) continue;
      final x = center + (v - position.value) * gap;
      final fade = (1 - (x - center).abs() / center).clamp(0.0, 1.0);
      final tall = v % 5 == 0;
      canvas.drawLine(
        Offset(x, 14),
        Offset(x, tall ? 38 : 28),
        line
          ..color = AppColors.muted.withValues(alpha: fade * (tall ? 1 : 0.5)),
      );
    }
    canvas.drawLine(
      Offset(center, 6),
      Offset(center, 46),
      line
        ..strokeWidth = 4
        ..color = AppColors.ice,
    );
  }

  @override
  bool shouldRepaint(_RulerPainter old) => old.min != min || old.max != max;
}
