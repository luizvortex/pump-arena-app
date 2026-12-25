import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'game_button.dart';
import 'whole_words.dart';

/// Fundo de hexágonos do jogo; cada lugar tem as suas cores.
class HexBackdrop extends StatelessWidget {
  const HexBackdrop({
    super.key,
    this.tile = const Color(0xFF101C2E),
    this.tileLight = const Color(0xFF16263D),
    this.line = const Color(0xFF2A4D73),
    this.glow = AppColors.ice,
  });

  final Color tile;
  final Color tileLight;
  final Color line;
  final Color glow;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _HexPainter(tile, tileLight, line, glow),
      ),
    ),
  );
}

class _HexPainter extends CustomPainter {
  const _HexPainter(this.tile, this.tileLight, this.line, this.glow);

  final Color tile;
  final Color tileLight;
  final Color line;
  final Color glow;

  static const _wide = 82.0, _tall = 71.0;

  @override
  void paint(Canvas canvas, Size size) {
    const w = _wide / 2 - 1.3, h = _tall * 0.64;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = line.withValues(alpha: 0.6);
    canvas
      ..clipRect(Offset.zero & size)
      ..drawColor(AppColors.ink, BlendMode.src);
    for (var row = 0; row * _tall < size.height + _tall; row++) {
      for (var col = 0; col * _wide < size.width + _wide; col++) {
        final x = col * _wide + (row.isOdd ? _wide / 2 : 0);
        final y = row * _tall;
        final top = [
          Offset(x - w, y - h / 2),
          Offset(x, y - h),
          Offset(x + w, y - h / 2),
        ];
        canvas
          ..drawPath(
            Path()..addPolygon([
              ...top,
              Offset(x + w, y + h / 2),
              Offset(x, y + h),
              Offset(x - w, y + h / 2),
            ], true),
            Paint()..color = (row * 3 + col * 5) % 4 == 0 ? tileLight : tile,
          )
          ..drawPath(Path()..addPolygon(top, false), edge);
      }
    }
    final center = Offset(size.width / 2, size.height * 0.36);
    final radius = size.width * 0.75;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          colors: [glow.withValues(alpha: 0.3), glow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(_HexPainter old) =>
      old.tile != tile ||
      old.tileLight != tileLight ||
      old.line != line ||
      old.glow != glow;
}

/// Hexágonos em gelo, que escurecem para baixo, atrás do conteúdo da tela.
class GameBackground extends StatelessWidget {
  const GameBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const HexBackdrop(),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, 0.25, 0.7, 1],
            colors: [
              Color(0x6607090F),
              Color(0x3307090F),
              Color(0xCC07090F),
              AppColors.ink,
            ],
          ),
        ),
      ),
      child,
    ],
  );
}

/// Tela aberta por cima das abas: voltar e nome no alto, conteúdo que rola e
/// a ação principal sempre à vista embaixo.
class GamePage extends StatelessWidget {
  const GamePage({
    super.key,
    this.title,
    this.trailing,
    this.action,
    required this.children,
  });

  /// Nulo deixa a tela sem barra no alto.
  final String? title;
  final Widget? trailing;
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.ink,
    body: GameBackground(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                if (title case final title?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        const GameBack(),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: WholeWords(
                              child: Text(
                                title.toUpperCase(),
                                style: Theme.of(context).textTheme.displayLarge
                                    ?.copyWith(fontSize: 32),
                              ),
                            ),
                          ),
                        ),
                        ?trailing,
                      ],
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, area) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: ConstrainedBox(
                        // Sem barra no alto, o conteúdo fica no meio.
                        constraints: BoxConstraints(
                          minHeight: title == null
                              ? (area.maxHeight - 24).clamp(0, double.infinity)
                              : 0,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                    ),
                  ),
                ),
                if (action case final action?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                    child: SizedBox(height: 76, child: action),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Tecla de voltar.
class GameBack extends StatelessWidget {
  const GameBack({super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: MaterialLocalizations.of(context).backButtonTooltip,
    excludeFromSemantics: true,
    child: SizedBox(
      width: 48,
      height: 50,
      child: GameKey(
        label: MaterialLocalizations.of(context).backButtonTooltip,
        depth: 4,
        border: AppColors.line,
        onTap: () => Navigator.of(context).maybePop(),
        child: const Center(child: Icon(Icons.arrow_back, size: 22)),
      ),
    ),
  );
}

/// Ícone com uma frase curta embaixo, para usar em fileira.
class HintTile extends StatelessWidget {
  const HintTile(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      children: [
        Icon(icon, size: 24, color: AppColors.ice),
        const SizedBox(height: 6),
        WholeWords(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontSize: 13, height: 1.3),
          ),
        ),
      ],
    ),
  );
}

/// Peças lado a lado, todas da mesma altura.
class TileRow extends StatelessWidget {
  const TileRow(this.tiles, {super.key});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, tile) in tiles.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: tile),
        ],
      ],
    ),
  );
}
