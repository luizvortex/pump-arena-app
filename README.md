# Pump Arena

RPG fitness em Flutter: a câmera conta suas repetições e cada uma vira dano.
Visão e regras do produto em [docs/PUMP_ARENA_VISAO_2.md](docs/PUMP_ARENA_VISAO_2.md);
base técnica em [docs/PUMP_ARENA_DOC_TECNICA.md](docs/PUMP_ARENA_DOC_TECNICA.md).

## Estado

| Sprint | Entrega | Situação |
|---|---|---|
| 1 | Câmera, esqueleto e contagem de repetições | Código pronto; falta calibrar em aparelho real |
| 2 | Combate: inimigo, HP, dano, combo e crítico | Pronto |
| 3 | Supabase, login e dungeon 1 | Dungeon 1 pronta (5 andares, progresso salvo no aparelho); falta login |
| 4 | Abdominal, agachamento, classes, dungeons 2 e 3 | Três exercícios e três dungeons prontos; a classe é sorteada e dá +5% de dano no exercício dela |
| – | História, onboarding com gráficos, avatar por foto e sorteio de classe | Pronto, salvo no aparelho; a leitura do rosto falta testar em aparelho real |
| – | Menu e telas de Início, Missões, Portais, Caçador e Mercado | Navegáveis; itens e mercado ainda são de exemplo |
| – | Alimentação: meta de proteína, foto do prato e lista de alimentos | Pronta; a foto ainda não foi testada em celular |
| – | Missões do dia e da semana, rotina, tarefas pessoais, baús e ouro | Pronto; faltam lembretes, e o ouro ainda não compra nada |
| – | Portal do dia: exercício e regra mudam a cada dia, com prêmio próprio | Pronto |
| – | Rank de E a S: sobe com o nível, revelado ao cumprir seis missões iniciais | Pronto |
| – | Evolução: treinos guardados, XP, nível, atributos e sequência | Pronto; os cinco atributos ajudam pouco na luta, de propósito |
| 5 | Polimento, calibração e vídeo demo | A fazer |

Cada repetição guarda uma amplitude de 0 a 100% (zona de poder do anel: de 90° a
65° no cotovelo na flexão, de 80° a 50° no quadril no abdominal, de 100° a 70° no joelho no
agachamento). Dela saem o
dano (3 a 6 na flexão, 2 a 4 no abdominal, 4 a 8 no agachamento) e a chance de crítico (5% a 40%, dano
em dobro). Combo: +10% por repetição seguida, até +50%; zera após 5 s parado.
Depois de 5 s parado, o inimigo ataca (o Caçador tem 100 de vida) e o chefe recupera 1 de vida por segundo.
Os valores ficam em `lib/features/pose/domain/exercise.dart` e `lib/features/combat/domain/combat_engine.dart`.

## Rodar

Flutter 3.41.4.

```bash
flutter pub get
flutter run
```

Sem câmera (navegador ou emulador), use "Ver demonstração sem câmera".

## Testes

```bash
flutter analyze
flutter test
```

Para salvar as telas em imagem:

```bash
flutter test --update-goldens --dart-define=SCREENSHOTS=/tmp/telas test/screens
```

## APK

O GitHub só gera o APK sob demanda: commit com `[apk]` na mensagem ou execução
manual do workflow CI (esta exige o workflow na branch principal).

## Artes

O app usa só `assets/game/`, gerada dos originais por `tool/prepare_assets.py`.
