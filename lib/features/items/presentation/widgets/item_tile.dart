import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/item.dart';
import 'item_icon.dart';

/// Espaço de item. A cor e as estrelas são a raridade; vazio, fica apagado.
class ItemTile extends StatelessWidget {
  const ItemTile({super.key, required this.slot, this.item});

  final ItemSlot slot;
  final Item? item;

  @override
  Widget build(BuildContext context) {
    final item = this.item;
    return Semantics(
      button: item != null,
      label: item == null
          ? '${slot.label}, vazio'
          : '${item.name}, ${item.rarity.label}',
      child: AspectRatio(
        aspectRatio: 1,
        child: Material(
          color: Color.lerp(AppColors.surface, item?.rarity.color, 0.16),
          shape: BeveledRectangleBorder(
            borderRadius: BorderRadius.circular(9),
            side: BorderSide(
              color: item?.rarity.color ?? AppColors.line,
              width: item == null ? 1 : 2,
            ),
          ),
          child: InkWell(
            onTap: item == null ? null : () => showItem(context, item),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  Expanded(
                    child: FittedBox(
                      child: Padding(
                        padding: const EdgeInsets.all(5),
                        child: ItemIcon(
                          slot,
                          color: item == null ? const Color(0xFF465069) : null,
                        ),
                      ),
                    ),
                  ),
                  if (item != null)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          for (var i = 0; i <= item.rarity.index; i++)
                            Icon(Icons.star, size: 9, color: item.rarity.color),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Detalhe do item, com a raridade escrita por extenso.
void showItem(BuildContext context, Item item) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: AppColors.surface,
  showDragHandle: true,
  builder: (context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ItemSummary(item, iconSize: 84),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                SampleNotice.tell(context);
              },
              child: const Text('EQUIPAR'),
            ),
          ],
        ),
      ),
    );
  },
);

/// Ícone, raridade, nome e bônus.
class ItemSummary extends StatelessWidget {
  const ItemSummary(this.item, {super.key, this.iconSize = 62});

  final Item item;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.raised,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ItemIcon(item.slot, size: iconSize * 0.58),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.rarity.label.toUpperCase()} · ${item.slot.label}',
                style: text.labelLarge?.copyWith(
                  fontSize: 13,
                  color: item.rarity.color,
                ),
              ),
              const SizedBox(height: 3),
              Text(item.name, style: text.labelLarge?.copyWith(fontSize: 17)),
              const SizedBox(height: 2),
              Text(
                '+${item.rarity.bonus}% de dano',
                style: text.bodyLarge?.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
