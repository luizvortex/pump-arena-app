import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/game_page.dart';
import '../../../../core/widgets/meter.dart';
import '../../../../core/widgets/segments.dart';
import '../../../clan/presentation/clan_words.dart';
import '../../../clan/presentation/widgets/clan_parts.dart';
import '../../../duel/domain/duel_gateway.dart';
import '../../../duel/presentation/widgets/hex_avatar.dart';
import '../../../home/presentation/widgets/tab_scaffold.dart';
import '../../../pose/domain/exercise.dart';
import '../../domain/season.dart';
import '../mode_style.dart';

/// A classificação do mês, com um pódio e os prêmios.
class SeasonPage extends StatefulWidget {
  const SeasonPage({
    super.key,
    required this.gateway,
    required this.mode,
    this.onSignIn,
  });

  /// Nulo quando o app não tem servidor.
  final SeasonGateway? gateway;
  final Exercise mode;
  final VoidCallback? onSignIn;

  @override
  State<SeasonPage> createState() => _SeasonPageState();
}

class _SeasonPageState extends State<SeasonPage> {
  static const _silver = Color(0xFFC9D6E8);
  static const _bronze = Color(0xFFE09A5B);

  late Exercise _mode = widget.mode;
  final _seasons = <Exercise, Season>{};
  DuelError? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final gateway = widget.gateway;
    if (gateway == null) return;
    final mode = _mode;
    DuelError? error;
    try {
      _seasons[mode] = await gateway.season(mode);
    } on DuelFailure catch (failure) {
      error = failure.error;
    } on Object catch (failure) {
      debugPrint('Temporada não lida: $failure');
      error = DuelError.unknown;
    }
    if (mounted && mode == _mode) setState(() => _error = error);
  }

  void _pick(int index) {
    setState(() {
      _mode = Exercise.values[index];
      _error = null;
    });
    unawaited(_load());
  }

  static Color _medal(int place) => switch (place) {
    1 => AppColors.gold,
    2 => _silver,
    3 => _bronze,
    _ => AppColors.muted,
  };

  @override
  Widget build(BuildContext context) {
    final season = _seasons[_mode];
    return GamePage(
      title: 'Classificação',
      children: [
        Segments(
          labels: [for (final mode in Exercise.values) mode.title],
          selected: _mode.index,
          onChanged: _pick,
        ),
        const SizedBox(height: 14),
        if (season != null)
          ..._season(context, season)
        else if (widget.gateway == null)
          const ClanNote(
            'Este aplicativo ainda não está ligado ao servidor.',
            icon: Icons.cloud_off,
          )
        else if (_error == DuelError.signedOut)
          ClanNote(
            'Entre na sua conta para ver a classificação e disputar os '
            'prêmios do mês.',
            icon: Icons.emoji_events_outlined,
            action: widget.onSignIn == null ? null : 'Entrar',
            onTap: () {
              Navigator.of(context).pop();
              widget.onSignIn?.call();
            },
          )
        else if (_error case final error?)
          ClanNote(
            error.message,
            icon: Icons.cloud_off,
            action: 'Tentar de novo',
            onTap: () => unawaited(_load()),
          )
        else
          const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  List<Widget> _season(BuildContext context, Season season) {
    final started = !season.startsAt.isAfter(DateTime.now());
    final rest = season.top.skip(3).toList();
    return [
      ClanPanel(
        color: _mode.color,
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'TEMPORADA ${season.number} · '
                '${Season.monthName(season.month).toUpperCase()}',
                style: Theme.of(
                  context,
                ).textTheme.displayLarge?.copyWith(fontSize: 28),
              ),
            ),
            const SizedBox(height: 4),
            ClanClock(
              started ? season.endsAt : season.startsAt,
              builder: (context, left) => ClanFact.icon(
                Icons.schedule,
                color: _mode.color,
                label: left == null
                    ? 'Virando o mês'
                    : started
                    ? 'Termina em $left'
                    : 'Começa em $left',
              ),
            ),
            const SizedBox(height: 14),
            _podium(context, season),
          ],
        ),
      ),
      if (season.last case final last?) ...[
        const SizedBox(height: 12),
        _last(context, last),
      ],
      const SizedBox(height: 12),
      _mine(context, season, started: started),
      if (rest.isNotEmpty) ...[
        const ClanHeading('Os 50 primeiros'),
        ClanPanel(
          padding: const EdgeInsets.fromLTRB(8, 4, 14, 4),
          child: Column(children: [for (final s in rest) _row(context, s)]),
        ),
      ],
      const ClanHeading('Prêmios do fim do mês', color: AppColors.gold),
      _prizes(context),
      const SizedBox(height: 6),
      Center(
        child: TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.muted),
          onPressed: () => unawaited(_explain(context)),
          icon: const Icon(Icons.help_outline, size: 18),
          label: const Text('Como funciona a temporada'),
        ),
      ),
    ];
  }

  /// Segundo, primeiro e terceiro. Lugar vago espera alguém.
  Widget _podium(BuildContext context, Season season) =>
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (place, height) in const [
              (2, 66.0),
              (1, 92.0),
              (3, 50.0),
            ])
              Expanded(
                child: _step(
                  context,
                  place,
                  height,
                  season.top.elementAtOrNull(place - 1),
                ),
              ),
          ],
        ),
      );

  Widget _step(
    BuildContext context,
    int place,
    double height,
    SeasonSpot? spot,
  ) {
    final text = Theme.of(context).textTheme;
    final color = _medal(place);
    final size = place == 1 ? 92.0 : 74.0;
    return Semantics(
      label: spot == null
          ? '$placeº lugar vago'
          : '$placeº lugar: ${spot.card.name}, ${spot.points} pontos',
      excludeSemantics: true,
      child: Column(
        children: [
          if (place == 1)
            const Icon(
              Icons.workspace_premium,
              color: AppColors.gold,
              size: 32,
            ),
          if (spot == null)
            SizedBox.square(
              dimension: size,
              child: Icon(
                Icons.person,
                size: size * 0.6,
                color: AppColors.muted.withValues(alpha: 0.35),
              ),
            )
          else
            HexAvatar(avatar: spot.card.avatar, color: color, size: size),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                spot == null
                    ? 'Vago'
                    : spot.me
                    ? 'Você'
                    : spot.card.name,
                style: text.labelLarge?.copyWith(
                  fontSize: 14,
                  color: spot == null ? AppColors.muted : null,
                ),
              ),
            ),
          ),
          Text(
            spot == null ? '' : grouped(spot.points),
            style: text.displayLarge?.copyWith(fontSize: 22, color: color),
          ),
          const SizedBox(height: 4),
          Container(
            height: height,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(10),
              ),
              border: Border(top: BorderSide(color: color, width: 3)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: 0.38),
                  color.withValues(alpha: 0.02),
                ],
              ),
            ),
            child: Text(
              '$placeº',
              style: text.displayLarge?.copyWith(fontSize: 28, color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _last(BuildContext context, SeasonEnd last) {
    final text = Theme.of(context).textTheme;
    return ClanPanel(
      color: AppColors.gold,
      child: Row(
        children: [
          Icon(Icons.military_tech, color: _medal(last.place), size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Em ${Season.monthName(last.month)} você ficou em '
              '${last.place}º, com ${grouped(last.points)} pontos',
              style: text.labelLarge?.copyWith(fontSize: 14, height: 1.35),
            ),
          ),
          if (last.gold > 0) ...[
            const SizedBox(width: 10),
            GoldAmount(last.gold, size: 20),
          ],
        ],
      ),
    );
  }

  Widget _mine(BuildContext context, Season season, {required bool started}) {
    final text = Theme.of(context).textTheme;
    if (season.out) {
      return const ClanNote(
        'Alguns duelos seus chegaram com contagens impossíveis. Por isso você '
        'está fora da classificação deste mês. Na próxima temporada você volta '
        'do zero, e suas runas continuam.',
        icon: Icons.gpp_maybe_outlined,
      );
    }
    final place = season.place;
    if (place == null) {
      return ClanNote(
        started
            ? 'Seu primeiro duelo de ${_mode.singular} neste mês já coloca '
                  'você aqui.'
            : 'As runas já valem. Os pontos da temporada começam a contar no '
                  'dia 1º.',
        icon: Icons.sports_mma,
      );
    }
    final missing = Season.duelsForPrize - season.duels;
    return ClanPanel(
      color: _mode.color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (label, value, tint) in [
                ('SEU LUGAR', '$placeº', _medal(place)),
                ('PONTOS', grouped(season.points), _mode.color),
                (
                  'VALERAM HOJE',
                  '${season.today}/${Season.duelsPerDay}',
                  AppColors.text,
                ),
              ])
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            style: text.labelLarge?.copyWith(
                              fontSize: 11,
                              letterSpacing: 1,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            value,
                            style: text.displayLarge?.copyWith(
                              fontSize: 36,
                              color: tint == AppColors.muted
                                  ? AppColors.text
                                  : tint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (missing > 0) ...[
            Meter(
              season.duels / Season.duelsForPrize,
              height: 9,
              color: AppColors.gold,
            ),
            const SizedBox(height: 8),
          ],
          Text(
            missing > 0
                ? '${missing == 1 ? 'Falta 1 duelo' : 'Faltam $missing duelos'} '
                      'para concorrer ao ouro do fim do mês'
                : 'Neste lugar você ganha ${Season.prizeOf(place)} de ouro no '
                      'fim do mês',
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(
              fontSize: 13,
              height: 1.35,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, SeasonSpot spot) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 38,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${spot.place}',
                  semanticsLabel: '${spot.place}º lugar',
                  style: text.displayLarge?.copyWith(
                    fontSize: 20,
                    color: spot.me ? _mode.color : AppColors.muted,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            HexAvatar(
              avatar: spot.card.avatar,
              color: spot.me ? _mode.color : AppColors.line,
              size: 42,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                spot.me ? '${spot.card.name} · você' : spot.card.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelLarge?.copyWith(
                  fontSize: 14,
                  color: spot.me ? _mode.color : null,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              grouped(spot.points),
              semanticsLabel: '${spot.points} pontos',
              style: text.displayLarge?.copyWith(fontSize: 22),
            ),
          ],
        ),
      ),
    );
  }

  Widget _prizes(BuildContext context) {
    final text = Theme.of(context).textTheme;
    var first = 1;
    final lines = <(String, int, int)>[];
    for (final prize in Season.prizes) {
      lines.add((
        first == prize.last ? '$firstº lugar' : '$firstº ao ${prize.last}º',
        first,
        prize.gold,
      ));
      first = prize.last + 1;
    }
    lines.add(('Todos os outros', first, Season.smallPrize));
    return ClanPanel(
      child: Column(
        children: [
          for (final (label, place, gold) in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(Icons.military_tech, color: _medal(place), size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: text.labelLarge?.copyWith(fontSize: 14),
                    ),
                  ),
                  GoldAmount(gold, size: 16),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Para quem fez ${Season.duelsForPrize} duelos no mês',
            style: text.bodyLarge?.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }

  Future<void> _explain(BuildContext context) => explainClan(
    context,
    title: 'COMO FUNCIONA A TEMPORADA',
    rules: const [
      (
        Icons.calendar_month,
        'Uma por mês, em cada modo',
        'Os pontos começam do zero no dia 1º. Vitória soma 30, derrota tira '
            '20, e nunca ficam abaixo de zero.',
      ),
      (
        Icons.lock_outline,
        'Sua torre não volta atrás',
        'Runas, andares e prêmios da torre continuam como estão.',
      ),
      (
        Icons.self_improvement,
        'Com descanso incluído',
        'Contam os ${Season.duelsPerDay} primeiros duelos do dia em cada modo. '
            'Os outros valem só runas.',
      ),
      (
        Icons.verified_user_outlined,
        'Jogo limpo',
        'Contra a mesma pessoa contam ${Season.duelsPerRival} duelos por dia. '
            'Contagens impossíveis não entram, e quem repete sai da '
            'classificação do mês.',
      ),
    ],
  );
}
