import '../../hunter/domain/avatar.dart';
import '../../hunter/domain/hunter_class.dart';
import '../../pose/domain/exercise.dart';
import '../../ranked/domain/breath.dart';
import '../../ranked/domain/ranked.dart';

/// O que o rival vê de cada um. Nada de vídeo, e-mail ou dado de saúde.
class DuelCard {
  const DuelCard({
    required this.name,
    this.avatar = const Avatar(),
    this.hunterClass = HunterClass.warrior,
  });

  factory DuelCard.fromJson(Map<String, Object?> json) => DuelCard(
    name: switch (json['name']) {
      final String name when name.trim().isNotEmpty => name.trim(),
      _ => 'Caçador',
    },
    avatar: switch (json['avatar']) {
      final Map<String, Object?> saved => Avatar.fromJson(saved),
      _ => const Avatar(),
    },
    hunterClass: HunterClass.values.firstWhere(
      (c) => c.name == json['class'],
      orElse: () => HunterClass.warrior,
    ),
  );

  final String name;
  final Avatar avatar;
  final HunterClass hunterClass;

  Map<String, Object?> toJson() => {
    'name': name,
    'avatar': avatar.toJson(),
    'class': hunterClass.name,
  };
}

class DuelPlayer {
  const DuelPlayer(this.card);

  final DuelCard card;
}

/// A torre de cada modo e o fôlego de quem joga.
class DuelRecord {
  const DuelRecord({
    this.modes = const {},
    this.breath = const Breath(),
    this.seasonGold = 0,
  });

  final Map<Exercise, Ranked> modes;
  final Breath breath;

  /// O ouro que as temporadas já deram.
  final int seasonGold;

  Ranked operator [](Exercise mode) => modes[mode] ?? const Ranked();

  /// O ouro das três torres e das temporadas.
  int get gold =>
      modes.values.fold(seasonGold, (sum, ranked) => sum + ranked.gold);
}

/// Um duelo combinado: os dois começam no mesmo instante.
class Duel {
  const Duel({
    required this.id,
    required this.exercise,
    required this.me,
    required this.rival,
    required this.startsAt,
    this.training = false,
    this.friendly = false,
    this.mate,
    this.rivalMate,
  });

  /// Quem fizer mais repetições neste tempo vence.
  static const length = Duration(seconds: 60);

  final String id;
  final Exercise exercise;
  final DuelPlayer me;
  final DuelPlayer rival;

  /// No relógio deste aparelho, já descontada a diferença para o servidor.
  final DateTime startsAt;

  /// Contra um rival simulado: não vale runas.
  final bool training;

  /// Em uma sala de amigos: também não vale runas.
  final bool friendly;

  /// No 2 contra 2, quem joga ao lado de cada um.
  final DuelPlayer? mate;
  final DuelPlayer? rivalMate;

  bool get teams => mate != null;

  DateTime get endsAt => startsAt.add(length);
}

typedef TeamScore = ({
  int mate,
  int rivalMate,
  bool mateLeft,
  bool rivalMateLeft,
});

/// O que o servidor sabe agora.
class DuelScore {
  const DuelScore({
    required this.mine,
    required this.rival,
    this.rivalLeft = false,
    this.team,
  });

  final int mine;
  final int rival;

  /// Os outros dois, no 2 contra 2.
  final TeamScore? team;

  /// O que vale: a soma de cada lado.
  int get ours => mine + (team?.mate ?? 0);
  int get theirs => rival + (team?.rivalMate ?? 0);

  /// O rival fechou o app ou perdeu a conexão.
  final bool rivalLeft;
}

enum DuelOutcome { win, loss, draw }

class DuelResult {
  const DuelResult({
    required this.score,
    required this.outcome,
    this.change = 0,
    this.stage,
    this.ranked,
    this.breath,
  });

  final DuelScore score;
  final DuelOutcome outcome;

  /// Runas acesas ou apagadas.
  final int change;

  /// Etapa alcançada pela primeira vez, se houve.
  final Stage? stage;

  /// A torre do modo depois do duelo; nula no treino.
  final Ranked? ranked;

  /// O fôlego que sobrou; nulo no treino.
  final Breath? breath;
}
