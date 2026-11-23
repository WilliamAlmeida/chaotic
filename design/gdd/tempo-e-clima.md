# Tempo e clima do mundo

> **Status**: Designed (aguardando `/design-review`)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado; O Lugar Luta Junto

## Summary

O mundo de Teralume passa por 4 períodos (amanhecer, dia, entardecer, noite) num ciclo de 24 minutos de
exploração, e cada região sorteia seu clima na virada de cada período. Esse "momento" (período + clima)
define quando uma criatura está no seu melhor, é gravado em toda carta escaneada e é o estado inicial
das arenas da Rede.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None`

## Overview

Tempo e clima é o relógio e o céu de Teralume. Enquanto o jogador explora uma região, o dia corre em
tempo real por quatro períodos, e a cada período a região sorteia um clima a partir da sua própria
tabela (um bosque chove e enevoa; um deserto esquenta e venta). Nos Portais da Rede o jogador pode
descansar até o próximo período. O sistema não decide nada sozinho sobre criaturas ou lutas: ele
**publica o momento atual** (período, clima e um índice de momento favorável para cada espécie), e os
sistemas de IA de criatura, Scan e Arenas reagem a isso. Sem ele não existe "momento" para o scan
capturar (pilar *Momento Capturado*), nem variantes noturnas ou chuvosas, nem locais que mudam
(pilar *O Lugar Luta Junto*). O jogador sente o sistema diretamente: vê a luz mudar, a chuva chegar e
planeja "volto aqui de noite".

## Detailed Design

### Core Rules

1. **Períodos.** O dia tem 4 períodos, em ordem fixa: **amanhecer → dia → entardecer → noite → amanhecer**. Durações padrão (tempo real de exploração): amanhecer 3 min, dia 9 min, entardecer 3 min, noite 9 min (ciclo de 24 min).
2. **Quando o relógio anda.** O relógio avança **só durante a exploração de uma região**. Ele para em menus, na pausa, dentro de um Portal da Rede e durante lutas da Rede.
3. **Relógio único.** Existe um único relógio do mundo: trocar de região mantém o período e o tempo restante dele.
4. **Descanso no Portal.** Dentro de um Portal, o jogador pode **descansar**: o relógio salta para o **início do próximo período** e o clima de cada região é sorteado de novo. Descansar é **livre e ilimitado** (decisão de 2026-11-15, mantida na R8: esperar o momento é o pilar *Momento Capturado*; a carta melhor custa tempo, não recurso).
5. **Climas.** O conjunto de climas é: **limpo, chuva, névoa, vento, calor**. Cada região tem uma **tabela de clima**: para cada período, um peso por clima (pesos 0 excluem o clima naquele período).
6. **Sorteio do clima.** Na virada de cada período (natural ou por descanso), cada região sorteia seu clima pelos pesos do novo período, com a regra de não repetição (regra 7). O clima vale até a próxima virada.
7. **Não repetição.** Se o mesmo clima saiu nos **2 últimos períodos** de uma região, ele **sai do sorteio** do próximo período dessa região. Exceção: se ele for o único clima com peso > 0 naquele período, a regra não se aplica (decisão de 2026-11-15).
8. **Transição visual.** Ao virar o período ou o clima, a luz, o céu, a névoa e as partículas mudam gradualmente em **30 s**. O estado lógico (o que os outros sistemas leem) muda **no instante da virada**, não no fim da transição.
   **Ordem no quadro da virada (R11):** (1) este sistema muda o estado lógico e emite o sinal de virada; (2) a IA de criatura recalcula o estado das criaturas **no próprio sinal** (não espera o tick de 10 Hz); (3) o Scan lê o estado e os traços **no fim do quadro**. Assim, o estado e os traços de uma carta vêm sempre do mesmo instante.
9. **Afinidade das espécies.** Cada espécie (`MonstroDados`) declara **períodos favoritos** (1 a 2) e **climas favoritos** (1 a 2). **Toda espécie tem ao menos 1 período e 1 clima favoritos**, para que o índice 2 seja sempre alcançável (R8; regra de dados validada em `dados-de-cartas.md`).
10. **Índice de momento favorável.** Para cada espécie, o sistema publica um índice de **0 a 2** (ver Formulas). **Auge = `indice_momento = 2`** (R8): a espécie está no período e no clima favoritos. A fúria não dá auge; ela só muda o comportamento da criatura (`ia-de-criatura.md`).
11. **Traços da carta.** Quando um scan é concluído, o Scan grava na `ScanDados` o **período e o clima vigentes no instante da conclusão** e a região. Ao escanear um **local**, a carta de Cenário guarda o mesmo par.
12. **Na Rede.** O Cenário da luta é **sorteado** entre a carta de Cenário do jogador e a do oponente (R7; `fluxo-de-cenas.md`). A arena **começa** no período e clima gravados na carta sorteada (luz, céu, partículas, e os efeitos de clima definidos pelo GDD de Arenas e cenários vivos). Os estados por rodada, do GDD de Arenas, **podem mudar o clima lógico da arena** (afeta `f_clima`, visão e ruído; R14). O bônus de traço das cartas é avaliado uma vez, no início da luta, pelo **estado inicial do Cenário**, e não muda com os rodadas (R14; `scan-por-observacao.md`). Um Cenário **sem traços declarados** (como o Santuário) nunca dá bônus de traço (R14).
13. **Clima em cavernas e interiores.** Áreas marcadas como cobertas (cavernas, interiores) **não mostram** chuva nem vento, mas o clima lógico da região continua valendo e o relógio continua andando.

### States and Transitions

**Períodos**

| De | Para | Gatilho |
|---|---|---|
| Amanhecer | Dia | Fim da duração do amanhecer, ou descanso |
| Dia | Entardecer | Fim da duração do dia, ou descanso |
| Entardecer | Noite | Fim da duração do entardecer, ou descanso |
| Noite | Amanhecer | Fim da duração da noite, ou descanso |

Não há transição fora dessa ordem: descansar sempre leva ao **próximo** período, nunca pula dois.

**Clima (por região)**

| Estado | Entrada | Saída |
|---|---|---|
| Qualquer clima | Sorteado na virada de período | Próxima virada de período |

O clima nunca muda no meio de um período.

### Interactions with Other Systems

| Sistema | Direção | Dados | Dono da interface |
|---|---|---|---|
| IA de criatura no mundo | Este → IA | período atual, clima da região, índice de momento favorável por espécie (auge = 2, R8); sinal de virada de período, no qual a IA recalcula o estado na hora (R11) | Este GDD define os dados; o GDD da IA define a reação |
| Scan por observação | Este → Scan | período e clima no instante da conclusão, lidos no fim do quadro (R11); região | Este GDD |
| Arenas e cenários vivos | Este → Arenas | vocabulário de período e clima; estado inicial da arena a partir dos traços da carta de Cenário sorteada (R7) | Este GDD (vocabulário); Arenas (efeitos e estados por rodada, que podem mudar o clima lógico da arena, R14) |
| Percepção e furtividade | Este → Percepção | período e clima (a noite e a névoa podem reduzir a visão; a chuva, o ruído) | Percepção define os efeitos (dependência suave, ver Dependencies) |
| Dados de cartas e catálogo | Usa | campos novos na espécie (afinidade) e nos traços da `ScanDados` | `dados-de-cartas.md` |
| Fluxo de cenas | Este ← Fluxo | entrar/sair de região, Portal e Rede pausa e retoma o relógio | Fluxo de cenas |
| Salvar e carregar (VS) | Este → Save | período atual, tempo restante, clima de cada região, histórico das 2 últimas viradas | Este GDD |
| HUD de exploração | Este → HUD (usa, A1) | ícone de período e de clima; previsão no Portal (UI Requirements) | HUD |

## Formulas

The **duracao_ciclo** formula is defined as:

`duracao_ciclo = d_amanhecer + d_dia + d_entardecer + d_noite`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| d_amanhecer | float (s) | 60–600 | data file | duração do amanhecer (padrão 180) |
| d_dia | float (s) | 120–1200 | data file | duração do dia (padrão 540) |
| d_entardecer | float (s) | 60–600 | data file | duração do entardecer (padrão 180) |
| d_noite | float (s) | 120–1200 | data file | duração da noite (padrão 540) |

**Output Range:** 360 s a 3600 s; padrão 1440 s (24 min). Uma duração 0 é inválida (ver Edge Cases).
**Example:** 180 + 540 + 180 + 540 = 1440 s = 24 min; a noite é 37,5% do ciclo.

---

The **chance_clima** formula is defined as:

`chance_clima(c) = peso(regiao, periodo, c) / Σ peso(regiao, periodo, k)` para todo clima `k` elegível

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| peso(regiao, periodo, c) | int | 0–100 | data file | peso do clima `c` na região, naquele período |
| elegível | bool | — | calculated | o clima tem peso > 0 e não está bloqueado pela não repetição (regra 7) |

**Output Range:** 0 a 1 para cada clima; a soma dos elegíveis é 1. Se nenhum clima for elegível, o resultado é **limpo** (ver Edge Cases).
**Example:** bosque à noite com pesos limpo 40, chuva 30, névoa 30. Se a chuva saiu nos 2 últimos períodos, ela fica de fora: limpo 40 / 70 = 57%, névoa 30 / 70 = 43%.

---

The **indice_momento** formula is defined as:

`indice_momento(especie) = [periodo_atual ∈ periodos_favoritos(especie)] + [clima_atual ∈ climas_favoritos(especie)]`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| periodos_favoritos | lista | 1–2 períodos | data file (espécie) | períodos em que a espécie está mais forte (ao menos 1, R8) |
| climas_favoritos | lista | 1–2 climas | data file (espécie) | climas em que a espécie está mais forte (ao menos 1, R8) |
| [condição] | int | 0 ou 1 | calculated | 1 se a condição é verdadeira |

**Output Range:** 0, 1 ou 2. Como toda espécie tem ao menos 1 período e 1 clima favoritos, o índice 2 (= auge, R8) é sempre alcançável.
**Example:** Velamar com período favorito "noite" e climas favoritos "chuva": à noite com chuva → 2; de dia com chuva → 1; de dia limpo → 0.

---

The **tempo_ate_virada** formula is defined as:

`tempo_ate_virada = d_periodo_atual − tempo_decorrido_no_periodo`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| d_periodo_atual | float (s) | 60–1200 | data file | duração do período em que o mundo está |
| tempo_decorrido_no_periodo | float (s) | 0–d_periodo_atual | calculated | tempo de exploração já passado no período |

**Output Range:** 0 a d_periodo_atual. Em 0, a virada acontece no mesmo frame.
**Example:** noite de 540 s com 400 s decorridos → 140 s até o amanhecer. Descansar zera esse valor e vira o período na hora.

> **Lente de sistemas (lean, Section D):** limites conferidos. Duração 0 e tabela sem clima elegível davam resultado inválido; foram resolvidos nos Edge Cases. Não há laço de realimentação positiva: o momento favorável não aumenta com o uso. O descanso livre permite rerolar o clima à vontade; isso foi **aceito** pelo usuário e mantido na revisão cruzada (R8: o risco fica no scan do auge, não na espera; a carta melhor custa tempo, não recurso).

## Edge Cases

- **If uma duração de período for 0 ou negativa nos dados**: o valor é tratado como 60 s (o mínimo) e um aviso é registrado no log de dados. Evita um período que vira no mesmo frame em laço.
- **If nenhum clima for elegível** (todos com peso 0, ou o único com peso bloqueado pela não repetição e ainda assim excluído por erro de dados): o clima é **limpo**.
- **If a região tiver um único clima com peso > 0 no período**: a não repetição não se aplica e esse clima sai sempre (regra 7).
- **If o jogador descansar durante a noite**: o relógio vai para o início do **amanhecer**.
- **If o jogador descansar várias vezes seguidas**: cada descanso avança um período e sorteia o clima de novo, respeitando a não repetição. É permitido (decisão de 2026-11-15).
- **If um scan for concluído no mesmo frame de uma virada de período**: a carta grava o **período e o clima novos** e o estado que a IA recalculou no sinal (o estado lógico muda no instante da virada; ordem fixa do quadro na regra 8, R11).
- **If um scan começar num período e terminar em outro**: a carta grava o momento da **conclusão**.
- **If o jogador estiver numa caverna quando a chuva começa**: não vê a chuva (regra 13), mas o clima lógico é chuva; ao sair, a chuva já está visível (sem esperar os 30 s de transição, para não mentir sobre o estado).
- **If o jogador entrar num Portal durante a transição visual de 30 s**: a transição congela com o relógio e termina ao sair do Portal.
- **If uma espécie declarar o mesmo período duas vezes nos favoritos**: conta uma vez (o índice vai de 0 a 2).
- **If uma espécie não declarar nenhum período ou nenhum clima favorito**: é erro de validação de dados (`dados-de-cartas.md`); toda espécie precisa de ao menos 1 de cada para o índice 2 ser alcançável (R8).
- **If uma carta de Cenário antiga não tiver traços de período e clima** (cartas do protótipo, criadas antes deste sistema): a arena começa em **dia, limpo**, e o Cenário conta como **sem traços declarados**: nunca dá bônus de traço (R14).
- **If os estados por rodada mudarem o clima lógico da arena**: `f_clima`, visão e ruído seguem o clima novo, mas o bônus de traço continua o do início da luta (R14).

## Dependencies

- **Depende de**: nenhum sistema (Foundation). **Usa** o formato de dados de `dados-de-cartas.md` para os campos novos (afinidade na espécie, traços na `ScanDados`), sem depender do comportamento daquele sistema; o `dados-de-cartas.md` lista este sistema entre os que leem os seus tipos (A1).
- **Dependem deste**:
  - **IA de criatura no mundo** (dura): lê período, clima e índice de momento favorável; recalcula o estado no sinal de virada (R11).
  - **Scan por observação** (dura): grava o momento nos traços da carta.
  - **Arenas e cenários vivos** (dura): estado inicial da arena a partir dos traços da carta de Cenário.
  - **Percepção e furtividade** (suave): a noite e a névoa reduzem a visão; a chuva reduz o ruído (efeitos definidos em `percepcao-e-furtividade.md`; a dependência já consta no `systems-index.md`).
  - **Salvar e carregar** (dura, Vertical Slice): persiste o relógio, o clima por região e o histórico de não repetição.
- **Usam este** (A1): **HUD de exploração e scanner** mostra período e clima (a HUD depende só dos seus sistemas centrais, Percepção e Scan).
- **Bidirecionalidade**: `dados-de-cartas.md` e `atributos-e-estado.md` citam "hora, clima" como traços e como entrada do estado no mundo; os GDDs de IA de criatura, Scan, Arenas e Percepção citam este sistema.

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- **Luz por período**: amanhecer quente e baixo; dia neutro e alto; entardecer laranja-avermelhado; noite azulada, com lua. A cor da luz e do céu vem de uma tabela por período (dado, não código).
- **Clima**: chuva (partículas + chão molhado + céu fechado), névoa (névoa de ambiente mais densa), vento (capim e partículas de poeira/folhas inclinados), calor (ondulação de calor no horizonte e céu mais claro).
- **Legibilidade primeiro** (âncora "Anime legível"): a noite e a névoa **nunca** escondem o aviso dos golpes nem a marca dourada dos elementos acionáveis. Silhuetas de criaturas continuam legíveis à noite (rim light do cel shading).
- **Áudio**: ambiente por período (pássaros de dia, insetos à noite) e por clima (chuva, vento); um sinal sonoro curto e discreto na virada de período.

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:tempo-e-clima` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- A virada de período deve ser **percebida, não interrompida**: nada de tela de carregamento ou pausa; a luz muda em 30 s e o ícone da HUD pulsa uma vez.
- O jogador deve conseguir **planejar**: a qualquer momento ele sabe o período, o clima e quanto falta para a virada (aproximado), e no Portal vê a previsão.
- Descansar no Portal é **rápido**: menos de 2 s de transição (fade curto), para que "voltar de noite" não pareça espera.

## UI Requirements

- **HUD de exploração**: ícone do período, ícone do clima e um indicador discreto do tempo até a virada (anel ou barra, não números).
- **Portal da Rede**: botão **Descansar** e uma **previsão** do próximo período da região atual: os climas possíveis com as chances (aplicando a não repetição).
- **Carta escaneada**: mostra o período e o clima do scan como ícones (definido no GDD de Tela do Acervo).

> **📌 UX Flag — Tempo e clima do mundo**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia | Relação |
|---|---|---|
| `design/gdd/game-concept.md` | Pilares *Momento Capturado* e *O Lugar Luta Junto*; "estados do local: chuva apaga Brasa, noite favorece emboscada" | Origem do sistema |
| `design/gdd/dados-de-cartas.md` | `ScanDados.tracos` (hora, clima, local); espécie em `MonstroDados` | Campos novos: afinidade (1–2 períodos e 1–2 climas favoritos, R8) e traços período + clima |
| `design/gdd/atributos-e-estado.md` | Estado no mundo depende de "vida, hora, clima, terreno" | Este sistema fornece hora e clima; o índice de momento favorável define o auge (índice 2, R8) |
| `design/gdd/ia-de-criatura.md` | Auge = índice 2; fúria só muda comportamento (R8); recálculo no sinal de virada (R11) | Consome o índice e o sinal de virada |
| `design/gdd/scan-por-observacao.md` | Traços lidos no fim do quadro (R11); bônus de traço pelo estado inicial do Cenário (R14) | Grava o momento na carta |
| `design/gdd/arenas-e-locais-vivos.md` | Estado inicial do Cenário; estados por rodada que mudam o clima lógico (R14) | Usa o vocabulário de período e clima |
| `design/gdd/fluxo-de-cenas.md` | Cenário sorteado entre o do jogador e o do oponente (R7); pausa do relógio | Sorteia o Cenário que dá o estado inicial (R7) |
| `design/gdd/percepcao-e-furtividade.md` | Efeitos de noite, névoa e chuva na visão e no ruído | Dependente suave |
| `design/gdd/systems-index.md` | Dependências do sistema #4 | Percepção → Tempo e clima (suave) já registrada |
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções R7, R8, R11, R14 e A1 citadas no texto | Revisão cruzada |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada: cobertura de cada regra e fórmula, limites e uma interação entre sistemas. Os critérios 1–9, 11 e 13–16 pedem teste automatizado (lógica); os critérios 10 e 12 pedem captura de tela ou playtest.

1. **GIVEN** o mundo no início do amanhecer com as durações padrão, **WHEN** 180 s de exploração passam, **THEN** o período é dia; após mais 540 s, entardecer; após mais 180 s, noite; após mais 540 s, amanhecer.
2. **GIVEN** o jogador num Portal ou numa luta da Rede, **WHEN** 60 s reais passam, **THEN** o tempo decorrido no período não muda.
3. **GIVEN** a noite com 400 s decorridos, **WHEN** o jogador descansa no Portal, **THEN** o período vira amanhecer com 0 s decorridos e o clima de cada região é sorteado de novo.
4. **GIVEN** uma região com pesos limpo 40, chuva 30, névoa 30 e chuva nos 2 últimos períodos, **WHEN** o período vira 10 000 vezes (gerador com semente fixa), **THEN** chuva nunca sai e limpo sai entre 54% e 60% das vezes.
5. **GIVEN** uma região cujo único clima com peso > 0 é névoa, **WHEN** o período vira 5 vezes, **THEN** sai névoa as 5 vezes.
6. **GIVEN** uma região com todos os pesos 0 no período, **WHEN** o período vira, **THEN** o clima é limpo.
7. **GIVEN** uma duração de período 0 nos dados, **WHEN** o mundo carrega, **THEN** o período dura 60 s e um aviso aparece no log.
8. **GIVEN** uma espécie com período favorito noite e clima favorito chuva, **WHEN** o momento é noite + chuva / dia + chuva / dia + limpo, **THEN** o índice de momento favorável é 2 / 1 / 0.
9. **GIVEN** um scan que começa no entardecer e termina na noite, **WHEN** a carta é criada, **THEN** os traços dela são noite + o clima vigente na conclusão.
10. **GIVEN** uma carta de Cenário escaneada à noite com chuva, **WHEN** uma luta da Rede começa nesse Cenário, **THEN** a arena começa com a luz de noite e partículas de chuva visíveis (captura de tela).
11. **GIVEN** uma carta de Cenário sem traços (do protótipo), **WHEN** uma luta começa nela, **THEN** a arena começa em dia, limpo, e nenhuma carta recebe bônus de traço (R14).
12. **GIVEN** a virada de período durante a exploração, **WHEN** a transição acontece, **THEN** a luz muda gradualmente em 30 s sem pausa nem tela de carregamento, e os avisos de golpes e a marca dourada continuam visíveis à noite e na névoa (captura de tela / playtest).
13. **(interação) GIVEN** uma criatura de espécie com afinidade noite, **WHEN** o período vira para noite, **THEN** a IA de criatura recebe o índice novo e recalcula o estado no próprio sinal de virada, no mesmo frame, antes de o Scan ler o estado no fim do quadro (R11).
14. **GIVEN** os dados de uma espécie sem nenhum clima favorito, **WHEN** o catálogo é validado, **THEN** a validação acusa erro (toda espécie tem ao menos 1 período e 1 clima favoritos, R8).
15. **GIVEN** uma espécie com período favorito noite e clima favorito chuva, **WHEN** o momento é noite + chuva, **THEN** o índice é 2 e a IA põe a criatura em auge; **WHEN** o índice é 1, **THEN** ela não está em auge, mesmo enfurecida (R8).
16. **GIVEN** uma luta num Cenário que começa limpo e cuja rodada 2 muda o clima da arena para chuva, **WHEN** a rodada 2 começa, **THEN** o clima lógico da arena é chuva (`f_clima`, visão e ruído de chuva) e o bônus de traço avaliado no início da luta não muda (R14).

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| Quais climas cada uma das 4 regiões usa, e com que pesos por período? (precisa garantir que os favoritos de cada espécie apareçam juntos em alguma região, R8) | Level design (William) | GDD de Progressão de regiões / Vertical Slice |
| Durações padrão (24 min de ciclo) são boas para o ritmo de scan? | Playtest do MVP | MVP |
