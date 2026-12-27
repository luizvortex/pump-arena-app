# PUMP ARENA 2.0: O SISTEMA

**Documento de visão e regras · versão 2.1 (revisada em 23/12/2026)**

Este documento define o produto daqui para frente. A
[documentação técnica 1.0](PUMP_ARENA_DOC_TECNICA.md) continua valendo para câmera,
contagem de repetições e as três dungeons. Onde os dois discordarem, vale este.

| Marca | Significado |
|---|---|
| ✅ | Já funciona no app |
| 🎯 | Pedido por você |
| 💡 | Proposta minha, para você aprovar ou mudar |
| ⚖️ | Depende de lei ou regra de loja; precisa de confirmação antes de lançar |

---

# 0. Onde estamos

| Parte | Situação |
|---|---|
| História, registro, avatar e sorteio de classe | ✅ Pronto; falta testar a leitura do rosto em celular |
| Câmera e contagem dos três exercícios | ✅ Pronto e testado com um corpo simulado em 3D (celular torto, cotovelo aberto, celular lento); **nunca calibrado em celular** |
| Três dungeons, 15 andares, 76 inimigos | ✅ Pronto; os inimigos atacam quem para |
| XP, nível, atributos, sequência | ✅ Pronto |
| Missões, rotina, tarefas, baús e ouro | ✅ Pronto; falta testar os lembretes em celular, e o ouro não compra nada |
| Alimentação com foto do prato | ✅ Pronto; falta testar com comida de verdade |
| Campanha e Ranqueada na mesma tela | ✅ Campanha funciona; a Ranqueada tem o servidor ligado; falta o e-mail de entrada e o teste entre dois celulares |
| Mercado | Loja do dia, visuais, comprar, anunciar e vender funcionam, com ouro e itens de teste; falta a conta para ligar os jogadores |
| Itens e forja | Só o desenho das telas, com itens de exemplo |
| Rank, de E a S, revelado pelas missões iniciais | ✅ Pronto |
| Conta e nuvem | Código pronto e testado com servidor de mentira; falta escolher o projeto no Supabase e ligar. Até lá, apagar o app perde tudo |
| Duelo 1 contra 1 | Telas, regras do servidor e treino com rival simulado prontos. Entre dois celulares, só depois de ligar o mesmo projeto do Supabase da conta |
| Efeito da classe na luta | ✅ Pronto: +5% de dano no exercício dela |
| Portal do dia, com regra diferente a cada dia | ✅ Pronto |
| Cobrança da escolha de classe | Não existe; o botão mostra o preço |

## 0.1 Problemas encontrados na revisão

1. **O conteúdo acaba rápido.** As três dungeons somam cerca de 340 repetições, 5 dias de
   treino no limite de 3 andares. O portal do dia (seção 5.4) dá um motivo para voltar
   depois disso, mas ainda faltam dungeons novas.
2. ~~Dá para subir sem treinar.~~ Resolvido: a rotina sozinha para no nível 10 (seção 3.1).
3. ~~A luta não tem risco.~~ Resolvido: os inimigos atacam (seção 5.3).
4. ~~A classe não faz diferença.~~ Resolvido: bônus pequeno no exercício dela (seção 3.3).
5. **A vitória mostra um item que a pessoa não recebe.** Está avisado como exemplo, mas
   precisa sair antes de publicar.
6. ~~O rank tinha duas ideias em conflito.~~ Decidido: todos começam no E e o nível faz o
   rank subir (seção 3.1).

---

# 1. A ideia

**Sua vida é o RPG.** Um dia o Sistema aparece para você e o declara um Caçador do
rank mais fraco. A partir daí, treinar, dormir bem, comer direito e cumprir pequenas
tarefas rende experiência, atributos e itens. As dungeons são onde você usa a força
que construiu no dia a dia.

O que muda em relação à versão 1.0:

| | 1.0 | 2.0 |
|---|---|---|
| Foco | Dungeons | Rotina inteira; dungeon é uma das atividades 🎯 |
| Motivo para abrir o app | Treinar | Missões do dia, todo dia 🎯 |
| Progressão | Nível e classe | Nível, rank, atributos, títulos e equipamentos |
| Recompensa | XP | XP, ouro e itens com raridade 🎯 |
| Entre jogadores | Nada | Mercado de itens 🎯 |

## 1.1 Referências e o que aproveitamos de cada uma

- **Solo Leveling:** janela do Sistema, missão diária, ranks de E a S, portais e a
  sensação de começar fraco e evoluir.
- **Overgeared:** o valor está nos itens. Forjar, melhorar e possuir algo raro com
  o nome de quem o criou.

São inspirações de gênero. Nomes, personagens, frases e artes dessas obras têm dono e
**não podem aparecer no app nem na divulgação**. Tudo aqui usa nomes próprios.

## 1.2 A história 🎯

O mundo vivia um dia comum quando o primeiro **portal** se abriu. Dele saíram monstros.
Eram fracos, e ainda assim a humanidade sofreu muito até eliminá-los. Quando todos
achavam que tinha acabado, os portais voltaram. Dessa vez algo despertou em algumas
pessoas: um **Sistema**, que dá a cada uma a sua **classe** e mostra o seu **rank**.
Elas passaram a entrar nos portais para lutar do outro lado.

Cada portal leva a **outro mundo, com uma torre**. Quem entra só volta para casa quando
a torre é concluída.

Como a história conversa com o jogo:

| Na história | No app |
|---|---|
| Portal | Jogar, no modo Campanha |
| Torre do outro mundo | Os andares de cada portal, na campanha; e a torre ranqueada, contra outros Caçadores (seção 11.3) 🎯 |
| Só volta quem conclui a torre | Sair no meio é **descansar no andar** 💡: o Caçador continua lá dentro e retoma de onde parou |
| O Sistema dá a classe | Sorteio no primeiro acesso (seção 3.3) |
| O Sistema mostra o rank | Revelado ao cumprir as missões iniciais (seção 3.1) 🎯 |

## 1.3 Princípios

1. **Esforço real é a única fonte de poder.** Dinheiro nunca compra força.
2. **O app cuida, não castiga.** Nunca premia exagero, jejum, perda de peso ou dor.
3. **Quanto mais comprovada a atividade, maior o prêmio** (seção 4).
4. **Descanso faz parte.** Dia de descanso mantém a sequência.
5. **Abrir, ver e fazer em 10 segundos.** Registrar um hábito leva um toque.

---

# 2. O dia de um Caçador

| Momento | O que acontece |
|---|---|
| Manhã | O Sistema mostra a noite de sono e entrega as missões do dia |
| Durante o dia | Água, refeições e tarefas, com um toque cada |
| Treino | Uma dungeon ou treino livre com a câmera |
| Noite | Missão de sono: largar o celular no horário combinado |
| Fim do dia | Resumo com XP, atributos e itens; baú se tudo foi cumprido |

---

## 2.1 Primeiro acesso ✅

| Passo | Tela | Para quê |
|---|---|---|
| 0 | Logo e história | Cinco quadros de manhwa (seção 1.2). No último, segura-se o selo para entrar |
| 1 | Nome | Nome ou apelido, até 16 letras |
| 2 | Ponto de partida | Idade, altura e peso, em réguas |
| 3 | Objetivo | Força, perder peso, ganhar massa ou rotina; os de peso pedem uma meta |
| 4 | Ritmo | Experiência e dias por semana (2 a 6) |
| 5 | Seu caminho | Gráficos: repetições em 90 dias, curva de peso e IMC |
| 6 | Avatar | Foto do rosto lida pela IA do celular, ou montagem à mão |
| 7 | Classe | Sorteio animado, com o perfil da classe em cinco atributos |
| 8 | Como lutar | Repetição curta golpeia fraco, completa golpeia forte |
| 9 | Antes de entrar | Privacidade, quando parar, quando falar com um médico |
| 10 | Carta de Caçador | Avatar, classe e "Rank: ainda não revelado"; entrada no portal |

**Contas dos gráficos** 💡 (todas aparecem na tela como estimativa)

- Peso: até 0,5% por semana para perder e 0,25% para ganhar.
- A meta de perda nunca fica abaixo do IMC 18,5 nem passa de 15% do peso atual. Quem já
  está nesse limite não consegue escolher "Perder peso".
- Repetições: aumento de 4% a 8% por semana, conforme os dias de treino (teto de 10%).
- O peso não dá prêmio e não aparece na carta.

**Foto e avatar**

- A leitura mede o formato do rosto, dos olhos e da boca e compara as cores de pele, cabelo
  e barba com as opções do avatar. Roda no celular; a foto é apagada em seguida.
- É um ponto de partida: luz ruim ou fundo parecido com o cabelo pode errar, e tudo pode
  ser ajustado. O avatar é montado pelo app, não é um retrato fiel.
- O avatar tem **corpo masculino ou feminino** 🎯, escolhido no topo do editor. Rosto, olhos,
  boca, roupa e corpo têm arte própria em cada um; cabelos, óculos e cores servem aos dois.
  A barba só aparece no masculino, e a foto não decide o corpo.
- O avatar é feito de **camadas** 🎯: roupa, rosto, olhos, boca, barba, cabelo e extras. As
  peças são artes no estilo dos monstros e combinam entre si; pele, cabelo e olhos são
  guardados só como luz e sombra, e o app aplica a cor. O corpo inteiro usa o mesmo rosto.
- Peça nova: gerar no mesmo enquadramento, sobre fundo verde, e rodar
  `tool/prepare_avatar.py`, que separa as camadas. Os originais ficam em `assets/avatar`
  e, os do mercado, em `assets/market`.
- Um retrato criado por IA generativa ficaria mais parecido, mas exige servidor, custo por
  imagem e consentimento para enviar a foto ⚖️. Fica para depois.

**Outras regras**

- O registro fica no aparelho até existir conta. Dá para refazê-lo na aba Caçador, mas a
  classe só muda pelo sorteio grátis ou pela escolha paga (seção 3.3).
- A idade começa em 18 anos, de forma provisória (decisão 2 da seção 12).
- Entram depois: login e o teste inicial que define a meta das missões (seção 4.2).

---

# 3. Progressão

## 3.0 O que já funciona ✅

Cada treino com a câmera fica guardado no aparelho, mesmo se a pessoa voltar ou minimizar
o app no meio. A demonstração não conta. Tudo abaixo é calculado a partir desses treinos:

| Regra 💡 | Valor |
|---|---|
| Repetição | 2 XP |
| Andar vencido | 30 XP |
| Limite por dia | 100 repetições e 3 andares; depois disso, sem XP e sem atributo |
| Atributo pelo exercício | +1 a cada 20 repetições |
| Nível novo | 3 pontos para distribuir como quiser 🎯 |
| Atributo inicial | Perfil da classe, de 0 a 10 |

- **Distribuir pontos:** na aba Caçador, com mais, menos e confirmar. Depois de confirmar não
  volta atrás. O menu mostra um sinal enquanto houver pontos.
- **Sequência:** conta dias treinados. Os dias de descanso que a pessoa escolheu no registro
  não a quebram: quem treina 3 vezes por semana pode parar até 4 dias seguidos.
- **Na luta:** o efeito é pequeno de propósito; veja a seção 3.2.

Os valores ficam todos em `lib/features/progress/domain/progress.dart`.

## 3.1 Nível e rank ✅ 🎯

XP para passar do nível *n* ao próximo: `40 × n^1,3`, arredondado para a dezena.

O nível e o rank já funcionam; a coluna "Libera" ainda é só plano 💡. O tempo foi simulado com as regras reais de hoje, para quem treina 4 dias por semana (50 repetições e
2 andares por dia) e cumpre toda a rotina, cerca de 1.740 XP por semana.

| Rank | Nível | Chega em cerca de | Libera |
|---|---|---|---|
| E | 1 | início | Missões, hábitos, Caverna dos Goblins |
| D | 10 | 11 dias | Cripta dos Esqueletos, mercado em ouro |
| C | 20 | 9 semanas | Covil do Slime Gigante, forja |
| B | 35 | 8 meses | Portais especiais, guildas |
| A | 50 | mais de 1 ano | Forja de lendários |
| S | 70 | mais de 1 ano | Forja de míticos, título único |

| Perfil simulado | 30 dias | 90 dias | 1 ano |
|---|---|---|---|
| Treina 3x (30 repetições) e cumpre tudo | nível 13 | 20 | 36 |
| Treina 4x (50 repetições) e cumpre tudo | nível 14 | 23 | 41 |
| Treina 4x e não marca nada | nível 11 | 17 | 32 |
| Nunca treina, só marca | nível 9 | 10 | 10 |
| Treina 6x no limite e cumpre tudo | nível 18 | 28 | 52 |

**Limite de quem não treina** ✅ 🎯

- Só com a rotina, a pessoa para no começo do **nível 10**, já no rank D.
- O XP da rotina que passa disso não se perde: fica **guardado**, e o app avisa.
- Cada XP de treino libera 2 XP da rotina 💡. Assim, uma única flexão não derruba o limite.
- Quem treina 3 vezes por semana, mesmo leve, nunca esbarra nele.
- Treino é o que a câmera confere: repetições, andares, a missão de treino do dia e a dos
  andares da semana. O resto é rotina. O ouro e os atributos não mudam.

**Decidido** 🎯

- Todos começam no **rank E**, e é o **nível** que faz o rank subir. Não há prova em dungeon:
  as masmorras são só uma das atividades do app.
- O rank fica escondido até a pessoa cumprir as **seis missões iniciais**, uma de cada área, em
  qualquer dia e ordem:
  1. Fazer o primeiro treino
  2. Bater a meta de água
  3. Registrar uma refeição
  4. Dormir no horário uma vez
  5. Criar e cumprir uma tarefa sua
  6. Vencer o Andar 1 de um portal
- Quem já jogava antes tem o que fez contado. O nível não substitui as missões.
- Ao cumprir a última, o Sistema mostra o rank em tela cheia; cada subida ganha a mesma cena.
- Depois de revelado, o rank não volta a se esconder, mesmo se algo for desmarcado.
- As missões iniciais não dão XP além do normal: o prêmio é o rank.
- Os portais continuam abrindo pela conquista do anterior, sem exigir rank.

## 3.2 Atributos 💡

Cada atributo cresce com o que você faz de verdade:

| Atributo | Cresce com | Efeito no jogo |
|---|---|---|
| Força | Flexão | Dano |
| Agilidade | Agachamento, passos | Tempo da janela de combo |
| Resistência | Abdominal, constância semanal | Menos dano recebido |
| Vitalidade | Sono, água, alimentação | Vida máxima |
| Foco | Tarefas do dia, horários cumpridos | Chance de crítico |

A cada nível o jogador ganha ainda 3 pontos para distribuir como quiser ✅ 🎯. Os três
primeiros crescem com os exercícios; Vitalidade e Foco, com a rotina (seção 4.0).

**Efeito na luta** ✅ 🎯. O que vence é a repetição; o atributo só tempera. Cada ponto vale
um pouco menos que o anterior, e o máximo nunca é alcançado:

```
efeito = máximo × pontos ÷ (pontos + 150)
```

| Atributo | Máximo | 3 pontos | 30 pontos | 150 pontos |
|---|---|---|---|---|
| Força: dano | 20% | 0,39% | 3,33% | 10% |
| Foco: chance de crítico | 5% | 0,10% | 0,83% | 2,5% |
| Agilidade: tempo de combo | 2 s | 0,04 s | 0,33 s | 1 s |
| Resistência: defesa | 20% | 0,39% | 3,33% | 10% |
| Vitalidade: vida | 20 | 0,4 | 3,3 | 10 |

- Caverna inteira, em média, a 60% de amplitude: 76 repetições sem bônus, 74 com 30 pontos
  em Força e em Foco, 69 com 150 em cada. A vida dos inimigos não precisou mudar.
- Repetição com 80% de amplitude sempre bate mais que uma de 40% com Força no máximo.
- O valor inicial da classe **não** conta, só o que foi conquistado. Assim nenhuma classe
  sai na frente, e trocar de classe não compra força.

## 3.3 Classes

As três classes do documento 1.0 continuam. A classe é **sorteada no primeiro acesso** 🎯,
com a mesma chance para todas, e pode ser trocada:

| Troca | Custo | Situação |
|---|---|---|
| Primeiro sorteio | Grátis | ✅ |
| Mais um sorteio | Grátis 🎯 | ✅ |
| **Escolher** a classe, sem sorteio | R$ 9,99 🎯 | A tela e o preço aparecem; a cobrança ainda não existe |

O sorteio grátis sempre traz uma classe diferente da atual, com 50% de chance para cada uma
das outras duas, e a tela mostra essa chance.

**Decidido** 🎯: sorteio não se vende. Quem paga escolhe a classe e recebe exatamente a que
escolheu; assim não há resultado aleatório pago. Substitui a ideia anterior, de R$ 4,99 por
um novo sorteio, que podia ser tratada como caixa de recompensa.

⚖️ A venda ainda passa pelas regras de compra das lojas (seção 7.3).

| Classe | Especialidade | Pontos fortes |
|---|---|---|
| Guerreiro | Flexão | Equilíbrio |
| Monge | Abdominal | Foco e agilidade |
| Bárbaro | Agachamento | Força e vitalidade |

**Bônus na luta** ✅: **+5% de dano no exercício da classe**, igual para as três, somado à
Força. Substitui o ×1,5 do documento 1.0, que faria a classe pesar mais que a repetição.
O valor de 5% é sugestão 💡 e fica em `lib/features/combat/domain/hunter_power.dart`.

Repetições para vencer cada dungeon, em média, sem atributos e com a amplitude variando
entre 50% e 70%:

| Dungeon | Sem bônus | Guerreiro | Monge | Bárbaro |
|---|---|---|---|---|
| Caverna dos Goblins | 76 | **74** | 76 | 76 |
| Cripta dos Esqueletos | 104 | 104 | **99** | 104 |
| Covil do Slime Gigante | 138 | 137 | 137 | **135** |

O dano a mais só encurta a luta quando evita um golpe, por isso a diferença é pequena.

O bônus aparece no sorteio, na escolha paga, na aba Caçador e antes do andar que pede aquele exercício.

---

# 4. Missões, tarefas e hábitos

## 4.0 O que já funciona ✅

| Missão | Como cumpre | Prêmio 💡 |
|---|---|---|
| Treinar *N* repetições | Câmera, em qualquer portal ou no treino livre | 40 XP |
| Beber água | 8 copos, um toque por copo | 10 XP |
| Comer *N* g de proteína | Soma das refeições, por foto do prato ou pela lista | 20 XP |
| Dormir no horário | Marca pela manhã; a hora é escolhida pela pessoa | 20 XP |
| Baú do dia | As quatro acima | 20 XP e 50 de ouro |
| Tarefa pessoal | Até 3, repetem todo dia | 10 XP cada |
| Vencer 3 andares na semana | Câmera | 150 XP |
| 5 noites no horário na semana | Marcação | 150 XP |
| Baú da semana | As duas da semana | 100 de ouro |
| Andar vencido | Câmera, até 3 por dia | 10 de ouro, além do XP |

- **Meta de treino:** começa em 10, 15 ou 20 repetições, conforme a experiência, e sobe 10%
  a cada semana em que a pessoa treinou os dias que prometeu. Para em 40.
- **Descanso:** dá para trocar o treino por 5 minutos de alongamento (20 XP). A semana tem
  tantos descansos quantos a pessoa deixou livres no registro. O baú desse dia não dá ouro,
  porque sem a câmera não há prova.
- **Engano:** tudo o que se marca pode ser desmarcado; o prêmio volta atrás junto.
- **Atributos:** +1 em Vitalidade a cada 10 hábitos cumpridos; +1 em Foco a cada 10 tarefas
  ou baús do dia.
- **Lembretes** ✅: treino na hora escolhida, água às 10h, 14h e 17h, e meia hora antes de
  dormir. Ficam em Missões › Minhas e começam desligados; a permissão só é pedida ao
  ligar ou, se ela faltar, ao tocar no aviso do painel.
  O que já foi cumprido não avisa, nem o treino em dia de descanso ou depois dos dias
  prometidos na semana. São agendados 7 dias à frente, sem servidor: quem para de abrir o
  app deixa de ser avisado. Horários aprovados 🎯.
- **Falta:** missões surpresa e de história, item no baú da semana e o bônus de
  XP da sequência (seção 4.5). O ouro ainda não compra nada.

## 4.1 Níveis de prova 💡

Marcar "bebi água" é fácil de fingir. Se isso rendesse item vendável, o mercado
quebraria em uma semana. Por isso toda atividade tem um nível de prova:

| Prova | Como é verificada | Pode render |
|---|---|---|
| **Ouro** | Câmera contou as repetições | XP, ouro, atributo e **itens negociáveis** |
| **Prata** | Sensor ou relógio (sono, passos) | XP, ouro, atributo e itens **vinculados à conta** |
| **Bronze** | O jogador marcou | XP e atributo, com limite diário |

**Hoje:** o marcado à mão não dá ouro no baú do dia, mas rende XP sem outro limite além das
próprias missões: 80 por dia, mais 40 em dia de descanso, e 150 por semana. Sem treino, isso
para no nível 10 (seção 3.1).

## 4.2 Tipos de missão

Plano completo. O que já vale hoje, com os prêmios reais, está na seção 4.0; surpresa e
história ainda não existem.

| Tipo | Exemplo | Prêmio 💡 |
|---|---|---|
| **Diária** | 20 flexões, 8 copos de água, dormir no horário | 100 XP, 50 de ouro e baú se completar todas |
| **De descanso** | Alongar, caminhar, dormir bem | 50 XP; mantém a sequência |
| **Semanal** | 3 andares e 5 noites no horário | 300 XP e item incomum ou melhor |
| **Pessoal** | "Estudar 30 min", criada pelo jogador | Até 3 por dia, 10 XP cada |
| **Surpresa** | "Um portal se abriu: 15 agachamentos em 1 hora" | Item extra; opcional e sem punição |
| **História** | Capítulos que apresentam o mundo | Itens e títulos fixos |

A meta já se ajusta à pessoa (seção 4.0). O teste inicial, no lugar da experiência
informada, fica para depois 💡.

## 4.3 Sono

- Hoje é só marcação manual, com a hora escolhida pela pessoa ✅.
- Depois: prova prata pelo Health Connect, no Android; sem relógio, vale o registro manual, em
  bronze.
- Premia **regularidade de horário** e noites entre 7 e 9 horas para adultos.
- Dormir além disso não rende mais. Noite ruim não tira nada.

## 4.4 Alimentação

- **Meta de proteína** ✅: 1,4 g por kg, o começo da faixa indicada para quem treina, sem
  contar peso acima do IMC 25. Vai de 40 a 220 g, e a pessoa pode mudar. Passar da meta não
  rende mais.
- **Foto do prato** ✅: o ML Kit, com o modelo de pratos do Google (AIY food_V1, licença
  Apache 2.0, 21 MB), roda no aparelho e sugere os alimentos. A pessoa confere e diz a
  quantidade em medidas de casa. A foto é apagada em seguida.
- **Limites da foto:** o modelo reconhece o prato, não os gramas nem cada ingrediente, e foi
  treinado mais com comida norte-americana. O próprio Google avisa que ele não serve para
  calcular nutrição; por isso a conta vem da tabela e da quantidade informada.
- **Tabela** (`food.dart`): 19 alimentos, com base na TACO. Falta conferir cada valor na
  tabela oficial antes do lançamento. O que não está nela entra pelos gramas do rótulo.
- **Decidido (dez/2026):** o reconhecimento tem que ser grátis, então fica o modelo atual.
- **Adiado 💡:** IA na nuvem para pratos misturados. A melhor opção pesquisada foi o Gemini
  Flash-Lite, a cerca de US$ 0,0013 por foto (estimativa), com a chave em um servidor e
  consentimento para a imagem sair do aparelho. O plano grátis dele não serve: pessoas do
  Google podem ver as fotos. O MobileCLIP2, da Apple, não permite uso comercial.
- Fruta, verdura e horário das refeições: ainda não existem.
- Premia **comer bem e regularmente**, nunca comer menos.
- **Fora do app:** contagem de calorias e prêmio por emagrecer ou por jejum. O registro
  aceita um peso desejado, com limites seguros (seção 2.1), mas ele nunca vira missão.
  Combinar jogo com restrição alimentar pode estimular transtornos.

## 4.5 Sequência e falha 💡

- Cada dia cumprido soma na sequência; ela dá até +20% de XP (2% por dia, 10 dias).
- A sequência já existe ✅ e respeita os descansos escolhidos no registro (seção 3.0). O
  bônus de XP ainda não.
- Falhar reduz o bônus pela metade, em vez de zerar. Não há exercício como castigo.

## 4.6 Limites de saúde

- XP de treino só nos 3 primeiros andares e nas 100 primeiras repetições do dia ✅. Os
  itens seguirão o mesmo limite. Depois, só diversão.
- Aviso para parar em caso de dor ou tontura ✅. Perguntas de saúde antes do primeiro treino:
  ainda não existem.
- Ranqueada: 5 duelos seguidos valendo runas; depois, volta 1 a cada 15 minutos 🎯 (seção 11.3).
- O app não é orientação médica nem nutricional, e isso fica escrito nele.

---

# 5. Dungeons

| Dungeon | Rank | Exercício | Situação |
|---|---|---|---|
| Caverna dos Goblins | E | Flexão | ✅ 5 andares, 27 inimigos e chefe |
| Cripta dos Esqueletos | D | Abdominal; chefe com flexão | ✅ 5 andares, 25 inimigos e chefe de duas fases |
| Covil do Slime Gigante | C | Agachamento; chefe com os três | ✅ 5 andares, 24 inimigos e chefe de três fases |
| Toca da Matilha | C | Flexão; chefe com agachamento | ✅ 5 andares, 24 inimigos e chefe |
| Ninho das Aranhas | B | Abdominal; chefe com agachamento | ✅ 5 andares, 24 inimigos e chefe |
| Forja dos Orcs | B | Agachamento; chefe com flexão | ✅ 5 andares, 24 inimigos e chefe |
| Pântano das Bruxas | A | Flexão; chefe com abdominal | ✅ 5 andares, 24 inimigos e chefe |
| Ruínas dos Golens | A | Abdominal; chefe com os três | ✅ 5 andares, 24 inimigos e chefe |
| Castelo dos Cavaleiros Caídos | S | Agachamento; chefe com os três | ✅ 5 andares, 24 inimigos e chefe |
| Covil do Dragão | S | Flexão; chefe com os três | ✅ 5 andares, 24 inimigos e chefe |

## 5.0 Andares ✅ 🎯

A dungeon é uma torre que se sobe andar por andar. O mapa mostra só "Andar 1",
"Andar 2" e assim por diante: **o que há dentro é surpresa**.

| Andar | Inimigos | Vida somada | Flexões, em média | Chance de trio |
|---|---|---|---|---|
| 1 | 5 | 58 | 11 | 10% |
| 2 | 5 | 68 | 12 | 15% |
| 3 | 5 | 82 | 13 | 20% |
| 4 | 6 | 138 | 19 | 25% |
| 5 | 6, com o Chefe Goblin | 168 | 22 | 30% |

- As oito artes de goblin estão em uso. A vida vai de 10 (Dardo) a 60 (Chefe).
- A cada entrada, o jogo sorteia quem aparece junto: sozinho, em **dupla** (40%) ou em
  **trio**. São sempre classes diferentes, e o chefe vem só.
- Ataca-se um por vez; quem está atrás assume a frente quando o primeiro cai.
- O combo continua de um inimigo para o outro.
- **Dá para sair quando quiser.** Cada inimigo derrotado fica salvo no aparelho. O que
  estava em luta volta com a vida cheia.
- O andar seguinte abre ao vencer o anterior, e os vencidos podem ser repetidos.

Esta tabela substitui a da seção 6.2 do documento 1.0.

### Cripta dos Esqueletos ✅ 💡

| Andar | Inimigos | Vida somada | Repetições, em média | Chance de trio |
|---|---|---|---|---|
| 1 | 4 | 68 | 14 | 15% |
| 2 | 5 | 86 | 18 | 20% |
| 3 | 5 | 94 | 19 | 25% |
| 4 | 6 | 108 | 23 | 30% |
| 5 | 5, com o Necromante | 152 | 28 | 35% |

- Arqueiro (14 de vida), Soldado (18) e Mago (22). O Necromante tem 80.
- **O Necromante tem duas fases.** A primeira metade da vida só cai com abdominal; a
  segunda, só com flexão. Na troca, o jogo dá 6 segundos para mudar de posição, sem
  curar o chefe nem quebrar o combo.
- Abertura própria: uma caveira em chamas azuis abre a boca e a câmera mergulha no olho
  dela. Cada dungeon tem a sua revelação; os olhos no escuro são só dos goblins.
- O portal abre ao conquistar a Caverna. Exigir rank é a decisão 4 da seção 12.

### Covil do Slime Gigante ✅ 💡

| Andar | Inimigos | Vida somada | Repetições, em média | Chance de trio |
|---|---|---|---|---|
| 1 | 4 | 198 | 19 | 20% |
| 2 | 5 | 250 | 24 | 25% |
| 3 | 5 | 276 | 26 | 30% |
| 4 | 6 | 316 | 30 | 35% |
| 5 | 4, com o Slime Rei | 338 | 38 | 40% |

- Slime (40 de vida), Slime Duplo (52) e Slime de Espinhos (66). A vida é maior porque
  o agachamento causa mais dano.
- **O Slime Rei tem 180 de vida em três partes iguais:** agachamento, abdominal e
  flexão, com 6 segundos em cada troca. Parado, recupera 1 por segundo.
- Abertura própria: um slime cai do teto, salta na câmera e estoura em gosma.
- O portal abre ao conquistar a Cripta.

### Portais 4 a 10 ✅ 💡

Todos têm 5 andares: os três inimigos comuns se misturam nos quatro primeiros (4, 5, 5 e 6
inimigos) e o chefe fecha o quinto, depois de um de cada. A chance de trio vai de 20% a 40%.
Cada portal abre ao conquistar o anterior, e o exercício alterna de um para o outro. Todo chefe
recupera 1 de vida por segundo e troca de exercício em partes iguais.

| Portal | Inimigos (vida) | Chefe (vida) | Exercícios do chefe | Abertura própria |
|---|---|---|---|---|
| Toca da Matilha | Lobo de Gelo (31), Lobo de Cristal (40), Caçador da Matilha (51) | Lobo Alfa (178) | Flexão → agachamento | Três garras rasgam o gelo da tela |
| Ninho das Aranhas | Aranha da Caverna (22), Aranha de Veneno (28), Aranha Couraçada (36) | Rainha Aranha (165) | Abdominal → agachamento | Uma teia se fecha e arrebenta |
| Forja dos Orcs | Orc Aprendiz (46), Orc Guerreiro (60), Orc Fundidor (75) | Senhor da Forja (210) | Agachamento → flexão | Uma pancada racha a placa de ferro, com metal derretido nas rachaduras |
| Pântano das Bruxas | Sapo do Pântano (33), Bruxa do Pântano (43), Raiz Viva (54) | Bruxa Anciã (190) | Flexão → abdominal | A névoa fecha e luzes se acendem dentro dela |
| Ruínas dos Golens | Golem de Pedra (25), Golem de Musgo (32), Golem de Cristal (41) | Golem Colosso (185) | Abdominal → agachamento → flexão | Um muro sobe, a runa acende e ele se abre ao meio |
| Castelo dos Cavaleiros Caídos | Cavaleiro Caído (50), Lanceiro Caído (64), Cavaleiro Pesado (82) | Rei Caído (230) | Agachamento → abdominal → flexão | Chamas azuis de fantasma cobrem a tela |
| Covil do Dragão | Draco (38), Cultista do Dragão (49), Guardião Dourado (63) | Dragão Ancião (220) | Flexão → agachamento → abdominal | Um sopro de fogo varre a tela |

- As aberturas são desenhadas em código (`lib/game/place_reveal.dart`) e não mostram inimigos.
- A dificuldade sobe devagar de propósito: o Covil do Dragão pede só um quarto a mais de
  repetições que o Covil do Slime. Falta sentir isso em gente de verdade.
- O portal do dia continua só com os três primeiros temas, para não revelar os inimigos novos.
- As artes foram geradas no Figma em dezembro de 2026; os pedidos estão em
  `docs/ARTES_DOS_PORTAIS.md` e o recorte, em `tool/prepare_assets.py`.

### Pendente de arte 🎯

Integrar os inimigos ao cenário: hoje parecem recortes flutuando sobre o fundo. Refazer
no Higgsfield, com chão, sombra e luz do próprio cenário, **depois da base pronta**.

## 5.1 Combate ✅

```
dano = base × (1 + 1,4 × amplitude) × combo × (crítico ? 2 : 1) × (1 + Força + classe)
base = 4 no agachamento, 3 na flexão, 2 no abdominal
crítico = 2% + 13% × amplitude² + Foco   (no máximo 15% antes do Foco)
combo = +10% por repetição seguida, até +50%; zera após 5 s + Agilidade parado
```

**A profundidade paga em todo golpe, não na sorte** 🎯. O crítico é raro e especial: a 60% de
amplitude saem de 1 a 3 por andar, e perto de 100%, de 1 a 4. Repetições para vencer cada
dungeon, em média, sem atributos (500 lutas simuladas por andar):

| Amplitude | Caverna | Cripta | Covil |
|---|---|---|---|
| 30%, rasa | 95 | 136 | 182 |
| 60%, média | 76 | 102 | 136 |
| 95%, funda | 62 | 80 | 104 |

Os portais 4 a 10 crescem devagar, também em repetições:

| Amplitude | Matilha | Aranhas | Orcs | Bruxas | Golens | Cavaleiros | Dragão |
|---|---|---|---|---|---|---|---|
| 30%, rasa | 177 | 196 | 203 | 203 | 213 | 219 | 218 |
| 60%, média | 138 | 149 | 156 | 154 | 165 | 170 | 168 |
| 95%, funda | 102 | 117 | 123 | 127 | 125 | 129 | 128 |

A classe soma 5% no exercício dela (seção 3.3). Falta o equipamento 💡: até +50%, somando
tudo.

### Como a flexão é contada ✅

- **De lado ou de frente, sozinho:** a pessoa não escolhe o ângulo. O celular pode ficar em pé
  ou deitado. O ângulo só troca com os braços esticados.
- **Só conta em posição:** mãos firmes no chão e corpo esticado. Ajeitar-se, ficar de quatro ou
  tirar a mão do chão não vira golpe.
- **Nada se perde:** a flexão feita durante a apresentação do inimigo vale quando a luta começa.
- **Conferida com dois vídeos reais**, um de cada ângulo: 7 de 7 nos dois. Falta conferir no
  celular, com mais pessoas e lugares. Ainda pode enganar quem deita e ergue só o peito.

### Como o agachamento e o abdominal são contados ✅

- **Agachamento:** o quadril precisa descer. Mexer as pernas sentado ou erguer só o joelho não vale.
- **Abdominal:** o tronco precisa subir. Vale com os pés perto do quadril; puxar os joelhos
  deitado ou dobrar o corpo em pé não vale.
- **Conferidos só com corpos simulados.** Falta conferir no celular, com pessoas de verdade.
- **Câmera que para no meio:** após 7 segundos sem imagem o app a reabre uma vez; se ela faltar
  de novo, avisa. A contagem fica guardada.

## 5.2 Dungeon evolui junto 💡

Equipamento melhor não pode significar **menos exercício**. Cada rank tem uma versão da
dungeon calculada para exigir um total de repetições, e não de vida:

| Rank | E | D | C | B | A | S |
|---|---|---|---|---|---|---|
| Repetições por andar, em média | 15 | 20 | 25 | 30 | 35 | 40 |

O item ajuda a vencer com folga, causar números maiores e enfrentar o rank acima.

## 5.3 O inimigo ataca ✅ 🎯

Ritmo constante é a defesa. Quem fica 5 segundos sem repetição leva um golpe, e outro a cada
5 segundos parado.

| Regra 💡 | Valor |
|---|---|
| Vida do Caçador | 100, sempre cheia ao entrar no andar |
| Fôlego | +10 de vida a cada inimigo derrotado |
| Resistência | Até 20% menos dano recebido (30 pontos: 3,33%) |
| Vitalidade | Até 20 de vida a mais (30 pontos: 3,3) |
| Agilidade | O tempo a mais de combo também adia o golpe |

| Inimigos | Dano por golpe | Chefe |
|---|---|---|
| Goblins | 3 a 6 | 7 |
| Esqueletos | 4 a 6 | 7 |
| Slimes | 4 a 6 | 5, porque a luta é a mais longa |
| Portais 4 a 10 | 4 a 6 | 4 ou 5, pelo mesmo motivo |

- **Começa só depois da primeira repetição**, para dar tempo de se posicionar. Apresentações,
  troca de exercício, queda de inimigo e câmera fechada não contam como tempo parado.
- **Cair não castiga.** Os inimigos derrotados continuam derrotados e as repetições rendem XP
  por inteiro; só não há prêmio de andar vencido. A proposta antiga, de cortar metade do XP,
  saiu por contrariar o princípio 2.
- **Sair e salvar** é o jeito certo de descansar: na volta, a vida está cheia.
- Os chefes curam 1 por segundo, em vez de 2 ou 3: curar e bater ao mesmo tempo ficou injusto.

Chance de vencer o último andar, simulada com uma repetição a cada 3 s e 60% de amplitude:

| Ritmo | Caverna | Cripta | Covil |
|---|---|---|---|
| Séries de 8, 15 s de descanso | 100% | 100% | 100% |
| Séries de 8, 20 s de descanso | 100% | 100% | 92% |
| Séries de 8, 30 s de descanso | 74% | 21% | 0% |
| Séries de 4, 60 s de descanso | 0% | 0% | 0% |

Nos portais 4 a 10, descansar 15 s entre séries de 8 sempre basta. Com 20 s, a Matilha e os
Orcs ainda caem sempre; os últimos caem em cerca de metade das vezes ou menos, e aí os
atributos ajudam.

Falta conferir em celular, com gente de verdade cansada.

## 5.4 Portal do dia ✅ 🎯

Um portal por dia, o mesmo para todos, com inimigos sorteados pela data e uma regra
diferente. Reaproveita a arte pronta e fecha à meia-noite.

| Regra 💡 | O que muda |
|---|---|
| Só golpe fundo | Repetição com menos de 40% de amplitude (72 graus na flexão) não causa dano, mas mantém o ritmo |
| Sem trégua | O inimigo ataca a cada 4 segundos parado, em vez de 5 |
| Crítico triplo | O crítico causa o triplo do dano, em vez do dobro |
| Horda | Mais inimigos, em trios, com metade da vida |

- **O exercício muda todo dia**: flexão, abdominal e agachamento se alternam. Com as quatro
  regras, a combinação só se repete depois de 12 dias.
- **Tamanho:** cerca de 25 repetições, sem chefe. É igual para todos os níveis por enquanto.
- **Prêmio:** 60 XP e 25 de ouro ao fechar, uma vez por portal e fora do limite de três
  andares por dia. As repetições rendem XP dentro do limite normal de 100.
- **Vale para todo mundo desde o primeiro dia**, sem precisar conquistar uma dungeon. Também
  conta para os andares da semana e para a missão inicial de vencer um andar.
- Sair no meio guarda o progresso até a meia-noite. Fechado, ele não abre de novo.
  Quem já está lutando na virada termina, e vale para o portal de ontem.
- A tela mostra a regra, o exercício e quantos são, mas não quais inimigos.
- A data é a do celular: mudar o relógio abre outro portal. Só a conta resolve (seção 8).

Os valores ficam em `battle_rule.dart`, `daily_portal.dart` e `progress.dart`.

---

# 6. Itens

## 6.1 Espaços

Arma, elmo, peitoral, luvas, botas, anel e **aura**. A aura é visual: muda a cor do fogo
e do esqueleto na câmera, e por isso aparece em qualquer vídeo que o jogador gravar.

## 6.2 Raridade 💡

| Raridade | Cor | Bônus por item | Inimigo | Baú do andar |
|---|---|---|---|---|
| Comum | Cinza | 1% | 60% | 30% |
| Incomum | Verde | 2% | 27% | 38% |
| Raro | Azul | 3% | 10% | 22% |
| Épico | Roxo | 5% | 2,7% | 8,5% |
| Lendário | Dourado | 7% e um efeito especial | 0,3% | 1,5% |
| Mítico | Vermelho | 8% e um efeito único | só na forja | só na forja |

Cada inimigo derrotado deixa item em 10% das vezes, e vencer o andar sempre rende um baú.
Com 4 andares por semana, isso dá em média **um raro por semana, um épico a cada 2 ou 3 semanas e um lendário a
cada 4 meses**. O bônus total é limitado a +50% (cinco peças lendárias já dão +35%).

As chances ficam visíveis no app.

## 6.3 Forja

- **Desmontar** transforma itens repetidos em material.
- **Forjar** usa material, ouro e um **feito físico**, por exemplo "100 flexões em 7 dias".
  Sem o feito não há item, com ou sem ouro.
- **Melhorar** vai de +1 a +10. A melhoria falha às vezes, mas nunca destrói o item.
- **Assinatura:** itens épicos ou melhores levam o nome de quem forjou, para sempre.
- **Tiragem:** lendários e míticos são numerados ("nº 12 de 100 da temporada").

## 6.4 Vinculado ou negociável

| Origem | Situação |
|---|---|
| Baú de missão, hábito, sono | Vinculado à conta |
| Dungeon e portal, com a câmera | Negociável por ouro |
| Forja | Negociável por ouro; vincula quando equipado |
| Aura e visual de temporada | Negociável; único tipo candidato a dinheiro real |

---

# 7. Economia

## 7.1 Moedas

| Moeda | Como entra | Como sai | Compra com dinheiro? |
|---|---|---|---|
| **Ouro** | Missões, dungeons, venda de itens | Forja, taxa do mercado, portais | **Nunca** |
| **Reais** | Venda de visual a outro jogador | Saque | Não fica guardado no app |

Ouro e reais **nunca** se convertem um no outro.

O ouro precisa sair na mesma velocidade em que entra. Metas: taxa de 10% no mercado e
forja consumindo ao menos metade do que é gerado. Acompanhamos toda semana.

## 7.2 Mercado em ouro (primeira etapa)

- Anúncio com preço fixo e validade de 7 dias; compra imediata.
- **Preço comum por raridade** 💡: 40, 120, 480, 1.500, 4.200 e 9.000 de ouro, de Comum a
  Mítico. O anúncio vai da metade ao dobro disso.
- **Taxa de 10%** sobre cada venda entre Caçadores; esse ouro some do jogo.
- **Mercador** 💡: compra na hora por 40% do preço comum. É sempre menos do que o menor
  anúncio rende, então vale para quem tem pressa ou quer esvaziar a mochila. Como cria
  ouro novo, é o primeiro valor a baixar se sobrar ouro no jogo.
- Item vinculado aparece com cadeado e não pode ser vendido.
- Histórico de preços visível e faixa mínima e máxima para evitar golpe e transferência
  disfarçada.
- Liberado no rank D, o que afasta contas criadas só para vender.

A tela tem três partes 🎯: **Loja** (o mercador), **Caçadores** (compra entre jogadores) e
**Vender**. Na Loja 💡:

- Duas ofertas por dia, que saem da data e são iguais para todos.
- Um baú grátis por dia, sempre com 20 de ouro. Conteúdo fixo e à vista: **nada de baú pago
  com surpresa**.
- Visuais, que não mudam o dano, por 600 (Moletom), 1.200 (Manto) e 2.000 (Armadura). Hoje
  essas roupas são livres na montagem do Caçador: falta decidir quais viram compra.
- Escolher a classe por R$ 9,99: só mostra o preço, a cobrança não existe.

**Hoje:** a tela funciona por inteiro em **modo de teste**, com 1.000 de ouro de mentira e
itens de exemplo. O ouro de verdade não é usado, e as trocas somem ao fechar o app. Ficam
para depois: arte e função dos itens (pendente, por decisão do dono do produto), histórico
de preços e a ligação com outros jogadores, que precisa de conta e servidor.

Os valores ficam em `market.dart`.

## 7.3 Mercado em dinheiro real 🎯 ⚖️

É possível buscar isso, mas é a parte de maior risco do projeto. Não basta programar.

**O que já sabemos**

| Tema | Regra | Efeito no projeto |
|---|---|---|
| Google Play: prêmio | Fora dos programas autorizados, veta participar usando dinheiro real, **inclusive itens comprados com dinheiro**, para ganhar prêmio com valor real [1] | Uma espada comprada não pode ajudar a ganhar itens vendáveis |
| Google Play: moeda | Moeda virtual só pode ser usada no app em que foi comprada [2] | Ouro não vira dinheiro |
| Google Play: pagamento | O app não pode levar o usuário a outra forma de pagamento por botão, link, mensagem ou tela, salvo em programas específicos de alguns países [2] | O app não pode apontar para um site de vendas sem entrar em um desses programas |
| Apple | Conteúdo digital usado no app precisa da compra da própria Apple; caixa sorteada e paga precisa mostrar as chances [3] | Venda entre jogadores dentro do app tende a ser recusada no iOS |
| Lei 15.211/2025 (ECA Digital) | Proíbe caixa de recompensa em jogo para menores ou com acesso provável deles. A lei define a caixa como item aleatório obtido **mediante pagamento**; em vigor desde 17 de março de 2026 [4] | Item ganho treinando, de graça, não se encaixa nessa definição. Nunca vender baú, chave ou sorteio |
| Lei 14.852/2024 | O marco legal dos games deixa de fora jogo com aposta e prêmio em ativo real ou virtual, ou que envolva resultado aleatório [5] | Item sorteado e vendável por dinheiro pode tirar o app dessa lei e aproximá-lo de aposta |

| Lei 12.865/2013, art. 6º | Quem mantém conta com aporte e saque de clientes, ou executa pagamentos, exerce atividade de instituição de pagamento; operação pequena pode ficar de fora, conforme o Banco Central [6] | O app não guarda saldo em reais; quem recebe e divide é uma empresa autorizada |
| Lei 12.865/2013, art. 6º, § 3º | Instrumento de pagamento da própria empresa, só para comprar o que ela oferece, não é arranjo de pagamento [6] | Ajuda o ouro, que nunca vira dinheiro |
| MP 1.394/2026 | Proíbe aposta de quota fixa: pôr valor em risco para ganhar prêmio definido por um multiplicador. Vale desde 25 de setembro de 2026 e ainda não foi votada; perde a validade em março de 2027 se não virar lei [7] | Treinar de graça não põe dinheiro em risco. Nunca cobrar entrada, tentativa ou baú que possa dar item vendável |

**De jogador para jogador: três caminhos**

| Caminho | Como é | Avaliação 💡 |
|---|---|---|
| Direto | Um paga o outro por fora, e o app só transfere o item | Menos obrigação com pagamento, mas sem proteção contra golpe, e a loja pode recusar |
| Intermediado | Empresa de pagamento autorizada recebe, separa a taxa e paga o vendedor | **Recomendado**, em site próprio e só com visuais |
| Saldo no app | O jogador guarda reais no app e saca depois | Evitar: aproxima o app de instituição de pagamento |

Não achamos lei que proíba uma pessoa de vender item virtual a outra. Isso é leitura nossa,
não parecer: falta confirmar com advogado.

**O que ainda precisa de resposta de advogado**

1. Só intermediar, com empresa autorizada, dispensa autorização do Banco Central?
2. Item raro sorteado em dungeon gratuita e vendável em reais pode ser tratado como
   prêmio ou aposta?
3. Quem responde por imposto, estorno, arrependimento e fraude?
4. Qual verificação de idade é aceita?

**Desenho proposto, o de menor risco** 💡

1. Só **itens visuais**, sem nenhum efeito no combate nem nas chances. Isso reduz o
   risco com a regra do Google e mantém o princípio de que dinheiro não compra força.
2. O app nunca vende caixa, chave, tentativa ou sorteio de **nada**. Na troca de classe
   paga (seção 3.3), a pessoa escolhe o que leva.
3. Só maiores de 18 anos com identidade confirmada, rank C e 60 dias de conta.
4. Pagamento por empresa autorizada, que recebe e divide o valor. O app **não guarda
   dinheiro de ninguém**.
5. Venda feita em um **site próprio**. O app mostra o item na coleção, mas não anuncia nem
   aponta para o site, a menos que a loja autorize por escrito ou por programa oficial.
6. Espera de 7 dias até o vendedor receber, limite mensal e bloqueio de contas suspeitas.
7. Item comprado fica 30 dias sem poder ser revendido.

**Sinal verde:** só começamos a programar com parecer jurídico escrito, resposta das
lojas e 3 meses de mercado em ouro sem fraude relevante. Se o dinheiro real não for
aprovado, o jogo continua completo com o ouro.

## 7.4 Como o app se sustenta 💡

Assinatura com relatórios avançados e visuais fixos, e visuais vendidos diretamente, sem
sorteio. Nada que dê vantagem.

---

# 8. Contra trapaça

Com itens de valor, alguém vai tentar enganar a câmera. O sorteio e o saldo ficam
**somente no servidor**; o celular envia o treino e recebe o resultado.

| Tentativa | Defesa |
|---|---|
| App modificado enviando treinos falsos | Verificação de integridade do aparelho e limites plausíveis |
| Vídeo gravado na frente da câmera | Desafio no início ("levante o braço direito") e análise de repetição idêntica |
| Muitas contas da mesma pessoa | Um aparelho por conta com prêmio; mercado só no rank D |
| Combinar preço para passar dinheiro | Faixa de preço e revisão de vendas fora do padrão |

Nenhuma defesa é perfeita. É mais um motivo para o dinheiro real vir por último.

---

# 9. Dados e privacidade

Sono, alimentação e exercício são tratados como **dados de saúde**, sensíveis na LGPD ⚖️.

- O vídeo **nunca sai do celular**. Vai para o servidor só o resumo do treino.
- Consentimento separado para cada tipo de dado, com opção de recusar e continuar jogando.
- Dados de saúde não são vendidos, não alimentam anúncio e não aparecem para outros.
- Botões para copiar tudo e apagar a conta.

**Como a conta funciona** (servidor ligado; falta o envio dos e-mails):

- Entra-se com um código de 6 números por e-mail, sem senha. A conta é opcional.
- **Entrar sem conta (só nas versões de teste):** abre uma visita no servidor, sem e-mail, que
  já pode criar clã e duelar. Só aquele aparelho a abre; "Encerrar visita" apaga tudo. Depende
  da opção de entrada anônima do Supabase (`supabase/README.md`, item 5) e fica fora da loja.
- O aparelho manda: o jogo segue sem internet e a cópia sobe depois.
- **A cópia automática do Android está desligada**, para peso, altura e idade não saírem do
  aparelho sem a pessoa pedir. Ao trocar de celular, só quem tem conta recupera o progresso;
  quem não tem recomeça.
- Peso, altura, idade, objetivo, sono, água, refeições e rotina só sobem se a pessoa ligar
  a opção, que começa desligada. Desligar apaga esses dados da conta.
- Os dias treinados e de descanso sobem sempre: a sequência depende deles.
- Se aparelho e conta mudaram separados, a pessoa escolhe qual continua.
- Itens e ouro **não** podem vir desta cópia quando valerem algo: ela é feita pelo celular e
  pode ser adulterada. Eles precisam das tabelas do servidor, abaixo.

**No app:** Configurações traz o resumo, a Política de privacidade e os Termos de uso. Os
textos ficam em `lib/features/settings/domain/legal_text.dart` e descrevem o que o código
faz: mudou a câmera, a conta, o duelo, o clã ou o prazo de limpeza, muda o texto junto.

## 9.1 Tabelas principais (Supabase)

A primeira já está escrita, em `supabase/migrations`: `saves`, uma cópia do progresso por
pessoa. As demais entram com os itens de verdade:

| Tabela | Guarda |
|---|---|
| `profiles` | nome, classe, nível, rank, XP, atributos |
| `workouts` | exercício, repetições, amplitudes, dungeon, situação da verificação |
| `quests` e `quest_progress` | modelos de missão e andamento por dia |
| `habit_logs` | sono, água, refeição, tarefa e o nível de prova |
| `item_templates` | catálogo: espaço, raridade, efeito, tiragem |
| `items` | cada item real: dono, número, melhoria, quem forjou, vínculo |
| `ledger` | toda entrada e saída de ouro; só recebe linhas, nunca edita |
| `item_history` | toda mudança de dono de cada item |
| `listings` e `trades` | anúncios e vendas |

Regras: cada um lê apenas o que é seu (RLS); o app não grava em `items`, `ledger` nem
`trades`, somente funções do servidor; cada venda é uma única transação, para um item
nunca ter dois donos.

O treino continua funcionando sem internet. O item é sorteado quando a conexão volta.

## 9.2 Pendências dos textos legais ⚖️

Os dois textos são **rascunhos e ainda não passaram por revisão jurídica**. Antes de publicar:

- Decidir e escrever: quem é o responsável pelos dados (nome e documento), um contato para
  pedidos de privacidade, idade mínima (o registro só aceita a partir de 18, de forma
  provisória), base legal, prazos de resposta, foro e data de vigência.
- Pôr a política também em um endereço na internet: as lojas pedem o link. Se houver
  cadastro, elas pedem ainda um caminho para apagar a conta fora do app.
- ✅ A tela de entrar diz que a pessoa aceita os dois textos e abre cada um.
- Preencher as declarações de dados das lojas, contando o ML Kit, que envia ao Google dados
  técnicos do aparelho e do desempenho, sem as imagens.
- ✅ A permissão de microfone que a peça da câmera acrescentava saiu.
- Conferir no projeto do Supabase por quanto tempo ficam registros de acesso e cópias de
  segurança depois de apagar a conta. O serviço que enviará os e-mails entra no texto.

---

# 10. Telas

Menu com cinco abas, com Jogar no centro 🎯. A ordem e o jeito dos botões se inspiram em
jogos de arena; o visual é o nosso. A coluna da direita diz o que ainda é **exemplo**.

| Aba | Conteúdo | Ainda é exemplo |
|---|---|---|
| **Mercado** | Loja do dia, compra entre Caçadores e venda, com o mercador na barraca | Itens e ouro são de teste |
| **Caçador** 🎯 | Corpo inteiro com o equipamento dos lados e a força de luta em cima; embaixo, Atributos (onde se distribuem os pontos), Mochila, Forja e Treinos | Itens da mochila e do corpo; a forja está "Em breve" |
| **Jogar** 🎯 | Abre o app. No alto, a troca entre **Campanha** (portais, andares e treino livre) e **Ranqueada** (modo, torre, runas, etapas e duelo); dos lados, o portal do dia e o baú do dia | A classificação |
| **Missões** | Baú do dia, treino, rotina, tarefas pessoais, semana e sequência | Nada: funciona |
| **Clã** 🎯 | Procurar ou fundar clã; dentro dele, Fenda, Membros e Mural (seção 11.4) | Nada, mas precisa do servidor |

O número no menu diz quantas missões faltam hoje e quantos pontos há para distribuir.

**Configurações** ✅ abre em Jogar, no menu "Mais opções". Tem a conta (entrar, sair com
confirmação e o caminho para copiar ou apagar), a privacidade em destaque, os termos, os
lembretes e "Refazer registro", que saiu do menu. Sem servidor, diz que tudo fica no aparelho.

O fim do treino mostra XP, nível, ouro e atributo de verdade; no andar vencido, o item ainda
é de exemplo. Cada tela avisa o que nela é exemplo. Os exemplos ficam todos em
`lib/core/sample/sample_data.dart` e saem dali conforme cada função entra.

- Perfil e Itens viraram uma aba só, a do Caçador; o Mercado ganhou a sua.
- Vida, dano, defesa e crítico mostrados ali são os da luta de verdade, sem os itens de exemplo.
- O corpo usa o rosto e a roupa do avatar, com a luz da classe atrás. A espada aparece quando
  há arma equipada; a arte de cada item entra com o pacote de itens.
- O antigo Início se juntou a Jogar: missões e sequência ficaram na aba Missões.
- Jogar não mostra monstros: o que há nos andares é surpresa.
- Flexão, abdominal e agachamento têm um desenho próprio 🎯, com os ossos que a câmera acompanha e a
  cor do modo. Ele fica parado na escolha do modo e se mexe na apresentação e em "Prepare o campo".

## 10.0 Abertura do app 💡

A torre surge no escuro, as anilhas do símbolo batem uma contra a outra e a pancada ergue a
espada, com o nome embaixo. Dura 3,4 segundos, um toque pula, e quem pediu menos movimento no
aparelho vai direto ao app. Fica em `lib/features/opening`.

## 10.1 Visual ✅ 🎯

Estilo de anime e manhwa, limpo, para combinar com os monstros.

| Elemento | Regra |
|---|---|
| Fundo | Tinta quase preta (`#07090F`), com cartões lisos (`#10141F`) |
| Destaque | Gelo dos portais (`#3FD8FF`): botões, seleção e progresso |
| Fogo | Laranja (`#FF6A1A`), só para esforço: contador, combo, repetições |
| Títulos | Barlow Condensed, pesada e inclinada |
| Textos | Inter |
| Logo | Espada erguida cuja guarda é uma barra com anilhas |
| Classes | Laranja (Guerreiro), dourado (Monge) e vermelho (Bárbaro) |
| História | Quadros inteiros, corte na diagonal, narração em caixa branca e onomatopeias |

As cores ficam em `lib/core/theme/app_theme.dart`.

**Artes da história** ✅: as cinco cenas foram refeitas no Gemini em alta resolução, a partir
das primeiras, com a mesma composição e a mesma cor.

**Avatar e mercado** ✅: também refeitos com o gerador de imagens, **no mesmo estilo dos
monstros** 🎯. O app inteiro segue no estilo manhwa, sem pixel art 🎯. O Gemini faz as
imagens; o Higgsfield, depois, os movimentos.

**Ainda provisórios:** os ícones dos itens, à espera do pacote que você vai escolher 🎯.

**Peças comuns:** as telas usam as mesmas peças, em `lib/core/widgets/`: fundo de
hexágonos, voltar em tecla, título de tela 32, título de seção 23, cartão com canto 16,
painel em ouro só para prêmio e uma ação principal por tela, sempre à vista embaixo. Já
estão assim: Prepare o campo, Alimentação, Missões, Vitória e Conta. Os botões ainda vão
mudar em uma próxima rodada.

**Portais individuais:** cada portal da campanha é uma ilha flutuante só sua: toca dos
goblins, cripta dos esqueletos e poço dos slimes. A ilha balança, com fogo, almas ou
bolhas, sobre um fundo de hexágonos na cor do lugar. Trancado, aparece em sombra, com
cadeado e parado; com as animações desligadas no celular, também não se move. Na
ranqueada, os 10 andares têm a sua ilha ✅: os três primeiros usam essas mesmas, e depois
vêm a toca da matilha no gelo, o ninho das aranhas, a forja dos orcs, o pântano das
bruxas, as ruínas dos golens, o castelo dos cavaleiros caídos e o covil do dragão. A tela
mostra só "Andar 4", sem dizer o que há lá. Na
campanha, cada um dos 10 portais fica trancado até conquistar o anterior ✅. O portal do dia continua como fenda, porque
muda todo dia. O desenho fica em `assets/game/portals/` e o movimento em
`floating_portal.dart` (1 a 3) e `floor_life.dart` (4 a 10).

**Entrar no portal:** ao segurar o selo, uma luz azul translúcida nasce nele e cobre a
tela; soltar antes da hora faz a luz recuar 🎯 ✅.

---

# 11. Plano

Cada etapa termina com algo que dá para usar e com imagens para você validar.

| Etapa | Entrega | Situação |
|---|---|---|
| **1. Dungeons** | Abdominal e agachamento, Cripta, Covil | Feita; falta calibrar em celular |
| **2. O Sistema** | Conta, perfil, nível, rank, atributos, missões do dia | Falta a conta |
| **3. Rotina** | Água, refeição, tarefas pessoais, sono, lembretes | ✅ Pronta; falta testar em celular |
| **4. Itens** | Raridade, inventário, equipamento, sorteio no servidor | Só as telas; precisa da conta |
| **5. Forja e classes** | Forja e melhoria | Depois da etapa 4 |
| **6. Mercado em ouro** | Anúncios, taxa, histórico, defesas | Tela e regras prontas; o resto depois das etapas 4 e 5 |
| **7. Comunidade** | Duelo ao vivo (adiantado), clã, amigos, temporadas (o portal do dia já está pronto) | Duelo, ranqueada e clã com servidor, falta testar em celular; amigos e salas também; o resto depois da etapa 6 |
| **8. Dinheiro real** ⚖️ | Site, identidade, pagamento | Sinal verde da seção 7.3 |

**Primeira versão para publicar:** etapas 1 a 4. Já entrega a promessa (rotina que vira
RPG com itens) e mostra se as pessoas voltam todos os dias.

## 11.1 Como saber se está dando certo 💡

| Medida | Meta inicial |
|---|---|
| Pessoas que voltam no dia seguinte | 40% |
| Pessoas que voltam após 30 dias | 12% |
| Dias ativos por semana | 4 |
| Erro na contagem de repetições | até 5% |

---

# 11.2 Duelo ao vivo, um contra um

- O modo (flexão, abdominal ou agachamento) é escolhido na tela Jogar; a fila é separada por exercício e
  procura quem tem pontos parecidos.
- 60 segundos. Quem fizer mais repetições vence; repetições iguais são empate.
- Todos começam com 1000 pontos, que não aparecem no app. Vencer alguém mais forte vale mais; perder tira na mesma medida.
- O rival vê nome, avatar, classe e placar. **O vídeo nunca sai do celular.**
- Sair no meio conta o que já foi feito. O treino com rival simulado não vale runas.
- O servidor recusa totais impossíveis e repetições fora do tempo. Ainda dá para enganar a câmera
  ou combinar resultados entre duas contas: resolver antes de haver prêmio por posição.

## Amigos e salas ✅

Telas em `lib/features/friends` e servidor em `supabase/migrations`, `amigos`, já no projeto. Falta
testar com celulares de verdade. Abre pelo botão Amigos da tela Jogar e precisa de conta.

- **Amigos:** cada Caçador tem um código (#) de 6 letras. Pedir, aceitar, recusar, desfazer e
  bloquear. Até 50 amigos. Dá para ver quem está online ou em uma partida.
- **Sala:** 1 contra 1 ou 2 contra 2, cada um no próprio celular. Entra-se pelo convite, uma
  janela pequena abaixo do topo da tela (só com o app aberto), ou pelo código da sala. Dá para trocar de lado; quem abriu escolhe o
  exercício.
- Quando todos os lugares estão cheios e confirmados, começa em 10 segundos. Dura 60 segundos.
- **2 contra 2:** as repetições da dupla se somam. Quem sai no meio deixa o que já fez.
- **É amistoso:** não vale runas nem gasta fôlego, para amigos não combinarem resultado.
- **Completar com desconhecidos** 💡: na sala de 2 contra 2, quem comanda toca em "Completar" e o
  servidor junta quem procura o mesmo exercício. Quem chegou junto joga no mesmo time, e quem foi
  bloqueado nunca é juntado. Com 4 pessoas a partida começa sozinha em 12 segundos.
- A sala continua aberta para a revanche.
- **Aviso com o app fechado** 💡: programado, mas **desligado** até existir um projeto no
  Firebase (passo a passo em `docs/PUBLICAR_NA_LOJA.md`). Só avisa quem está com o app fechado
  e aceitou notificações, no máximo uma vez por minuto para cada amigo que convida.

# 11.3 Torre ranqueada 🎯

A mesma torre da história, agora contra outros Caçadores. Quem calcula tudo é o
servidor (`supabase/migrations`, `ranqueada` e `ranqueada_modos`); o app só mostra.

- **Três modos, três torres** 🎯: flexão (azul), abdominal (roxo) e agachamento (verde). Runas,
  andar, prêmios, vitórias e derrotas são separados. O ouro das três se soma.
- **10 andares** por enquanto. Sobe-se com **runas**, separadas do rank E a S. As portas da
  torre são seladas: vencer acende runas, perder apaga algumas, e com 200 a porta seguinte abre.
- Cada andar tem 200 runas, em **5 etapas** de 40 💡, cada uma com um prêmio. A quinta abre o
  próximo andar. O que há nos andares não é mostrado.
- **Tela dos andares** ✅: no botão "Andares" ou tocando na ilha. É uma torre desenhada por nós,
  que flutua no céu, com um andar para cada arena e um castelo no topo. O chão da arena é o piso
  do andar, a borda tem o material do lugar, e o gelo, as raízes ou a lava descem pela torre. Uma
  luz sobe pelo meio com as runas, e os prêmios ficam dos dois lados. Andar trancado é só pedra e
  sombra, com cadeado. Depois da vitória que abre um andar, ela aparece sozinha e o cadeado se
  quebra. **Na tela principal a ilha continua flutuando**; as imagens da torre ficam em
  `assets/game/tower/`.
- **Prêmios:** 50 de ouro na etapa 1 e 100 na 4, já no saldo. Os baús das etapas 2 e 3 ficam
  guardados até existirem itens de verdade.
- Vitória: +30. Derrota: -20, sem nunca cair de andar nem perder prêmio recebido. Empate: 0 💡.
- No fim do duelo, mini runas voam do placar até o total, que sobe uma a uma 🎯. Na derrota, elas
  se soltam do número e se apagam.
- **Itens e atributos não contam** 🎯: vale só a repetição.
- **Fôlego** 🎯: 5 duelos seguidos, somando os três modos. Cada duelo gasta 1, e volta 1 a cada
  15 minutos, até 5. Sem fôlego, só treino. É gasto quando o rival é combinado, então sair no
  meio também conta. Não há limite por dia nem por semana.
- Os pontos que começam em 1000 (seção 11.2) seguem escondidos, só para achar rivais parecidos.
- **Temporadas** 💡: uma por mês em cada modo, no troféu ao lado de Campanha e Ranqueada. A
  primeira é a de janeiro de 2027. Os pontos começam do zero: vitória +30, derrota -20. A torre,
  as runas e os prêmios dela não voltam atrás. No fim do mês, quem fez 10 duelos recebe ouro: 500
  para o 1º lugar, 300 até o 3º, 200 até o 10º, 100 até o 50º e 50 para os outros.
- **Com descanso incluído:** contam os 5 primeiros duelos do dia em cada modo.
- **Contra trapaça** 💡: o servidor só aceita o ritmo dos mais rápidos do mundo em cada exercício,
  contado também desde o último sinal do celular. Contra a mesma pessoa contam 3 duelos por dia.
  Quem manda contagem impossível em 3 duelos sai da classificação do mês. Um app alterado que
  conte num ritmo humano ainda passa: isso só melhora na versão de loja, com a verificação de
  aparelho do Google (Play Integrity).

# 11.4 Clã 🎯

A lógica dos clãs de jogos de arena, em RPG. Quem calcula é o servidor
(`supabase/migrations`, `cla`); o app só mostra. Os números são 💡, para ajustar com o uso.

- **Clã:** até 30 Caçadores, criar é grátis. Entrada aberta, por pedido ou fechada, com runas
  mínimas se o Mestre quiser. A etiqueta (#) é única. Quem sai espera 1 hora para entrar em outro.
- **Brasão** 🎯: montado por peças (8 formas, 8 campos, 20 símbolos, 4 molduras, 12 cores). Sem
  envio de imagem, para não precisar moderar figura.
- **Cargos:** Mestre, Vice-Mestre, Capitão e Caçador. Se o Mestre sai ou some por 21 dias, a
  liderança passa sozinha.
- **Fenda da Semana:** um monstro para o clã todo, de segunda a domingo. Cada repetição vira golpe
  (flexão 3, abdominal 2, agachamento 4). Em 40%, 70% e 100% da vida saem 50, 75 e 125 de ouro para
  quem deu ao menos 60 golpes.
- **Sem pressão para treinar demais:** contam até 120 golpes por dia e os 4 melhores dias da
  semana. O app mostra quem ajudou e nunca quem faltou.
- **Fôlego doado:** pede-se até 2 a cada 8 horas; doar passa 1 do próprio e rende 10 de ouro, até 3
  por dia.
- **Nível do clã:** 1 a 10, nunca cai, e é só status: não dá vantagem na ranqueada.
- **Mural:** avisos e frases prontas. Conversa livre exige moderação e cuidado com menores.
- **Segurança:** filtro de palavras no nome e na descrição, denúncia de clã e de pessoa. As
  denúncias ainda só são vistas no banco.
- As repetições vêm do celular: dá para trapacear, com ganho pequeno por causa dos limites.
- **Guerra de clãs** 💡: o Mestre ou um Vice-Mestre procura um rival, de tamanho parecido, com 3
  Caçadores ou mais. Dura 3 dias, contando o do começo. O mesmo treino acerta a Fenda e soma na
  guerra, com o mesmo limite de 120 golpes por dia, e valem os 2 melhores dias de cada um. Contam
  só os melhores de cada lado, na quantidade do clã menor. Quem deu 60 golpes recebe 100 de ouro na
  vitória, 60 no empate e 30 na derrota. Quem entra no meio participa da próxima. A procura para
  sozinha em 2 dias. O clã rival vê nome, avatar, classe e golpes de quem ajudou.

---

# 12. Decisões para você tomar

| # | Decisão | Minha recomendação |
|---|---|---|
| 1 | O que pode ser vendido por dinheiro real? | Só itens visuais; equipamentos ficam no ouro |
| 2 | Idade mínima do app | 18 anos no começo: simplifica lei, saúde e mercado |
| 4 | O rank deve liberar alguma coisa, como portais ou o mercado? | Por enquanto não: ele é reconhecimento, e o conteúdo ainda é pouco |
| 5 | O que acontece ao falhar no dia? | Perde metade do bônus da sequência |
| 6 | O repositório continua público? | Tornar privado: hoje qualquer pessoa lê este plano |

---

# Fontes

Consultadas em dezembro de 2026, no texto oficial. Regras de loja mudam com frequência:
conferir de novo antes da etapa 8.

1. [Google Play: jogos e concursos com dinheiro real](https://support.google.com/googleplay/android-developer/answer/9877032)
2. [Google Play: pagamentos](https://support.google.com/googleplay/android-developer/answer/9858738)
3. [Apple: regras de revisão da App Store, 3.1.1](https://developer.apple.com/app-store/review/guidelines/)
4. [Lei 15.211/2025, artigos 2º, 20 e 41-A](https://www2.camara.leg.br/legin/fed/lei/2025/lei-15211-17-setembro-2025-797997-normaatualizada-pl.html)
5. [Lei 14.852/2024](https://www2.camara.leg.br/legin/fed/lei/2024/lei-14852-3-maio-2024-795567-publicacaooriginal-171677-pl.html)
6. [Lei 12.865/2013, artigos 6º e 12](https://www2.camara.leg.br/legin/fed/lei/2013/lei-12865-9-outubro-2013-777235-normaatualizada-pl.pdf)
7. [Medida Provisória 1.394/2026](https://www2.camara.leg.br/legin/fed/medpro/2026/medidaprovisoria-1394-25-setembro-2026-800020-publicacaooriginal-181483-pe.html); a situação no Congresso vem de [notícia de dezembro de 2026](https://focusgn.com/brasil/girao-votacao-mp-bets-prazo-congresso)
