import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../hunter/domain/hunter_class.dart';
import '../../../hunter/presentation/widgets/class_emblem.dart';

/// Compra da troca de classe: a pessoa escolhe qual quer, sem sorteio.
/// Devolve a escolhida, ou nulo se desistiu.
Future<HunterClass?> chooseClass(BuildContext context, HunterClass current) =>
    showModalBottomSheet<HunterClass>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _ClassChoice(current),
    );

class _ClassChoice extends StatefulWidget {
  const _ClassChoice(this.current);

  final HunterClass current;

  @override
  State<_ClassChoice> createState() => _ClassChoiceState();
}

class _ClassChoiceState extends State<_ClassChoice> {
  HunterClass? _chosen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final chosen = _chosen;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ESCOLHA SUA CLASSE',
              style: text.displayLarge?.copyWith(fontSize: 30),
            ),
            const SizedBox(height: 4),
            Text(
              'Você leva exatamente a que escolher. Aqui não há sorteio.',
              style: text.bodyLarge?.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 16),
            for (final c in HunterClass.values) ...[
              _option(text, c),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            ElevatedButton(
              onPressed: chosen == null
                  ? null
                  : () => Navigator.of(context).pop(chosen),
              child: Text(
                chosen == null
                    ? 'ESCOLHA UMA CLASSE'
                    : 'SER ${chosen.label.toUpperCase()} · '
                          '${HunterClass.choicePrice}',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(TextTheme text, HunterClass c) {
    final owned = c == widget.current;
    final selected = c == _chosen;
    return Semantics(
      button: true,
      enabled: !owned,
      selected: selected,
      child: Material(
        color: AppColors.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? c.color : AppColors.line,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: owned ? null : () => setState(() => _chosen = c),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Opacity(
                  opacity: owned ? 0.5 : 1,
                  child: ClassEmblem(hunterClass: c, size: 56),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.label,
                        style: text.labelLarge?.copyWith(
                          fontSize: 18,
                          color: owned ? AppColors.muted : c.color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      WholeWords(
                        child: Text(
                          owned ? 'Sua classe atual' : c.bonus,
                          style: text.bodyLarge?.copyWith(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected) Icon(Icons.check_circle, color: c.color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
