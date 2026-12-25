import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../hunter/domain/hunter_class.dart';
import '../../domain/attribute.dart';
import '../../domain/attribute_effect.dart';
import '../../domain/progress.dart';

/// Atributos e, quando há pontos, a distribuição deles.
class AttributesPanel extends StatefulWidget {
  const AttributesPanel({
    super.key,
    required this.progress,
    required this.hunterClass,
    required this.onSpend,
  });

  final Progress progress;
  final HunterClass hunterClass;
  final ValueChanged<Map<Attribute, int>> onSpend;

  @override
  State<AttributesPanel> createState() => _AttributesPanelState();
}

class _AttributesPanelState extends State<AttributesPanel> {
  /// Escolha ainda não confirmada.
  final _draft = <Attribute, int>{};

  int get _chosen => _draft.values.fold(0, (sum, n) => sum + n);
  int get _left => widget.progress.points - _chosen;

  @override
  void didUpdateWidget(AttributesPanel old) {
    super.didUpdateWidget(old);
    if (_left < 0) _draft.clear();
  }

  void _change(Attribute attribute, int by) =>
      setState(() => _draft[attribute] = (_draft[attribute] ?? 0) + by);

  void _confirm() {
    widget.onSpend(Map.of(_draft));
    setState(_draft.clear);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final values = {
      for (final a in Attribute.values)
        a: widget.progress.valueOf(a, widget.hunterClass) + (_draft[a] ?? 0),
    };
    // A escala cresce junto, para a barra nunca ficar cheia de vez.
    final top = (values.values.reduce(max) ~/ 10 + 1) * 10;
    final spending = widget.progress.points > 0;
    final rows = [
      for (final MapEntry(key: attribute, :value) in values.entries)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: WholeWords(
                            child: Text(
                              attribute.label,
                              style: text.bodyLarge?.copyWith(
                                fontSize: 15,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$value',
                          style: text.labelLarge?.copyWith(
                            fontSize: 16,
                            color: (_draft[attribute] ?? 0) > 0
                                ? AppColors.gold
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Meter(value / top, color: AppColors.fire),
                    const SizedBox(height: 4),
                    Text(
                      AttributeEffect.describe(
                        attribute,
                        widget.progress.earned(attribute) +
                            (_draft[attribute] ?? 0),
                      ),
                      style: text.bodyLarge?.copyWith(
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (spending) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Tirar de ${attribute.label}',
                  onPressed: (_draft[attribute] ?? 0) > 0
                      ? () => _change(attribute, -1)
                      : null,
                  icon: const Icon(Icons.remove),
                  color: AppColors.muted,
                ),
                IconButton(
                  tooltip: 'Somar em ${attribute.label}',
                  onPressed: _left > 0 ? () => _change(attribute, 1) : null,
                  icon: const Icon(Icons.add),
                  color: AppColors.ink,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    disabledBackgroundColor: AppColors.raised,
                  ),
                ),
              ],
            ],
          ),
        ),
    ];
    if (!spending) return Column(children: rows);
    return SurfaceCard(
      border: AppColors.gold.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(switch (_left) {
            0 => 'Tudo distribuído',
            1 => '1 ponto para distribuir',
            final n => '$n pontos para distribuir',
          }, style: text.labelLarge?.copyWith(color: AppColors.gold)),
          ...rows,
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _chosen > 0 ? _confirm : null,
            child: const Text('CONFIRMAR'),
          ),
        ],
      ),
    );
  }
}
