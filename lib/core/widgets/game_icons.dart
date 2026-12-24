import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Símbolos do jogo que não existem entre os ícones prontos.
enum GameSymbol { swords, chest, shield, portal, clan }

class GameIcon extends StatelessWidget {
  const GameIcon(this.symbol, {super.key, this.size = 28, this.color});

  final GameSymbol symbol;
  final double size;

  /// Nulo para a cor própria do símbolo.
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _SymbolPainter(symbol, color),
  );
}

/// Em uma grade de 48 por 48.
class _SymbolPainter extends CustomPainter {
  const _SymbolPainter(this.symbol, this.color);

  final GameSymbol symbol;
  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    void fill(List<(double, double)> points, Color color) => canvas.drawPath(
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true),
      Paint()..color = color,
    );
    switch (symbol) {
      case GameSymbol.swords:
        void sword(Color edge) {
          fill([(8, 4), (13, 5), (33, 27), (28, 32), (6, 11)], AppColors.text);
          fill([(8, 4), (30, 30), (28, 32), (6, 11)], edge);
          fill([(25, 34), (35, 24), (38, 27), (28, 37)], AppColors.muted);
          fill([(33, 34), (41, 42), (38, 45), (30, 37)], AppColors.muted);
        }
        sword(color ?? AppColors.ice);
        canvas
          ..translate(48, 0)
          ..scale(-1, 1);
        sword(color ?? AppColors.fire);
      case GameSymbol.chest:
        final metal = color ?? AppColors.gold;
        final wood = Color.lerp(metal, AppColors.ink, 0.62)!;
        fill([(6, 20), (11, 10), (37, 10), (42, 20)], wood);
        fill([(6, 20), (11, 10), (16, 10), (13, 20)], metal);
        fill([(35, 20), (32, 10), (37, 10), (42, 20)], metal);
        fill([(6, 21), (42, 21), (42, 40), (6, 40)], wood);
        fill([(6, 21), (13, 21), (13, 40), (6, 40)], metal);
        fill([(35, 21), (42, 21), (42, 40), (35, 40)], metal);
        fill([(6, 19), (42, 19), (42, 23), (6, 23)], metal);
        fill([
          (19, 18),
          (29, 18),
          (29, 27),
          (24, 31),
          (19, 27),
        ], AppColors.text);
        fill([(23, 21), (25, 21), (25, 26), (23, 26)], AppColors.ink);
      case GameSymbol.shield:
        final body = Path()
          ..moveTo(24, 3)
          ..lineTo(42, 9)
          ..lineTo(42, 23)
          ..cubicTo(42, 35, 34, 42, 24, 46)
          ..cubicTo(14, 42, 6, 35, 6, 23)
          ..lineTo(6, 9)
          ..close();
        canvas
          ..drawPath(body, Paint()..color = color ?? AppColors.ice)
          ..save()
          ..clipPath(body)
          ..drawRect(
            const Rect.fromLTRB(0, 0, 24, 48),
            Paint()..color = const Color(0x8CFFFFFF),
          )
          ..restore();
        fill([
          (24, 11), (27, 15), (27, 27), (31, 27), (31, 30), (26, 30), //
          (26, 37), (22, 37), (22, 30), (17, 30), (17, 27), (21, 27), (21, 15),
        ], AppColors.ink);
      case GameSymbol.portal:
        const area = Rect.fromLTRB(12, 5, 36, 43);
        canvas
          ..drawOval(area, Paint()..color = AppColors.ink)
          ..drawOval(
            area,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..color = color ?? AppColors.ice,
          );
      case GameSymbol.clan:
        final stroke = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = color ?? AppColors.ice;
        void line(List<(double, double)> points, {bool close = false}) =>
            canvas.drawPath(
              Path()..addPolygon([
                for (final (x, y) in points) Offset(x, y),
              ], close),
              stroke,
            );
        line([(10, 6), (38, 6), (38, 30), (24, 42), (10, 30)], close: true);
        line([(18, 15), (24, 21), (30, 15)]);
        line([(18, 25), (24, 31), (30, 25)]);
    }
  }

  @override
  bool shouldRepaint(_SymbolPainter old) =>
      old.symbol != symbol || old.color != color;
}
