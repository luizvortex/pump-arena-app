import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_logo.dart';
import '../widgets/hold_seal.dart';
import '../widgets/portal_flood.dart';
import '../widgets/motes_background.dart';

class _Panel {
  const _Panel(
    this.lines, {
    required this.image,
    this.sound,
    this.soundAt = const Alignment(0.7, 0.1),
  });

  /// Arquivo em assets/game/story.
  final String image;

  /// Onomatopeia que rasga o quadro.
  final String? sound;
  final Alignment soundAt;
  final List<String> lines;
}

const _panels = [
  _Panel(
    [
      'Era um dia comum. Alguém ria na rua. Alguém voltava para casa.',
      'Então o céu se partiu.',
    ],
    image: '1-fenda.webp',
    sound: 'CRAAACK!',
  ),
  _Panel(
    [
      'Do portal saíram monstros. Eram fracos, e mesmo assim levaram gente '
          'que nunca vamos esquecer.',
      'Nós vencemos. Choramos. E acreditamos que tinha acabado.',
    ],
    image: '2-horda.webp',
    sound: 'GRRRR…',
    soundAt: Alignment(-0.7, 0.75),
  ),
  _Panel(
    [
      'Os portais voltaram. Mas, desta vez, algo despertou em nós.',
      'Um Sistema. Uma classe. Um rank. A chance de proteger quem ficou.',
    ],
    image: '3-despertar.webp',
    sound: 'TUM. TUM.',
    soundAt: Alignment(0.6, -0.8),
  ),
  _Panel([
    'Cada portal leva a outro mundo. E, em cada mundo, existe uma torre.',
    'Quem entra só volta para casa quando ela cai.',
  ], image: '4-torre.webp'),
  _Panel([
    'Hoje, um portal se abriu diante de você.',
    'Alguém espera a sua volta. Você vai entrar?',
  ], image: '5-portal.webp'),
];

/// Abertura do app: o logo e a história, em quadros de manhwa.
class StoryView extends StatefulWidget {
  const StoryView({
    super.key,
    required this.onDone,
    this.onSignIn,
    this.onGuest,
    this.onCancel,
  });

  final VoidCallback onDone;

  /// Nulo quando não há conta para entrar.
  final VoidCallback? onSignIn;

  /// Entrar sem conta e já começar a história; nulo quando não dá.
  final VoidCallback? onGuest;

  /// Nulo quando não há para onde voltar.
  final VoidCallback? onCancel;

  @override
  State<StoryView> createState() => _StoryViewState();
}

class _StoryViewState extends State<StoryView> with TickerProviderStateMixin {
  /// Entrada do quadro: corte, som e falas, nessa ordem.
  late final _scene = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );

  /// Enquanto o selo é segurado, a luz do portal toma a tela.
  late final _hold = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
    reverseDuration: const Duration(milliseconds: 350),
  );
  final _sealKey = GlobalKey();

  /// -1 é a tela do logo.
  int _index = -1;

  @override
  void initState() {
    super.initState();
    // Criados já: quem sai pelo logo os descarta sem tê-los usado.
    _scene;
    _drift;
    _hold;
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final panel in _panels) {
      unawaited(precacheImage(_asset(panel.image), context));
    }
  }

  static AssetImage _asset(String name) =>
      AssetImage('assets/game/story/$name');

  void _show(int index) {
    setState(() => _index = index);
    _hold.value = 0;
    if (_still) {
      _scene.value = 1;
      _drift.value = 0;
      return;
    }
    _scene.forward(from: 0);
    _drift.forward(from: 0);
  }

  void _next() {
    // O primeiro toque completa as falas; o segundo passa o quadro.
    if (_scene.isAnimating) {
      _scene.value = 1;
    } else if (_index < _panels.length - 1) {
      _show(_index + 1);
    }
  }

  @override
  void dispose() {
    _scene.dispose();
    _drift.dispose();
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _index < 0 && widget.onCancel == null,
    onPopInvokedWithResult: (popped, _) {
      if (popped) return;
      if (_index < 0) {
        widget.onCancel?.call();
      } else if (_index == 0) {
        setState(() => _index = -1);
      } else {
        _show(_index - 1);
      }
    },
    child: Scaffold(
      backgroundColor: AppColors.ink,
      body: _index < 0 ? _cover(context) : _story(context),
    ),
  );

  Widget _cover(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const MotesBackground(),
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            children: [
              const Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AppLogo(size: 128),
                  ),
                ),
              ),
              Text(
                'Seu corpo é a arma.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: () => _show(0),
                child: const Text('COMEÇAR'),
              ),
              if (widget.onGuest case final onGuest?) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      onGuest();
                      _show(0);
                    },
                    child: const Text('Entrar sem conta'),
                  ),
                ),
              ],
              if (widget.onSignIn case final onSignIn?) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onSignIn,
                  child: const Text('Já tenho conta'),
                ),
              ],
              if (widget.onCancel case final onCancel?) ...[
                const SizedBox(height: 8),
                TextButton(onPressed: onCancel, child: const Text('Cancelar')),
              ],
            ],
          ),
        ),
      ),
    ],
  );

  Widget _story(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _next,
    child: Stack(
      fit: StackFit.expand,
      children: [
        // O quadro anterior fica atrás enquanto o novo o corta.
        if (_index > 0) _picture(_panels[_index - 1], still: true),
        AnimatedBuilder(
          animation: _scene,
          builder: (_, child) {
            final cut = const Interval(
              0,
              0.13,
              curve: Curves.easeInOut,
            ).transform(_scene.value);
            return Stack(
              fit: StackFit.expand,
              children: [
                ClipPath(clipper: _SlashClipper(cut), child: child),
                if (cut < 1) CustomPaint(painter: _SlashPainter(cut)),
              ],
            );
          },
          child: _picture(_panels[_index], still: false),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              children: [
                _header(context),
                Expanded(child: _texts(context, _panels[_index])),
              ],
            ),
          ),
        ),
        if (_index == _panels.length - 1)
          PortalFlood(progress: _hold, source: _sealKey),
      ],
    ),
  );

  Widget _picture(_Panel panel, {required bool still}) => AnimatedBuilder(
    animation: _drift,
    builder: (_, child) => Transform.scale(
      scale: still ? 1.12 : 1 + 0.12 * _drift.value,
      alignment: const Alignment(0, -0.4),
      child: child,
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(
          image: _asset(panel.image),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x9907090F), Color(0x0007090F), Color(0xD907090F)],
              stops: [0, 0.3, 1],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _header(BuildContext context) => Row(
    children: [
      for (var i = 0; i < _panels.length; i++)
        Expanded(
          child: Container(
            height: 4,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: i <= _index ? AppColors.text : const Color(0x55FFFFFF),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      TextButton(onPressed: widget.onDone, child: const Text('Pular')),
    ],
  );

  Widget _texts(BuildContext context, _Panel panel) {
    final last = _index == _panels.length - 1;
    return AnimatedBuilder(
      animation: _scene,
      builder: (context, _) {
        double part(double from, double to) => Interval(
          from,
          to,
          curve: Curves.easeOutCubic,
        ).transform(_scene.value);
        return LayoutBuilder(
          builder: (context, constraints) {
            final margin = max(0.0, constraints.maxWidth - _Caption.maxWidth);
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      if (panel.sound case final sound?) ...[
                        Expanded(
                          child: Align(
                            alignment: panel.soundAt,
                            child: _Sound(sound, part(0.12, 0.22)),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ] else
                        const Spacer(),
                      // A margem, e não um limite na fala, diz ao
                      // IntrinsicHeight em que largura o texto quebra.
                      for (final (i, line) in panel.lines.indexed)
                        Padding(
                          padding: i.isEven
                              ? EdgeInsets.only(right: margin)
                              : EdgeInsets.only(left: margin),
                          child: Align(
                            alignment: i.isEven
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: _Caption(
                              line,
                              part(0.2 + 0.4 * i, 0.34 + 0.4 * i),
                            ),
                          ),
                        ),
                      if (last)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: HoldSeal(
                            hold: _hold,
                            ringKey: _sealKey,
                            label: 'Segure para entrar',
                            onAccepted: widget.onDone,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Caixa de narração: papel branco, tinta preta.
class _Caption extends StatelessWidget {
  const _Caption(this.text, this.shown);

  static const maxWidth = 330.0;

  final String text;
  final double shown;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: shown,
    child: Transform.translate(
      offset: Offset(0, 14 * (1 - shown)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.ink, width: 2.5),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: AppColors.ink,
            fontSize: 17,
            height: 1.35,
          ),
        ),
      ),
    ),
  );
}

class _Sound extends StatelessWidget {
  const _Sound(this.text, this.shown);

  final String text;
  final double shown;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Opacity(
      opacity: shown,
      child: Transform.rotate(
        angle: -0.12,
        child: Transform.scale(
          scale: 1.6 - 0.6 * shown,
          child: Stack(
            children: [
              for (final outline in [true, false])
                Text(
                  text,
                  textScaler: TextScaler.noScaling,
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    fontSize: 58,
                    color: outline ? null : AppColors.text,
                    foreground: outline
                        ? (Paint()
                            ..style = PaintingStyle.stroke
                            ..strokeWidth = 10
                            ..strokeJoin = StrokeJoin.round
                            ..color = AppColors.ink)
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Corte na diagonal, da esquerda para a direita.
class _SlashClipper extends CustomClipper<Path> {
  const _SlashClipper(this.value);

  final double value;

  static const _slant = 0.35;

  static (double, double) edge(Size size, double value) {
    final lean = size.height * _slant;
    final x = (size.width + lean) * value;
    return (x, x - lean);
  }

  @override
  Path getClip(Size size) {
    final (top, bottom) = edge(size, value);
    return Path()
      ..moveTo(0, 0)
      ..lineTo(top, 0)
      ..lineTo(bottom, size.height)
      ..lineTo(-size.height, size.height)
      ..lineTo(-size.height, 0)
      ..close();
  }

  @override
  bool shouldReclip(_SlashClipper old) => old.value != value;
}

class _SlashPainter extends CustomPainter {
  const _SlashPainter(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    if (value <= 0) return;
    final (top, bottom) = _SlashClipper.edge(size, value);
    canvas.drawLine(
      Offset(top, 0),
      Offset(bottom, size.height),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 7,
    );
  }

  @override
  bool shouldRepaint(_SlashPainter old) => old.value != value;
}
