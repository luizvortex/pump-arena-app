import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// A rua do mercado, ou a barraca de avaliação na hora de vender. Escurece
/// para baixo, onde ficam os itens.
class MarketBackdrop extends StatelessWidget {
  const MarketBackdrop({super.key, required this.selling});

  final bool selling;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 350),
          child: SizedBox.expand(
            key: ValueKey(selling),
            // Sobe a rua, para as barracas e o portal passarem do balcão. O
            // que sobra embaixo já está no escuro.
            child: FractionalTranslation(
              translation: Offset(0, selling ? 0 : -0.27),
              child: Image.asset(
                'assets/game/market/${selling ? 'barraca' : 'rua'}.webp',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x6607090F), Color(0x1107090F), Color(0xE607090F)],
              stops: [0, 0.2, 0.62],
            ),
          ),
        ),
      ],
    ),
  );
}

/// O mercador atrás do balcão, com a fala dele.
class MarketScene extends StatelessWidget {
  const MarketScene({super.key, required this.line});

  final String line;

  static const _height = 270.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: -8,
          top: 0,
          bottom: 62,
          child: Image.asset(
            'assets/game/market/mercador.webp',
            excludeFromSemantics: true,
          ),
        ),
        // O tampo cobre o mercador; a lanterna e a balança ficam nas pontas.
        Positioned(
          left: -20,
          right: -20,
          bottom: 0,
          child: Image.asset(
            'assets/game/market/balcao.webp',
            height: 136,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true,
          ),
        ),
        Positioned(
          left: 0,
          top: 8,
          width: 168,
          child: Semantics(
            liveRegion: true,
            child: CustomPaint(
              painter: const _BubblePainter(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                child: Text(
                  line,
                  textScaler: MediaQuery.textScalerOf(
                    context,
                  ).clamp(maxScaleFactor: 1.25),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 14,
                    height: 1.3,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Balão de quadrinho, com a ponta virada para o mercador.
class _BubblePainter extends CustomPainter {
  const _BubblePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      );
    final tail = Path()
      ..moveTo(size.width - 8, size.height * 0.42)
      ..lineTo(size.width + 18, size.height * 0.62)
      ..lineTo(size.width - 8, size.height * 0.72)
      ..close();
    final bubble = Path.combine(PathOperation.union, body, tail);
    canvas
      ..drawPath(bubble, Paint()..color = AppColors.text)
      ..drawPath(
        bubble,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.ink,
      );
  }

  @override
  bool shouldRepaint(_BubblePainter old) => false;
}
