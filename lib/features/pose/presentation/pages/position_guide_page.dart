import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../../core/widgets/segments.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../combat/domain/combat_engine.dart';
import '../../../combat/domain/hunter_power.dart';
import '../../../dungeon/domain/dungeon.dart';
import '../../../dungeon/domain/dungeon_run.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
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
    final text = Theme.of(context).textTheme;
    final standing = _exercise.posture == Posture.standing;
    return GamePage(
      title: 'Prepare o campo',
      action: GameButton(
        title: 'ESTOU PRONTO',
        detail:
            _exercise.singular[0].toUpperCase() +
            _exercise.singular.substring(1),
        onTap: _start,
      ),
      children: [
        if (_class case final hunterClass?
            when hunterClass.specialty == _exercise) ...[
          _ClassBonus(hunterClass),
          const SizedBox(height: 14),
        ],
        if (widget.dungeon == null) ...[
          Segments(
            labels: [for (final e in Exercise.values) e.singular],
            selected: _exercise.index,
            onChanged: (i) => setState(() => _exercise = Exercise.values[i]),
          ),
          const SizedBox(height: 14),
        ],
        Container(
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.ice),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LayoutBuilder(
              builder: (context, box) => SizedBox(
                // Deitado, a figura inteira cabe acima do botão.
                height: min(
                  box.maxWidth / 1.5,
                  MediaQuery.sizeOf(context).height * 0.45,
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
        ),
        const SectionTitle('Antes de começar'),
        const SizedBox(height: 10),
        TileRow([
          const HintTile(
            Icons.stay_current_portrait,
            'Celular no chão, apoiado',
          ),
          HintTile(
            Icons.straighten,
            standing
                ? 'A uns 3 metros de distância'
                : 'A uns 2 metros de distância',
          ),
        ]),
        const SizedBox(height: 10),
        TileRow([
          HintTile(
            Icons.switch_account_outlined,
            _exercise == Exercise.pushUp
                ? 'De lado ou de frente'
                : 'Fique de lado para a câmera',
          ),
          const HintTile(Icons.light_mode_outlined, 'Capriche na luz'),
        ]),
        if (widget.dungeon case final dungeon?) ...[
          const SizedBox(height: 10),
          HintTile(
            Icons.favorite_border,
            'O inimigo ataca a cada '
            '${(dungeon.rule?.window ?? CombatEngine.comboWindow).inSeconds} '
            'segundos sem repetição. Para descansar, saia: o que você '
            'derrotou fica salvo.',
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'Apareça inteiro, da cabeça aos pés. ${_exercise.cameraTip}',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(fontSize: 13),
        ),
      ],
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
