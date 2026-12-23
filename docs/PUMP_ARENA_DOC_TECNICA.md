# PUMP ARENA
## RPG Fitness App

*Documentação Técnica — Visão de Produto e Arquitetura*

Detecção de movimento por visão computacional aplicada a mecânicas de RPG

**Versão 1.0 · MP Develop**
Stack: Flutter · Dart · Google ML Kit · Flame · Supabase

---

# 1. Visão Geral do Produto

O Pump Arena é um aplicativo móvel que transforma exercícios físicos em combate de RPG. A câmera do dispositivo captura os movimentos do corpo do usuário em tempo real, identifica a execução correta de cada exercício (flexão, abdominal, agachamento, etc.) e converte cada repetição válida em dano causado a inimigos dentro de um sistema de dungeons.

A proposta une três domínios raramente combinados em um único projeto de portfólio: visão computacional (pose estimation), game design (loop de RPG, progressão, dungeons) e desenvolvimento mobile nativo de alta performance. Todo o pipeline de detecção roda no próprio dispositivo (on-device), eliminando custo de infraestrutura de IA.

## 1.1 Objetivos

- Detectar e contar repetições de exercícios físicos usando apenas a câmera, sem sensores ou hardware adicional.
- Traduzir cada repetição válida em uma mecânica de combate (dano, crítico, combo).
- Oferecer progressão de RPG: classes, níveis, XP e três dungeons temáticas na fase inicial.
- Operar 100% offline para a detecção, com sincronização de progresso opcional via nuvem.
- Custo zero de desenvolvimento e infraestrutura (tiers gratuitos e SDKs open source).

## 1.2 Público e Contexto de Portfólio

Além de produto, este projeto serve como peça de portfólio técnico. É visualmente demonstrável em vídeo curto, possui profundidade técnica real e é compreensível por avaliadores técnicos e não-técnicos, ampliando o alcance em redes profissionais.

## 1.3 Escopo da Fase Inicial (MVP)

| Item | Escopo da Fase Inicial |
|---|---|
| Exercícios | Flexão, Abdominal, Agachamento (3 movimentos base) |
| Dungeons | 3 dungeons temáticas com inimigos de RPG |
| Classes | 3 classes jogáveis (Guerreiro, Monge, Bárbaro) |
| Progressão | XP, nível, HP do jogador, dano base por classe |
| Persistência | Auth + save de progresso via Supabase |
| Plataforma | Android (foco inicial), arquitetura pronta p/ iOS |

---

# 2. Arquitetura Técnica

A aplicação segue Clean Architecture, separando camadas de apresentação, domínio e dados. O processamento de vídeo e a lógica de jogo rodam inteiramente no dispositivo; a nuvem é usada apenas para autenticação e persistência de progresso.

## 2.1 Stack Tecnológica

| Camada | Tecnologia | Custo |
|---|---|---|
| Framework mobile | Flutter / Dart | Gratuito |
| Pose Estimation | Google ML Kit Pose Detection | Gratuito (on-device) |
| Acesso à câmera | Pacote camera (Flutter) | Gratuito |
| Game engine 2D | Flame | Gratuito |
| Backend / Auth / DB | Supabase (free tier) | Gratuito |
| Gerência de estado | Cubit / Bloc | Gratuito |
| Assets de RPG | Itch.io (packs gratuitos) | Gratuito |

**Custo total de desenvolvimento e infraestrutura na fase inicial: R$ 0,00.**

## 2.2 Diagrama de Fluxo de Dados

O fluxo abaixo descreve o caminho de um frame da câmera até o dano aplicado ao inimigo:

```
+-----------------------------------------------------------+
|                      FLUTTER APP                          |
|                                                           |
|  [Camera Feed]  --frame-->  [ML Kit Pose Detection]       |
|                                   |                       |
|                            33 keypoints (x,y,z)           |
|                                   v                       |
|                          [Rep Detector]                   |
|                  (cálculo de ângulos + máquina            |
|                   de estados UP / DOWN)                   |
|                                   |                       |
|                            rep válida (evento)            |
|                                   v                       |
|                          [Combat Engine]                  |
|                  (dano = base x classe x combo)           |
|                                   |                       |
|                                   v                       |
|                          [Flame Game Layer]               |
|                  (HP do inimigo, animações, VFX)          |
+-----------------------------------------------------------+
                                |
                                v
                          [ Supabase ]
             (auth, save de progresso, ranking)
```

## 2.3 Estrutura de Pastas (Clean Architecture)

```
lib/
|-- core/                 # constantes, temas, utils, erros
|-- features/
|   |-- pose/             # detecção e contagem de reps
|   |   |-- data/         # ML Kit datasource, mappers
|   |   |-- domain/       # entidades (Keypoint, RepEvent)
|   |   |-- presentation/ # camera widget, overlay skeleton
|   |-- combat/           # combat engine, dano, cálculos
|   |-- dungeon/          # dungeons, salas, inimigos, boss
|   |-- character/        # classe, nível, XP, status
|   |-- progress/         # persistência Supabase
|-- game/                 # FlameGame, componentes visuais
|-- main.dart
```

---

# 3. Lógica da Câmera e Detecção de Pose

Esta é a camada central do produto. O objetivo é capturar frames da câmera, extrair os pontos do corpo (keypoints) e, a partir das relações geométricas entre esses pontos, identificar e contar repetições válidas de cada exercício.

## 3.1 SDK Escolhida: Google ML Kit Pose Detection

O ML Kit Pose Detection é a SDK gratuita do Google para detecção de pose corporal. Características relevantes:

- Gratuito e sem limite de chamadas — roda on-device, sem servidor e sem custo por requisição.
- Detecta 33 pontos do corpo (landmarks), cada um com coordenadas x, y, z e um índice de confiança (likelihood).
- Funciona offline, em tempo real, com baixa latência em dispositivos modernos.
- Integração com Flutter via pacote `google_mlkit_pose_detection`.
- Dois modos: stream (contínuo, para vídeo) e single image. Usaremos o modo stream.

> *Observação técnica: o ML Kit Pose Detection é a SDK pronta para produção derivada do mesmo modelo de base do MediaPipe Pose. Para um app Flutter, o `google_mlkit_pose_detection` é a via mais direta e estável.*

## 3.2 Mapa dos 33 Landmarks (relevantes ao MVP)

Cada landmark possui um identificador. Para os três exercícios da fase inicial, os pontos mais importantes são:

| Landmark | Uso no MVP |
|---|---|
| Ombro (shoulder) E/D | Vértice superior do braço (flexão) e tronco (abdominal) |
| Cotovelo (elbow) E/D | Vértice central do ângulo da flexão |
| Pulso (wrist) E/D | Extremidade do braço (flexão) |
| Quadril (hip) E/D | Vértice central do abdominal e agachamento |
| Joelho (knee) E/D | Vértice central do agachamento |
| Tornozelo (ankle) E/D | Extremidade inferior (agachamento) |

## 3.3 Princípio Central: Ângulo entre Três Pontos

Toda contagem de repetição se baseia no ângulo formado por três landmarks. Por exemplo, na flexão usamos ombro → cotovelo → pulso. Quando o cotovelo dobra, o ângulo diminui; quando o braço estende, o ângulo aumenta. Uma repetição completa é a transição de estendido para dobrado e de volta a estendido.

A fórmula do ângulo no ponto central B, dados os pontos A, B e C, usa o arco-tangente das diferenças de coordenadas:

```dart
double calcularAngulo(Point a, Point b, Point c) {
  final radianos = atan2(c.y - b.y, c.x - b.x) -
                    atan2(a.y - b.y, a.x - b.x);
  var graus = (radianos * 180 / pi).abs();
  if (graus > 180) graus = 360 - graus;
  return graus;
}
```

## 3.4 Máquina de Estados para Contar Repetições

Para evitar contagem dupla e ruído, cada exercício usa uma máquina de estados de dois estágios (UP e DOWN) com limiares (thresholds) de ângulo. A repetição só é contabilizada na transição completa do ciclo.

```dart
enum EstadoRep { up, down }

class ContadorRep {
  EstadoRep estado = EstadoRep.up;
  int reps = 0;

  // limiares da flexão (em graus)
  final double limiarBaixo = 90;   // braço dobrado
  final double limiarAlto  = 160;  // braço estendido

  void atualizar(double angulo) {
    if (estado == EstadoRep.up && angulo < limiarBaixo) {
      estado = EstadoRep.down;
    } else if (estado == EstadoRep.down && angulo > limiarAlto) {
      estado = EstadoRep.up;
      reps++;            // ciclo completo => 1 repetição
      onRepValida();     // dispara dano no inimigo
    }
  }
}
```

## 3.5 Limiares por Exercício

| Exercício | Pontos do ângulo | Dobrado | Estendido |
|---|---|---|---|
| Flexão | Ombro-Cotovelo-Pulso | < 90° | > 160° |
| Abdominal | Ombro-Quadril-Joelho | < 80° (sentado) | > 115° (deitado) |
| Agachamento | Quadril-Joelho-Tornozelo | < 100° | > 160° |

> *Os limiares acima são pontos de partida e devem ser calibrados em fase de testes com usuários reais, pois variam conforme ângulo da câmera, biotipo e posicionamento.*

## 3.6 Pipeline de Processamento por Frame

1. A câmera entrega um frame (CameraImage) no formato YUV/NV21.
2. O frame é convertido em InputImage para o ML Kit.
3. O PoseDetector processa e retorna a lista de 33 landmarks.
4. Validamos a confiança (likelihood) dos landmarks relevantes; abaixo do mínimo, o frame é descartado.
5. Calculamos o ângulo do exercício ativo a partir dos três pontos.
6. Alimentamos a máquina de estados; se completar o ciclo, emite-se um evento de repetição.
7. O evento de repetição é enviado à Combat Engine, que aplica dano e atualiza o jogo.

## 3.7 Boas Práticas e Otimização

- Processar em stream com descarte de frames: enquanto um frame está sendo analisado, ignore os novos para evitar fila e travamento.
- Usar suavização (smoothing) na série de ângulos (média móvel curta) para reduzir tremor dos landmarks.
- Exigir confiança mínima (ex.: `likelihood > 0.6`) nos pontos críticos antes de contar.
- Desenhar o esqueleto (overlay de keypoints) sobre o vídeo — é o efeito visual que dá identidade ao app e ajuda o usuário a se posicionar.
- Rodar o detector em modo de performance (stream/fast) priorizando latência sobre precisão absoluta.

## 3.8 Riscos Técnicos da Detecção

| Risco | Mitigação |
|---|---|
| Iluminação ruim reduz precisão | Aviso na UI para melhorar luz; threshold de confiança |
| Roupas escuras / fundo confuso | Smoothing e descarte de frames de baixa confiança |
| Ângulo de câmera incorreto | Tela de calibração/posicionamento antes do combate |
| Exercícios onde o corpo sai do quadro | Restringir MVP a movimentos visíveis de frente/lado |
| Variação entre biotipos | Limiares calibráveis e fase de testes com usuários |

---

# 4. Sistema de Combate

A Combat Engine recebe eventos de repetição válida e os converte em dano. O dano final combina o dano base do exercício, o multiplicador da classe do jogador e um sistema de combo que recompensa repetições consecutivas em ritmo constante.

## 4.1 Fórmula de Dano

```
danoFinal = danoBase
          x multiplicadorClasse   // afinidade da classe ao exercício
          x multiplicadorCombo    // 1.0 + (combo * 0.1), limitado
          x (critico ? 2.0 : 1.0) // chance de crítico por boa forma
```

## 4.2 Parâmetros Base

| Exercício | Dano base por rep |
|---|---|
| Flexão | 3 |
| Abdominal | 2 |
| Agachamento | 4 |

## 4.3 Combo e Crítico

- **Combo:** repetições consecutivas dentro de uma janela de tempo aumentam o multiplicador. Parar zera o combo.
- **Crítico:** repetições com amplitude de movimento ideal (passando bem dos dois limiares) têm chance de dano crítico, incentivando boa forma.

---

# 5. Sistema de Classes

Na fase inicial existem três classes. Cada classe tem afinidade com um exercício, recebendo multiplicador de dano maior quando usa o movimento correspondente. Isso incentiva variedade de treino.

| Classe | Afinidade | HP base | Característica |
|---|---|---|---|
| Guerreiro | Flexão (x1.5) | 120 | Equilibrado, dano constante |
| Monge | Abdominal (x1.5) | 100 | Combo mais longo, foco em core |
| Bárbaro | Agachamento (x1.5) | 150 | Mais HP, golpes pesados |

Roadmap pós-MVP: classes adicionais (ex.: Arqueiro com afinidade a barra/pull-up), skills ativas e equipamentos cosméticos desbloqueados por conquistas de treino.

---

# 6. Dungeons da Fase Inicial

A fase inicial contém três dungeons temáticas. Cada dungeon possui salas sequenciais; cada sala exige derrotar um inimigo cumprindo repetições de um exercício específico. A última sala de cada dungeon é um boss com mais HP e uma condição especial.

## 6.1 Estrutura Geral de uma Dungeon

```
Dungeon
|-- Sala 1  -> inimigo comum (X reps do exercício A)
|-- Sala 2  -> inimigo comum (Y reps do exercício B)
|-- Sala 3  -> BOSS (HP alto + condição especial)
```

## 6.2 Dungeon 1 — Caverna dos Goblins

Temática introdutória, focada em flexões. Ensina a mecânica básica de combate.

| Sala | Inimigo | Exercício | HP |
|---|---|---|---|
| 1 | Goblin Batedor | Flexão | 12 |
| 2 | Goblin Guerreiro | Flexão | 18 |
| 3 (Boss) | Chefe Goblin | Flexão (sem parar > 5s) | 40 |

## 6.3 Dungeon 2 — Cripta dos Esqueletos

Introduz o abdominal como exercício principal e mistura movimentos.

| Sala | Inimigo | Exercício | HP |
|---|---|---|---|
| 1 | Esqueleto | Abdominal | 15 |
| 2 | Esqueleto Arqueiro | Abdominal | 20 |
| 3 (Boss) | Necromante | Abdominal + Flexão | 50 |

## 6.4 Dungeon 3 — Covil do Slime Gigante

Foco em agachamento e combina os três exercícios no boss final.

| Sala | Inimigo | Exercício | HP |
|---|---|---|---|
| 1 | Slime | Agachamento | 18 |
| 2 | Slime Duplo | Agachamento | 24 |
| 3 (Boss) | Slime Rei | Agachamento + Abdominal + Flexão | 60 |

> *Os inimigos (goblin, esqueleto, slime) são arquétipos clássicos de RPG com farta disponibilidade de sprites gratuitos no Itch.io, mantendo o custo em zero.*

---

# 7. Modelo de Dados (Supabase)

O Supabase é usado para autenticação e persistência do progresso. A detecção e o jogo funcionam offline; a sincronização ocorre quando há conexão.

## 7.1 Tabelas Principais

| Tabela | Campos principais |
|---|---|
| profiles | id, user_id, nome, classe, nivel, xp, criado_em |
| progress | id, user_id, dungeon_id, sala_atual, concluida |
| stats | id, user_id, total_flexoes, total_abs, total_agachamentos |
| sessions | id, user_id, data, reps, dano_total, dungeon_id |

## 7.2 Segurança

- Row Level Security (RLS) habilitado em todas as tabelas: cada usuário acessa apenas seus próprios registros.
- Autenticação via Supabase Auth (e-mail/senha ou provedor social).
- Progresso salvo localmente primeiro; sincronização em segundo plano garante uso offline.

---

# 8. Roadmap de Desenvolvimento

Desenvolvimento organizado em sprints incrementais, cada um entregando uma camada funcional e demonstrável.

| Sprint | Entrega |
|---|---|
| Sprint 1 | Câmera + ML Kit + contagem de flexão com overlay de esqueleto |
| Sprint 2 | Flame: inimigo, barra de HP, dano por repetição |
| Sprint 3 | Supabase: auth + save de progresso + dungeon 1 completa |
| Sprint 4 | Abdominal e agachamento + classes + dungeons 2 e 3 |
| Sprint 5 | Polimento visual, calibração de limiares, vídeo demo e README |

## 8.1 Roadmap Pós-MVP (visão futura)

- Novos exercícios: barra (pull-up), prancha, jumping jack.
- Multiplayer assíncrono: desafios de dano entre amigos via Supabase Realtime.
- Sistema de equipamentos cosméticos e skills ativas.
- Ranking semanal e streaks de treino com buffs de status.
- Publicação na Play Store e port para iOS.

---

*Documento vivo — Versão 1.0. Sujeito a revisão conforme calibração e testes. · MP Develop*