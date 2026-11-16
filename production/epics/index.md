# Epics Index

Last Updated: 2026-11-16
Engine: Godot 4.7 (instalado 4.7.2.stable)
Manifest Version: 2026-11-16 (`docs/architecture/control-manifest.md`)
Review: PR-EPIC skipped — Lean mode · QL-STORY-READY skipped — Lean mode

## Escopo desta rodada: somente o Marco A (laço mínimo)

Os epics abaixo cobrem **apenas o Marco A** de `docs/architecture/architecture.md` ("Ordem de implementação: o laço
primeiro (D17)"): uma criatura no mundo, scan por observação, `ScanDados`, Pasta mínima e luta contra o NPC Novato, mais a
fundação que isso exige. O Marco A termina numa build jogável em que o jogador explora, escaneia uma criatura e luta com
a carta resultante contra o Novato.

**Marco B (o momento) e Marco C (a Rede viva) ficam para depois, por decisão registrada em 2026-11-16.** Seus epics
(Tempo e clima, Percepção e Provocação, IA de criatura completa, Travessia, Arenas vivas, escada de 3 NPCs, Pasta e Tela
da pasta completas, HUDs finais, passivas como dados) serão criados quando o Marco A fechar, com `/create-epics`. As ADRs
0011–0017 também ainda não existem e devem ser escritas antes do Marco B.

| Epic | Layer | System | GDD | Stories | Status |
|------|-------|--------|-----|---------|--------|
| [Fundação do núcleo](fundacao-nucleo/EPIC.md) | Foundation | Determinismo, física e organização | (ADRs 0001, 0005, 0007, 0008) | 1 story | Ready |
| [Dados de cartas](dados-de-cartas/EPIC.md) | Foundation | Dados de cartas | dados-de-cartas.md | 2 stories | Ready |
| [Estado de jogo, entrada e fluxo de cenas](jogo-e-fluxo/EPIC.md) | Foundation | Jogo, Entrada, Fluxo de cenas | fluxo-de-cenas.md, entrada-e-controle.md | 3 stories | Ready |
| [Exploração e Scan](exploracao-e-scan/EPIC.md) | Core + Feature | Movimento, Câmera, IA de criatura, Poderes, Scan | movimento-do-explorador.md, camera-terceira-pessoa.md, ia-de-criatura.md, poderes-assinatura.md, scan-por-observacao.md | 3 stories | Ready |
| [Pasta e Salão](pasta-e-salao/EPIC.md) | Feature + Presentation | Pasta, Tela da pasta, Salão | pasta.md, tela-da-pasta.md | 2 stories | Ready |
| [Luta com a carta escaneada](luta-com-carta/EPIC.md) | Core | Atributos, Combate, IA de duelista | atributos-e-estado.md, combate-na-rede.md, ia-de-duelista.md | 3 stories | Ready |

## Ordem de implementação das stories do Marco A (14 stories)

Cada story depende só das anteriores da lista. Os caminhos são relativos a `production/epics/`.

| Ordem | Story | Tipo | Estimativa |
|-------|-------|------|------------|
| 1 | `fundacao-nucleo/story-001-nucleo-sorteio-prioridades-camadas-fisica.md` | Logic | M |
| 2 | `dados-de-cartas/story-001-tipos-de-dados-e-api-dados.md` | Logic | L |
| 3 | `dados-de-cartas/story-002-conteudo-marco-a.md` | Config/Data | M |
| 4 | `jogo-e-fluxo/story-001-estado-jogo-e-autoload-jogo.md` | Logic | M |
| 5 | `jogo-e-fluxo/story-002-autoload-entrada-e-input-map.md` | Integration | L |
| 6 | `jogo-e-fluxo/story-003-fluxo-moldura-e-troca-de-cena.md` | Integration | L |
| 7 | `exploracao-e-scan/story-001-explorador-camera-regiao-cinza.md` | Visual/Feel | L |
| 8 | `exploracao-e-scan/story-002-criatura-minima-e-executor-poder.md` | Integration | L |
| 9 | `exploracao-e-scan/story-003-scan-por-observacao.md` | Logic | L |
| 10 | `pasta-e-salao/story-001-pasta-logica.md` | Logic | M |
| 11 | `pasta-e-salao/story-002-salao-pre-luta-e-carta-nova.md` | UI | L |
| 12 | `luta-com-carta/story-001-atributos-e-lutador-le-scandados.md` | Logic | L |
| 13 | `luta-com-carta/story-002-novato-melhor-de-3-e-resultado.md` | Integration | L |
| 14 | `luta-com-carta/story-003-laco-jogavel-marco-a.md` | Integration | M |

## Decisões e pendências do Marco A (Decidido pelo Claude, 2026-11-16)

- **Fatias grandes**: o pedido foi por poucas stories maiores (14 no total). Por isso cada story tem 5–6 critérios, acima
  dos 2–4 do `story_granularity: balanced`. Se alguma estourar uma sessão, dividir pelos blocos de critérios.
- **Sem ADR aceita** para Movimento, Câmera, Scan, Atributos/Combate, IA de duelista e telas (ADRs 0011–0016 não escritas):
  as stories seguem o GDD, as ADRs vizinhas e `architecture.md`. O `/architecture-review` deve atribuir a cobertura.
- **Desvio conhecido (ADR-0009)**: o `ExecutorPoder` nasce só com o perfil CRIATURA; o `Lutador` mantém o código de poder
  atual até o Marco C. Registrar como dívida técnica na story `exploracao-e-scan/002`.
- **Fora do Marco A por tamanho**: o harness `--medir=<cenario>` e a medição formal de draw calls e memória (ADR-0008 §6–7).
  O Marco A só registra tempos de troca de cena e hardware; **draw calls e memória seguem NOT ASSESSED**. Abrir uma story
  própria no início do Marco B.
- **Fora do Marco A**: `RelogioMundo`, estados ferida/auge, Percepção, `CanalEstimulos`, ataque da criatura e Fôlego,
  trava de câmera, ecos, Teste de Ânimo, bônus de traço, `PassivaDados` (`TR-dados-006`), Cântico (VS).
- **Escolha de conteúdo**: espécie escaneável sugerida = Tigrana (já tem modelo `.glb`); Novato com 1 Local; Central da Rede
  como Local do jogador. A story `dados-de-cartas/002` pode trocar e deve anotar o motivo.
- Antes de começar: rodar `/story-readiness` na primeira story e `/gate-check production` quando os epics Foundation e
  Core estiverem prontos.
