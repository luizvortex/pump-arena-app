import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

enum MainTab {
  start('Início', Icons.home_outlined),
  missions('Missões', Icons.checklist),
  portals('Portais', null),
  hunter('Caçador', Icons.person_outline),
  market('Mercado', Icons.storefront_outlined);

  const MainTab(this.label, this.icon);

  final String label;

  /// Nulo no portal, que tem símbolo próprio.
  final IconData? icon;
}

/// Menu do app. O portal fica no centro e salta da barra: é a ação principal.
class MainMenu extends StatelessWidget {
  const MainMenu({
    super.key,
    required this.selected,
    required this.onChanged,
    this.notice,
  });

  final MainTab selected;
  final ValueChanged<MainTab> onChanged;

  /// Aba com algo esperando pela pessoa.
  final MainTab? notice;

  static const _bar = 68.0;
  static const _rise = 22.0;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SizedBox(
        height: _bar + _rise + safe,
        child: Stack(
          children: [
            Positioned.fill(
              top: _rise,
              child: const ColoredBox(color: AppColors.surface),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: safe),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final tab in MainTab.values)
                    Expanded(child: _item(context, tab)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext context, MainTab tab) {
    final active = tab == selected;
    final color = active ? AppColors.ice : AppColors.muted;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(tab),
        child: SizedBox(
          height: tab.icon == null ? _bar + _rise : _bar,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (tab.icon case final icon?)
                Badge(
                  isLabelVisible: tab == notice,
                  backgroundColor: AppColors.gold,
                  smallSize: 9,
                  child: Icon(icon, color: color, size: 26),
                )
              else
                _PortalMark(active: active),
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 12,
                      color: color,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}

class _PortalMark extends StatelessWidget {
  const _PortalMark({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    width: 56,
    height: 56,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: active ? AppColors.ice : AppColors.raised,
      border: Border.all(color: AppColors.ink, width: 3),
    ),
    child: Container(
      width: 20,
      height: 30,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.elliptical(10, 15)),
        border: Border.all(
          color: active ? AppColors.ink : AppColors.ice,
          width: 4,
        ),
      ),
    ),
  );
}
