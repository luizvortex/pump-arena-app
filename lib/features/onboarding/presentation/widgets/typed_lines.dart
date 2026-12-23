import 'package:flutter/material.dart';

/// Linhas que surgem letra a letra, já ocupando o espaço final.
class TypedLines extends StatefulWidget {
  const TypedLines({
    super.key,
    required this.lines,
    required this.running,
    required this.onDone,
  });

  final List<(String, TextStyle?)> lines;

  /// Começa quando vira verdadeiro.
  final bool running;
  final VoidCallback onDone;

  @override
  State<TypedLines> createState() => TypedLinesState();
}

class TypedLinesState extends State<TypedLines>
    with SingleTickerProviderStateMixin {
  /// Pausa entre linhas, medida em letras.
  static const _pause = 14;

  late final int _length = widget.lines.fold(
    0,
    (sum, line) => sum + line.$1.length + _pause,
  );
  late final _typing =
      AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 28 * _length),
      )..addStatusListener((status) {
        if (status.isCompleted) widget.onDone();
      });

  /// Mostra tudo de uma vez.
  void finish() => _typing.value = 1;

  @override
  void didUpdateWidget(TypedLines oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.running || oldWidget.running) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) finish();
      });
    } else {
      _typing.forward();
    }
  }

  @override
  void dispose() {
    _typing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.lines.map((line) => line.$1).join(' '),
    excludeSemantics: true,
    child: AnimatedBuilder(
      animation: _typing,
      builder: (context, _) {
        var left = (_typing.value * _length).round();
        return Column(
          children: [
            for (final (i, (text, style)) in widget.lines.indexed) ...[
              if (i > 0) const SizedBox(height: 16),
              () {
                final shown = left.clamp(0, text.length);
                left -= text.length + _pause;
                return Text.rich(
                  TextSpan(
                    text: text.substring(0, shown),
                    children: [
                      TextSpan(
                        text: text.substring(shown),
                        style: const TextStyle(
                          color: Colors.transparent,
                          shadows: [],
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: style,
                );
              }(),
            ],
          ],
        );
      },
    ),
  );
}
