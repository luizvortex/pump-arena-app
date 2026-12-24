import 'package:flutter/material.dart';

import '../../../../core/sample/sample_data.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/ranked.dart';
import '../widgets/prize_icon.dart';

/// A subida inteira, de baixo para cima, com o prêmio de cada etapa. Os
/// andares não mostram o que têm.
class RankedPathPage extends StatefulWidget {
  const RankedPathPage(this.ranked, {super.key});

  final Ranked ranked;

  @override
  State<RankedPathPage> createState() => _RankedPathPageState();
}

class _RankedPathPageState extends State<RankedPathPage> {
  final _me = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Abre onde a pessoa está.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_me.currentContext case final context?) {
        Scrollable.ensureVisible(context, alignment: 0.68);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ranked = widget.ranked;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.ink,
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Text(
          'ANDARES',
          style: text.displayLarge?.copyWith(fontSize: 32),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/game/scenes/cripta-esqueletos.webp',
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation(0.16),
              excludeFromSemantics: true,
            ),
          ),
          SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          children: [
                            for (final (i, stage)
                                in Ranked.stages.indexed.toList().reversed) ...[
                              _Rung(
                                filled: ranked.shields >= stage.shields,
                                number: stage.shields,
                                child: stage.prize == StagePrize.floor
                                    ? _FloorGate(
                                        i ~/ Ranked.stagesPerFloor + 2,
                                        stage: stage,
                                        ranked: ranked,
                                      )
                                    : _StageCard(
                                        stage,
                                        ranked: ranked,
                                        mirrored: i.isOdd,
                                      ),
                              ),
                              // Entre o último degrau alcançado e o próximo.
                              if (ranked.shields < stage.shields &&
                                  ranked.shields >=
                                      stage.shields - Ranked.shieldsPerStage)
                                _Me(ranked.shields, key: _me),
                            ],
                            const _Rung(
                              filled: true,
                              number: 0,
                              child: _Start(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 10, 20, 10),
                  child: SampleNotice(
                    text: 'Modelo: prêmios e escudos de exemplo',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Trecho da subida: a barra, a marca de escudos e o prêmio.
class _Rung extends StatelessWidget {
  const _Rung({
    required this.filled,
    required this.number,
    required this.child,
  });

  final bool filled;
  final int number;
  final Widget child;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(width: 14),
        _Rail(filled: filled),
        SizedBox(
          width: 60,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$number',
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 20,
                  color: filled ? AppColors.text : AppColors.muted,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 20, 12),
            child: child,
          ),
        ),
      ],
    ),
  );
}

class _Rail extends StatelessWidget {
  const _Rail({required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 14,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: filled ? null : AppColors.raised,
        gradient: filled
            ? const LinearGradient(colors: [Color(0xFF7BE6FF), AppColors.ice])
            : null,
      ),
    ),
  );
}

/// Onde a pessoa está agora.
class _Me extends StatelessWidget {
  const _Me(this.shields, {super.key});

  final int shields;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(width: 14),
        const _Rail(filled: true),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.fromLTRB(0, 0, 20, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: const BoxDecoration(
                color: AppColors.ice,
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(10),
                ),
              ),
              child: Text(
                'Você · $shields',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 14,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _StageCard extends StatelessWidget {
  const _StageCard(this.stage, {required this.ranked, required this.mirrored});

  final Stage stage;
  final Ranked ranked;
  final bool mirrored;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final received = ranked.received(stage);
    final next = stage == ranked.next;
    final missing = stage.shields - ranked.shields;
    return Opacity(
      opacity: received ? 0.75 : 1,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: next ? AppColors.ice : AppColors.line,
            width: next ? 2 : 1,
          ),
        ),
        child: Row(
          textDirection: mirrored ? TextDirection.rtl : TextDirection.ltr,
          children: [
            Badge(
              isLabelVisible: received,
              backgroundColor: AppColors.good,
              label: const Icon(Icons.check, size: 13, color: AppColors.ink),
              child: Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.raised,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: PrizeIcon(stage.prize),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: mirrored
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Text(
                    stage.prize.label,
                    textAlign: mirrored ? TextAlign.right : TextAlign.left,
                    textDirection: TextDirection.ltr,
                    style: text.labelLarge?.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    received
                        ? 'Recebido'
                        : next
                        ? 'Próximo prêmio: faltam $missing'
                        : 'Faltam $missing',
                    textAlign: mirrored ? TextAlign.right : TextAlign.left,
                    textDirection: TextDirection.ltr,
                    style: text.bodyLarge?.copyWith(
                      fontSize: 13,
                      height: 1.3,
                      color: next ? AppColors.ice : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A porta de um andar, ou o topo da torre.
class _FloorGate extends StatelessWidget {
  const _FloorGate(this.floor, {required this.stage, required this.ranked});

  final int floor;
  final Stage stage;
  final Ranked ranked;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final open = ranked.received(stage);
    final color = open ? AppColors.ice : AppColors.gold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.lerp(AppColors.surface, color, 0.22)!,
            AppColors.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 2),
      ),
      child: Row(
        children: [
          Icon(
            open ? Icons.lock_open_outlined : Icons.lock_outline,
            color: color,
            size: 34,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  floor > Ranked.floors ? 'TOPO' : 'ANDAR $floor',
                  style: text.displayLarge?.copyWith(fontSize: 34),
                ),
                Text(
                  open ? 'Conquistado' : 'Chegue a ${stage.shields} escudos',
                  style: text.labelLarge?.copyWith(fontSize: 13, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) => Text(
    'ANDAR 1',
    style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 34),
  );
}
