import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../hunter/domain/hunter_class.dart';
import '../../../hunter/presentation/widgets/class_emblem.dart';

/// Sorteio da classe: os símbolos giram, freiam e um deles se acende.
class ClassDraw extends StatefulWidget {
  const ClassDraw({
    super.key,
    required this.result,
    required this.revealed,
    required this.onRevealed,
  });

  /// Nulo até o sorteio começar.
  final HunterClass? result;

  /// Verdadeiro para quem volta a este passo com a classe já revelada.
  final bool revealed;
  final VoidCallback onRevealed;

  @override
  State<ClassDraw> createState() => _ClassDrawState();
}

class _ClassDrawState extends State<ClassDraw> with TickerProviderStateMixin {
  late final _spin =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 3000),
        value: widget.revealed ? 1 : 0,
      )..addStatusListener((status) {
        if (!status.isCompleted) return;
        HapticFeedback.heavyImpact();
        if (MediaQuery.disableAnimationsOf(context)) {
          _reveal.value = 1;
        } else {
          _reveal.forward();
        }
        widget.onRevealed();
      });
  late final _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: widget.revealed ? 1 : 0,
  );

  /// Classe que está sendo trocada: a roda parte dela.
  HunterClass? _previous;

  @override
  void initState() {
    super.initState();
    // A pessoa voltou antes de a roda parar: ela gira de novo.
    if (widget.result != null && !widget.revealed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _roll();
      });
    }
  }

  @override
  void didUpdateWidget(ClassDraw old) {
    super.didUpdateWidget(old);
    if (widget.result == null || widget.result == old.result) return;
    _previous = old.result;
    _roll();
  }

  void _roll() {
    _reveal.value = 0;
    _spin.value = 0;
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _spin.forward(from: 1);
      });
    } else {
      _spin.forward();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_spin, _reveal]),
    builder: (context, _) {
      final result = widget.result;
      return Column(
        children: [
          SizedBox(height: 190, child: _reel()),
          if (result != null && _reveal.value > 0)
            Opacity(
              opacity: Curves.easeOut.transform(_reveal.value),
              child: _details(context, result),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Text(
                _previous == null
                    ? 'Guerreiro, Monge ou Bárbaro. A chance é igual para '
                          'as três.'
                    : 'O Sistema procura outro chamado para você.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
        ],
      );
    },
  );

  Widget _reel() {
    const classes = HunterClass.values;
    // Termina com o resultado no centro, depois de cinco voltas.
    final end = classes.length * 5 + (widget.result?.index ?? 0);
    final start = _previous?.index ?? 0;
    final position =
        start + Curves.easeOutQuart.transform(_spin.value) * (end - start);
    final flash = _reveal.isAnimating ? 1 - _reveal.value : 0.0;
    return Stack(
      alignment: Alignment.center,
      children: [
        for (
          var slot = position.floor() - 1;
          slot <= position.ceil() + 1;
          slot++
        )
          () {
            final offset = slot - position;
            final hunterClass = classes[slot % classes.length];
            final center = (1 - offset.abs()).clamp(0.0, 1.0);
            return Transform.translate(
              offset: Offset(offset * 132, 0),
              child: Opacity(
                opacity:
                    ((1.7 - offset.abs()).clamp(0.0, 1.0)) *
                    (1 - _reveal.value * (1 - center)),
                child: Transform.scale(
                  scale: 0.66 + 0.34 * center,
                  child: Container(
                    width: 150,
                    height: 178,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Color.lerp(
                          AppColors.line,
                          hunterClass.color,
                          center * _reveal.value,
                        )!,
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: hunterClass.color.withValues(
                            alpha: 0.6 * center * _reveal.value,
                          ),
                          blurRadius: 20 + 60 * flash,
                          spreadRadius: 26 * flash,
                        ),
                      ],
                    ),
                    child: ClassEmblem(hunterClass: hunterClass, size: 104),
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }

  Widget _details(BuildContext context, HunterClass result) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        const SizedBox(height: 16),
        Transform.scale(
          scale: 1 + 0.4 * pow(1 - _reveal.value, 3),
          child: WholeWords(
            child: Text(
              result.label.toUpperCase(),
              textAlign: TextAlign.center,
              style: text.displayLarge?.copyWith(
                fontSize: 52,
                color: result.color,
              ),
            ),
          ),
        ),
        Text(
          result.motto,
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: AppColors.text),
        ),
        const SizedBox(height: 4),
        Text(
          result.bonus,
          style: text.labelLarge?.copyWith(fontSize: 15, color: result.color),
        ),
        const SizedBox(height: 6),
        ClassRadar(
          hunterClass: result,
          progress: Curves.easeOutBack.transform(_reveal.value),
        ),
      ],
    );
  }
}
