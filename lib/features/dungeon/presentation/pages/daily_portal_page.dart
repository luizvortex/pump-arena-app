import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../pose/presentation/pages/position_guide_page.dart';
import '../../../progress/domain/progress.dart';
import '../../data/daily_portal_store.dart';
import '../../domain/daily_portal.dart';
import '../widgets/portal_frame.dart';

/// Diante do portal de hoje: a regra, antes de entrar.
class DailyPortalPage extends StatefulWidget {
  const DailyPortalPage({
    super.key,
    required this.portal,
    this.demo = false,
    this.clock,
  });

  final DailyPortal portal;
  final bool demo;

  /// Só para testes: que horas são.
  final DateTime Function()? clock;

  @override
  State<DailyPortalPage> createState() => _DailyPortalPageState();
}

class _DailyPortalPageState extends State<DailyPortalPage> {
  late final _store = DailyPortalStore(
    scope: widget.demo ? 'demonstracao' : 'progresso',
  );

  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;
  late DailyPortal _portal = widget.portal;

  /// Nulo enquanto carrega.
  int? _defeated;

  @override
  void initState() {
    super.initState();
    // Em segundo plano o tempo do Timer pode não andar.
    _lifecycle = AppLifecycleListener(onShow: _renew);
    if (!_renew()) unawaited(_load());
    _waitMidnight();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  DateTime get _now => (widget.clock ?? DateTime.now)();

  void _waitMidnight() {
    final left = DailyPortal.timeLeft(_now) + const Duration(seconds: 1);
    _midnight = Timer(left, () {
      _renew();
      _waitMidnight();
    });
  }

  Future<void> _load() async {
    final portal = _portal;
    final defeated = await _store.load(portal);
    if (mounted && portal == _portal) setState(() => _defeated = defeated);
  }

  /// Depois da meia-noite, troca pelo portal de hoje. Verdadeiro se trocou.
  bool _renew() {
    final now = _now;
    if (_portal.isOpenAt(now)) return false;
    setState(() {
      _portal = DailyPortal.of(now);
      _defeated = null;
    });
    unawaited(_load());
    return true;
  }

  /// [portal] é o da luta: quem já estava nele na virada vai até o fim.
  void _onDefeated(DailyPortal portal, int count) {
    if (portal == _portal) setState(() => _defeated = count);
    unawaited(_store.save(portal, count));
  }

  void _enter(int defeated) {
    if (_renew()) return;
    final portal = _portal;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PositionGuidePage(
            dungeon: portal.dungeon,
            startAt: defeated,
            onDefeated: (count) => _onDefeated(portal, count),
            demo: widget.demo,
            clock: widget.clock,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final portal = _portal;
    final defeated = _defeated;
    final done = (defeated ?? 0) >= portal.enemies;
    final exercise = portal.exercise.singular;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.45),
            radius: 0.9,
            colors: [
              Color.lerp(
                AppColors.ink,
                done ? AppColors.muted : AppColors.danger,
                0.28,
              )!,
              AppColors.ink,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
                    child: Column(
                      children: [
                        PortalFrame(
                          scene: portal.dungeon.floors.single.scene,
                          color: AppColors.danger,
                          open: !done,
                          seed: portal.day.day,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'PORTAL DO DIA',
                          style: text.labelLarge?.copyWith(
                            letterSpacing: 3,
                            color: AppColors.danger,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          done ? 'FECHADO' : portal.rule.title.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: text.displayLarge?.copyWith(
                            fontSize: 42,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          done
                              ? 'Outro se abre amanhã, com outra regra.'
                              : portal.rule.description,
                          textAlign: TextAlign.center,
                          style: text.titleLarge?.copyWith(
                            fontSize: 19,
                            height: 1.4,
                          ),
                        ),
                        if (!done) ...[
                          const SizedBox(height: 24),
                          Text(
                            '${exercise[0].toUpperCase()}'
                            '${exercise.substring(1)} · '
                            '${(defeated ?? 0) > 0 ? '$defeated de ${portal.enemies} inimigos derrotados' : '${portal.enemies} inimigos'}',
                            textAlign: TextAlign.center,
                            style: text.bodyLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '+${Progress.xpPerPortal} XP e '
                            '+${Progress.goldPerPortal} de ouro ao fechar',
                            textAlign: TextAlign.center,
                            style: text.labelLarge?.copyWith(
                              color: AppColors.gold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: ElevatedButton(
                  onPressed: defeated == null
                      ? null
                      : done
                      ? () => Navigator.of(context).pop()
                      : () => _enter(defeated),
                  child: Text(
                    done
                        ? 'VOLTAR'
                        : (defeated ?? 0) > 0
                        ? 'CONTINUAR'
                        : 'ENTRAR NO PORTAL',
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
