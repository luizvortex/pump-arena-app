import '../domain/clan.dart';

/// As frases prontas do mural, pelo código. Só acrescente no fim. Nenhuma
/// cobra treino de ninguém.
const clanPhrases = [
  'Saudações, Caçadores!',
  'Boa caçada a todos!',
  'Que golpe!',
  'Vitória!',
  'Valeu pelo fôlego!',
  'Parabéns!',
  'Juntos somos mais fortes',
  'A Fenda vai fechar!',
  'Hoje é meu dia de descanso',
  'Cada um no seu ritmo',
  'Volto em breve',
  'Bem-vindo ao clã!',
];

/// O aviso do mural por extenso.
String wallText(ClanLine line) {
  final who = line.who ?? 'Um Caçador';
  return switch (line.event) {
    ClanEvent.joined => '$who entrou no clã',
    ClanEvent.left => '$who saiu do clã',
    ClanEvent.kicked => '$who foi removido do clã',
    ClanEvent.promoted => switch (line.value) {
      1 => '$who agora é Capitão',
      2 => '$who agora é Vice-Mestre',
      _ => '$who subiu de cargo',
    },
    ClanEvent.demoted => '$who mudou de cargo',
    ClanEvent.leader => '$who é o novo Mestre',
    ClanEvent.goal => switch (line.value) {
      final int n => 'Marco de $n% da Fenda alcançado',
      null => 'Marco da Fenda alcançado',
    },
    ClanEvent.gift => '$who doou fôlego',
    ClanEvent.phrase => switch (line.value) {
      final int n when n >= 0 && n < clanPhrases.length => clanPhrases[n],
      _ => '…',
    },
    ClanEvent.founded => '$who fundou o clã',
    ClanEvent.war => 'Uma guerra de clãs começou',
    ClanEvent.warWon => 'O clã venceu a guerra!',
    ClanEvent.warLost => 'A guerra acabou: o rival levou desta vez',
    ClanEvent.warDraw => 'A guerra acabou empatada',
  };
}

/// Há quanto tempo, em poucas letras.
String agoText(Duration ago) => switch (ago) {
  _ when ago.inMinutes < 1 => 'agora',
  _ when ago.inHours < 1 => 'há ${ago.inMinutes} min',
  _ when ago.inDays < 1 => 'há ${ago.inHours} h',
  _ => 'há ${ago.inDays} d',
};

/// Quanto falta: 2 d 14 h, 3 h 12 min ou 12:34.
String leftText(Duration left) {
  // Para cima: nunca mostra 0:00 antes da hora.
  final seconds = (left.inMilliseconds / 1000).ceil().clamp(0, 1 << 31);
  final minutes = seconds ~/ 60;
  final hours = minutes ~/ 60;
  if (hours >= 24) return '${hours ~/ 24} d ${hours % 24} h';
  if (hours >= 1) return '$hours h ${minutes % 60} min';
  return '$minutes:${'${seconds % 60}'.padLeft(2, '0')}';
}

/// Com ponto nos milhares: 5.760.
String grouped(int value) =>
    '$value'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
