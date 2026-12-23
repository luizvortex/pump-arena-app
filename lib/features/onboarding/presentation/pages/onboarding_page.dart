import 'package:flutter/material.dart';

import '../../../../core/widgets/knight_art.dart';
import '../../../../core/widgets/system_window.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/presentation/widgets/hunter_license.dart';
import '../widgets/motes_background.dart';
import '../widgets/strike_demo.dart';
import '../widgets/typed_lines.dart';

enum _Step { awakening, name, rhythm, rules, care, license }

/// Apresentação: o Sistema desperta, registra o Caçador e o leva ao
/// primeiro portal.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onDone, this.initial});

  /// [enterPortal] é verdadeiro para quem quer ir direto ao primeiro portal.
  final void Function(Hunter hunter, {required bool enterPortal}) onDone;

  /// Registro atual, para quem está revendo a apresentação.
  final Hunter? initial;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late final _name = TextEditingController(text: widget.initial?.name);
  final _lines = GlobalKey<TypedLinesState>();
  late Experience? _experience = widget.initial?.experience;
  late int _days = widget.initial?.daysPerWeek ?? 3;

  _Step _step = _Step.awakening;
  bool _windowOpen = false;
  bool _typed = false;
  bool _done = false;

  Hunter get _hunter => Hunter(
    name: _name.text.trim(),
    experience: _experience ?? Experience.beginner,
    daysPerWeek: _days,
  );

  bool get _canContinue => switch (_step) {
    _Step.awakening => _typed,
    _Step.name => _name.text.trim().isNotEmpty,
    _Step.rhythm => _experience != null,
    _ => true,
  };

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _go(int by) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = _Step.values[_step.index + by];
      _windowOpen = false;
      _typed = false;
    });
  }

  void _next() {
    if (_canContinue) _go(1);
  }

  void _finish({required bool enterPortal}) {
    if (_done) return;
    _done = true;
    widget.onDone(_hunter, enterPortal: enterPortal);
  }

  @override
  Widget build(BuildContext context) {
    final first = _step == _Step.awakening;
    return PopScope(
      canPop: first,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _go(-1);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF05060F),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: AnimatedOpacity(
                opacity: first ? 0.6 : 0.16,
                duration: const Duration(milliseconds: 600),
                child: KnightArt(
                  height: MediaQuery.sizeOf(context).height * 0.55,
                ),
              ),
            ),
            const MotesBackground(),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    children: [
                      _header(context),
                      Expanded(child: _content(context)),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                        child: _actions(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    if (_step == _Step.awakening) return const SizedBox(height: 56);
    final cyan = Theme.of(context).colorScheme.secondary;
    final steps = _Step.values.length - 1;
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          IconButton(
            onPressed: () => _go(-1),
            tooltip: 'Voltar',
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Semantics(
              label: 'Passo ${_step.index} de $steps',
              child: Row(
                children: [
                  for (var i = 1; i <= steps; i++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        color: i <= _step.index ? cyan : Colors.white24,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onTap: _windowOpen ? () => _lines.currentState?.finish() : null,
    child: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 24),
          child: Align(
            alignment: _step == _Step.awakening
                ? Alignment.bottomCenter
                : Alignment.center,
            // A chave faz a janela se abrir de novo a cada passo.
            child: SystemWindow(
              key: ValueKey(_step),
              title: switch (_step) {
                _Step.awakening => 'SISTEMA',
                _Step.name => 'REGISTRO',
                _Step.rhythm => 'SEU RITMO',
                _Step.rules => 'COMO LUTAR',
                _Step.care => 'ANTES DE COMEÇAR',
                _Step.license => 'LICENÇA DE CAÇADOR',
              },
              onOpened: () => setState(() => _windowOpen = true),
              child: switch (_step) {
                _Step.awakening => _awakening(context),
                _Step.name => _nameForm(context),
                _Step.rhythm => _rhythm(context),
                _Step.rules => _rules(context),
                _Step.care => const _Care(),
                _Step.license => HunterLicense(hunter: _hunter, stamped: true),
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _actions(BuildContext context) {
    if (_step == _Step.license) {
      return Column(
        children: [
          ElevatedButton(
            onPressed: () => _finish(enterPortal: true),
            child: const Text('ENTRAR NO PORTAL'),
          ),
          TextButton(
            onPressed: () => _finish(enterPortal: false),
            child: const Text(
              'Conhecer o app antes',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      );
    }
    return ElevatedButton(
      onPressed: _canContinue ? _next : null,
      child: Text(switch (_step) {
        _Step.awakening => 'DESPERTAR',
        _Step.care => 'ENTENDI',
        _ => 'CONTINUAR',
      }),
    );
  }

  Widget _awakening(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return TypedLines(
      key: _lines,
      running: _windowOpen,
      onDone: () => setState(() => _typed = true),
      lines: [
        ('Uma força adormecida foi encontrada em você.', text.bodyLarge),
        (
          'Seu corpo é a arma.\nSeu treino é o golpe.',
          text.titleLarge?.copyWith(fontSize: 22, height: 1.35),
        ),
        ('Deseja despertar?', text.bodyLarge),
      ],
    );
  }

  Widget _nameForm(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Como devemos chamar você, Caçador?',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(fontSize: 22),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _name,
          maxLength: Hunter.maxNameLength,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          textAlign: TextAlign.center,
          autocorrect: false,
          style: theme.textTheme.labelLarge?.copyWith(fontSize: 20),
          decoration: InputDecoration(
            hintText: 'Nome ou apelido',
            fillColor: const Color(0xFF0D2238),
            counterStyle: theme.textTheme.bodyLarge?.copyWith(fontSize: 13),
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _next(),
        ),
      ],
    );
  }

  Widget _rhythm(BuildContext context) {
    final theme = Theme.of(context);
    final heading = theme.textTheme.labelLarge?.copyWith(fontSize: 17);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('De onde você parte?', style: heading),
        const SizedBox(height: 12),
        for (final e in Experience.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Choice(
              selected: _experience == e,
              onTap: () => setState(() => _experience = e),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.label, style: theme.textTheme.labelLarge),
                  Text(
                    e.detail,
                    style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        Text('Quantos dias por semana?', style: heading),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var d = Hunter.minDays; d <= Hunter.maxDays; d++) ...[
              if (d > Hunter.minDays) const SizedBox(width: 8),
              Expanded(
                child: _Choice(
                  selected: _days == d,
                  onTap: () => setState(() => _days = d),
                  child: Center(
                    child: Text('$d', style: theme.textTheme.labelLarge),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Descansar também faz parte da evolução.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14),
        ),
      ],
    );
  }

  Widget _rules(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const StrikeDemo(),
        const SizedBox(height: 18),
        Text(
          'Cada repetição é um golpe',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(fontSize: 21),
        ),
        const SizedBox(height: 8),
        Text(
          'A câmera conta por você. Movimento completo causa mais dano e '
          'tem mais chance de crítico.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cyan = Theme.of(context).colorScheme.secondary;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? cyan.withValues(alpha: 0.25)
            : const Color(0xFF0D2238),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: selected ? cyan : Colors.white24,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _Care extends StatelessWidget {
  const _Care();

  static const _items = [
    (
      Icons.videocam_off_outlined,
      'Seu vídeo fica com você',
      'A análise acontece no celular. Nada é gravado nem enviado.',
    ),
    (
      Icons.pan_tool_outlined,
      'Doeu, parou',
      'Tontura, falta de ar ou dor é sinal para encerrar o treino.',
    ),
    (
      Icons.favorite_border,
      'Cuide da base',
      'Se tem alguma condição de saúde, lesão ou está grávida, fale com um '
          'médico antes de treinar.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final (i, (icon, title, text)) in _items.indexed) ...[
          if (i > 0) const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 30, color: theme.colorScheme.secondary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.labelLarge?.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text,
                      style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
