import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/segments.dart';
import '../../domain/crest.dart';
import '../widgets/crest_view.dart';

/// Monta o brasão do clã, peça por peça. Devolve o [Crest] ao salvar, ou
/// nulo se a pessoa sair sem salvar.
class CrestEditorPage extends StatefulWidget {
  const CrestEditorPage({super.key, this.initial = const Crest()});

  final Crest initial;

  @override
  State<CrestEditorPage> createState() => _CrestEditorPageState();
}

enum _Tab {
  shape('Forma'),
  field('Campo'),
  symbol('Símbolo'),
  frame('Moldura'),
  colors('Cores');

  const _Tab(this.label);
  final String label;
}

class _CrestEditorPageState extends State<CrestEditorPage> {
  late Crest _crest = widget.initial;
  _Tab _tab = _Tab.shape;
  final _random = Random();

  void _change(Crest crest) => setState(() => _crest = crest);

  void _shuffle() {
    var next = Crest.random(_random);
    while (next == _crest) {
      next = Crest.random(_random);
    }
    _change(next);
  }

  void _save() => Navigator.of(context).pop(_crest);

  /// Nulo se a pessoa fechar a pergunta sem escolher: continua editando.
  Future<void> _confirmLeave() async {
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Salvar o brasão?'),
        content: const Text('Você mudou o brasão e ainda não salvou.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Descartar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (save == null || !mounted) return;
    Navigator.of(context).pop(save ? _crest : null);
  }

  /// O símbolo se confunde com alguma cor do campo que aparece.
  bool get _faint => [
    _crest.colorA,
    if (_crest.field != CrestField.plain) _crest.colorB,
  ].any((color) => color.contrast(_crest.colorC) < Crest.minContrast);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height && size.width >= 640;
    return PopScope(
      canPop: _crest == widget.initial,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.ink,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          toolbarHeight: wide ? 48 : null,
          title: Text(
            'BRASÃO DO CLÃ',
            style: Theme.of(
              context,
            ).textTheme.displayLarge?.copyWith(fontSize: 30, height: 1),
          ),
        ),
        body: wide ? _wide() : _tall(),
      ),
    );
  }

  Widget _tall() {
    final height = MediaQuery.sizeOf(context).height;
    return Column(
      children: [
        _stage((height * 0.28).clamp(140, 260)),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: _tabs(),
                  ),
                  Expanded(child: _options(16)),
                ],
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.ink,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 488),
                child: _actions(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Deitado: o brasão e os botões à esquerda, as peças à direita.
  Widget _wide() => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: Row(
      children: [
        SizedBox(
          width: 300,
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) =>
                      _stage(box.maxHeight.clamp(80, 260)),
                ),
              ),
              const SizedBox(height: 10),
              _actions(),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            children: [
              _tabs(),
              Expanded(child: _options(0)),
            ],
          ),
        ),
      ],
    ),
  );

  /// O brasão grande, com um halo de gelo por trás.
  Widget _stage(double size) => Container(
    width: double.infinity,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: RadialGradient(
        radius: 0.5,
        colors: [
          AppColors.ice.withValues(alpha: 0.2),
          AppColors.ice.withValues(alpha: 0),
        ],
      ),
    ),
    child: AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      // O novo cresce por cima do antigo, que só some: nunca fica vazio.
      switchInCurve: Curves.easeOut,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: animation.drive(Tween(begin: 0.93, end: 1)),
          child: child,
        ),
      ),
      child: CrestView(_crest, key: ValueKey(_crest), size: size),
    ),
  );

  Widget _tabs() => Segments(
    labels: [for (final tab in _Tab.values) tab.label],
    selected: _tab.index,
    onChanged: (i) => setState(() => _tab = _Tab.values[i]),
  );

  Widget _actions() => SizedBox(
    height: 64,
    child: Row(
      children: [
        SizedBox(
          width: 84,
          child: GameTile(
            icon: const Icon(Icons.casino_outlined, size: 26),
            label: 'Sortear',
            onTap: _shuffle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GameButton(title: 'SALVAR', onTap: _save),
        ),
      ],
    ),
  );

  /// [side] é a margem dos lados, que na tela deitada já existe.
  Widget _options(double side) => switch (_tab) {
    _Tab.shape => _grid(
      CrestShape.values,
      _crest.shape,
      (value) => value.label,
      (value) => _crest.copyWith(shape: value),
      side,
    ),
    _Tab.field => _grid(
      CrestField.values,
      _crest.field,
      (value) => value.label,
      (value) => _crest.copyWith(field: value),
      side,
    ),
    _Tab.symbol => _grid(
      CrestSymbol.values,
      _crest.symbol,
      (value) => value.label,
      (value) => _crest.copyWith(symbol: value),
      side,
    ),
    _Tab.frame => _grid(
      CrestFrame.values,
      _crest.frame,
      (value) => value.label,
      (value) => _crest.copyWith(frame: value),
      side,
    ),
    _Tab.colors => Column(
      children: [
        Expanded(child: _colors(side)),
        // Fora da rolagem: aparece sempre e não empurra as cores.
        if (_faint)
          Padding(
            padding: EdgeInsets.fromLTRB(side, 8, side, 8),
            child: const _FaintNotice(),
          ),
      ],
    ),
  };

  /// Cada opção mostra o brasão atual já com aquela peça.
  Widget _grid<T>(
    List<T> values,
    T selected,
    String Function(T) label,
    Crest Function(T) apply,
    double side,
  ) {
    final font = MediaQuery.textScalerOf(context).scale(13);
    final caption = font * 1.3;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        final inner = box.maxWidth - side * 2;
        // Poucas opções ganham peças maiores.
        final columns = values.length <= 4
            ? (box.maxWidth > box.maxHeight * 1.5 ? 4 : 2)
            : max(
                3,
                // O nome mais longo precisa caber com a letra grande.
                (inner / max(inner > 480 ? 100 : 0, font * 6.4)).floor(),
              );
        final width = (inner - gap * (columns - 1)) / columns;
        final art = min(width - 16, 132.0);
        return GridView.builder(
          key: PageStorageKey(_tab),
          padding: EdgeInsets.fromLTRB(side, 14, side, 16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
            mainAxisExtent: art + caption + 22,
          ),
          itemCount: values.length,
          itemBuilder: (context, i) {
            final value = values[i];
            final crest = apply(value);
            return _Option(
              label: label(value),
              selected: value == selected,
              onTap: () => _change(crest),
              child: CrestView(crest, size: art),
            );
          },
        );
      },
    );
  }

  Widget _colors(double side) => ListView(
    key: const PageStorageKey(_Tab.colors),
    padding: EdgeInsets.fromLTRB(side, 14, side, 16),
    children: [
      _swatches(
        'Campo',
        _crest.colorA,
        (color) => _crest.copyWith(colorA: color),
      ),
      if (_crest.field != CrestField.plain)
        _swatches(
          'Segunda cor',
          _crest.colorB,
          (color) => _crest.copyWith(colorB: color),
        ),
      _swatches(
        'Símbolo',
        _crest.colorC,
        (color) => _crest.copyWith(colorC: color),
      ),
    ],
  );

  Widget _swatches(
    String title,
    CrestColor selected,
    Crest Function(CrestColor) apply,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text.rich(
          TextSpan(
            text: title,
            children: [
              TextSpan(
                text: '  ${selected.label}',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
          style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15),
        ),
        const SizedBox(height: 8),
        for (final row in const [0, 6])
          Row(
            children: [
              for (final color in CrestColor.values.skip(row).take(6))
                Expanded(
                  child: _Swatch(
                    color: color,
                    label: '$title: ${color.label}',
                    selected: color == selected,
                    onTap: () => _change(apply(color)),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}

/// Uma peça da grade: o brasão com ela e o nome embaixo.
class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: GameKey(
      label: label,
      onTap: onTap,
      depth: 4,
      radius: 14,
      face: selected ? AppColors.chosen : AppColors.surface,
      edge: selected ? AppColors.ice : const Color(0xFF0C1019),
      border: selected ? AppColors.ice : AppColors.line,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          child,
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontSize: 13,
                  height: 1.3,
                  color: selected ? AppColors.text : AppColors.muted,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Aviso de cores parecidas. Só orienta: dá para salvar assim mesmo.
class _FaintNotice extends StatelessWidget {
  const _FaintNotice();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.contrast, size: 18, color: AppColors.gold),
      const SizedBox(width: 8),
      Expanded(
        child: Semantics(
          liveRegion: true,
          child: Text(
            'Símbolo e campo com pouco contraste.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontSize: 14, height: 1.3),
          ),
        ),
      ),
    ],
  );
}

/// Bolinha de cor, com aro quando escolhida.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final CrestColor color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final base = Color(color.argb);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Center(
            child: Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.ice : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.28),
                    width: 1.5,
                  ),
                  gradient: RadialGradient(
                    center: const Alignment(-0.4, -0.5),
                    radius: 1.1,
                    colors: [
                      Color.lerp(base, Colors.white, 0.35)!,
                      base,
                      Color.lerp(base, AppColors.ink, 0.3)!,
                    ],
                    stops: const [0, 0.5, 1],
                  ),
                ),
                child: selected
                    ? Icon(
                        Icons.check,
                        size: 20,
                        color: color.luminance > 0.3
                            ? AppColors.ink
                            : AppColors.text,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
