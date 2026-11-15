# Fluxo de cenas mundo-Nó-Rede

> **Status**: Designed (aguardando `/design-review`)
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (voltar em outro momento); Combinação Vence Força (ajustar a pasta entre lutas)
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Fluxo de cenas liga as três partes do jogo: as **regiões** de Teralume (exploração), o **Salão da Rede**
(o hub onde se descansa, monta a pasta e desafia a Rede) e as **lutas** na Rede. Ele decide o que é
carregado, o que é mantido entre as idas e voltas e o que a luta recebe e devolve, sempre com transições
curtas (fade + carregamento abaixo de 3 s).

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None`

## Overview

O jogador alterna entre explorar e lutar. Explorando, ele encontra um **Nó da Rede** (um ponto físico na
região) e entra no **Salão da Rede**, uma cena própria. No Salão ele descansa (avança o período), revê
a pasta e escolhe uma luta; a luta acontece numa arena da Rede e, ganhando ou perdendo, ele volta ao
Salão; saindo do Salão, volta à região pelo mesmo Nó. Entre regiões, há passagens. Este sistema é
infraestrutura: o jogador sente o ritmo (transições rápidas, nada perdido), não o sistema. Sem ele, o
loop "explorar → escanear → lutar com a carta → voltar em outro momento" não fecha. O protótipo atual
tem só **Loadout → Batalha** (`prototipo/scripts/main.gd`); este GDD define o fluxo completo.

## Detailed Design

### Core Rules

1. **Cenas.** O jogo tem estas cenas de topo: **Título**, **Região** (uma por região), **Salão da Rede** (único no MVP), **Pré-luta** (escolha da pasta e do oponente, dentro do Salão), **Luta** (uma arena da Rede) e **Resultado** (sobre a Luta). A **Pausa** é uma camada por cima de qualquer cena jogável.
2. **Uma cena de jogo por vez.** Só uma Região, o Salão ou uma Luta fica carregada. Trocar de uma para outra descarrega a anterior.
3. **Entrar na Rede só pelo Salão.** Uma luta só começa a partir do Salão (decisão do conceito). Não há luta acionada do menu.
4. **Nó → Salão.** Interagir com um Nó numa região leva ao Salão. O Salão guarda **de qual região e de qual Nó** o jogador veio.
5. **Salão → Região.** Sair do Salão leva de volta à região de origem, com o jogador na saída daquele Nó.
6. **Salão no MVP.** Um único Salão serve a todos os Nós. **No futuro haverá um Salão por região** (decisão de 2026-11-15), com visual e rivais próprios; a regra 4 já guarda a região de origem para isso. Ele tem três estações: **Descansar** (Tempo e clima: avança ao próximo período), **Pasta** (ver e montar as cartas) e **Desafiar** (abre a Pré-luta). No Salão o relógio do mundo está parado.
7. **Pré-luta.** O jogador escolhe a carta de monstro (uma `ScanDados`), o equipamento, o Cântico, o deck e a carta de Local (ou "sortear"). O Fluxo monta uma `ConfigPartida` e carrega a Luta.
   - **Oponentes são NPCs** (decisão de 2026-11-15): duelistas da Rede com pasta própria, controlados pela IA de duelista. No MVP há um pequeno grupo de NPCs fixos para desafiar.
   - **Carta de Local padrão** (decisão de 2026-11-15): todo jogador começa o jogo com a carta de Local **Central da Rede**, a arena padrão. Por isso sempre existe pelo menos uma carta de Local na pasta.
8. **Fim da luta.** Ao terminar (vitória ou derrota), a tela de Resultado mostra o desfecho e oferece **Revanche** (mesma pasta, novo sorteio do que for sorteável) ou **Voltar ao Salão**. Perder não tem outra punição (conceito).
9. **Região ↔ Região.** Passagens nas bordas levam a outra região; o jogador aparece na passagem correspondente.
10. **Persistência ao sair de uma região** (decisão de 2026-11-15): ao descarregar uma região (indo para o Salão ou para outra região), ficam guardados os **caminhos abertos**, os **objetos destruídos** e os **itens coletados**; as **criaturas renascem** nos pontos de origem, com estado novo, quando a região é carregada de novo. Período e clima são globais (`tempo-e-clima.md`).
11. **Contexto de entrada.** Ao carregar uma Região ou o Salão, o contexto de entrada é **Exploração**; ao carregar uma Luta, **Rede** (`entrada-e-controle.md`). Menus e a Pausa usam a navegação de interface.
12. **Transições.** Toda troca de cena usa: fade de saída → carregamento → fade de entrada (Formulas). A entrada numa Luta usa uma transição estilizada "entrar na Rede" no lugar do fade simples.
13. **Modos de teste.** `--autoteste` e `--simular=N` continuam pulando direto para Lutas IA contra IA, sem Título, Região nem Salão. *(implementado)*

### States and Transitions

| De | Para | Gatilho | Carrega | Descarrega |
|---|---|---|---|---|
| Título | Região inicial | Novo jogo | Região inicial | — |
| Título | Salão | Continuar (save, Vertical Slice) | Salão | — |
| Região | Salão | Interagir com um Nó | Salão | Região (guarda o estado persistente) |
| Região | Outra região | Entrar numa passagem | Região de destino | Região atual (guarda o estado persistente) |
| Salão | Região de origem | Sair pelo Nó | Região de origem | Salão |
| Salão | Pré-luta | Estação Desafiar | — (camada no Salão) | — |
| Pré-luta | Luta | Confirmar a pasta | Arena da carta de Local | Salão |
| Luta | Resultado | Energia de um lutador chega a 0 | — (camada na Luta) | — |
| Resultado | Luta | Revanche | Arena (de novo) | Luta atual |
| Resultado | Salão | Voltar ao Salão | Salão | Luta |
| Qualquer cena jogável | Pausa | Esc / Start | — (camada) | — |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Entrada e controle | Este → Entrada | contexto ativo (Exploração / Rede / interface) |
| Tempo e clima | Este → Tempo | pausar e retomar o relógio (Salão, Luta, Pausa); disparar o descanso |
| Pasta (loadout) | Pasta → Este | a seleção da Pré-luta (`ConfigLutador`) |
| Combate na Rede / Arenas | Este → Luta | `ConfigPartida` (jogador, oponente, Local, sorteado); Luta → Este: resultado (vitória, detalhes) |
| IA de duelista na Rede | Este → IA | o oponente da luta (no MVP: loadout gerado, como `Dados.gerar_loadout_ia`) |
| Circuitos da Rede (Vertical Slice) | Circuitos → Este | qual oponente e qual arena vêm a seguir |
| IA de criatura / Travessia | Este → Região | estado persistente da região ao recarregar (caminhos, objetos, itens); criaturas renascem |
| Salvar e carregar (Vertical Slice) | Este ↔ Save | cena atual, região e Nó de origem, estado persistente de cada região |

## Formulas

The **tempo_transicao** formula is defined as:

`tempo_transicao = fade_saida + tempo_carregamento + fade_entrada`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| fade_saida | float (s) | 0,2–0,8 | data file | escurecer a cena atual (proposta 0,4) |
| tempo_carregamento | float (s) | 0–∞ | calculated | carregar e instanciar a próxima cena |
| fade_entrada | float (s) | 0,2–0,8 | data file | clarear a nova cena (proposta 0,4) |
| meta_carregamento | float (s) | 1,0–3,0 | data file | orçamento de carregamento no PC-alvo (proposta 2,2) |

**Output Range:** meta de **até 3,0 s** por transição no PC-alvo (0,4 + 2,2 + 0,4). Acima da meta, a transição continua (nunca corta o carregamento), mostra um indicador de carregamento a partir de 1,0 s e registra o tempo no log de desempenho.
**Example:** região → Salão com carregamento de 1,1 s → 0,4 + 1,1 + 0,4 = 1,9 s.

---

The **tempo_entrada_rede** formula is defined as:

`tempo_entrada_rede = max(duracao_efeito_rede, fade_saida + tempo_carregamento) + fade_entrada`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| duracao_efeito_rede | float (s) | 0,8–2,5 | data file | efeito estilizado de "entrar na Rede" (proposta 1,5) |
| fade_saida, tempo_carregamento, fade_entrada | — | — | — | como em `tempo_transicao` |

**Output Range:** com carregamento curto, o efeito dita o tempo (1,5 + 0,4 = 1,9 s); com carregamento longo, o efeito espera o carregamento terminar. O carregamento acontece **durante** o efeito.
**Example:** carregamento de 2,0 s → max(1,5; 0,4 + 2,0) + 0,4 = 2,8 s.

> **Lente de sistemas (lean, Section D):** limites conferidos. Fades em 0 dão corte seco (permitido para depuração, fora da faixa normal). Não há laço de realimentação.

## Edge Cases

- **If o carregamento de uma cena falhar** (arquivo ausente ou corrompido): o jogo volta ao **Salão** (ou ao Título, se o erro for no Salão) e mostra um aviso; nenhum dado da pasta é perdido.
- **If o jogador pedir uma transição enquanto outra está em andamento** (ex.: apertar Interagir duas vezes): o segundo pedido é ignorado.
- **If o jogador entrar num Nó perseguido por uma criatura**: a entrada é permitida; ao voltar, as criaturas renasceram (regra 10). Fugir para o Nó é uma saída válida.
- **If o jogador escolher "sortear" o Local na Pré-luta**: o sorteio acontece na hora de montar a `ConfigPartida`, entre as cartas de Local que o jogador possui; como todo jogador começa com a **Central da Rede**, o sorteio nunca fica sem opção.
- **If a pasta estiver incompleta** (sem monstro escaneado, ou deck abaixo do mínimo): a estação Desafiar fica bloqueada com o motivo na tela.
- **If o jogador pausar durante a transição**: a pausa só abre depois que a nova cena terminar de entrar.
- **If o jogador fechar o jogo no meio de uma luta**: a luta é perdida para o save (volta ao Salão no próximo Continuar); o estado persistente das regiões guardado antes da luta continua valendo.
- **If o explorador for derrotado no mundo** (pode acontecer: decisão de 2026-11-15; o que o derrota é do GDD de Percepção / IA de criatura): ele volta ao Salão pelo **último Nó usado**, e a região é tratada como descarregada (as criaturas renascem na volta, regra 10). Scans em andamento são perdidos; cartas já obtidas não.
- **If o Salão for aberto sem região de origem** (Continuar de um save antigo): a saída leva à região inicial.

## Dependencies

- **Depende de**: nenhum sistema (Foundation). Usa a `ConfigPartida` e a `ConfigLutador` de `dados-de-cartas.md` como formato.
- **Dependem deste**:
  - **Entrada e controle** (dura): recebe o contexto ativo.
  - **Tempo e clima** (dura): pausa e retoma o relógio; o descanso acontece no Salão.
  - **Circuitos da Rede e chefes** (dura, Vertical Slice): usa a Pré-luta e o fim da luta.
  - **Salvar e carregar** (dura, Vertical Slice): grava cena, origem e estado das regiões.
  - **Pasta**, **Combate na Rede**, **Arenas**, **IA de duelista**: entram e saem pelas regras 7 e 8.
- **Bidirecionalidade**: `tempo-e-clima.md` já lista "Fluxo de cenas pausa e retoma o relógio"; `entrada-e-controle.md` já lista "Fluxo de cenas troca o contexto".

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/game-concept.md` | "Perder na Rede devolve ao Nó"; sessão termina num Nó; Nós da Rede por região |
| `design/gdd/tempo-e-clima.md` | Descanso no Nó; relógio parado no Nó e na luta |
| `design/gdd/entrada-e-controle.md` | Dois contextos; pausa em Esc/Start |
| `design/gdd/dados-de-cartas.md` | `ConfigLutador`, `ConfigPartida`, `ScanDados` |
| `prototipo/scripts/main.gd` | Fluxo atual Loadout → Batalha, revanche, menu, modos de simulação |

## UI Requirements

- **Salão**: três estações interagíveis (Descansar, Pasta, Desafiar) com aviso de botão; a estação Descansar mostra a previsão do próximo período (`tempo-e-clima.md`).
- **Pré-luta**: a tela de pasta (evolução do `loadout.tscn` atual) com as cartas escaneadas.
- **Resultado**: Revanche e Voltar ao Salão, navegáveis com o controle.
- **Transições**: indicador de carregamento só quando o carregamento passar de 1,0 s.

> **📌 UX Flag — Fluxo de cenas mundo-Nó-Rede**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. Os critérios 1–8 pedem teste automatizado de integração; 9 e 10 pedem medição no PC-alvo.

1. **GIVEN** o jogador numa região ao lado de um Nó, **WHEN** ele interage com o Nó, **THEN** o Salão carrega, a região é descarregada e o relógio do mundo fica parado.
2. **GIVEN** o jogador no Salão vindo do Nó A da região R, **WHEN** ele sai pelo Nó, **THEN** aparece na saída do Nó A da região R.
3. **GIVEN** um caminho aberto, um pilar destruído, um item coletado e uma criatura ferida na região R, **WHEN** o jogador vai ao Salão e volta, **THEN** o caminho continua aberto, o pilar continua destruído, o item não reaparece e a criatura está no ponto de origem com estado novo.
4. **GIVEN** uma pasta válida na Pré-luta, **WHEN** o jogador confirma, **THEN** uma Luta carrega com a `ConfigPartida` montada (monstro escaneado, equipamento, Cântico, deck, Local) e o contexto de entrada é Rede.
5. **GIVEN** uma luta perdida, **WHEN** o jogador escolhe Voltar ao Salão, **THEN** o Salão carrega e a pasta está igual à de antes da luta (nenhuma carta perdida).
6. **GIVEN** a tela de Resultado, **WHEN** o jogador escolhe Revanche, **THEN** uma nova Luta começa com a mesma pasta; o Local é sorteado de novo se estava em "sortear".
7. **GIVEN** uma transição em andamento, **WHEN** o jogador pede outra transição, **THEN** o segundo pedido é ignorado e só uma cena nova carrega.
8. **GIVEN** o jogo iniciado com `--simular=4`, **WHEN** roda, **THEN** 4 lutas IA contra IA acontecem sem Título, Região nem Salão (comportamento atual preservado).
9. **GIVEN** o PC-alvo, **WHEN** o jogador vai da região ao Salão, **THEN** a transição completa leva no máximo 3,0 s.
10. **GIVEN** o PC-alvo, **WHEN** o jogador confirma a Pré-luta, **THEN** a entrada na Rede leva no máximo 3,0 s e o efeito "entrar na Rede" aparece.
11. **(interação) GIVEN** o jogador descansa no Salão, **WHEN** sai para a região, **THEN** o período é o seguinte ao de quando entrou e as criaturas renascem conforme o novo período (`tempo-e-clima.md`).

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| ~~Um Salão único ou um por região?~~ **Resolvido 2026-11-15**: um por região no futuro (regra 6) | — | — |
| ~~O explorador pode ser derrotado no mundo?~~ **Resolvido 2026-11-15**: sim; volta ao Salão pelo último Nó. O que o derrota fica com o GDD de Percepção / IA de criatura | GDD de Percepção / IA de criatura | Antes do protótipo do scan |
| ~~Qual é o Local padrão?~~ **Resolvido 2026-11-15**: a Central da Rede; todo jogador começa com essa carta (regra 7). Detalhes da arena: GDD de Arenas | GDD de Arenas | MVP |
| ~~Quem é o oponente no MVP?~~ **Resolvido 2026-11-15**: NPCs duelistas da Rede (regra 7). Quantos e com que pastas: GDD de IA de duelista / Circuitos | GDD de IA de duelista | MVP |
