import 'package:flutter/material.dart';

import '../../domain/rep_counter.dart';

/// Barra que enche conforme o cotovelo dobra. A marca indica até onde descer.
class DepthMeter extends StatelessWidget {
  const DepthMeter({super.key, required this.angle, required this.thresholds});

  static const _height = 128.0;
  static const _maxAngle = 175.0;
  static const _minAngle = 60.0;

  final double? angle;
  final RepThresholds thresholds;

  static double _fill(double angle) =>
      ((_maxAngle - angle) / (_maxAngle - _minAngle)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final angle = this.angle;
    final deepEnough = angle != null && angle < thresholds.bent;

    return SizedBox(
      width: 32,
      height: _height,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: ColoredBox(
              color: colors.surface,
              child: SizedBox(
                width: 20,
                height: _height,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: FractionallySizedBox(
                    heightFactor: angle == null ? 0 : _fill(angle),
                    widthFactor: 1,
                    child: ColoredBox(
                      color: deepEnough ? colors.primary : colors.secondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: _height * _fill(thresholds.bent),
            left: 0,
            right: 0,
            child: Container(height: 3, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
