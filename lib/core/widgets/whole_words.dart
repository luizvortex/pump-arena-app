import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Texto que não parte palavra ao meio. Quebra a linha entre palavras, como
/// sempre; só encolhe quando uma palavra sozinha não cabe, e só o que falta.
class WholeWords extends SingleChildRenderObjectWidget {
  const WholeWords({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWholeWords();
}

class _RenderWholeWords extends RenderProxyBox {
  double _scale = 1;

  double _scaleAt(double width) {
    // Arredondada para cima: por uma fração de ponto a palavra ainda parte.
    final word = child!.getMinIntrinsicWidth(double.infinity).ceilToDouble();
    return width > 0 && word > width ? width / word : 1;
  }

  double _height(double width, double Function(double width) of) {
    final scale = _scaleAt(width);
    return of(width / scale) * scale;
  }

  @override
  double computeMinIntrinsicHeight(double width) =>
      _height(width, child!.getMinIntrinsicHeight);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _height(width, child!.getMaxIntrinsicHeight);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final scale = _scaleAt(constraints.maxWidth);
    return constraints.constrain(
      child!.getDryLayout(constraints / scale) * scale,
    );
  }

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final scale = _scaleAt(constraints.maxWidth);
    final base = child!.getDryBaseline(constraints / scale, baseline);
    return base == null ? null : base * scale;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final base = super.computeDistanceToActualBaseline(baseline);
    return base == null ? null : base * _scale;
  }

  @override
  void performLayout() {
    _scale = _scaleAt(constraints.maxWidth);
    child!.layout(constraints / _scale, parentUsesSize: true);
    size = constraints.constrain(child!.size * _scale);
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_scale != 1) transform.multiply(_transform);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 1) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      super.paint,
      oldLayer: layer as TransformLayer?,
    );
  }
}
