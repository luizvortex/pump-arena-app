import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/whole_words.dart';
import '../../../duel/presentation/widgets/hex_avatar.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../pose/domain/exercise.dart';
import '../../../ranked/presentation/mode_style.dart';
import '../../domain/clan.dart';
import '../clan_words.dart';
import '../rift_boss.dart';
import 'clan_parts.dart';
import 'rift_stage.dart';

/// O monstro da semana: a vida dele, os marcos, a minha parte e quem ajudou.
class RiftSection extends StatelessWidget {
  const RiftSection({
    super.key,
    required this.clan,
    required this.me,
    required this.onTrain,
    this.wide = false,
  });

  final Clan clan;
  final ClanMe me;
  final VoidCallback onTrain;

  /// Monstro de um lado e números do outro.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final rift = clan.rift;
    final boss = RiftBoss.of(rift.boss);
    final fight = _Fight(rift, boss: boss, tall: !wide);
    final numbers = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Mine(rift, onTrain: onTrain),
        const ClanHeading('Quem ajudou'),
        _Helpers(clan.helpers, me: me.member, color: boss.color),
        const SizedBox(height: 6),
        Center(
          child: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.muted),
            onPressed: () => unawaited(_explain(context)),
            icon: const Icon(Icons.help_outline, size: 18),
            label: const Text('Como funciona a Fenda'),
          ),
        ),
      ],
    );
    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: fight),
              const SizedBox(width: 18),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: numbers,
                ),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [fight, const SizedBox(height: 12), numbers],
          );
  }

  Future<void> _explain(BuildContext context) => showClanSheet<void>(context, (
    context,
  ) {
    final text = Theme.of(context).textTheme;
    Widget rule(IconData icon, String title, String detail) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.gold, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.labelLarge),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: text.bodyLarge?.copyWith(fontSize: 14, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'COMO FUNCIONA A FENDA',
          style: text.displayLarge?.copyWith(fontSize: 28),
        ),
        rule(
          Icons.bolt,
          'Treino vira golpe',
          'Cada repetição contada pela câmera acerta o monstro: '
              '${[for (final e in Exercise.values) '${e.singular} ${e.damage.round()}'].join(', ')}.',
        ),
        rule(
          Icons.self_improvement,
          'Com descanso incluído',
          'Contam até ${ClanRift.dailyBlows} golpes por dia e os seus '
              '${ClanRift.bestDays} melhores dias da semana. Passou disso, '
              'descansar rende o mesmo.',
        ),
        rule(
          Icons.emoji_events_outlined,
          'Marcos do clã',
          'Em 40%, 70% e 100% da vida, cada pessoa com '
              '${ClanRift.enoughBlows} golpes na semana recebe ouro. O que '
              'foi conquistado não se perde.',
        ),
        rule(
          Icons.event_repeat,
          'De segunda a domingo',
          'Toda segunda-feira outro monstro atravessa a Fenda.',
        ),
      ],
    );
  });
}

/// Palco, nome, vida e marcos.
class _Fight extends StatelessWidget {
  const _Fight(this.rift, {required this.boss, required this.tall});

  final ClanRift rift;
  final RiftBoss boss;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const shadows = [Shadow(color: AppColors.ink, blurRadius: 14)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Stack(
          alignment: Alignment.topCenter,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 22),
              child: RiftStage(
                boss,
                defeated: rift.defeated,
                height: tall ? 262 : 190,
              ),
            ),
            _Deadline(rift.endsAt),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          rift.defeated ? 'FENDA FECHADA' : 'FENDA DA SEMANA',
          textAlign: TextAlign.center,
          style: text.labelLarge?.copyWith(
            fontSize: 13,
            letterSpacing: 3,
            color: rift.defeated
                ? AppColors.good
                : Color.lerp(boss.color, Colors.white, 0.25),
            shadows: shadows,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            boss.title.toUpperCase(),
            style: text.displayLarge?.copyWith(fontSize: 44, shadows: shadows),
          ),
        ),
        const SizedBox(height: 8),
        _Life(rift),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final (i, goal) in rift.goals.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _Goal(rift, index: i, goal: goal),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _Deadline extends StatelessWidget {
  const _Deadline(this.endsAt);

  final DateTime endsAt;

  @override
  Widget build(BuildContext context) => ClanClock(
    endsAt,
    builder: (context, left) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: ClanFact.icon(
        Icons.schedule,
        color: AppColors.text,
        label: left == null
            ? 'Outro monstro está chegando'
            : 'Novo monstro em $left',
      ),
    ),
  );
}

/// A vida do monstro, com um corte em cada marco.
class _Life extends StatelessWidget {
  const _Life(this.rift);

  final ClanRift rift;

  static const _height = 26.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = rift.hp == 0
        ? 'Esperando o primeiro golpe'
        : '${grouped(rift.left)} / ${grouped(rift.hp)}';
    return Semantics(
      label: rift.hp == 0
          ? label
          : 'Vida do monstro: ${rift.left} de ${rift.hp}',
      excludeSemantics: true,
      child: Container(
        height: _height + 6,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFF55607C), width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LayoutBuilder(
            builder: (context, area) => Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xFF2A1216)),
                TweenAnimationBuilder(
                  tween: Tween(end: rift.life),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, life, child) => FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: life,
                    child: child,
                  ),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, 0.45, 0.5, 1],
                        colors: [
                          Color(0xFFFF8A7A),
                          Color(0xFFFF4F44),
                          Color(0xFFE2352F),
                          Color(0xFFA81C22),
                        ],
                      ),
                    ),
                  ),
                ),
                for (final goal in rift.goals)
                  if (goal < 100)
                    Positioned(
                      left: area.maxWidth * (1 - goal / 100) - 1.5,
                      width: 3,
                      top: 0,
                      bottom: 0,
                      child: const ColoredBox(color: AppColors.ink),
                    ),
                Center(
                  child: FittedBox(
                    child: Text(
                      label,
                      style: text.labelLarge?.copyWith(
                        fontSize: 14,
                        shadows: const [
                          Shadow(blurRadius: 3),
                          Shadow(blurRadius: 3),
                        ],
                      ),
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

/// Um marco: quanto da vida ele pede e o ouro que dá.
class _Goal extends StatelessWidget {
  const _Goal(this.rift, {required this.index, required this.goal});

  final ClanRift rift;
  final int index;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final done = index < rift.reached;
    final gold = index < ClanRift.gold.length ? ClanRift.gold[index] : 0;
    return Semantics(
      label: 'Marco de $goal%: $gold de ouro${done ? ', alcançado' : ''}',
      excludeSemantics: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: ClanPanel(
          color: done ? AppColors.gold : null,
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: Column(
            children: [
              FittedBox(
                child: Row(
                  children: [
                    if (done) ...[
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.gold,
                        size: 18,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      '$goal%',
                      style: text.displayLarge?.copyWith(
                        fontSize: 22,
                        height: 1.1,
                        color: done ? AppColors.gold : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              GoldAmount(gold, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// O que o meu treino já fez nesta semana.
class _Mine extends StatelessWidget {
  const _Mine(this.rift, {required this.onTrain});

  final ClanRift rift;
  final VoidCallback onTrain;

  /// Sem cobrar ninguém: diz o que vale e quando já está bom.
  String get _note {
    if (rift.days >= ClanRift.bestDays &&
        rift.blows >= ClanRift.dailyBlows * ClanRift.bestDays) {
      return 'Você já fez tudo o que conta nesta semana. Bom descanso!';
    }
    if (rift.today >= ClanRift.dailyBlows) {
      return 'Por hoje está completo. Descansar também faz parte.';
    }
    if (rift.enough) return 'Os marcos do clã já rendem ouro para você.';
    return 'Com ${ClanRift.enoughBlows} golpes na semana, os marcos rendem '
        'ouro para você também.';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClanPanel(
      color: AppColors.ice,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SUA PARTE',
                      style: text.labelLarge?.copyWith(
                        fontSize: 12,
                        letterSpacing: 2,
                        color: AppColors.ice,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            grouped(rift.blows),
                            style: text.displayLarge?.copyWith(fontSize: 44),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            rift.blows == 1 ? 'golpe' : 'golpes',
                            style: text.labelLarge?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 148,
                height: 62,
                child: GameButton(title: 'TREINAR', onTap: onTrain),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _Bar(
            label: 'Hoje',
            value: '${rift.today} de ${ClanRift.dailyBlows}',
            child: Meter(rift.today / ClanRift.dailyBlows, height: 10),
          ),
          const SizedBox(height: 8),
          _Bar(
            label: 'Dias',
            value: '${rift.days} de ${ClanRift.bestDays}',
            child: Row(
              children: [
                for (var i = 0; i < ClanRift.bestDays; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  Expanded(
                    child: Meter(
                      i < rift.days ? 1 : 0,
                      height: 10,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _note,
            style: text.bodyLarge?.copyWith(
              fontSize: 13,
              height: 1.35,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              for (final e in Exercise.values)
                ClanFact.icon(
                  Icons.bolt,
                  color: e.color,
                  label: '${e.title} ${e.damage.round()}',
                  semantics: '${e.title}: ${e.damage.round()} golpes cada',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.label, required this.value, required this.child});

  final String label;
  final String value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: 13);
    return MergeSemantics(
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: WholeWords(
              child: Text(
                label,
                style: style?.copyWith(color: AppColors.muted),
              ),
            ),
          ),
          Expanded(child: child),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 74),
            child: Text(value, textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

/// Só quem deu golpe, do maior ao menor.
class _Helpers extends StatelessWidget {
  const _Helpers(this.helpers, {required this.me, required this.color});

  final List<ClanMember> helpers;
  final String me;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (helpers.isEmpty) {
      return const ClanNote(
        'A luta começa com o primeiro treino de qualquer um do clã.',
        icon: Icons.auto_awesome,
      );
    }
    final text = Theme.of(context).textTheme;
    final most = helpers.first.blows;
    return ClanPanel(
      padding: const EdgeInsets.fromLTRB(10, 4, 14, 4),
      child: Column(
        children: [
          for (final member in helpers)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: MergeSemantics(
                child: Row(
                  children: [
                    HexAvatar(
                      avatar: member.card.avatar,
                      color: member.role.color,
                      size: 42,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.id == me
                                ? '${member.card.name} · você'
                                : member.card.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelLarge?.copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: 5),
                          Meter(
                            member.blows / most,
                            height: 7,
                            color: member.id == me ? AppColors.ice : color,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 38),
                      child: Text(
                        '${member.blows}',
                        textAlign: TextAlign.right,
                        semanticsLabel: '${member.blows} golpes',
                        style: text.displayLarge?.copyWith(fontSize: 22),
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
