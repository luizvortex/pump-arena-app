/// Avisos de convite que chegam com o app fechado. Nada aqui atrapalha o jogo:
/// sem internet ou sem permissão, o convite só espera a pessoa abrir o app.
abstract interface class InviteAlerts {
  /// Este celular passa a receber os avisos da conta aberta. Na primeira vez,
  /// pede a permissão.
  Future<void> join();

  /// A conta vai sair deste celular.
  Future<void> leave();

  /// Avisa quem acabou de ser convidado e está com o app fechado.
  Future<void> send();
}
