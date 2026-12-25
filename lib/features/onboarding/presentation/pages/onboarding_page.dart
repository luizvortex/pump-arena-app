import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/choice_tile.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../face/data/device_face_camera.dart';
import '../../../face/domain/face_camera.dart';
import '../../../face/presentation/pages/face_scan_page.dart';
import '../../../hunter/data/hunter_store.dart';
import '../../../hunter/domain/avatar.dart';
import '../../../hunter/domain/body_plan.dart';
import '../../../hunter/domain/hunter.dart';
import '../../../hunter/domain/hunter_class.dart';
import '../../../hunter/presentation/widgets/avatar_editor.dart';
import '../../../hunter/presentation/widgets/avatar_view.dart';
import '../../../hunter/presentation/widgets/hunter_card.dart';
import '../../../hunter/presentation/widgets/plan_charts.dart';
import '../../../progress/data/progress_store.dart';
import '../../../rank/domain/rank.dart';
import '../widgets/care_list.dart';
import '../widgets/class_choice.dart';
import '../widgets/class_draw.dart';
import '../widgets/ruler_picker.dart';
import '../widgets/strike_demo.dart';
import 'story_view.dart';

enum _Step {
  name('Como vão chamar você?', 'É o nome que vai ficar na história.'),
  body('Seu ponto de partida', 'Toda jornada começa de algum lugar.'),
  goal('Por que você luta?', 'Escolha o que mais importa agora.'),
  rhythm('Seu ritmo', 'Dá para mudar quando quiser.'),
  plan('Seu caminho', 'O que a constância pode fazer por você.'),
  avatar('Seu rosto do outro lado', 'Use uma foto ou monte à mão.'),
  hunterClass('O Sistema escolhe', 'Todo Caçador desperta com um chamado.'),
  rules('Cada repetição é um golpe', 'A câmera conta por você.'),
  care('Antes de entrar', 'Quatro coisas para lutar com segurança.'),
  card('Você despertou', 'Esta é a sua carta de Caçador.');

  const _Step(this.title, this.subtitle);

  final String title;
  final String subtitle;
}

/// Apresentação: a história, os dados, o avatar e a classe do Caçador.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    required this.onDone,
    this.initial,
    this.openFaceCamera = DeviceFaceCamera.new,
    this.random,
    this.onSignIn,
    this.onGuest,
    this.onCancel,
  });

  /// [enterPortal] é verdadeiro para quem quer ir direto ao primeiro portal.
  final void Function(Hunter hunter, {required bool enterPortal}) onDone;

  /// Registro atual, para quem está revendo a apresentação.
  final Hunter? initial;
  final FaceCamera Function() openFaceCamera;
  final Random? random;
  final VoidCallback? onSignIn;

  /// Entrar sem conta; nulo quando não dá.
  final VoidCallback? onGuest;

  /// Sai sem mudar nada; nulo no primeiro registro.
  final VoidCallback? onCancel;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late final _start = widget.initial;
  late final _name = TextEditingController(text: _start?.name);
  late int _age = _start?.age ?? 25;
  late int _height = _start?.heightCm ?? 170;
  late int _weight = _start?.weightKg ?? 70;
  late Goal? _goal = _start?.goal;
  late int? _target = _start?.targetWeightKg;
  late Experience? _experience = _start?.experience;
  late int _days = _start?.daysPerWeek ?? 3;
  late Avatar _avatar = _start?.avatar ?? const Avatar();
  HunterClass? _class;
  bool _classShown = false;
  int _redraws = 0;
  bool _drawing = false;

  bool _inStory = true;
  _Step _step = _Step.name;
  bool _done = false;

  /// De quem já tinha o rank revelado e está refazendo o registro.
  Rank? _rank;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) unawaited(_loadRank());
  }

  Future<void> _loadRank() async {
    final rank = (await ProgressStore().load()).rank;
    if (mounted) setState(() => _rank = rank);
  }

  Hunter get _hunter => Hunter(
    name: _name.text.trim(),
    age: _age,
    heightCm: _height,
    weightKg: _weight,
    goal: _goal ?? Goal.strength,
    targetWeightKg: _targetRange == null ? null : _target,
    experience: _experience ?? Experience.beginner,
    daysPerWeek: _days,
    avatar: _avatar,
    hunterClass: _class ?? HunterClass.warrior,
  );

  ({int min, int max})? get _targetRange => switch (_goal) {
    final goal? => BodyPlan.targetRange(goal, _weight, _height),
    null => null,
  };

  bool get _canContinue => switch (_step) {
    _Step.name => _name.text.trim().isNotEmpty,
    _Step.goal => _goal != null,
    _Step.rhythm => _experience != null,
    _Step.hunterClass => _class == null || _classShown,
    _ => true,
  };

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Mantém a meta possível para o peso e a altura atuais.
  void _fitGoal() {
    final range = _targetRange;
    if (range == null) {
      if (_goal == Goal.loseWeight) _goal = null;
      _target = null;
      return;
    }
    final suggestion = _goal == Goal.loseWeight
        ? (_weight * 0.94).round()
        : _weight + 3;
    final target = _target;
    _target = (target == null || target < range.min || target > range.max)
        ? suggestion.clamp(range.min, range.max)
        : target;
  }

  void _back() {
    FocusScope.of(context).unfocus();
    setState(() {
      if (_step == _Step.name) {
        _inStory = true;
      } else {
        _step = _Step.values[_step.index - 1];
      }
    });
  }

  void _next() {
    if (!_canContinue) return;
    FocusScope.of(context).unfocus();
    if (_step == _Step.hunterClass && _class == null) {
      unawaited(_drawClass());
      return;
    }
    setState(() => _step = _Step.values[_step.index + 1]);
  }

  Future<void> _drawClass() async {
    final random = widget.random ?? Random();
    ClassDrawn drawn;
    try {
      drawn = await HunterStore().drawClass(random);
    } on Object catch (error) {
      debugPrint('Classe não guardada: $error');
      drawn = (hunterClass: HunterClass.draw(random), redraws: 0);
    }
    if (!mounted) return;
    setState(() {
      _class = drawn.hunterClass;
      _redraws = drawn.redraws;
    });
  }

  Future<void> _redrawClass() async {
    if (_drawing) return;
    _drawing = true;
    try {
      final drawn = await HunterStore().redrawForFree(
        widget.random ?? Random(),
      );
      if (drawn == null || !mounted) return;
      setState(() {
        _class = drawn.hunterClass;
        _redraws = drawn.redraws;
        _classShown = false;
      });
    } on Object catch (error) {
      debugPrint('Troca de classe não guardada: $error');
      if (mounted) _tell('Não deu para sortear agora. Tente de novo.');
    } finally {
      _drawing = false;
    }
  }

  Future<void> _buyClass() async {
    final chosen = await chooseClass(context, _class!);
    if (chosen == null || !mounted) return;
    // A compra entra com a conta da loja; até lá, ninguém é cobrado.
    _tell('A compra ainda não está disponível. Nada foi cobrado.');
  }

  void _tell(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _scanFace() async {
    final avatar = await Navigator.of(context).push(
      MaterialPageRoute<Avatar>(
        builder: (_) => FaceScanPage(camera: widget.openFaceCamera()),
      ),
    );
    if (avatar == null || !mounted) return;
    // A foto não decide o corpo: vale o que a pessoa escolheu.
    setState(() => _avatar = avatar.copyWith(body: _avatar.body));
  }

  void _finish({required bool enterPortal}) {
    if (_done) return;
    _done = true;
    widget.onDone(_hunter, enterPortal: enterPortal);
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    // A luz do portal se apaga já no registro.
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 450),
    child: _inStory
        ? StoryView(
            onDone: () => setState(() => _inStory = false),
            onSignIn: widget.onSignIn,
            onGuest: widget.onGuest,
            onCancel: widget.onCancel,
          )
        : _form(context),
  );

  Widget _form(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  _header(),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.topCenter,
                        children: [...previous, ?current],
                      ),
                      child: _content(context),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
                    child: _actions(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final steps = _Step.values.length;
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          IconButton(
            onPressed: _back,
            tooltip: 'Voltar',
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Semantics(
              label: 'Passo ${_step.index + 1} de $steps',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: (_step.index + 1) / steps),
                  duration: const Duration(milliseconds: 300),
                  builder: (_, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 6,
                    color: AppColors.ice,
                    backgroundColor: AppColors.raised,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      // A chave leva cada passo de volta ao topo.
      key: ValueKey(_step),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WholeWords(
            child: Text(
              _step.title,
              style: text.displayLarge?.copyWith(fontSize: 38),
            ),
          ),
          const SizedBox(height: 6),
          Text(_step.subtitle, style: text.bodyLarge),
          const SizedBox(height: 24),
          switch (_step) {
            _Step.name => _nameForm(text),
            _Step.body => _body(),
            _Step.goal => _goals(text),
            _Step.rhythm => _rhythm(text),
            _Step.plan => PlanCharts(hunter: _hunter),
            _Step.avatar => _avatarForm(),
            _Step.hunterClass => _classForm(text),
            _Step.rules => _rules(text),
            _Step.care => const CareList(),
            _Step.card => Center(
              child: HunterCard(hunter: _hunter, rank: _rank),
            ),
          },
        ],
      ),
    );
  }

  Widget _actions() {
    if (_step == _Step.card) {
      return Column(
        children: [
          ElevatedButton(
            onPressed: () => _finish(enterPortal: true),
            child: const Text('ENTRAR NO PORTAL', textAlign: TextAlign.center),
          ),
          TextButton(
            onPressed: () => _finish(enterPortal: false),
            child: const Text(
              'Conhecer o app antes',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      );
    }
    return ElevatedButton(
      onPressed: _canContinue ? _next : null,
      child: Text(switch (_step) {
        _Step.hunterClass when _class == null => 'REVELAR MINHA CLASSE',
        _Step.hunterClass when !_classShown => 'SORTEANDO…',
        _Step.care => 'ENTENDI',
        _ => 'CONTINUAR',
      }),
    );
  }

  Widget _nameForm(TextTheme text) => TextField(
    controller: _name,
    maxLength: Hunter.maxNameLength,
    textCapitalization: TextCapitalization.words,
    textInputAction: TextInputAction.done,
    autocorrect: false,
    style: text.labelLarge?.copyWith(fontSize: 20),
    decoration: InputDecoration(
      hintText: 'Nome ou apelido',
      counterStyle: text.bodyLarge?.copyWith(fontSize: 13),
    ),
    onChanged: (_) => setState(() {}),
    onSubmitted: (_) => _next(),
  );

  Widget _body() => Column(
    children: [
      RulerPicker(
        label: 'Idade',
        unit: 'anos',
        value: _age,
        min: Hunter.minAge,
        max: Hunter.maxAge,
        onChanged: (v) => setState(() => _age = v),
      ),
      const SizedBox(height: 12),
      RulerPicker(
        label: 'Altura',
        unit: 'cm',
        value: _height,
        min: Hunter.minHeight,
        max: Hunter.maxHeight,
        onChanged: (v) => setState(() {
          _height = v;
          _fitGoal();
        }),
      ),
      const SizedBox(height: 12),
      RulerPicker(
        label: 'Peso',
        unit: 'kg',
        value: _weight,
        min: Hunter.minWeight,
        max: Hunter.maxWeight,
        onChanged: (v) => setState(() {
          _weight = v;
          _fitGoal();
        }),
      ),
    ],
  );

  Widget _goals(TextTheme text) {
    final range = _targetRange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final goal in Goal.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: () {
              final possible =
                  goal != Goal.loseWeight ||
                  BodyPlan.targetRange(goal, _weight, _height) != null;
              return ChoiceTile.text(
                title: goal.label,
                detail: possible
                    ? goal.detail
                    : 'Seu peso já está no limite da faixa de referência',
                selected: goal == _goal,
                onTap: possible
                    ? () => setState(() {
                        if (goal != _goal) _target = null;
                        _goal = goal;
                        _fitGoal();
                      })
                    : null,
              );
            }(),
          ),
        if (range != null && _target != null) ...[
          const SizedBox(height: 6),
          RulerPicker(
            // Cada meta tem os seus limites.
            key: ValueKey(_goal),
            label: 'Aonde quer chegar',
            unit: 'kg',
            value: _target!,
            min: range.min,
            max: range.max,
            onChanged: (v) => setState(() => _target = v),
          ),
        ],
      ],
    );
  }

  Widget _rhythm(TextTheme text) {
    final heading = text.labelLarge?.copyWith(fontSize: 17);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('De onde você parte?', style: heading),
        const SizedBox(height: 12),
        for (final e in Experience.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ChoiceTile.text(
              title: e.label,
              detail: e.detail,
              selected: _experience == e,
              onTap: () => setState(() => _experience = e),
            ),
          ),
        const SizedBox(height: 14),
        Text('Quantos dias por semana?', style: heading),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var d = Hunter.minDays; d <= Hunter.maxDays; d++) ...[
              if (d > Hunter.minDays) const SizedBox(width: 8),
              Expanded(
                child: ChoiceTile(
                  selected: _days == d,
                  onTap: () => setState(() => _days = d),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: Text('$d', style: text.labelLarge)),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Descansar também faz parte da evolução.',
          style: text.bodyLarge?.copyWith(fontSize: 14),
        ),
      ],
    );
  }

  Widget _avatarForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(child: AvatarView(avatar: _avatar, size: 220)),
      const SizedBox(height: 16),
      // A câmera com leitura de rosto só existe no celular.
      if (!kIsWeb) ...[
        OutlinedButton.icon(
          onPressed: _scanFace,
          icon: const Icon(Icons.face_retouching_natural),
          label: const Text('Criar com minha foto'),
        ),
        const SizedBox(height: 18),
      ],
      AvatarEditor(
        avatar: _avatar,
        onChanged: (avatar) => setState(() => _avatar = avatar),
      ),
    ],
  );

  Widget _classForm(TextTheme text) {
    final others = [
      for (final c in HunterClass.values)
        if (c != _class) c,
    ];
    final free = _redraws < HunterClass.freeRedraws;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClassDraw(
          result: _class,
          revealed: _classShown,
          onRevealed: () => setState(() => _classShown = true),
        ),
        if (_classShown) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: free ? _redrawClass : _buyClass,
            child: Text(
              free
                  ? 'Sortear de novo · Grátis'
                  : 'Escolher minha classe · ${HunterClass.choicePrice}',
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            free
                ? '${others.first.label} ou ${others.last.label}: 50% de chance cada'
                : 'Você escolhe qual quer ser, sem sorteio.',
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(fontSize: 14),
          ),
        ],
      ],
    );
  }

  Widget _rules(TextTheme text) => Column(
    children: [
      const StrikeDemo(),
      const SizedBox(height: 16),
      Text(
        'Movimento completo causa mais dano e tem mais chance de crítico. '
        'Se você parar por 5 segundos, o inimigo ataca.',
        textAlign: TextAlign.center,
        style: text.bodyLarge,
      ),
    ],
  );
}
