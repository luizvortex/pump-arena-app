import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../progress/domain/progress.dart';
import '../../data/daily_portal_store.dart';
import '../../data/dungeon_progress_store.dart';
import '../../domain/daily_portal.dart';
import '../pages/daily_portal_page.dart';
import 'portal_frame.dart';

/// O portal de hoje: regra, exercício e prazo. Os inimigos são surpresa.
class DailyPortalCard extends StatefulWidget {
  const DailyPortalCard({super.key, this.demo = false, this.clock});

  final bool demo;

  /// Só para testes: que horas são.
  final DateTime Function()? clock;

  @override
  State<DailyPortalCard> createState() => _DailyPortalCardState();
}

class _DailyPortalCardState extends State<DailyPortalCard> {
  late final _store = DailyPortalStore(
    scope: widget.demo ? 'demonstracao' : 'progresso',
  );
  late final AppLifecycleListener _lifecycle;
  late final Timer _minute;

  late DailyPortal _portal = DailyPortal.of(_now);

  /// Inimigos derrotados; nulo enquanto carrega.
  int? _defeated;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    DungeonProgressStore.saves.addListener(_load);
    _lifecycle = AppLifecycleListener(onShow: _load);
    // Para o prazo andar e o portal trocar à meia-noite.
    _minute = Timer.periodic(const Duration(minutes: 1), (_) => _load());
    unawaited(_load());
  }

  @override
  void dispose() {
    _minute.cancel();
    _lifecycle.dispose();
    DungeonProgressStore.saves.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final portal = DailyPortal.of(_now);
    final defeated = await _store.load(portal);
    if (!mounted) return;
    setState(() {
      _portal = portal;
      _defeated = defeated;
    });
  }

  static String _left(Duration left) => left.inHours >= 1
      ? 'Fecha em ${left.inHours} h'
      : 'Fecha em ${left.inMinutes + 1} min';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final small = text.bodyLarge?.copyWith(fontSize: 14, height: 1.35);
    final defeated = _defeated ?? 0;
    final done = defeated >= _portal.enemies;
    final color = done ? AppColors.muted : AppColors.danger;
    final exercise = _portal.exercise.singular;
    final radius = BorderRadius.circular(22);
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: color.withValues(alpha: 0.45), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: done || _defeated == null
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      DailyPortalPage(portal: _portal, demo: widget.demo),
                ),
              ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                height: 138,
                child: FittedBox(
                  child: PortalFrame(
                    scene: _portal.dungeon.floors.single.scene,
                    color: color,
                    open: !done,
                    seed: _portal.day.day,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PORTAL DO DIA',
                      style: text.labelLarge?.copyWith(
                        fontSize: 13,
                        letterSpacing: 2,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      done ? 'FECHADO' : _portal.rule.title.toUpperCase(),
                      style: text.displayLarge?.copyWith(
                        fontSize: 26,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (done)
                      Text(
                        'Outro se abre amanhã, com outra regra.',
                        style: small,
                      )
                    else ...[
                      Text(
                        [
                          '${exercise[0].toUpperCase()}'
                              '${exercise.substring(1)}',
                          _left(DailyPortal.timeLeft(_now)),
                        ].join(' · '),
                        style: small,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        defeated > 0
                            ? '$defeated de ${_portal.enemies} derrotados'
                            : '+${Progress.xpPerPortal} XP · '
                                  '+${Progress.goldPerPortal} de ouro',
                        style: text.labelLarge?.copyWith(
                          fontSize: 14,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!done)
                const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
