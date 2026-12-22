# Fluxo de cenas mundo-Portal-Rede

> **Status**: Designed (aguardando `/design-review`)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (voltar em outro momento); Combinação Vence Força (ajustar a Formação entre lutas); O Lugar Luta Junto (Cenários vivos ganhos dos NPCs, R9)
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Fluxo de cenas liga as três partes do jogo: as **regiões** de Teralume (exploração), o **Salão da Rede**
(o hub onde se descansa, monta a Formação e desafia a Rede) e as **lutas** na Rede. Ele decide o que é
carregado, o que é mantido entre as idas e voltas e o que a luta recebe e devolve, sempre com transições
curtas (fade + carregamento abaixo de 3 s).

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None` (usa Acervo e Dados de cartas, A1)

## Overview

O jogador alterna entre explorar e lutar. Explorando, ele encontra um **Portal da Rede** (um ponto físico na
região) e entra no **Salão da Rede**, uma cena própria. No Salão ele descansa (avança o período), revê
o Acervo e escolhe uma luta contra um NPC da escada; a luta acontece numa arena da Rede (o Cenário é sorteado
entre a carta do jogador e a do oponente) e, ganhando ou perdendo, ele volta ao Salão; saindo do Salão,
volta à região pelo mesmo Portal. Entre regiões, há passagens. Este sistema é infraestrutura: o jogador sente
o ritmo (transições rápidas, nada perdido), não o sistema. Sem ele, o loop "explorar → escanear → lutar com
a carta → voltar em outro momento" não fecha. O protótipo atual tem só **Loadout → Batalha**
(`prototipo/scripts/main.gd`); este GDD define o fluxo completo.

## Detailed Design

### Core Rules

1. **Cenas.** O jogo tem estas cenas de topo: **Título**, **Região** (uma cena por região, com cerca de 250 m de lado, terreno, malha de navegação e testes próprios; decisão de 2026-12-13, que separa as regiões que o protótipo juntou numa cena só de Teralume), **Salão da Rede** (único no MVP), **Preparação** (escolha da Formação e do oponente, dentro do Salão), **Luta** (uma arena da Rede) e **Resultado** (sobre a Luta). A **Pausa** é uma camada por cima de qualquer cena jogável.
2. **Uma cena de jogo por vez.** Só uma Região, o Salão ou uma Luta fica carregada. Trocar de uma para outra descarrega a anterior.
3. **Entrar na Rede só pelo Salão.** Uma luta só começa a partir do Salão (decisão do conceito). Não há luta acionada do menu.
4. **Portal → Salão.** Interagir com um Portal numa região leva ao Salão. O Salão guarda **de qual região e de qual Portal** o jogador veio, e esse Portal passa a ser o **último Portal usado**. Um **jogo novo** já começa com o **Portal da região inicial** registrado como último Portal usado, então a derrota no mundo sempre tem destino (R10).
5. **Salão → Região.** Sair do Salão leva de volta à região de origem, com o jogador na saída daquele Portal, **enquanto ela for o único destino liberado** (regra 5a).
5a. **Viagem direta pelo Portal** (decisão de 2026-12-13). Uma região vira **destino liberado** quando o jogador **conclui o 1º scan nela** (carta de criatura obtida ali). A região de origem e a região inicial estão sempre liberadas. Quando há **ao menos uma região liberada por scan além da de origem**, sair do Salão abre o **mapa de Teralume ("Para onde?")**, com o foco na região de origem; o jogador escolhe uma região liberada e chega no **Portal dela**, que passa a ser o último Portal usado. Sem isso, o mapa é pulado e a saída é direta para a origem (regra 5), mesmo que ela não seja a inicial (esclarecido em 2026-12-13: "se você não tem nenhuma região em aberto ainda, vai normal"). Regiões fechadas aparecem apagadas, com "Escaneie uma criatura aqui para viajar direto". Cada região liberada mostra o período e o clima de agora, quantas espécies já foram escaneadas ali (ex.: "3 de 7") e uma pista do que muda em outro horário (tabela de aparições, `ia-de-criatura.md`). Os destinos liberados ficam no save. Desde 2026-12-22 a tela mostra as regiões como ilhas em volta do portal (`production/planos/tela-para-onde.md`).
6. **Salão no MVP.** Um único Salão serve a todos os Portais. **No futuro haverá um Salão por região** (decisão de 2026-11-15), com visual e rivais próprios; a regra 4 já guarda a região de origem para isso. No Salão o relógio do mundo está parado. Ele tem três estações:
   - **Descansar** (Tempo e clima): avança ao próximo período.
   - **Acervo**: ver e montar as cartas. O Acervo **só abre aqui e na Preparação**, nunca no campo (R3).
   - **Desafiar**: abre a Preparação **sempre**, mesmo com uma montagem inválida ou incompleta. A única exceção é o jogador **sem nenhuma carta de criatura**: aí a estação mostra "Escaneie uma criatura primeiro" e não abre (A6).
   - **Arena de Desafios** (greybox de 2026-12-20, `production/planos/salao-expandido.md`): o portão do Desafiar dá numa ponte até um miradouro a nordeste do átrio (à direita do Portal, visto da chegada), onde ficam as bases dos rivais; desafiar pela base abre a mesma Preparação.
   - **Lugar das estações** (2026-12-22, `production/planos/salao-expandido.md`): o átrio só tem quatro portões. A saída para a Região é a mesa do Portal, no **Observatório** (norte); o Acervo fica no **Claustro** (sudoeste), com o livro do Bestiário num canto; a Sala de Treino, no **Anexo** (noroeste); e o desafio se pede falando com o rival na **Arena**. Acervo, Treino e Arena ficam travados até o 1º scan.
7. **Preparação.** O jogador escolhe o **oponente** e a montagem: a carta de criatura (uma `ScanDados`), o equipamento, o deck e a carta de Cenário (ou "sorteado"). O Cântico fica no Vertical Slice: no MVP a coluna aparece bloqueada ("em breve") e a luta não tem Cântico (A4). Ao confirmar (**Lutar**), o Fluxo monta uma `ConfigPartida` e carrega a Luta. Só o **Lutar** é bloqueado por uma Formação inválida, com o motivo na tela (A6, `pasta.md`).
   - **Oponentes são NPCs** (decisão de 2026-11-15): duelistas da Rede com Formação própria (`NpcDados`), controlados pela IA de duelista. O MVP tem uma **escada de 3 NPCs: Novato → Duelista → Mestre** (R9). Ficam disponíveis os NPCs já vencidos e o próximo da escada. O estado da carta de criatura do NPC é fixo por nível (Novato = normal; Duelista = normal com traço; Mestre = auge), definido em `ia-de-duelista.md` (R9).
   - **Carta de Cenário padrão** (decisão de 2026-11-15): todo jogador começa o jogo com a carta de Cenário **Santuário**, a arena padrão. Por isso sempre existe pelo menos uma carta de Cenário no Acervo.
   - **Qual Cenário é usado** (R7): o Cenário da luta é **sorteado entre a carta de Cenário do jogador e a do oponente**, com chance igual. Se o jogador marcou "sorteado", primeiro sorteia-se um dos Cenários que ele possui. A Preparação mostra os **dois candidatos**; o sorteio acontece na **transição para a luta** e o resultado vai na `ConfigPartida`. Cada NPC tem **1 carta de Cenário**; um NPC sem Cenário usa o **Santuário**.
8. **Fim da luta.** A luta termina quando **um lutador vence 2 rodadas** (R6, `combate-na-rede.md`). A tela de Resultado mostra o desfecho e oferece **Revanche** (mesma Formação e mesmo oponente; o Cenário é **sorteado de novo** entre os dois candidatos, R7) ou **Voltar ao Salão**. Perder não tem outra punição (conceito).
   - **Recompensa** (R9): **vencer um NPC pela 1ª vez registra a carta de Cenário dele na coleção do jogador** e libera o próximo NPC da escada. O Resultado mostra a carta ganha. Vencer de novo o mesmo NPC não registra nada novo. Essa recompensa fecha o laço Rede → coleção.
9. **Região ↔ Região.** Passagens nas bordas levam a outra região; o jogador aparece na passagem correspondente.
10. **Persistência ao sair de uma região** (decisão de 2026-11-15): ao descarregar uma região (indo para o Salão ou para outra região), ficam guardados os **caminhos abertos**, os **objetos destruídos** e os **itens coletados**; as **criaturas renascem** nos pontos de origem, com estado novo, quando a região é carregada de novo. Período e clima são globais (`tempo-e-clima.md`).
11. **Contexto de entrada.** Ao carregar uma Região, o contexto de entrada é **Exploração**; ao carregar uma Luta, **Rede** (`entrada-e-controle.md`). No **Salão**, o explorador anda no contexto **Exploração**, e cada estação ou menu (Acervo, Preparação, Descansar) entra no contexto **Interface** (A2). Resultado e Pausa também usam o contexto Interface.
12. **Transições.** Toda troca de cena usa: fade de saída → carregamento → fade de entrada (Formulas). A entrada numa Luta usa uma transição estilizada "entrar na Rede" no lugar do fade simples.
13. **Modos de teste.** `--autoteste` e `--simular=N` continuam pulando direto para Lutas IA contra IA, sem Título, Região nem Salão. *(implementado)*
14. **Carta nova adiada** (R12). Se um scan terminar no mesmo quadro da derrota do explorador, **a conclusão do scan tem prioridade** e a carta fica com o jogador. O painel de carta nova que ficou adiado aparece **ao chegar ao Salão**, e a carta ganha o selo **"NOVA"** no Acervo.

### States and Transitions

| De | Para | Gatilho | Carrega | Descarrega |
|---|---|---|---|---|
| Título | Região inicial | Novo jogo (registra o Portal inicial como último Portal usado, R10) | Região inicial | — |
| Título | Salão | Continuar (save, Vertical Slice) | Salão | — |
| Região | Salão | Interagir com um Portal | Salão | Região (guarda o estado persistente) |
| Região | Salão | Explorador derrotado no mundo (volta pelo último Portal usado, R10) | Salão | Região (criaturas renascem na volta) |
| Região | Outra região | Entrar numa passagem | Região de destino | Região atual (guarda o estado persistente) |
| Salão | Região de origem | Sair pelo Portal, com um destino liberado só (regra 5) | Região de origem | Salão |
| Salão | Região escolhida | Sair pelo Portal e escolher no mapa "Para onde?" (regra 5a) | Região escolhida (no Portal dela) | Salão |
| Salão | Preparação | Estação Desafiar, com ao menos 1 carta de criatura (A6) | — (camada no Salão) | — |
| Preparação | Luta | Lutar com a Formação válida; Cenário sorteado entre os dois candidatos (R7) | Arena do Cenário sorteado | Salão |
| Luta | Resultado | Um lutador vence 2 rodadas (R6) | — (camada na Luta) | — |
| Resultado | Luta | Revanche (Cenário sorteado de novo, R7) | Arena do Cenário sorteado | Luta atual |
| Resultado | Salão | Voltar ao Salão | Salão | Luta |
| Qualquer cena jogável | Pausa | Esc / Start | — (camada) | — |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Entrada e controle | Este → Entrada | contexto ativo (Exploração / Rede / Interface; no Salão, Exploração andando e Interface nas estações, A2) |
| Tempo e clima | Este → Tempo | pausar e retomar o relógio (Salão, Luta, Pausa); disparar o descanso |
| Acervo e Formação (loadout) | Acervo → Este | a seleção da Preparação (`ConfigLutador`) e a validação que bloqueia o Lutar (A6); Este → Acervo: carta de Cenário ganha (R9), selo "NOVA" (R12) |
| Dados de cartas | Dados → Este | formatos `ConfigPartida`, `ConfigLutador`, `ScanDados`, `NpcDados` |
| Combate na Rede / Arenas | Este → Luta | `ConfigPartida` (jogador, oponente, Cenário já sorteado); Luta → Este: resultado (vencedor de 2 rodadas, detalhes) |
| IA de duelista na Rede | Este → IA | o NPC oponente (`NpcDados`: Formação, Cenário, nível) e a posição dele na escada (R9). No protótipo: loadout gerado, como `Dados.gerar_loadout_ia` |
| Scan por observação | Scan → Este | carta concluída no quadro da derrota; painel adiado para o Salão (R12) |
| Circuitos da Rede (Vertical Slice) | Circuitos → Este | qual oponente e qual arena vêm a seguir |
| IA de criatura / Travessia | Este → Região | estado persistente da região ao recarregar (caminhos, objetos, itens); criaturas renascem |
| Salvar e carregar (Vertical Slice) | Este ↔ Save | cena atual, região e Portal de origem, último Portal usado, NPCs vencidos, estado persistente de cada região |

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

**Output Range:** com carregamento curto, o efeito dita o tempo (1,5 + 0,4 = 1,9 s); com carregamento longo, o efeito espera o carregamento terminar. O carregamento acontece **durante** o efeito. O sorteio do Cenário (R7) acontece no início do efeito, antes do carregamento, porque decide qual arena carregar.
**Example:** carregamento de 2,0 s → max(1,5; 0,4 + 2,0) + 0,4 = 2,8 s.

> **Lente de sistemas (lean, Section D):** limites conferidos. Fades em 0 dão corte seco (permitido para depuração, fora da faixa normal). Não há laço de realimentação.

## Edge Cases

- **If o carregamento de uma cena falhar** (arquivo ausente ou corrompido): o jogo volta ao **Salão** (ou ao Título, se o erro for no Salão) e mostra um aviso; nenhum dado do Acervo é perdido.
- **If o jogador pedir uma transição enquanto outra está em andamento** (ex.: apertar Interagir duas vezes): o segundo pedido é ignorado.
- **If o jogador entrar num Portal perseguido por uma criatura**: a entrada é permitida; ao voltar, as criaturas renasceram (regra 10). Fugir para o Portal é uma saída válida.
- **If o jogador escolher "sorteado" o Cenário na Preparação** (R7): na transição para a luta, primeiro sorteia-se um dos Cenários que o jogador possui; depois, o Cenário da luta é sorteado entre esse e o do oponente. Como todo jogador começa com o **Santuário**, o sorteio nunca fica sem opção.
- **If o NPC não tiver carta de Cenário** (R7): o candidato dele é o **Santuário**.
- **If os dois candidatos forem o mesmo Cenário** (ex.: os dois com o Santuário): a luta usa esse Cenário; o sorteio não muda nada.
- **If a montagem estiver inválida ou incompleta** (deck fora de 3–8, orçamento acima de 20, habilidade inata da própria espécie, montagem que perdeu a criatura): a estação Desafiar abre a Preparação normalmente; só o **Lutar** fica bloqueado, com o motivo na tela (A6).
- **If o jogador não tiver nenhuma carta de criatura** (antes do primeiro scan): Desafiar não abre a Preparação e mostra "Escaneie uma criatura primeiro" (A6).
- **If o jogador vencer um NPC que já tinha vencido**: nada novo é registrado; a carta de Cenário dele já está na coleção e não é duplicada (R9).
- **If o jogador vencer o Mestre**: a escada do MVP está concluída; os 3 NPCs continuam disponíveis para novas lutas (R9).
- **If o jogador pausar durante a transição**: a pausa só abre depois que a nova cena terminar de entrar.
- **If o jogador fechar o jogo no meio de uma luta**: a luta é perdida para o save (volta ao Salão no próximo Continuar); o estado persistente das regiões guardado antes da luta continua valendo.
- **If o explorador for derrotado no mundo** (pode acontecer: decisão de 2026-11-15; o que o derrota é do GDD de Percepção / IA de criatura): ele volta ao Salão pelo **último Portal usado**, e a região é tratada como descarregada (as criaturas renascem na volta, regra 10). Num jogo novo em que nenhum Portal foi usado, o destino é o **Portal da região inicial** (R10). Scans em andamento são perdidos; cartas já obtidas não.
- **If um scan terminar no mesmo quadro da derrota** (R12): a conclusão do scan tem prioridade e a carta fica com o jogador; o painel de carta nova aparece ao chegar ao Salão e a carta ganha o selo "NOVA" no Acervo (regra 14).
- **If o Salão for aberto sem região de origem** (Continuar de um save antigo): a saída leva à região inicial.
- **If o jogador cancelar o mapa "Para onde?"** (B / Esc): o mapa fecha e ele continua no Salão; nada é carregado.
- **If o 1º scan de uma região terminar no quadro da derrota** (R12): a carta fica com o jogador e a região **é** liberada como destino.
- **If um save antigo não tiver a lista de destinos** (antes de 2026-12-13): ela é montada a partir das cartas da coleção (a região onde cada carta foi escaneada) mais a região inicial.

## Dependencies

> A coluna **Depends On** do `systems-index.md` é a referência (A1). "Depende de" = não funciona sem; "Usa" = lê dados de forma opcional.

- **Depende de**: nenhum sistema (Foundation).
- **Usa**:
  - **Dados de cartas e catálogo**: os formatos `ConfigPartida`, `ConfigLutador`, `ScanDados` e `NpcDados` (A1).
  - **Acervo e Formação (loadout)**: a montagem da Preparação e a validação do Lutar (A1).
  - **IA de duelista na Rede**: os NPCs da escada (R9).
  - **Scan por observação**: carta concluída no quadro da derrota (R12).
- **Dependem deste** (duro):
  - **Combate na Rede**: recebe a `ConfigPartida` (A1).
  - **Acervo e Formação (loadout)**: estação Acervo no Salão e Preparação (A1).
  - **Circuitos da Rede e chefes** (Vertical Slice): usa a Preparação e o fim da luta.
- **Usam este**:
  - **Entrada e controle**: recebe o contexto ativo.
  - **Tempo e clima**: pausa e retoma o relógio; o descanso acontece no Salão.
  - **Arenas e cenários vivos**: carrega a arena do Cenário sorteado (R7).
  - **IA de duelista na Rede**: recebe o NPC oponente (A1).
  - **Salvar e carregar** (Vertical Slice): grava cena, origem, último Portal usado, NPCs vencidos e estado das regiões.
  - **Câmera em 3ª pessoa**: o modo inicial de cada cena.
  - **IA de criatura no mundo**: renascer as criaturas quando a região é recarregada.
  - **Movimento do explorador**: envia o sinal de derrota, que leva ao último Portal (R10).
  - **Tela do Acervo** e **HUD de luta**: abertas pela estação Acervo / Preparação e pela cena de Luta.
- **Bidirecionalidade**: `tempo-e-clima.md` lista "Fluxo de cenas pausa e retoma o relógio"; `entrada-e-controle.md` lista "Fluxo de cenas troca o contexto"; `combate-na-rede.md`, `pasta.md`, `ia-de-duelista.md` e `dados-de-cartas.md` listam o Fluxo (A1).

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/game-concept.md` | "Perder na Rede devolve ao Portal"; sessão termina num Portal; Portais da Rede por região; escada de 3 NPCs (R9) |
| `design/gdd/tempo-e-clima.md` | Descanso no Portal; relógio parado no Portal e na luta |
| `design/gdd/entrada-e-controle.md` | Contextos Exploração, Rede e Interface (A2); pausa em Esc/Start |
| `design/gdd/dados-de-cartas.md` | `ConfigLutador`, `ConfigPartida`, `ScanDados`, `NpcDados` |
| `design/gdd/combate-na-rede.md` | Luta termina com 2 rodadas vencidas (R6) |
| `design/gdd/pasta.md` | Estação Acervo, validação do Lutar, estado Incompleta (A6), selo "NOVA" (R12) |
| `design/gdd/ia-de-duelista.md` | NPCs, níveis, estado da carta por nível, Cenário de cada NPC (R7, R9) |
| `design/gdd/arenas-e-locais-vivos.md` | Arena carregada a partir do Cenário sorteado (R7) |
| `design/gdd/scan-por-observacao.md` | Scan concluído no quadro da derrota (R12) |
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções R6, R7, R9, R10, R12, A1, A2, A4, A6 |
| `prototipo/scripts/main.gd` | Fluxo atual Loadout → Batalha, revanche, menu, modos de simulação |

## UI Requirements

- **Salão**: três estações interagíveis (Descansar, Acervo, Desafiar) com aviso de botão; a estação Descansar mostra a previsão do próximo período (`tempo-e-clima.md`). Sem nenhuma carta de criatura, Desafiar mostra "Escaneie uma criatura primeiro" (A6).
- **Preparação**: a tela de Formação (evolução do `loadout.tscn` atual) com as cartas escaneadas, o NPC escolhido e os **dois candidatos a Cenário** (o do jogador e o do oponente, R7).
- **Mapa "Para onde?"** (regra 5a): Teralume vista de cima com as regiões; foco na de origem; regiões liberadas com nome, período e clima, "x de y espécies" e uma pista de horário; fechadas apagadas com a dica de como liberar; navegável com o controle (D-pad/analógico entre regiões, A viaja, B volta ao Salão).
- **Resultado**: vencedor, Revanche e Voltar ao Salão, navegáveis com o controle; na 1ª vitória contra um NPC, a carta de Cenário ganha (R9).
- **Salão, ao chegar**: o painel de carta nova adiado, quando houver (R12).
- **Transições**: indicador de carregamento só quando o carregamento passar de 1,0 s.

> **📌 UX Flag — Fluxo de cenas mundo-Portal-Rede**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. Os critérios 1–8 e 12–18 pedem teste automatizado de integração; 9 e 10 pedem medição no PC-alvo.

1. **GIVEN** o jogador numa região ao lado de um Portal, **WHEN** ele interage com o Portal, **THEN** o Salão carrega, a região é descarregada e o relógio do mundo fica parado.
2. **GIVEN** o jogador no Salão vindo do Portal A da região R, **WHEN** ele sai pelo Portal, **THEN** aparece na saída do Portal A da região R.
3. **GIVEN** um caminho aberto, um pilar destruído, um item coletado e uma criatura ferida na região R, **WHEN** o jogador vai ao Salão e volta, **THEN** o caminho continua aberto, o pilar continua destruído, o item não reaparece e a criatura está no ponto de origem com estado novo.
4. **GIVEN** uma Formação válida na Preparação, **WHEN** o jogador aperta Lutar, **THEN** uma Luta carrega com a `ConfigPartida` montada (criatura escaneada, equipamento, deck, NPC oponente e o Cenário já sorteado), sem Cântico no MVP (A4), e o contexto de entrada é Rede.
5. **GIVEN** uma luta perdida, **WHEN** o jogador escolhe Voltar ao Salão, **THEN** o Salão carrega e o Acervo está igual ao de antes da luta (nenhuma carta perdida).
6. **GIVEN** a tela de Resultado, **WHEN** o jogador escolhe Revanche, **THEN** uma nova Luta começa com a mesma Formação e o mesmo oponente, e o Cenário é sorteado de novo entre os dois candidatos (R7).
7. **GIVEN** uma transição em andamento, **WHEN** o jogador pede outra transição, **THEN** o segundo pedido é ignorado e só uma cena nova carrega.
8. **GIVEN** o jogo iniciado com `--simular=4`, **WHEN** roda, **THEN** 4 lutas IA contra IA acontecem sem Título, Região nem Salão (comportamento atual preservado).
9. **GIVEN** o PC-alvo, **WHEN** o jogador vai da região ao Salão, **THEN** a transição completa leva no máximo 3,0 s.
10. **GIVEN** o PC-alvo, **WHEN** o jogador confirma a Preparação, **THEN** a entrada na Rede leva no máximo 3,0 s e o efeito "entrar na Rede" aparece.
11. **(interação) GIVEN** o jogador descansa no Salão, **WHEN** sai para a região, **THEN** o período é o seguinte ao de quando entrou e as criaturas renascem conforme o novo período (`tempo-e-clima.md`).
12. **(R6) GIVEN** uma luta em que um lutador vence a 1ª rodada, **WHEN** a rodada termina, **THEN** a luta segue para a 2ª rodada; **WHEN** o mesmo lutador vence a 2ª rodada, **THEN** a camada de Resultado abre.
13. **(R7) GIVEN** o jogador com o Cenário X e um NPC com o Cenário Y, **WHEN** 200 lutas são iniciadas com semente fixa, **THEN** só X ou Y são usados, cada um entre 40% e 60% das vezes, e a Preparação mostra X e Y como candidatos.
14. **(R7) GIVEN** um NPC sem carta de Cenário, **WHEN** a luta começa, **THEN** o candidato dele é o Santuário.
15. **(R9) GIVEN** o Novato ainda não vencido, **WHEN** o jogador vence o Novato, **THEN** a carta de Cenário do Novato entra na coleção, o Resultado a mostra e o Duelista fica disponível; **WHEN** o jogador vence o Novato de novo, **THEN** a coleção não muda.
16. **(R10) GIVEN** um jogo novo em que nenhum Portal foi usado, **WHEN** o explorador é derrotado no mundo, **THEN** o Salão carrega e a saída leva ao Portal da região inicial.
17. **(R12) GIVEN** um scan que termina no mesmo quadro da derrota do explorador, **WHEN** o Salão carrega, **THEN** a carta está na coleção, o painel de carta nova aparece e a carta tem o selo "NOVA" no Acervo.
18. **(A6) GIVEN** uma montagem inválida (deck de 2 cartas) e ao menos uma carta de criatura, **WHEN** o jogador usa Desafiar, **THEN** a Preparação abre e só o Lutar fica bloqueado com o motivo; **GIVEN** nenhuma carta de criatura, **WHEN** usa Desafiar, **THEN** a Preparação não abre e aparece "Escaneie uma criatura primeiro".

19. **(5a) GIVEN** um jogo novo em que só a região inicial está liberada, **WHEN** o jogador sai do Salão, **THEN** o mapa "Para onde?" não abre e ele aparece no Portal de origem.
20. **(5a) GIVEN** o 1º scan concluído nas Dunas e o jogador no Salão vindo das Cinzas, **WHEN** ele sai do Salão, **THEN** o mapa abre com o foco nas Cinzas, as Dunas aparecem liberadas e uma região sem scan aparece apagada; **WHEN** escolhe as Dunas, **THEN** ele aparece no Portal das Dunas.
21. **(5a) GIVEN** o mapa "Para onde?" aberto, **WHEN** o jogador aperta B, **THEN** o mapa fecha e ele continua no Salão.

## Open Questions

Nenhuma pergunta aberta. As anteriores foram resolvidas em 2026-11-15 e estão nas regras: um Salão por região no futuro (regra 6); derrota no mundo volta pelo último Portal, com o Portal inicial num jogo novo (regra 4, R10); Cenário padrão Santuário e sorteio entre os dois Cenários (regra 7, R7); oponentes são uma escada de 3 NPCs (regra 7, R9).
