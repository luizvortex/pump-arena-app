import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../dungeon/presentation/widgets/floating_portal.dart';
import '../../../pose/domain/exercise.dart';
import '../../domain/ranked.dart';
import '../mode_style.dart';
import '../widgets/prize_icon.dart';

/// A torre inteira: cada andar é uma arena, e uma luz sobe pelo meio com as
/// runas, com os prêmios dos dois lados. Andar trancado é só pedra e sombra.
class RankedPathPage extends StatefulWidget {
  const RankedPathPage(this.ranked, {super.key, required this.mode, this.from});

  final Ranked ranked;
  final Exercise mode;

  /// Runas de antes da vitória que abriu o andar: mostra a abertura.
  final int? from;

  @override
  State<RankedPathPage> createState() => _RankedPathPageState();
}

class _RankedPathPageState extends State<RankedPathPage>
    with SingleTickerProviderStateMixin {
  late final _opening = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  ScrollController? _scroll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.from == null || MediaQuery.disableAnimationsOf(context)) {
      _opening.value = 1;
    } else if (_opening.isDismissed) {
      _opening.forward();
    }
  }

  @override
  void dispose() {
    _opening.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  /// Abre com o andar atual inteiro à vista, e a pessoa também.
  ScrollController _start(_Sizes sizes, double height) {
    final ranked = widget.ranked;
    final base = sizes.floor(ranked.floor - 1);
    final offset = widget.from != null
        ? base - 110
        : max(
            base - 80 * sizes.scale,
            base + sizes.below + sizes.beam * ranked.climbed - height + 170,
          );
    return ScrollController(
      initialScrollOffset: offset.clamp(0, max(0, sizes.total - height)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = widget.mode.color;
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: LayoutBuilder(
        builder: (context, area) {
          final sizes = _Sizes(
            min(area.maxWidth, 480),
            MediaQuery.textScalerOf(context).scale(13) / 13,
            MediaQuery.paddingOf(context),
          );
          final scroll = _scroll ??= _start(sizes, area.maxHeight);
          return Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/game/tower/ceu.webp',
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: AnimatedBuilder(
                    animation: _opening,
                    builder: (context, _) {
                      final now = _Moment(
                        widget.ranked,
                        widget.from,
                        _opening.value,
                      );
                      return ListView.builder(
                        controller: scroll,
                        // De baixo para cima, como se sobe.
                        reverse: true,
                        itemCount: Ranked.floors + 2,
                        itemBuilder: (context, i) => switch (i) {
                          0 => _Foot(now: now, sizes: sizes),
                          <= Ranked.floors => _Floor(
                            i - 1,
                            now: now,
                            sizes: sizes,
                            color: color,
                          ),
                          _ => _Top(now: now, sizes: sizes),
                        },
                      );
                    },
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.6, 1],
                    colors: [AppColors.ink, AppColors.ink.withValues(alpha: 0)],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
                    child: Row(
                      children: [
                        const GameBack(),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text.rich(
                              TextSpan(
                                text: 'ANDARES  ',
                                children: [
                                  TextSpan(
                                    text: widget.mode.singular.toUpperCase(),
                                    style: TextStyle(color: color),
                                  ),
                                ],
                              ),
                              style: text.displayLarge?.copyWith(fontSize: 32),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Alturas da subida, medidas de baixo para cima. Letra maior abre espaço.
class _Sizes {
  _Sizes(this.width, double text, EdgeInsets safe)
    : scale = width / 411,
      beam = max(372, 2.5 * (80 + 52 * text)),
      _bottom = safe.bottom,
      _top = safe.top;

  final double width;

  /// A torre foi desenhada para uma tela de 411.
  final double scale;

  /// O trecho de luz de um andar até o próximo.
  final double beam;
  final double _bottom;
  final double _top;

  /// Quanto vale na tela uma medida do desenho dos andares.
  double get unit => 0.82 * scale;

  /// A placa com o nome, na borda do andar.
  double get title => 60 * scale;
  double get island => 406 * scale;
  double get foot => 250 * scale + _bottom;
  double get head => below + 150 + _top;

  /// Da base do andar até onde a luz começa.
  double get below => title + island;
  double get block => below + beam;
  double floor(int index) => foot + index * block;
  double get total => floor(Ranked.floors) + head;
}

/// Quanto da subida já aconteceu. Fora da abertura, é o que vale agora.
class _Moment {
  _Moment(this.ranked, int? from, double t)
    : opening = from == null ? null : ranked.floor - 1,
      unlock = _part(t, 0.36, 0.68),
      runes = from == null
          ? ranked.runes.toDouble()
          : t < 0.36
          ? lerpDouble(from, _gate(ranked), _part(t, 0.1, 0.36))!
          : lerpDouble(_gate(ranked), ranked.runes, _part(t, 0.74, 1))!;

  final Ranked ranked;

  /// O andar que está se abrindo.
  final int? opening;

  /// De trancado (0) a aberto (1).
  final double unlock;
  final double runes;

  static int _gate(Ranked ranked) => (ranked.floor - 1) * Ranked.runesPerFloor;

  static double _part(double t, double from, double to) =>
      Curves.easeInOut.transform(((t - from) / (to - from)).clamp(0, 1));

  /// Andar em que a pessoa aparece: passa para cima com a ilha já acesa.
  int get floor => ranked.floor - 1 - (opening != null && unlock < 0.5 ? 1 : 0);

  /// Quanto da luz do andar [index] está acesa, de 0 a 1.
  double lit(int index) =>
      (runes / Ranked.runesPerFloor - index).clamp(0.0, 1.0);

  /// O topo conta como o andar depois do último.
  double open(int index) => index == opening
      ? unlock
      : ranked.best >= index * Ranked.runesPerFloor
      ? 1
      : 0;
}

const _shadows = [
  Shadow(color: Colors.black, blurRadius: 6),
  Shadow(color: Colors.black, blurRadius: 14),
];

/// Uma das metades do desenho de um andar, no meio da torre.
class _Art extends StatelessWidget {
  const _Art(this.index, {required this.now, required this.sizes, this.under});

  final int index;
  final _Moment now;
  final _Sizes sizes;
  final bool? under;

  @override
  Widget build(BuildContext context) {
    final under = this.under ?? false;
    final side = (sizes.width - TowerFloor.width * sizes.unit) / 2;
    return Positioned(
      left: side,
      right: side,
      top: under ? 0 : null,
      bottom: under ? null : 0,
      child: TowerFloor(
        index < Ranked.floors ? PortalPlace.values[index] : null,
        unit: sizes.unit,
        open: now.open(index),
        under: under,
      ),
    );
  }
}

/// A rocha que segura a torre no ar.
class _Foot extends StatelessWidget {
  const _Foot({required this.now, required this.sizes});

  final _Moment now;
  final _Sizes sizes;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: sizes.foot,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          top: 20 * sizes.scale,
          width: 320 * sizes.scale,
          child: Image.asset(
            'assets/game/tower/base.webp',
            excludeFromSemantics: true,
          ),
        ),
        _Art(0, now: now, sizes: sizes, under: true),
      ],
    ),
  );
}

/// Um andar: a arena, o nome na borda e a luz que sobe até o próximo.
class _Floor extends StatelessWidget {
  const _Floor(
    this.index, {
    required this.now,
    required this.sizes,
    required this.color,
  });

  final int index;
  final _Moment now;
  final _Sizes sizes;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final lit = now.lit(index);
    const first = Ranked.stagesPerFloor;
    // A torre passa por trás da arena, desde o piso.
    final ground = 149 * sizes.unit;
    final open = now.open(index);
    Widget column(String file) => Image.asset(
      'assets/game/tower/$file.webp',
      fit: BoxFit.fitWidth,
      repeat: ImageRepeat.repeatY,
      alignment: Alignment.bottomCenter,
      excludeFromSemantics: true,
    );
    return SizedBox(
      height: sizes.block,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            bottom: ground,
            top: 0,
            width: 206 * sizes.scale,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (open < 1) column('coluna-trancada'),
                if (open > 0) Opacity(opacity: open, child: column('coluna')),
                // A cor do lugar sobe pelas colunas.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      stops: const [0.2, 0.75],
                      colors: [
                        PortalPlace.values[index].glow.withValues(
                          alpha: 0.32 * open,
                        ),
                        PortalPlace.values[index].glow.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: ground,
            top: 0,
            width: 10,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.symmetric(
                  vertical: BorderSide(color: AppColors.line),
                ),
              ),
            ),
          ),
          if (lit > 0)
            Positioned(
              bottom: ground,
              width: 10,
              height: sizes.below - ground + sizes.beam * lit,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color.lerp(color, Colors.white, 0.6)!, color],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.65),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
          _Art(index + 1, now: now, sizes: sizes, under: true),
          _Glow(index, now: now, sizes: sizes),
          _Art(index, now: now, sizes: sizes),
          // A última etapa é o próprio andar de cima.
          for (var i = 0; i < first - 1; i++)
            Positioned(
              left: 0,
              right: 0,
              // O meio do prêmio fica na altura da etapa.
              top: sizes.beam * (1 - (i + 1) / first) - 32,
              child: _Prize(
                Ranked.stages[index * first + i],
                ranked: now.ranked,
                color: color,
                left: (index + i).isOdd,
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: sizes.below,
            child: _Sign(index, now: now, color: color, title: sizes.title),
          ),
          if (now.floor == index)
            Positioned(
              bottom: sizes.below + min(sizes.beam - 34, sizes.beam * lit) - 16,
              child: _Me(now.runes.round(), color: color),
            ),
        ],
      ),
    );
  }
}

/// Luz do lugar atrás da arena; clareia tudo quando o andar se abre.
class _Glow extends StatelessWidget {
  const _Glow(this.index, {required this.now, required this.sizes});

  final int index;
  final _Moment now;
  final _Sizes sizes;

  @override
  Widget build(BuildContext context) {
    final open = now.open(index);
    final flash = now.opening == index ? sin(pi * open) : 0.0;
    final glow = PortalPlace.values[index].glow;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: sizes.below * 1.15,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: [
              glow.withValues(alpha: 0.34 * open + flash * 0.4),
              glow.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

/// O nome na placa, e o cadeado enquanto o andar não abre.
class _Sign extends StatelessWidget {
  const _Sign(
    this.index, {
    required this.now,
    required this.color,
    required this.title,
  });

  final int index;
  final _Moment now;
  final Color color;
  final double title;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final open = now.open(index);
    final here = now.floor == index;
    final opening = now.opening == index;
    final (status, tint) = switch (open) {
      _ when here && opening => ('Novo andar aberto', color),
      _ when here => ('Você está aqui', color),
      1 => ('Conquistado', AppColors.good),
      _ => ('Abre com ${index * Ranked.runesPerFloor} runas', AppColors.gold),
    };
    return Semantics(
      label: 'Andar ${index + 1}. $status',
      excludeSemantics: true,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (open < 1)
                  Opacity(
                    opacity: (1 - open * 2).clamp(0, 1),
                    child: Transform.scale(
                      scale: 1 + open * 1.6,
                      child: const Icon(
                        Icons.lock_rounded,
                        color: AppColors.gold,
                        size: 46,
                      ),
                    ),
                  ),
                if (opening && open > 0 && open < 1)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _BurstPainter(
                        open,
                        color,
                        PortalPlace.values[index].glow,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: title,
            // Largura da placa.
            width: title * 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    'ANDAR ${index + 1}',
                    style: text.displayLarge?.copyWith(
                      fontSize: 38,
                      height: 1,
                      shadows: _shadows,
                    ),
                  ),
                  Text(
                    status,
                    style: text.labelLarge?.copyWith(
                      fontSize: 13,
                      color: tint,
                      shadows: _shadows,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Estilhaços do cadeado.
class _BurstPainter extends CustomPainter {
  const _BurstPainter(this.t, this.color, this.glow);

  final double t;
  final Color color;
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 26; i++) {
      final at =
          size.center(Offset.zero) +
          Offset.fromDirection(i * 2.4, 40 + t * (120 + i % 5 * 22));
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(pi / 4 + t * 3)
        ..drawRect(
          Rect.fromCircle(center: Offset.zero, radius: 5 - i % 4 / 2),
          Paint()
            ..color = Color.lerp(
              Colors.white,
              i.isEven ? color : glow,
              0.6,
            )!.withValues(alpha: sin(pi * t).clamp(0, 1)),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}

/// O prêmio de uma etapa, preso à luz por um fio.
class _Prize extends StatelessWidget {
  const _Prize(
    this.stage, {
    required this.ranked,
    required this.color,
    required this.left,
  });

  final Stage stage;
  final Ranked ranked;
  final Color color;
  final bool left;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final received = ranked.received(stage);
    final next = stage == ranked.next;
    final status = !received
        ? 'Faltam ${stage.runes - ranked.runes}'
        : stage.prize.kept
        ? 'Guardado'
        : 'Recebido';
    final medal = Badge(
      isLabelVisible: received,
      backgroundColor: AppColors.good,
      label: const Icon(Icons.check, size: 13, color: AppColors.ink),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface,
          border: Border.all(
            color: next
                ? AppColors.gold
                : received
                ? color
                : AppColors.line,
            width: next ? 3 : 2,
          ),
          boxShadow: [
            if (next)
              BoxShadow(
                color: AppColors.gold.withValues(alpha: 0.45),
                blurRadius: 18,
              ),
          ],
        ),
        child: Opacity(
          opacity: received || next ? 1 : 0.55,
          child: PrizeIcon(stage.prize, size: 40),
        ),
      ),
    );
    return Semantics(
      label: '${stage.prize.label}, com ${stage.runes} runas. $status',
      excludeSemantics: true,
      child: Row(
        textDirection: left ? TextDirection.ltr : TextDirection.rtl,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: 30.5,
                  height: 3,
                  left: left ? 76 : 0,
                  right: left ? 0 : 76,
                  child: ColoredBox(
                    color: received
                        ? color.withValues(alpha: 0.8)
                        : AppColors.line,
                  ),
                ),
                // O nó na luz.
                Positioned(
                  top: 24,
                  left: left ? null : -8,
                  right: left ? -8 : null,
                  width: 16,
                  height: 16,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: received ? Colors.white : AppColors.raised,
                      border: Border.all(
                        color: received ? color : AppColors.muted,
                        width: 3,
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: left ? Alignment.topLeft : Alignment.topRight,
                  child: Container(
                    width: 136,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      children: [
                        medal,
                        const SizedBox(height: 4),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.ink.withValues(alpha: 0.68),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  stage.prize == StagePrize.bigChest
                                      ? 'Baú maior'
                                      : stage.prize.label,
                                  textAlign: TextAlign.center,
                                  style: text.labelLarge?.copyWith(
                                    fontSize: 13,
                                    height: 1.25,
                                  ),
                                ),
                                Text(
                                  status,
                                  style: text.bodyLarge?.copyWith(
                                    fontSize: 12,
                                    height: 1.3,
                                    color: next ? AppColors.gold : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

/// Onde a pessoa está agora.
class _Me extends StatelessWidget {
  const _Me(this.runes, {required this.color});

  final int runes;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.ink, width: 2),
      boxShadow: [
        BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 18),
      ],
    ),
    child: Text(
      'Você · $runes',
      style: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(fontSize: 13, color: AppColors.ink),
    ),
  );
}

class _Top extends StatelessWidget {
  const _Top({required this.now, required this.sizes});

  final _Moment now;
  final _Sizes sizes;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: sizes.head,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          _Art(Ranked.floors, now: now, sizes: sizes),
          SizedBox(
            height: sizes.title,
            width: sizes.title * 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    'TOPO',
                    style: text.displayLarge?.copyWith(fontSize: 38, height: 1),
                  ),
                  Text(
                    '${Ranked.top} runas',
                    style: text.labelLarge?.copyWith(
                      fontSize: 13,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
