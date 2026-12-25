import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/surface_card.dart';
import '../../../combat/domain/combat_engine.dart';
import '../../../combat/domain/hunter_power.dart';
import '../../../dungeon/domain/dungeon.dart';
import '../../../dungeon/domain/dungeon_run.dart';
import '../../../hunter/data/hunter_store.dart';
import '../../../hunter/domain/hunter_class.dart';
import '../../../progress/data/progress_store.dart';
import '../../../progress/domain/attribute_effect.dart';
import '../../../progress/domain/workout.dart';
import '../../../hunter/presentation/widgets/class_emblem.dart';
import '../../../ranked/presentation/mode_style.dart';
import '../../data/camera_pose_source.dart';
import '../../data/simulated_pose_source.dart';
import '../../domain/exercise.dart';
import '../widgets/exercise_figure.dart';
import 'workout_page.dart';

/// Ensina a posicionar o celular antes de abrir a câmera.
class PositionGuidePage extends StatefulWidget {
  const PositionGuidePage({
    super.key,
    this.dungeon,
    this.floorIndex = 0,
    this.startAt = 0,
    this.onDefeated,
    this.demo = false,
    this.clock,
  });

  /// Nulo no treino livre.
  final Dungeon? dungeon;
  final int floorIndex;

  /// Inimigos do andar já derrotados antes.
  final int startAt;
  final ValueChanged<int>? onDefeated;
  final bool demo;

  /// Só para testes: que horas são.
  final DateTime Function()? clock;

  @override
  State<PositionGuidePage> createState() => _PositionGuidePageState();
}

class _PositionGuidePageState extends State<PositionGuidePage> {
  late Exercise _exercise =
      widget.dungeon?.floors[widget.floorIndex].exercise ?? Exercise.pushUp;

  HunterPower _power = const HunterPower();

  /// Nulo na demonstração, no treino livre e enquanto carrega.
  HunterClass? _class;

  @override
  void initState() {
    super.initState();
    if (widget.dungeon != null && !widget.demo) unawaited(_loadPower());
  }

  Future<void> _loadPower() async {
    try {
      final hunterClass = (await HunterStore().load())?.hunterClass;
      final progress = await ProgressStore().load();
      if (!mounted) return;
      setState(() {
        _class = hunterClass;
        _power = AttributeEffect.of(progress, hunterClass: hunterClass);
      });
    } on Object catch (error) {
      // Sem o bônus ainda dá para lutar: ele é pequeno.
      debugPrint('Bônus não lido: $error');
    }
  }

  void _start() {
    final PositionGuidePage(:dungeon, :floorIndex, :startAt) = widget;
    final day = dungeon?.day;
    if (day != null && day != Workout.dayOf((widget.clock ?? DateTime.now)())) {
      // O portal fechou à meia-noite: a tela anterior mostra o de hoje.
      Navigator.of(context).pop();
      return;
    }
    final run = dungeon == null
        ? null
        : DungeonRun(
            dungeon,
            floorIndex: floorIndex,
            startAt: startAt,
            power: _power,
          );
    // O ML Kit não existe na web, então lá só há a demonstração.
    final source = widget.demo || kIsWeb
        ? SimulatedPoseSource(exercise: () => run?.exercise ?? _exercise)
        : CameraPoseSource();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutPage(
          source: source,
          exercise: _exercise,
          run: run,
          onDefeated: widget.onDefeated,
          record: source is CameraPoseSource,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Prepare o campo'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  if (_class case final hunterClass?
                      when hunterClass.specialty == _exercise) ...[
                    _ClassBonus(hunterClass),
                    const SizedBox(height: 16),
                  ],
                  if (widget.dungeon == null) ...[
                    SegmentedButton<Exercise>(
                      segments: [
                        for (final e in Exercise.values)
                          ButtonSegment(
                            value: e,
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(e.singular.toUpperCase()),
                            ),
                          ),
                      ],
                      selected: {_exercise},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) =>
                          setState(() => _exercise = s.first),
                      style: SegmentedButton.styleFrom(
                        foregroundColor: Colors.white,
                        selectedForegroundColor: Colors.white,
                        selectedBackgroundColor: theme.colorScheme.primary,
                        minimumSize: const Size.fromHeight(48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: LayoutBuilder(
                      builder: (context, box) => SizedBox(
                        // Deitado, a figura inteira cabe acima do botão.
                        height: min(
                          box.maxWidth / 1.5,
                          MediaQuery.sizeOf(context).height * 0.6,
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/game/scenes/'
                              '${widget.dungeon?.floors.first.scene ?? 'caverna-goblins.webp'}',
                              fit: BoxFit.cover,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: MovingExerciseFigure(
                                _exercise,
                                color: _exercise.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _Tip(
                    icon: Icons.stay_current_portrait,
                    title: 'Celular no chão, apoiado',
                    text:
                        'Em pé ou deitado, encostado em algo firme, com a tela '
                        'virada para você.',
                  ),
                  _Tip(
                    icon: Icons.straighten,
                    title: _exercise.posture == Posture.standing
                        ? 'A uns 3 metros de distância'
                        : 'A uns 2 metros de distância',
                    text: 'Você precisa aparecer inteiro, da cabeça aos pés.',
                  ),
                  _Tip(
                    icon: Icons.switch_account_outlined,
                    title: _exercise == Exercise.pushUp
                        ? 'De lado ou de frente'
                        : 'Fique de lado para a câmera',
                    text: _exercise.cameraTip,
                  ),
                  const _Tip(
                    icon: Icons.light_mode_outlined,
                    title: 'Capriche na luz',
                    text: 'Ambiente escuro atrapalha a contagem.',
                  ),
                  if (widget.dungeon case final dungeon?)
                    _Tip(
                      icon: Icons.favorite_border,
                      title: 'Parado, você apanha',
                      text:
                          'O inimigo ataca a cada '
                          '${(dungeon.rule?.window ?? CombatEngine.comboWindow).inSeconds} '
                          'segundos sem repetição. '
                          'Para descansar, saia: o que você derrotou fica salvo.',
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: ElevatedButton(
                onPressed: _start,
                child: const Text('ESTOU PRONTO'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// O andar pede o exercício da classe.
class _ClassBonus extends StatelessWidget {
  const _ClassBonus(this.hunterClass);

  final HunterClass hunterClass;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    border: hunterClass.color.withValues(alpha: 0.6),
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        ClassEmblem(hunterClass: hunterClass, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            '${hunterClass.label}: ${hunterClass.bonus}',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontSize: 15, height: 1.3),
          ),
        ),
      ],
    ),
  );
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: theme.textTheme.bodyLarge?.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
