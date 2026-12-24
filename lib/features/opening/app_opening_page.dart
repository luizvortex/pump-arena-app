import 'dart:async';
import 'dart:math';
import 'dart:ui' show ClipOp;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_logo.dart';

/// Abertura do app: a torre surge no escuro, as anilhas batem uma contra a
/// outra e a pancada ergue a espada do símbolo. Um toque pula.
class AppOpeningPage extends StatefulWidget {
  const AppOpeningPage({super.key, required this.onDone});

  static const duration = Duration(milliseconds: 3400);

  final VoidCallback onDone;

  @override
  State<AppOpeningPage> createState() => _AppOpeningPageState();
}

class _AppOpeningPageState extends State<AppOpeningPage>
    with SingleTickerProviderStateMixin {
  static const _tower = AssetImage('assets/game/story/4-torre.webp');

  /// A arte já vem na memória; se demorar, a abertura não espera.
  static const _patience = Duration(milliseconds: 700);

  late final _controller =
      AnimationController(vsync: this, duration: AppOpeningPage.duration)
        ..addListener(_feel)
        ..addStatusListener((status) {
          if (status.isCompleted) _finish();
        });
  bool _started = false;
  bool _struck = false;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Quem pediu menos movimento no aparelho vai direto ao app.
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return;
    }
    unawaited(_begin());
  }

  Future<void> _begin() async {
    await precacheImage(
      _tower,
      context,
      onError: (_, _) {},
    ).timeout(_patience, onTimeout: () {});
    if (mounted && !_finished) unawaited(_controller.forward());
  }

  /// O celular treme junto com a batida.
  void _feel() {
    if (_struck || _controller.value < _Beat.clash) return;
    _struck = true;
    unawaited(HapticFeedback.heavyImpact());
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.ink,
    body: Semantics(
      button: true,
      label: 'Pump Arena. Pular abertura',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => _Scene(_controller.value),
        ),
      ),
    ),
  );
}

/// Os momentos da abertura, de 0 a 1.
abstract final class _Beat {
  static const plates = 0.2;
  static const clash = 0.36;
  static const blade = 0.47;
  static const name = 0.44;
  static const nameEnd = 0.56;
}

class _Scene extends StatelessWidget {
  const _Scene(this.t);

  final double t;

  /// Quanto já passou entre [from] e [to], de 0 a 1.
  double _part(double from, double to, [Curve curve = Curves.linear]) =>
      curve.transform(((t - from) / (to - from)).clamp(0, 1));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height;
    final mark = min(size.shortestSide * 0.4, 190.0);
    final center = Offset(size.width / 2, size.height * (wide ? 0.4 : 0.68));

    final dawn = _part(0, 0.3, Curves.easeOut);
    final flash = t < _Beat.clash
        ? 0.0
        : 1 - _part(_Beat.clash, _Beat.clash + 0.12, Curves.easeOut);
    final name = _part(_Beat.name, _Beat.nameEnd, Curves.easeOutCubic);
    // A pancada sacode a cena e some rápido.
    final quake = flash * flash * 9;
    final shake = Offset(sin(t * 420) * quake, cos(t * 510) * quake);

    return Stack(
      fit: StackFit.expand,
      children: [
        Transform.translate(
          offset: shake,
          child: Transform.scale(
            scale: 1.26 - 0.18 * Curves.easeOut.transform(t),
            alignment: const Alignment(0, -0.5),
            child: Opacity(
              opacity: dawn * (wide ? 0.6 : 1),
              child: const Image(
                image: _AppOpeningPageState._tower,
                fit: BoxFit.cover,
                alignment: Alignment(0, -0.6),
                gaplessPlayback: true,
              ),
            ),
          ),
        ),
        // Escurece embaixo, para o símbolo e o nome se destacarem.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.25, 0.62, 1],
              colors: [Color(0x0007090F), Color(0xCC07090F), AppColors.ink],
            ),
          ),
        ),
        CustomPaint(
          painter: _LightPainter(
            t: t,
            // Onde a barra passa dentro do símbolo.
            center: center + Offset(0, mark * 0.155) + shake,
            radius: mark,
          ),
        ),
        Positioned(
          left: center.dx - mark / 2 + shake.dx,
          top: center.dy - mark / 2 + shake.dy,
          child: CustomPaint(
            size: Size.square(mark),
            painter: _ForgePainter(
              // Aceleram até bater.
              plates: _part(_Beat.plates, _Beat.clash, Curves.easeInQuad),
              blade: _part(_Beat.clash, _Beat.blade, Curves.easeOutCubic),
              glow: flash,
              travel: size.width / 2,
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          top: center.dy + mark * 0.6,
          child: Opacity(
            opacity: name,
            child: Transform.scale(
              scale: 1.5 - 0.5 * name,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'PUMP ARENA',
                  textScaler: TextScaler.noScaling,
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    fontSize: mark * 0.42,
                    letterSpacing: mark * 0.012,
                    shadows: [
                      Shadow(
                        color: AppColors.ice.withValues(alpha: 0.7),
                        blurRadius: 6 + 26 * (1 - name),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        IgnorePointer(
          child: ColoredBox(
            color: const Color(
              0xFFBFF3FF,
            ).withValues(alpha: 0.5 * flash * flash * flash),
          ),
        ),
      ],
    );
  }
}

/// O símbolo se montando: metade da barra de cada lado, depois a espada.
class _ForgePainter extends CustomPainter {
  const _ForgePainter({
    required this.plates,
    required this.blade,
    required this.glow,
    required this.travel,
  });

  final double plates;
  final double blade;
  final double glow;

  /// De quão longe vem cada lado da barra.
  final double travel;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final logo = LogoPainter(
      color: Color.lerp(AppColors.text, AppColors.ice, glow * 0.6)!,
      accent: AppColors.ice,
    );
    if (plates > 0) {
      for (final side in [-1.0, 1.0]) {
        canvas
          ..save()
          ..translate(side * (1 - plates) * (travel + s / 2), 0)
          ..clipRect(
            side < 0
                ? Rect.fromLTRB(0, s * 0.44, s * 0.5, s * 0.86)
                : Rect.fromLTRB(s * 0.5, s * 0.44, s, s * 0.86),
          );
        // Só a barra e as anilhas: a espada ainda não existe.
        canvas.clipRect(
          Rect.fromLTRB(s * 0.385, 0, s * 0.615, s * 0.615),
          clipOp: ClipOp.difference,
        );
        canvas.clipRect(
          Rect.fromLTRB(s * 0.43, s * 0.7, s * 0.57, s),
          clipOp: ClipOp.difference,
        );
        logo.paint(canvas, size);
        canvas.restore();
      }
    }
    if (blade > 0) {
      // Nasce na barra e cresce para os dois lados.
      final top = s * 0.62 * (1 - blade);
      final bottom = s * (0.7 + 0.3 * blade);
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(s * 0.385, top, s * 0.615, bottom));
      logo.paint(canvas, size);
      canvas.restore();
      if (blade < 1) {
        canvas.drawLine(
          Offset(s * 0.4, top),
          Offset(s * 0.6, top),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 3
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ForgePainter old) =>
      old.plates != plates ||
      old.blade != blade ||
      old.glow != glow ||
      old.travel != travel;
}

/// A luz da batida: onda, faíscas, o feixe da espada e brasas de gelo.
class _LightPainter extends CustomPainter {
  const _LightPainter({
    required this.t,
    required this.center,
    required this.radius,
  });

  final double t;
  final Offset center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    _embers(canvas, size);
    final after = (t - _Beat.clash) / (1 - _Beat.clash);
    if (after <= 0) return;

    // Brilho que fica atrás do símbolo.
    final halo = min(1.0, after * 8) * (0.42 - 0.2 * after);
    canvas.drawCircle(
      center,
      radius * 1.5,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.ice.withValues(alpha: halo),
            AppColors.ice.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.5)),
    );

    final beam = 1 - (after / 0.42).clamp(0.0, 1.0);
    if (beam > 0) {
      final width = radius * (0.05 + 0.2 * beam * beam);
      final rect = Rect.fromLTRB(
        center.dx - width,
        0,
        center.dx + width,
        center.dy,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              const Color(0x00BFF3FF),
              const Color(0xFFBFF3FF).withValues(alpha: 0.8 * beam),
              const Color(0x00BFF3FF),
            ],
          ).createShader(rect),
      );
    }

    for (final delay in [0.0, 0.07]) {
      final wave = ((after - delay) / 0.4).clamp(0.0, 1.0);
      if (wave == 0 || wave == 1) continue;
      final reach = radius * (0.3 + 2.6 * Curves.easeOutCubic.transform(wave));
      canvas.drawOval(
        Rect.fromCenter(center: center, width: reach * 2, height: reach * 0.62),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * (1 - wave) + 0.5
          ..color = AppColors.ice.withValues(alpha: 0.8 * (1 - wave)),
      );
    }

    final flight = (after / 0.5).clamp(0.0, 1.0);
    if (flight < 1) {
      final random = Random(7);
      for (var i = 0; i < 46; i++) {
        final angle = random.nextDouble() * 2 * pi;
        final speed = radius * (0.5 + 1.9 * random.nextDouble());
        final direction = Offset(cos(angle), sin(angle) * 0.75);
        final far = Curves.easeOutCubic.transform(flight);
        final head =
            center +
            direction * speed * far +
            Offset(0, radius * 0.5 * flight * flight);
        canvas.drawLine(
          head,
          head - direction * (16 * (1 - flight) + 1),
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 1 + 2 * random.nextDouble() * (1 - flight)
            ..color = (i.isEven ? Colors.white : AppColors.ice).withValues(
              alpha: 1 - flight,
            ),
        );
      }
    }
  }

  void _embers(Canvas canvas, Size size) {
    final random = Random(3);
    final visible = (t / 0.25).clamp(0.0, 1.0);
    for (var i = 0; i < 34; i++) {
      final x = random.nextDouble();
      final rise =
          (random.nextDouble() + t * (0.25 + random.nextDouble() * 0.4)) % 1;
      final sway = sin(t * 9 + i) * 8;
      canvas.drawCircle(
        Offset(x * size.width + sway, size.height * (1 - rise)),
        0.7 + random.nextDouble() * 1.5,
        Paint()
          ..color = AppColors.ice.withValues(
            alpha: visible * sin(rise * pi) * 0.65,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_LightPainter old) =>
      old.t != t || old.center != center || old.radius != radius;
}
