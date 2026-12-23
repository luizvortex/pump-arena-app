/// De onde a pessoa parte. Serve para ajustar as primeiras missões.
enum Experience {
  beginner('Estou começando', 'Pouco ou nenhum treino'),
  returning('Estou voltando', 'Já treinei, mas parei'),
  regular('Já treino', 'Toda semana');

  const Experience(this.label, this.detail);

  final String label;
  final String detail;
}

/// Registro do jogador.
class Hunter {
  const Hunter({
    required this.name,
    this.experience = Experience.beginner,
    this.daysPerWeek = 3,
  });

  static const maxNameLength = 16;
  static const minDays = 2;

  /// Sempre sobra ao menos um dia de descanso.
  static const maxDays = 6;

  final String name;
  final Experience experience;
  final int daysPerWeek;
}
