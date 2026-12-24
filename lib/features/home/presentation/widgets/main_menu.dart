import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_icons.dart';

enum MainTab {
  market('Mercado', Icons.storefront_outlined),
  hunter('Caçador', Icons.person_outline),
  play('Jogar', null),
  missions('Missões', Icons.checklist),
  clan('Clã', null);

  const MainTab(this.label, this.icon);

  final String label;

  /// Nulo para quem tem símbolo próprio.
  final IconData? icon;
}

/// Menu do app. A aba aberta fica mais larga e mais alta; Jogar é o centro.
class MainMenu extends StatelessWidget {
  const MainMenu({
    super.key,
    required this.selected,
    required this.onChanged,
    this.notices = const {},
  });

  final MainTab selected;
  final ValueChanged<MainTab> onChanged;

  /// Quantas coisas esperam pela pessoa em cada aba.
  final Map<MainTab, int> notices;

  static const _bar = 68.0;
  static const _rise = 10.0;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SizedBox(
        height: _bar + _rise + safe,
        child: Stack(
          children: [
            const Positioned.fill(
              top: _rise,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.line)),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final tab in MainTab.values)
                  Expanded(
                    flex: tab == selected ? 145 : 100,
                    child: _item(context, tab, safe),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext context, MainTab tab, double safe) {
    final active = tab == selected;
    final color = active ? AppColors.ice : AppColors.muted;
    final size = active ? 30.0 : 25.0;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(tab),
        child: Container(
          height: _bar + safe + (active ? _rise : 0),
          padding: EdgeInsets.only(bottom: safe),
          decoration: active
              ? const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.chosen, Color(0xFF142338)],
                  ),
                  border: Border(
                    top: BorderSide(color: AppColors.ice, width: 3),
                  ),
                )
              : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CountBadge(
                notices[tab] ?? 0,
                child: switch (tab) {
                  MainTab.play => GameIcon(
                    GameSymbol.swords,
                    size: active ? 36 : 28,
                  ),
                  MainTab.clan => GameIcon(
                    GameSymbol.clan,
                    size: size,
                    color: color,
                  ),
                  _ => Icon(tab.icon, color: color, size: size),
                },
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: active ? 14 : 12,
                      color: active ? AppColors.text : AppColors.muted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
