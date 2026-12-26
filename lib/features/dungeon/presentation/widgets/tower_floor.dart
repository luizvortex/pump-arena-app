part of 'floating_portal.dart';

/// Andar da torre. O piso da arena é o do próprio andar, e o que escorre da
/// borda desce pela torre. Sem [place], é o topo.
///
/// O desenho vem em duas partes: a de cima fica no trecho do andar, e a de
/// baixo no trecho de quem ainda está subindo, atrás dos prêmios.
class TowerFloor extends StatefulWidget {
  const TowerFloor(
    this.place, {
    super.key,
    required this.unit,
    required this.open,
    this.under = false,
  });

  final PortalPlace? place;

  /// Quanto vale na tela uma medida do desenho.
  final double unit;

  /// De trancado (0) a aberto (1).
  final double open;
  final bool under;

  static const width = 680.0;

  /// Da ponta do telhado até a borda do andar, e dela até o fim dos pingentes.
  static const above = 649.0;
  static const below = 251.0;

  @override
  State<TowerFloor> createState() => _TowerFloorState();
}

class _TowerFloorState extends State<TowerFloor>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
    value: 0.3,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(TowerFloor old) {
    super.didUpdateWidget(old);
    _run();
  }

  void _run() {
    final still =
        widget.open == 0 ||
        widget.place == null ||
        FloatingPortal.still ||
        MediaQuery.disableAnimationsOf(context);
    if (still) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const full = TowerFloor.above + TowerFloor.below;
    final TowerFloor(:place, :unit, :open, :under) = widget;
    final size = Size(TowerFloor.width, full) * unit;
    final file = 'assets/game/tower/${place?._file ?? 'topo'}';
    Widget image(String path) => Image.asset(
      path,
      width: size.width,
      height: size.height,
      fit: BoxFit.fill,
      excludeFromSemantics: true,
    );
    return ClipRect(
      child: SizedBox(
        width: size.width,
        height: (under ? TowerFloor.below : TowerFloor.above) * unit,
        child: OverflowBox(
          alignment: under ? Alignment.bottomCenter : Alignment.topCenter,
          maxHeight: size.height,
          child: RepaintBoundary(
            child: Stack(
              children: [
                if (open < 1)
                  Opacity(
                    opacity: 1 - open,
                    child: image('$file-trancado.webp'),
                  ),
                if (open > 0)
                  Opacity(
                    opacity: open,
                    child: place == null
                        ? image('$file.webp')
                        : AnimatedBuilder(
                            animation: _loop,
                            child: image('$file.webp'),
                            builder: (context, floor) => CustomPaint(
                              painter: under
                                  ? null
                                  : _OnTower(
                                      place,
                                      _BackPainter(place, _loop.value),
                                      _loop.value,
                                    ),
                              foregroundPainter: under
                                  ? _DripPainter(place, _loop.value)
                                  : _OnTower(
                                      place,
                                      _LifePainter(place, _loop.value),
                                      _loop.value,
                                    ),
                              child: floor,
                            ),
                          ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Meio do piso na torre, e o tamanho dele.
const _ground = Offset(0, 44), _groundSize = Size(488, 184);

/// Usa na torre o mesmo movimento da ilha, só do piso para cima.
class _OnTower extends CustomPainter {
  const _OnTower(this.place, this.life, this.t);

  final PortalPlace place;
  final CustomPainter life;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // Duas arenas são largas demais para o piso.
    final fit = switch (place) {
      PortalPlace.castle => 0.88,
      PortalPlace.dragon => 0.8,
      _ => 1.0,
    };
    canvas
      ..save()
      ..scale(size.width / TowerFloor.width)
      ..translate(340, 440)
      ..clipPath(
        Path()
          ..addRect(Rect.fromLTRB(-340, -440, 340, _ground.dy))
          ..addOval(
            Rect.fromCenter(
              center: _ground,
              width: _groundSize.width,
              height: _groundSize.height,
            ),
          ),
      )
      ..translate(_ground.dx, _ground.dy)
      ..scale(fit)
      ..translate(-340 - _ground.dx, -400 - _ground.dy);
    life.paint(canvas, FloatingPortal.size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OnTower old) => old.t != t || old.place != place;
}

/// O que pinga da borda do andar: gosma, lava ou moedas.
class _DripPainter extends CustomPainter {
  const _DripPainter(this.place, this.t);

  final PortalPlace place;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final (from, color) = switch (place) {
      PortalPlace.slimes => (
        const [Offset(-185, 292), Offset(181, 318), Offset(137, 250)],
        const Color(0xFF38D44D),
      ),
      PortalPlace.forge => (const [Offset(-62, 336)], _lava),
      PortalPlace.dragon => (
        const [Offset(-160, 214), Offset(158, 214)],
        const Color(0xFFFFCB3D),
      ),
      _ => (const <Offset>[], Colors.transparent),
    };
    canvas
      ..scale(size.width / TowerFloor.width)
      ..translate(340, 440);
    for (final (i, start) in from.indexed) {
      for (final late in const [0.0, 0.5]) {
        final life = (t * 2 + i * 0.37 + late) % 1;
        final at = start + Offset(0, life * life * 130);
        final coin = place == PortalPlace.dragon;
        final drop = Rect.fromCenter(
          center: at,
          width: coin ? 18 : 13 - life * 4,
          height: coin ? 7 + 9 * cos(life * 9 + i).abs() : 20 - life * 6,
        );
        canvas
          ..drawOval(drop, _fill(color, 1 - life))
          ..drawOval(drop, _stroke(const Color(0xFF06080D), 2.5, 1 - life));
      }
    }
  }

  @override
  bool shouldRepaint(_DripPainter old) => old.t != t || old.place != place;
}
