import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tecla com espessura: afunda quando apertada. Base dos botões do jogo.
class GameKey extends StatefulWidget {
  const GameKey({
    super.key,
    required this.child,
    required this.onTap,
    this.face = AppColors.raised,
    this.edge = const Color(0xFF0C1019),
    this.border,
    this.radius = 16,
    this.depth = 6,
    this.glow,
    this.label,
  });

  final Widget child;

  /// Nulo deixa o botão sem ação.
  final VoidCallback? onTap;
  final Color face;

  /// Lateral da tecla, que aparece embaixo.
  final Color edge;
  final Color? border;
  final double radius;
  final double depth;
  final Color? glow;

  /// O que o leitor de tela diz no lugar do conteúdo.
  final String? label;

  @override
  State<GameKey> createState() => _GameKeyState();
}

class _GameKeyState extends State<GameKey> {
  bool _down = false;

  void _press(bool down) => setState(() => _down = down);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    final sunk = _down ? widget.depth * 0.7 : 0.0;
    final onTap = widget.onTap;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.label == null ? null : onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onTapDown: onTap == null ? null : (_) => _press(true),
        onTapUp: onTap == null ? null : (_) => _press(false),
        onTapCancel: onTap == null ? null : () => _press(false),
        child: Padding(
          padding: EdgeInsets.only(top: sunk),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.edge,
              borderRadius: radius,
              boxShadow: [
                if (widget.glow case final glow?)
                  BoxShadow(color: glow, blurRadius: 22),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.only(bottom: widget.depth - sunk),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.face,
                  borderRadius: radius,
                  border: switch (widget.border) {
                    final color? => Border.all(color: color),
                    null => null,
                  },
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A ação principal da tela.
class GameButton extends StatelessWidget {
  const GameButton({
    super.key,
    required this.title,
    required this.onTap,
    this.detail,
    this.color = AppColors.ice,
  });

  final String title;
  final String? detail;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final active = onTap != null;
    final ink = active ? AppColors.ink : AppColors.muted;
    return GameKey(
      onTap: onTap,
      face: active ? color : AppColors.raised,
      edge: active
          ? Color.lerp(color, AppColors.ink, 0.32)!
          : const Color(0xFF0C1019),
      glow: active ? color.withValues(alpha: 0.3) : null,
      depth: 7,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  title,
                  style: text.displayLarge?.copyWith(fontSize: 36, color: ink),
                ),
                if (detail case final detail?)
                  Text(
                    detail,
                    style: text.labelLarge?.copyWith(fontSize: 13, color: ink),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Atalho ao lado da ação principal.
class GameTile extends StatelessWidget {
  const GameTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.border = AppColors.line,
    this.opens = false,
  });

  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final Color border;

  /// Mostra a setinha de quem abre uma escolha.
  final bool opens;

  @override
  Widget build(BuildContext context) => GameKey(
    onTap: onTap,
    border: border,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              if (opens)
                Row(children: [icon, const Icon(Icons.arrow_drop_down)])
              else
                icon,
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Quantos avisos esperam em um botão ou aba.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key, required this.child});

  /// Zero esconde.
  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: count > 0,
    backgroundColor: AppColors.gold,
    textColor: AppColors.ink,
    textStyle: Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: 11, height: 1),
    label: Text('$count'),
    child: child,
  );
}
