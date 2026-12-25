import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Símbolos do jogo que não existem entre os ícones prontos.
enum GameSymbol { swords, chest, rune, portal, clan, island }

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

/// Pedra talhada, com o sinal aceso por dentro, em uma grade de 48 por 48.
void paintRune(Canvas canvas, Color stone, {double opacity = 1}) {
  void fill(List<Offset> points, Color color) => canvas.drawPath(
    Path()..addPolygon(points, true),
    Paint()..color = color.withValues(alpha: opacity),
  );
  fill(const [
    Offset(24, 2),
    Offset(38, 9),
    Offset(42, 27),
    Offset(34, 43),
    Offset(18, 46),
    Offset(7, 36),
    Offset(8, 13),
  ], stone);
  fill(const [
    Offset(24, 2),
    Offset(24, 45),
    Offset(18, 46),
    Offset(7, 36),
    Offset(8, 13),
  ], Color.lerp(stone, Colors.white, 0.45)!);
  final mark = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeCap = StrokeCap.square
    ..strokeJoin = StrokeJoin.miter
    ..color = AppColors.ink.withValues(alpha: opacity);
  canvas
    ..drawLine(const Offset(19, 12), const Offset(19, 37), mark)
    ..drawPath(
      Path()..addPolygon(const [
        Offset(19, 13),
        Offset(31, 20),
        Offset(19, 27),
        Offset(31, 35),
      ], false),
      mark,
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
      case GameSymbol.rune:
        paintRune(canvas, color ?? AppColors.ice);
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
      case GameSymbol.island:
        final light = color ?? AppColors.ice;
        final dark = Color.lerp(light, AppColors.ink, 0.5)!;
        // Uma torre sobre a pedra que flutua.
        fill([(17, 20), (17, 9), (24, 2), (31, 9), (31, 20)], light);
        fill([(22, 20), (22, 13), (26, 13), (26, 20)], AppColors.ink);
        fill([(4, 22), (44, 22), (38, 29), (10, 29)], light);
        fill([(12, 31), (36, 31), (30, 38), (25, 46), (18, 38)], dark);
    }
  }

  @override
  bool shouldRepaint(_SymbolPainter old) =>
      old.symbol != symbol || old.color != color;
}
