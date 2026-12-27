import '../../duel/domain/duel.dart';
import '../../pose/domain/exercise.dart';
import 'clan.dart';
import 'clan_war.dart';

enum ClanError {
  offline('Sem internet agora. Tente de novo em instantes.'),
  signedOut('Entre na sua conta para ter um clã.'),
  inClan('Você já está em um clã.'),
  noClan('Você não está mais neste clã.'),
  notFound('Não encontramos mais. A lista foi atualizada.'),
  full('Este clã já está cheio.'),
  closed('Este clã não aceita pedidos agora.'),
  runes('Este clã pede mais runas do que você tem hoje.'),
  wait('Quem sai de um clã espera 1 hora para entrar em outro.'),
  name('Este nome ou descrição não pode ser usado. Escolha outro.'),
  forbidden('Seu cargo não permite isso.'),
  limit('Limite alcançado por agora. Tente de novo mais tarde.'),
  noBreath('Você está sem fôlego para doar agora. Ele volta com o tempo.'),
  breathFull('O fôlego deste pedido já está completo.'),
  already('Isso já foi feito.'),
  few('A guerra pede pelo menos 3 Caçadores no clã.'),
  invalid('Confira o que foi preenchido e tente de novo.'),
  unknown('Não deu certo agora. Tente de novo mais tarde.');

  const ClanError(this.message);
  final String message;
}

class ClanFailure implements Exception {
  const ClanFailure(this.error);
  final ClanError error;

  @override
  String toString() => 'ClanFailure(${error.name})';
}

/// Motivos prontos de denúncia: ninguém escreve nada.
enum ClanReport {
  name('Nome ofensivo'),
  description('Descrição ofensiva'),
  behavior('Comportamento que incomoda'),
  cheating('Trapaça');

  const ClanReport(this.label);
  final String label;
}

/// O servidor dos clãs, que calcula tudo. Todas as falhas chegam como
/// [ClanFailure]; o que muda algo devolve a situação nova.
abstract interface class ClanGateway {
  /// Também conta como abrir o clã.
  Future<ClanHome> home();

  /// Por nome ou #etiqueta; vazio recomenda.
  Future<List<ClanBrief>> search(String query, {bool openOnly = false});
  Future<ClanPreview> view(String clan);

  Future<ClanHome> create(ClanDraft draft, DuelCard card);
  Future<ClanHome> edit(ClanDraft draft);

  /// Entra na hora ou manda o pedido, conforme o clã.
  Future<ClanHome> join(String clan, DuelCard card);
  Future<ClanHome> cancel(String clan);
  Future<ClanHome> answer(String request, {required bool accept});

  Future<ClanHome> leave();
  Future<ClanHome> kick(String member);

  /// Um degrau para cima ou para baixo.
  Future<ClanHome> changeRole(String member, {required bool up});
  Future<ClanHome> disband();

  /// Frase pronta, pelo código.
  Future<ClanHome> say(int phrase);
  Future<ClanHome> ask(int amount);
  Future<ClanHome> give(String ask);

  /// [reps] é o total de hoje. Repetir a chamada não soma de novo.
  Future<ClanHome> strike(Map<Exercise, int> reps);

  /// A guerra do clã. Também paga o prêmio das que acabaram.
  Future<ClanWarRoom> war();

  /// Só Mestre e Vice-Mestre.
  Future<ClanWarRoom> findWar();
  Future<ClanWarRoom> cancelWar();

  /// Atualiza a aparência de quem joga.
  Future<ClanHome> updateCard(DuelCard card);

  /// Denuncia o clã ou, com [member], uma pessoa dele.
  Future<void> report(
    ClanReport reason, {
    required String clan,
    String? member,
  });
}
