import '../../duel/domain/duel.dart';
import '../../pose/domain/exercise.dart';
import 'friends.dart';

enum FriendError {
  offline('Sem internet agora. Tente de novo em instantes.'),
  signedOut('Entre na sua conta para jogar com amigos.'),
  notFound('Não achamos esse código. Confira com seu amigo.'),
  self('Esse é o seu próprio código.'),
  already('Vocês já são amigos.'),
  waiting('Você já pediu. Agora é só esperar a resposta.'),
  full('Sua lista já tem 50 amigos.'),
  otherFull('A lista dessa pessoa já está cheia.'),
  tooMany('Há pedidos demais esperando resposta. Tente mais tarde.'),
  noRoom('Esta sala não existe mais.'),
  roomFull('Esta sala já está cheia.'),
  playing('A partida desta sala já começou.'),
  taken('Alguém já está neste lugar.'),
  forbidden('Só quem comanda a sala pode fazer isso.'),
  unknown('Não deu certo agora. Tente de novo mais tarde.');

  const FriendError(this.message);
  final String message;
}

class FriendFailure implements Exception {
  const FriendFailure(this.error);
  final FriendError error;

  @override
  String toString() => 'FriendFailure(${error.name})';
}

/// Amigos e salas. Todas as falhas chegam como [FriendFailure].
abstract interface class FriendGateway {
  /// Também guarda a aparência e cria o código na primeira vez.
  Future<Friends> home(DuelCard card);

  /// Diz que a pessoa está por perto e traz convites e pedidos.
  Future<FriendPulse> pulse();

  /// Verdadeiro se já viraram amigos, porque o outro também tinha pedido.
  Future<bool> add(String code, DuelCard card);
  Future<void> answer(String request, {required bool accept});

  /// Desfaz a amizade ou cancela o pedido.
  Future<void> remove(String friend, {bool block = false});

  Future<Room> open(int size, Exercise exercise, DuelCard card);
  Future<Room> joinCode(String code, DuelCard card);
  Future<Room> joinInvite(String room, DuelCard card);
  Future<void> decline(String room);

  /// A sala em que a pessoa está; nula se em nenhuma.
  Future<Room?> room();
  Future<void> leave();
  Future<Room> invite(String friend);
  Future<Room> move(int seat);

  /// Só para quem comanda a sala.
  Future<Room> change({Exercise? exercise, int? kick});
  Future<Room> ready({required bool ready});

  /// Só para quem comanda uma sala de 2x2: completar com desconhecidos.
  Future<Room> seek({required bool seek});

  Future<RoomScore> report(String room, int round, int reps);
  Future<RoomScore> finish(String room, int round, int reps);
}
