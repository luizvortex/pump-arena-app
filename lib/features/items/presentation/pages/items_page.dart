import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/segments.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';
import '../../domain/item.dart';
import '../widgets/item_tile.dart';

/// Equipamento, forja e mercado.
class ItemsPage extends StatefulWidget {
  const ItemsPage({super.key, required this.hunter, required this.gold});

  final Hunter hunter;
  final int gold;

  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  int _part = 0;

  @override
  Widget build(BuildContext context) => TabBody(
    children: [
      TabTitle('ITENS', gold: widget.gold),
      const SizedBox(height: 14),
      Segments(
        labels: const ['Equipamento', 'Forja', 'Mercado'],
        selected: _part,
        onChanged: (part) => setState(() => _part = part),
      ),
      const SizedBox(height: 16),
      ...switch (_part) {
        0 => _equipment(context),
        1 => const [
          _Later(
            icon: Icons.hardware_outlined,
            title: 'Forja',
            detail: 'Junte materiais e feitos para criar e melhorar itens.',
          ),
        ],
        _ => const [
          _Later(
            icon: Icons.storefront_outlined,
            title: 'Mercado',
            detail: 'Venda e compre itens de outros Caçadores.',
          ),
        ],
      },
    ],
  );

  List<Widget> _equipment(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bonus = Sample.equipped.values.fold(
      0,
      (sum, item) => sum + item.rarity.bonus,
    );
    Widget column(List<ItemSlot> slots) => Expanded(
      flex: 5,
      child: Column(
        children: [
          for (final (i, slot) in slots.indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            ItemTile(slot: slot, item: Sample.equipped[slot]),
          ],
        ],
      ),
    );
    return [
      Row(
        children: [
          column(const [ItemSlot.weapon, ItemSlot.gloves, ItemSlot.ring]),
          const SizedBox(width: 12),
          Expanded(
            flex: 11,
            child: AspectRatio(
              aspectRatio: 0.7,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: AvatarView(
                    avatar: widget.hunter.avatar,
                    radius: 0,
                    accent: widget.hunter.hunterClass.color,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          column(const [ItemSlot.helmet, ItemSlot.armor, ItemSlot.boots]),
        ],
      ),
      const SizedBox(height: 14),
      SurfaceCard(
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Bônus total',
                style: text.labelLarge?.copyWith(fontSize: 15),
              ),
            ),
            Text(
              '+$bonus% de dano',
              style: text.labelLarge?.copyWith(
                fontSize: 15,
                color: AppColors.ice,
              ),
            ),
          ],
        ),
      ),
      SectionTitle(
        'Mochila',
        trailing: Text(
          '${Sample.bag.length} de ${Sample.bagSize}',
          style: text.bodyLarge?.copyWith(fontSize: 14),
        ),
      ),
      const SizedBox(height: 12),
      GridView.count(
        crossAxisCount: 4,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final item in Sample.bag) ItemTile(slot: item.slot, item: item),
        ],
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          for (final rarity in Rarity.values)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: rarity.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  rarity.label,
                  style: text.bodyLarge?.copyWith(fontSize: 13, height: 1.3),
                ),
              ],
            ),
        ],
      ),
      const SizedBox(height: 22),
      const SampleNotice(text: 'Os itens ainda são de exemplo'),
    ];
  }
}

/// Parte que ainda não existe.
class _Later extends StatelessWidget {
  const _Later({required this.icon, required this.title, required this.detail});

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 72),
      child: Column(
        children: [
          IconTile(icon, size: 84),
          const SizedBox(height: 20),
          Text(title, style: text.titleLarge),
          const SizedBox(height: 8),
          Text(detail, textAlign: TextAlign.center, style: text.bodyLarge),
          const SizedBox(height: 14),
          Text(
            'Em breve',
            style: text.labelLarge?.copyWith(color: AppColors.ice),
          ),
        ],
      ),
    );
  }
}
