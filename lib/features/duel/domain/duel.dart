import '../../hunter/domain/avatar.dart';
import '../../hunter/domain/hunter_class.dart';
import '../../pose/domain/exercise.dart';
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

/// Histórico de quem joga.
class DuelRecord {
  const DuelRecord({
    this.ranked = const Ranked(),
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
  });

  final Ranked ranked;
  final int wins;
  final int losses;
  final int draws;

  int get played => wins + losses + draws;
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

  DateTime get endsAt => startsAt.add(length);
}

/// O que o servidor sabe agora.
class DuelScore {
  const DuelScore({
    required this.mine,
    required this.rival,
    this.rivalLeft = false,
  });

  final int mine;
  final int rival;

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
  });

  final DuelScore score;
  final DuelOutcome outcome;

  /// Runas acesas ou apagadas.
  final int change;

  /// Etapa alcançada pela primeira vez, se houve.
  final Stage? stage;

  /// A torre depois do duelo; nula no treino.
  final Ranked? ranked;
}
