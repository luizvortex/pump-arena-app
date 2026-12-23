import 'package:flutter/material.dart';

import '../../domain/pose_frame.dart';
import '../../domain/exercise_analyzer.dart';

/// Desenha o esqueleto detectado sobre o vídeo.
class SkeletonPainter extends CustomPainter {
  const SkeletonPainter({required this.frame, required this.color});

  final PoseFrame? frame;
  final Color color;

  static const _bones = [
    (BodyPoint.leftShoulder, BodyPoint.rightShoulder),
    (BodyPoint.leftHip, BodyPoint.rightHip),
    (BodyPoint.rightShoulder, BodyPoint.rightElbow),
    (BodyPoint.rightElbow, BodyPoint.rightWrist),
    (BodyPoint.rightShoulder, BodyPoint.rightHip),
    (BodyPoint.rightHip, BodyPoint.rightKnee),
    (BodyPoint.rightKnee, BodyPoint.rightAnkle),
    (BodyPoint.leftShoulder, BodyPoint.leftElbow),
    (BodyPoint.leftElbow, BodyPoint.leftWrist),
    (BodyPoint.leftShoulder, BodyPoint.leftHip),
    (BodyPoint.leftHip, BodyPoint.leftKnee),
    (BodyPoint.leftKnee, BodyPoint.leftAnkle),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final frame = this.frame;
    if (frame == null) return;

    final visible = {
      for (final MapEntry(:key, :value) in frame.points.entries)
        if (value.likelihood >= ExerciseAnalyzer.minLikelihood)
          key: Offset(value.x * size.width, value.y * size.height),
    };
    final unit = size.shortestSide / 100;

    final path = Path();
    for (final (from, to) in _bones) {
      final a = visible[from], b = visible[to];
      if (a == null || b == null) continue;
      path
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
    }
    final nose = visible[BodyPoint.nose];
    final left = visible[BodyPoint.leftShoulder];
    final right = visible[BodyPoint.rightShoulder];
    final neck = left != null && right != null
        ? (left + right) / 2
        : left ?? right;
    if (nose != null && neck != null) {
      path
        ..moveTo(nose.dx, nose.dy)
        ..lineTo(neck.dx, neck.dy);
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawPath(
        path,
        line
          ..color = color.withValues(alpha: 0.45)
          ..strokeWidth = unit * 3
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 1.6),
      )
      ..drawPath(
        path,
        line
          ..color = color
          ..strokeWidth = unit * 1.1
          ..maskFilter = null,
      );

    for (final MapEntry(key: point, value: offset) in visible.entries) {
      final radius = point == BodyPoint.nose ? unit * 3 : unit * 1.4;
      canvas
        ..drawCircle(offset, radius, Paint()..color = color)
        ..drawCircle(offset, radius * 0.55, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(SkeletonPainter old) =>
      old.frame != frame || old.color != color;
}
