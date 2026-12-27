import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../friends/data/server_invite_alerts.dart';

typedef LegalSection = ({String title, List<String> lines});

/// Política de privacidade e termos de uso.
///
/// São rascunhos: falta revisão jurídica, e o que ainda falta decidir está na
/// seção 9.2 de docs/PUMP_ARENA_VISAO_2.md. Cada frase descreve o que o código
/// faz; mudou a câmera, a conta, o duelo, o clã ou os amigos, muda aqui também.
class LegalText {
  const LegalText({
    required this.title,
    required this.intro,
    required this.highlight,
    required this.promises,
    required this.sections,
  });

  static const promise = 'Não guardamos seu vídeo nem sua imagem';

  final String title;
  final String intro;

  /// Nome do cartão em destaque, com as [promises] dentro.
  final String highlight;
  final List<(IconData, String)> promises;
  final List<LegalSection> sections;

  static final privacy = LegalText(
    title: 'Política de privacidade',
    intro:
        'O que o Pump Arena faz com a câmera e com os seus dados, em '
        'linguagem simples.',
    highlight: promise,
    promises: const [
      (
        Icons.videocam_off_outlined,
        'O vídeo do treino é lido na hora, dentro do seu celular. Ele não é '
            'gravado nem enviado.',
      ),
      (
        Icons.face_outlined,
        'A foto do rosto é opcional. Ela só serve para montar o desenho do '
            'avatar e é apagada logo depois da leitura.',
      ),
      (
        Icons.restaurant,
        'A foto do prato também é opcional. Ela só serve para sugerir os '
            'alimentos e é apagada logo depois da leitura.',
      ),
      (Icons.mic_off_outlined, 'O app não grava som.'),
    ],
    sections: [
      (
        title: 'O que fica no celular',
        lines: [
          'Outros dados são guardados, para o jogo funcionar: nome, avatar, '
              'classe, peso, altura, idade, objetivo, treinos, missões, sono, '
              'água, refeições, tarefas e lembretes.',
          'Sem conta, nada disso vai para o nosso servidor. Se você apagar o '
              'app, perde o progresso.',
          'No Android, a cópia automática do sistema está desligada para o '
              'app. No iPhone, a cópia de segurança do aparelho pode incluir '
              'esses dados.',
        ],
      ),
      (
        title: 'O que vai para a conta',
        lines: [
          'A conta é opcional. Se você entrar, o servidor guarda seu e-mail, '
              'nome, avatar, classe, nível de experiência e quantos dias você '
              'treina por semana.',
          'Guarda também seus treinos, com data, exercícios e repetições, os '
              'dias de treino e de descanso, atributos, rank e portais.',
          'Peso, altura, idade, objetivo, sono, água, refeições e rotina só '
              'vão se você ligar "Guardar também dados de saúde" na tela '
              'Conta. A opção começa desligada, e desligar apaga esses dados '
              'da conta.',
        ],
      ),
      (
        title: 'Nos duelos e no clã',
        lines: [
          'No duelo com outra pessoa, o rival vê seu nome, avatar, classe e '
              'suas repetições. Nunca o seu vídeo.',
          'Na classificação do mês, quem tem conta vê o nome, avatar, classe '
              'e pontos dos 50 primeiros de cada modo.',
          'No clã, quem tem conta pode ver seu nome, avatar, classe, cargo e '
              'runas. Os colegas veem também seus golpes na Fenda, seus '
              'pedidos e doações de fôlego e o que você faz no mural.',
          'Na guerra de clãs, o clã rival vê o nome, avatar, classe e golpes '
              'de quem ajudou.',
          'Para contar os golpes, o app envia o total de repetições do dia em '
              'cada exercício.',
          'O servidor guarda ainda suas vitórias, derrotas, runas, fôlego e o '
              'ouro ganho nos clãs.',
          'Uma denúncia guarda quem denunciou, o motivo e o nome da pessoa ou '
              'do clã. Só a moderação lê.',
        ],
      ),
      (
        title: 'Com os amigos',
        lines: [
          'Quem está na sua lista, ou pediu para entrar, vê seu nome, avatar e '
              'classe. Os amigos veem também se você está com o app aberto ou '
              'em uma partida.',
          'Quem está na mesma sala vê seu nome, avatar, classe e suas '
              'repetições. Nunca o seu vídeo. Ao completar a sala com '
              'desconhecidos, eles também veem isso.',
          'O servidor guarda seu código, seus amigos, os pedidos, quem você '
              'bloqueou e quando você usou o app pela última vez.',
        ],
      ),
      (
        title: 'Quem mais participa',
        lines: [
          'O servidor da conta usa o serviço Supabase e fica em São Paulo. '
              'Quem administra o servidor tem acesso técnico ao que está nele.',
          'Como em outros serviços de internet, o servidor pode registrar '
              'dados técnicos do acesso, como data, endereço de internet (IP) '
              'e tipo de aparelho.',
          'A leitura da câmera usa o ML Kit, do Google, dentro do celular. O '
              'ML Kit pode enviar ao Google dados técnicos, como modelo do '
              'aparelho e desempenho da leitura. As imagens não vão.',
          if (ServerInviteAlerts.configured)
            'Os avisos de convite com o app fechado passam pelo Firebase, do '
                'Google. O servidor guarda um endereço deste celular, e o '
                'aviso leva o nome de quem convidou e o tipo de partida.',
          'O app não tem anúncios.',
        ],
      ),
      (
        title: 'Permissões',
        lines: [
          'Câmera: para contar repetições e, se você quiser, ler a foto do '
              'rosto ou do prato.',
          'Notificações: só para os lembretes que você ligar. Eles são '
              'criados no próprio celular.',
          if (ServerInviteAlerts.configured)
            'Os avisos de convite também usam as notificações, e você pode '
                'desligar só eles nos ajustes do Android.',
          'Internet: para a conta, os duelos, os amigos e o clã.',
          'O app não pede nem usa o microfone.',
        ],
      ),
      (
        title: 'Por quanto tempo',
        lines: [
          'O que está na conta fica até você apagar a conta.',
          'Duelos terminados há mais de 30 dias e denúncias com mais de 180 '
              'dias vão sendo apagados aos poucos.',
          'Sair da conta não apaga o que ela já guardou.',
        ],
      ),
      (
        title: 'Copiar e apagar',
        lines: [
          'Na tela Conta, você copia os seus dados deste aparelho e apaga a '
              'conta quando quiser.',
          'Apagar a conta tira do servidor seu e-mail, seu progresso, suas '
              'runas, seus amigos e sua participação no clã.',
          'Podem restar por mais um tempo os duelos que você já fez, com seu '
              'nome e avatar, denúncias que você mandou, sem dizer quem '
              'denunciou, e registros técnicos do servidor. Um clã que você '
              'fundou continua se ainda tiver gente.',
          'O progresso deste aparelho continua aqui. Para apagar também, '
              'desinstale o app.',
        ],
      ),
      if (kDebugMode)
        (
          title: 'Nesta versão de teste',
          lines: const [
            'O botão "Entrar sem conta" abre uma visita: o servidor guarda o '
                'mesmo que guardaria em uma conta, menos o e-mail. "Encerrar '
                'visita" apaga. Se você desinstalar o app antes, a visita fica '
                'no servidor sem ninguém para abrir.',
            'O app guarda na memória os pontos do corpo do último treino, sem '
                'nenhuma imagem, para achar erros de contagem.',
            'Eles só saem do app se você tocar em "Copiar diagnóstico" ou '
                '"Salvar arquivo".',
          ],
        ),
      (
        title: 'Se algo mudar',
        lines: const [
          'O app ainda está em desenvolvimento. Se o uso dos dados mudar, '
              'este texto muda junto.',
        ],
      ),
    ],
  );

  static const terms = LegalText(
    title: 'Termos de uso',
    intro: 'As regras para jogar o Pump Arena. Ao usar o app, você as aceita.',
    highlight: 'Sua saúde vem primeiro',
    promises: [
      (
        Icons.favorite_border,
        'Procure um profissional de saúde antes de treinar se você tem alguma '
            'doença ou lesão, está grávida ou não treina há muito tempo.',
      ),
      (
        Icons.pan_tool_outlined,
        'Pare na hora se sentir dor, tontura ou falta de ar.',
      ),
      (
        Icons.open_in_full,
        'Treine em um lugar livre, com piso firme, e deixe o celular bem '
            'apoiado.',
      ),
    ],
    sections: [
      (
        title: 'O que o app não é',
        lines: [
          'O Pump Arena é um jogo de treino. Ele não é orientação médica, de '
              'nutrição nem de educação física.',
          'As metas, a proteína e a leitura do prato são estimativas. A câmera '
              'também pode errar a contagem.',
          'Respeite o seu limite: nenhuma missão, sequência ou duelo vale uma '
              'lesão.',
        ],
      ),
      (
        title: 'Versão em desenvolvimento',
        lines: [
          'O app ainda está sendo feito. Ele pode falhar, mudar ou perder '
              'dados.',
          'Algumas partes são só de exemplo, como a classificação, os itens da '
              'mochila e as ofertas do mercado. Elas vão mudar.',
        ],
      ),
      (
        title: 'Itens e ouro',
        lines: [
          'Ouro, itens, runas e prêmios existem só dentro do jogo. Eles não '
              'têm valor em dinheiro e não podem ser trocados por dinheiro.',
          'Nesta versão, o app não cobra nada, mesmo onde aparece um preço.',
        ],
      ),
      (
        title: 'Respeito',
        lines: [
          'Seu nome aparece para outras pessoas nos duelos, nas salas e no '
              'clã. Não use nome, descrição ou brasão para ofender, ameaçar, discriminar ou '
              'se passar por outra pessoa.',
          'O app recusa palavras ofensivas no nome e na descrição do clã, e a '
              'moderação pode esconder um clã.',
          'Se alguém passar do limite no clã, denuncie. Não use a denúncia '
              'para perseguir ninguém.',
        ],
      ),
      (
        title: 'Jogo limpo',
        lines: [
          'As repetições têm de ser suas e feitas na hora.',
          'Não vale enganar a câmera com vídeo ou com outra pessoa, mudar o '
              'app nem enviar números falsos ao servidor.',
        ],
      ),
      (
        title: 'Sua conta',
        lines: [
          'A conta é opcional, e a entrada é por um código enviado ao seu '
              'e-mail. Não passe esse código a ninguém.',
          'Você pode parar de usar o app, sair ou apagar a conta quando '
              'quiser, na tela Conta. Apagar a conta não tem volta.',
        ],
      ),
      (
        title: 'Seus dados',
        lines: [
          'A Política de privacidade, nas Configurações, diz o que é guardado '
              'e o que não é.',
        ],
      ),
      (
        title: 'Se as regras mudarem',
        lines: ['O texto que vale é sempre o que está nesta tela.'],
      ),
    ],
  );
}
