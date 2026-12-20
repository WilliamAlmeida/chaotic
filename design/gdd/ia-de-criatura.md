# IA de criatura no mundo

> **Status**: Designed (aguardando `/design-review`)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (estados ferida / normal / auge); Kit Multiuso (a criatura usa as habilidades no mundo); O Lugar Luta Junto
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

As criaturas selvagens de Teralume vivem uma rotina (ativas nos seus períodos favoritos, dormindo no
oposto), usam suas habilidades de forma **legível**, reagem às provocações e, quando notam o explorador,
agem conforme o **temperamento** da espécie: a **Arisca** foge, a **Territorial** ataca e a **Curiosa**
segue de longe. Cada criatura está **ferida**, **normal** ou **no auge**, e é esse estado que o scan grava
na carta.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Tempo e clima do mundo, Atributos e estado da criatura, Habilidades inatas, Percepção e furtividade, Provocação e estímulos`

## Overview

Este é o sistema que dá vida ao mundo e que torna o scan possível: o jogador precisa **ver** cada
criatura usar suas habilidades, e a IA garante que ela as use de forma clara (com um anúncio antes do
efeito), por conta própria de tempos em tempos e, principalmente, quando provocada. Ela também decide o
**estado** da criatura (o que o scan captura): o auge vem **só do momento certo** (período e clima
favoritos ao mesmo tempo); provocar demais deixa a criatura **enfurecida**, o que muda o comportamento
(mais rápida e mais perigosa), mas não a qualidade da carta (R8). A ferida vem de brigas fora de cena e
de perigos naturais, nunca do explorador. Para manter o custo baixo, o comportamento é montado a partir
de **3 temperamentos** e de dados por espécie (habilidades, afinidades, valores), não de uma IA escrita para
cada espécie.

## Detailed Design

### Core Rules

**Camadas de comportamento** (a de maior prioridade que se aplica vence; decisões a 10 Hz)

1. **Dormindo** → 2. **Alerta** (temperamento) → 3. **Reagir** a um estímulo forte → 4. **Investigar** (Desconfiada ou estímulo médio) → 5. **Rotina**.

**Rotina**

2. **Pontos de interesse.** Cada criatura nasce num **ponto de origem** da região e circula entre 2 a 4 pontos de interesse próximos (comer, beber, descansar), com pausas.
2a. **Tabela de aparições** (decisão de 2026-12-13, com as regiões em cenas próprias de `fluxo-de-cenas.md`). Cada região tem uma tabela de aparições: cada linha diz **espécie**, **pontos de origem** onde pode surgir, **períodos** em que aparece (dia, noite, amanhecer, entardecer; vazio = todos), **climas** (vazio = todos) e **chance** (0–1). Ao carregar a região, cada ponto sorteia, com semente da região e do período, uma das linhas que valem para o período e o clima de agora; sem linha válida, o ponto fica vazio. Assim há espécies que só aparecem de noite, com chuva ou no crepúsculo. As **anciãs** não entram no sorteio: ficam sempre no lugar delas. O mapa "Para onde?" usa as linhas que **não** valem agora para dar a pista de horário (`fluxo-de-cenas.md`, regra 5a).
3. **Uso espontâneo de habilidade.** Na rotina, a criatura usa uma habilidade de tempos em tempos (Formulas), quase sempre o uso de **terreno** (ex.: acender a própria toca, quebrar uma rocha para comer o que está dentro). Isso garante que o scan é possível sem provocar, só mais lento. **Toda habilidade de uma criatura selvagem aplica o uso de terreno no mundo, como na luta (R13)**: acende o capim, quebra a rocha, encharca o chão. É assim que as criaturas abrem caminhos (`travessia-e-bloqueios.md`, regra 12).
4. **Sono** (decisão de 2026-11-15). Toda espécie tem **ao menos 1 período favorito** (R8; regra de dados de `dados-de-cartas.md` e `tempo-e-clima.md`), então toda espécie fica **ativa** nos favoritos e **dorme** no período **oposto** (noite ↔ dia; amanhecer ↔ entardecer). Um período que também seja favorito nunca é período de sono.
   - O sono é verificado por **condição contínua** (A5): a criatura dorme sempre que o período atual é o oposto ao favorito **e** ela está em Rotina, não só no evento de virada. Uma criatura que estava investigando quando o período virou adormece ao voltar à Rotina.
   - Dormindo: não usa habilidades. A visão desligada e a audição × 0,5 são modificadores da Percepção, que é a dona desses valores (`percepcao-e-furtividade.md`; A3).
   - Acorda com um estímulo de intensidade percebida ≥ 0,6 ou com o medidor de alerta chegando a 40 (2 s para levantar, entra Desconfiada). Um **impacto_direto** numa criatura dormindo põe o medidor em **60** (Desconfiada), pela regra da Percepção (A5).

**Legibilidade das habilidades** (crítico para o scan)

5. **Anúncio.** Todo uso de habilidade por uma criatura selvagem tem um **anúncio** de **0,6 s** antes do efeito (pose e brilho na cor do elemento), igual em todas as espécies. O Scan conta uma habilidade como "vista" a partir do anúncio (regra do GDD de Scan). Uma habilidade **interrompida depois do anúncio** (ex.: por uma armadilha que atordoa) **conta** para o scan, porque o anúncio foi visto e a habilidade começou (A3).
6. **Uma habilidade por vez.** A criatura não encadeia habilidades: entre dois usos há pelo menos a recarga da habilidade (Formulas).

**Estímulos** (`provocacao-e-estimulos.md`)

7. **Faixas.** Para cada estímulo recebido:
   - **< 0,3 — notar**: vira a cabeça para o ponto por 1,5 s;
   - **0,3 a 0,6 — investigar**: vai até o ponto (ou até 3 m dele) e observa por 4 s;
   - **≥ 0,6 — reagir**: usa uma habilidade, escolhida pela **tabela de reações** da espécie, em até **0,5 s** (0,25 s enfurecida, regra 14).
   - **Estímulo durante "Reagindo"** (A5): é descartado (não interrompe nem enfileira outra reação), mas **conta para a habituação** (`provocacao-e-estimulos.md`, regra 16).
   - **Habilidades de criaturas não são estímulos** para outras criaturas no MVP (A5): a habilidade de uma criatura não faz outra reagir, o que evita cadeias de reações.
8. **Tabela de reações** (dado por espécie): a habilidade usada em **reagir** depende do estímulo:
   - **elemento** com um elemento listado na tabela (ex.: uma criatura de Maré contra fogo → sua habilidade de encharcar);
   - **impacto_direto** → a habilidade de **defesa** da espécie (por padrão a habilidade inata 1), mirada na **origem** do arremesso;
   - qualquer outro → a habilidade inata 1.
   Espécies com 2 habilidades inatas podem usar a 2ª em reações específicas da tabela.

**Percepção** (`percepcao-e-furtividade.md`)

9. **Desconfiada**: para a rotina, vira para a direção percebida e anda devagar até ela (investiga); procurando, vai à última posição vista e examina por 10 s.
10. **Alerta**: age conforme o **temperamento** da espécie (decisão de 2026-11-15):
    - **Arisca**: foge para longe do explorador; se tiver habilidade de arquétipo investida ou salto, usa-a na fuga (uma habilidade visível para o scan; 2026-12-20: não há mais efeito de movimento separado). Passando de 30 m, **sai de cena** (A5): é removida do mundo e volta ao ponto de origem depois de 60 s, com o mesmo estado. O progresso do scan dela se perde.
    - **Territorial**: ataca o explorador (regra 12) até ele passar de 30 m ou ficar 4 s fora de vista; depois volta a Desconfiada.
    - **Curiosa**: segue o explorador a 8–10 m e observa; ataca só se ele chegar a menos de **3 m** (encurralada) ou se receber um impacto_direto, e então com golpe leve.
11. **Ferida muda o temperamento**: uma criatura ferida age como **Arisca** em Alerta, qualquer que seja a espécie.

**Ataques ao explorador**

12. **Classes de golpe** (`movimento-do-explorador.md`): **leve** (15 de Fôlego) = golpe corpo a corpo da criatura; **médio** (30) = habilidade de custo 0–2; **pesado** (50) = habilidade de custo 3–5. No **auge**, × 1,2 (a IA é a dona desse fator; o Movimento só cita, A3). Uma criatura Territorial golpeia no máximo a cada 1,5 s; habilidades seguem a recarga (Formulas). As habilidades atacam com o **uso de combate** (é a criatura, não o explorador) e também aplicam o uso de terreno no ponto do efeito (R13). **Vários atacantes** (A5): depois de receber dano, o explorador fica **1,0 s sem receber outro golpe**, de qualquer fonte (regra do Movimento); isso evita a soma de golpes de várias Territoriais.

**Estados** (`atributos-e-estado.md`, pilar *Momento Capturado*)

13. **Ferida** (decisão de 2026-11-15):
    - ao renascer, cada criatura tem **20%** de chance de nascer ferida (brigou fora de cena);
    - perigos naturais a ferem: cair na lava, cair de mais de 5 m, ser atingida por uma armadilha que **a natureza** dispara (rocha que cai sozinha). Uma armadilha disparada pelo explorador **não** fere (`provocacao-e-estimulos.md`, regra 14);
    - dura até a região ser recarregada; atributos × **0,7**, velocidade × 0,8.
14. **Auge** (decisão de 2026-11-15, revista pelo R8): uma criatura **não ferida** está no auge quando o **índice de momento favorável** é **2** (período **e** clima favoritos; `tempo-e-clima.md`). Dura enquanto o índice for 2. No auge: atributos × **1,1** (fator fixo, A3), ataques × 1,2 e recarga das habilidades × 0,8. A taxa de visão × 1,25 no auge é um modificador da Percepção (`percepcao-e-furtividade.md`; A3).
    - **Fúria não dá auge** (R8). A criatura fica **enfurecida** quando reage com habilidade a **2 estímulos em 30 s**, e a fúria dura **60 s**. Ela muda só o **comportamento**: a criatura reage mais rápido (até 0,25 s em vez de 0,5 s) e o intervalo da habilidade espontânea cai para × **0,5** (em vez do × 0,7 do auge). Provocar acelera o scan; o **momento** decide a qualidade da carta.
    - **Recálculo no sinal** (R11): quando o Tempo e clima emite o sinal de virada de período (ou de mudança de clima, que altera o mesmo índice), a IA recalcula o estado da criatura **no próprio sinal**, sem esperar o tick de 10 Hz. O Scan lê o estado e os traços **no fim do quadro**, então a carta sempre recebe estado e traços do mesmo instante.
15. **Normal**: qualquer outro caso.
16. **Ferida vence auge**: uma criatura ferida nunca entra em auge.

**Ciclo de vida**

17. **Renascimento** (`fluxo-de-cenas.md`, regra 10): ao carregar a região, cada criatura nasce no ponto de origem, com estado novo (20% ferida; senão auge ou normal pelo momento atual), medidor 0, habituação zerada e sem fúria.
18. **Criaturas não são derrotadas** no mundo: nada do explorador as fere, e os perigos só as deixam feridas.
19. **Arquétipos de comportamento**: 3 temperamentos × 2 locomoções (chão, voo). Voadores pairam a 1,6 m, fogem para o alto e ignoram água e lava (como na luta). Tudo o que muda por espécie é **dado**: temperamento, locomoção, habilidades, tabela de reações, afinidades, visão e audição, pontos de interesse.

### States and Transitions

| Comportamento | Entra quando | Sai quando |
|---|---|---|
| Rotina | Nada acima se aplica | Qualquer camada acima |
| Dormindo | Período atual é o oposto ao favorito **e** está em Rotina (condição contínua, A5) | Período deixa de ser o oposto; estímulo ≥ 0,6; medidor ≥ 40; impacto_direto (medidor 60, A5) |
| Investigando | Desconfiada, ou estímulo 0,3–0,6 | Fim da investigação (4 s / 10 s); Alerta; estímulo ≥ 0,6 |
| Reagindo | Estímulo ≥ 0,6 | Fim da habilidade (anúncio + execução). Estímulos recebidos aqui são descartados, mas contam para a habituação (A5) |
| Alerta — fuga / ataque / seguir | Medidor = 100 | Medidor < 100 (Percepção) |
| Fora de cena (Arisca) | Arisca em fuga passa de 30 m (A5) | 60 s depois: volta ao ponto de origem, em Rotina |

| Estado | Entra quando | Sai quando |
|---|---|---|
| Ferida | Nasce ferida (20%); perigo natural | Região recarregada |
| Auge | Índice 2, sem ferida (R8) | Índice cai; ficar ferida |
| Normal | Nenhum dos dois | — |

| Modificador de comportamento | Entra quando | Sai quando |
|---|---|---|
| Enfurecida (não muda o estado da carta, R8) | Reagiu com habilidade a 2 estímulos em 30 s | 60 s depois; região recarregada |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Tempo e clima | → IA | período, clima, índice de momento favorável, viradas de período (o estado é recalculado no próprio sinal, R11) |
| Atributos e estado | ↔ IA | atributos base da espécie; a IA define o estado no mundo (ferida / normal / auge) |
| Dados de cartas e catálogo | → IA | dados da espécie: temperamento, locomoção, afinidades (≥ 1 período e 1 clima favoritos, R8), tabela de reações |
| Habilidades inatas | → IA | as habilidades da espécie (usos de combate, terreno, movimento), recargas |
| Percepção e furtividade | → IA | Calma / Desconfiada / Alerta / Procurando, direção percebida, última posição vista; IA → Percepção: dormindo, auge (para os modificadores de visão e audição, A3) |
| Provocação e estímulos | → IA | estímulos (tipo, intensidade percebida, elemento, origem); IA → Provocação: estímulo descartado em "Reagindo" ainda conta para a habituação (A5) |
| Movimento do explorador | IA → Movimento | dano ao Fôlego (leve / médio / pesado, × 1,2 no auge); o Movimento aplica 1,0 s sem novo golpe (A5) |
| Travessia e bloqueios | IA → Travessia | o uso de terreno das habilidades age sobre bloqueios e abre caminhos (R13) |
| Scan por observação | IA → Scan | anúncio de habilidade (qual habilidade, momento), estado atual da criatura (lido no fim do quadro, R11); saída de cena da Arisca (A5) |
| Fluxo de cenas | → IA | carregar região (renascer), descarregar |
| Cenário | → IA | pontos de origem e de interesse, perigos naturais, navegação |
| Câmera | IA → Câmera | lista de criaturas visíveis, candidatas à trava no mundo (a Câmera usa, A1) |

## Formulas

The **intervalo_poder_espontaneo** formula is defined as:

`intervalo = aleatorio(min_espontaneo, max_espontaneo) × f_ritmo`, com `f_ritmo = 0,5 se enfurecida; senão 0,7 se auge; senão 1` (R8)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| min_espontaneo | float (s) | 10–60 | data file (espécie) | menor intervalo (padrão 20; protótipo) |
| max_espontaneo | float (s) | 20–120 | data file (espécie) | maior intervalo (padrão 35; protótipo) |
| f_ritmo_auge | float | 0,5–1 | data file | 0,7 |
| f_ritmo_furia | float | 0,3–0,8 | data file | 0,5 (R8) |

**Output Range:** 20–35 s em rotina (14–24,5 s no auge; 10–17,5 s enfurecida); o primeiro uso após nascer vem em 12–20 s. Valores do protótipo (`prototypes/scan-observacao-concept/REPORT.md`): 45–90 s pareceu espera. Provocar encurta muito esse tempo (regra 7), e é essa a ferramenta principal.
**Example:** uma criatura de 2 habilidades em rotina mostra as duas sozinha em ~40–70 s; com provocação, em ~20 s.

---

The **recarga_poder_criatura** formula is defined as:

`recarga = recarga_base × max(0,4; 1 − mente × 0,004) × (0,8 se auge, senão 1)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| recarga_base | float (s) | 6–12 | data file (habilidade) | a mesma de `poderes-assinatura.md` |
| mente | float | 0–100 | calculated | Mente da espécie no estado atual |

**Output Range:** 2,4–12 s; típico 4–8 s.
**Example:** habilidade de 9 s, Mente 63, no auge → 9 × 0,748 × 0,8 ≈ 5,4 s.

---

The **dano_ataque_criatura** formula is defined as:

`dano = classe × (1,2 se auge, senão 1)`, com `classe` = 15 (leve), 30 (médio: habilidade de custo 0–2), 50 (pesado: habilidade de custo 3–5)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| classe | int | 15 / 30 / 50 | data file | dano por classe (`movimento-do-explorador.md`) |
| fator_ataque_auge | float | 1–1,5 | data file | 1,2 (a IA é a dona; A3) |

**Output Range:** 15 a 60 de Fôlego. Dois golpes pesados no auge (120) derrotam; três leves (45) não. Entre dois golpes há sempre pelo menos 1,0 s (A5, regra do Movimento).
**Example:** criatura Territorial no auge acerta uma habilidade de custo 4 → 60.

---

The **estado_mundo** rule is defined as:

`estado = ferida se ferida; senão auge se indice_momento = 2; senão normal` (R8)

A fúria é calculada à parte e **não entra no estado**: `enfurecida = (reações com poder nos últimos 30 s ≥ 2)`, com duração de 60 s; ela só muda o ritmo (`f_ritmo`) e o atraso de reação.

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| indice_momento | int | 0–2 | calculated (`tempo-e-clima.md`, registro `indice_momento`) | período e clima favoritos |
| chance_ferida_nascer | float | 0–0,5 | data file | 0,2 |
| reacoes_para_furia | int | 1–4 | data file | 2 |
| janela_furia | float (s) | 15–60 | data file | 30 |
| duracao_furia | float (s) | 30–120 | data file | 60 |
| atraso_reacao / atraso_reacao_furia | float (s) | 0,1–0,5 | data file | 0,5 / 0,25 (R8: enfurecida reage mais rápido) |
| fator_ferida / fator_auge | float | 0,7 / 1,1 | data file | multiplicadores de atributos (os mesmos da carta em `dados-de-cartas.md`; auge fixo em 1,1, A3) |

**Output Range:** um dos 3 estados; e, à parte, enfurecida sim/não.
**Example:** criatura noturna e de chuva, de noite sem chuva (índice 1), acertada por duas pedras em 20 s que a fazem reagir → **enfurecida** por 60 s: usa uma habilidade sozinha a cada 10–17,5 s e reage em até 0,25 s, mas continua **normal**. A carta só sai no auge se o jogador esperar a chuva à noite (índice 2). Com a habituação, a 3ª pedra não faria reagir (`provocacao-e-estimulos.md`): o jogador precisa variar (pedra + chave) ou aceitar 2 reações.

> **Lente de sistemas (lean, Section D):** limites conferidos. Índices 0 e 1 nunca dão auge: só o momento dá (R8). Como toda espécie tem ao menos 1 período e 1 clima favoritos, o índice 2 é sempre alcançável. A fúria exige 2 reações em 30 s, que com a habituação exige variar o estímulo ou acertar a criatura duas vezes (a 2ª pedra ainda reage, 0,7). Laço: provocar → enfurecida → mais rápida e mais perigosa, sem carta melhor — intencional (provocar acelera o scan, não compra qualidade). Dano máximo 60 por golpe: o explorador com Fôlego cheio sempre aguenta 1 golpe pesado no auge.

## Edge Cases

- **If uma criatura estiver dormindo e no momento perfeito**: impossível. O índice 2 exige o período favorito, e ela só dorme no oposto; durante o sono o índice é no máximo 1 (clima favorito), então ela nunca está no auge dormindo.
- **If uma criatura for acordada por um impacto_direto**: o medidor vai a 60 (Desconfiada, A5) e ela vira para a origem; a reação com habilidade só acontece depois de levantar (2 s).
- **If o período de sono começar com a criatura investigando ou em Alerta**: ela termina o que faz e adormece quando voltar à Rotina (condição contínua, A5).
- **If uma criatura Arisca for encurralada** (sem rota de fuga a mais de 5 m): ataca com golpe leve até abrir rota.
- **If uma Arisca sair de cena durante um scan** (A5): a leitura é interrompida e o progresso se perde; ela volta ao ponto de origem 60 s depois.
- **If uma criatura Territorial perseguir o explorador até um Portal**: ele pode entrar; a região é descarregada e a criatura renasce (`fluxo-de-cenas.md`).
- **If várias criaturas acertarem o explorador ao mesmo tempo** (A5): só o primeiro golpe causa dano; os outros que chegam em até 1,0 s não causam nada.
- **If uma criatura cair na lava ao fugir**: fica ferida (perigo natural) e continua fugindo.
- **If a tabela de reações não tiver o elemento do estímulo**: usa a reação padrão (habilidade inata 1).
- **If a criatura estiver enfurecida e o índice subir para 2**: entra no auge pelo momento e continua enfurecida até os 60 s acabarem; o ritmo é o da fúria (× 0,5), o estado é auge.
- **If o período virar no mesmo quadro em que o scan termina** (R11): o Tempo e clima emite o sinal, a IA recalcula o estado no próprio sinal e o Scan lê estado e traços no fim do quadro; a carta recebe o estado novo.
- **If a habilidade de uma criatura acender o capim onde o explorador está escondido** (R13): o capim em chamas tira 10 de Fôlego por segundo de quem está dentro (Movimento) e deixa de esconder (Percepção); o capim queimado volta quando a região é recarregada.
- **If uma criatura usar uma habilidade perto de outra**: a outra não reage, porque habilidades de criaturas não são estímulos no MVP (A5).
- **If o explorador for derrotado**: as criaturas voltam à rotina; a região é recarregada no retorno.
- **If houver mais de 12 criaturas ativas** (limite de desempenho): as mais distantes do explorador (> 60 m) ficam em rotina simplificada (sem decisões a 10 Hz, só deslocamento) até ele se aproximar.
- **If um voador estiver em Alerta Arisco sobre água funda**: foge pelo ar; não há perseguição possível (o jogador espera ou provoca de novo depois).

## Dependencies

Referência: coluna **Depends On** do `systems-index.md` (A1). "Depende de" = não funciona sem; "usa" = lê dados de forma opcional.

- **Depende de**: Tempo e clima (dura), Atributos e estado (dura), Habilidades inatas (dura), Percepção e furtividade (dura), Provocação e estímulos (dura).
- **Usa**: Dados de cartas e catálogo (dados da espécie, A1), Movimento do explorador (aplica o dano ao Fôlego), Travessia e bloqueios (o uso de terreno das habilidades abre caminhos, R13), Fluxo de cenas (renascer) e o cenário (pontos, perigos, navegação).
- **Dependem deste**: Scan por observação (dura).
- **Usam este**: Câmera em 3ª pessoa (lista de candidatas à trava, A1), Onboarding (VS), Bestiário (indireto).
- **Bidirecionalidade**: `tempo-e-clima.md`, `atributos-e-estado.md`, `poderes-assinatura.md`, `percepcao-e-furtividade.md`, `provocacao-e-estimulos.md`, `movimento-do-explorador.md`, `fluxo-de-cenas.md`, `scan-por-observacao.md`, `dados-de-cartas.md` e `camera-terceira-pessoa.md` citam a IA de criatura.

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- **Anúncio de habilidade** (0,6 s): pose da espécie + brilho na cor do elemento + som de "carga" — o mesmo padrão em todas as espécies, para o jogador aprender a ler.
- **Estado visível**: ferida (manca, marcas, cor mais apagada); auge (aura na cor do elemento, olhos brilhando, postura alta). O jogador precisa ver o estado **antes** de escanear.
- **Temperamento legível**: Arisca (orelhas/cabeça alertas, recua), Territorial (postura de ameaça, rugido), Curiosa (inclina a cabeça, segue).
- **Dormindo**: pose de descanso e som de respiração.

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:ia-de-criatura` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- O jogador deve conseguir **prever** a criatura depois de vê-la uma ou duas vezes: temperamento, horário, reação ao fogo. É isso que transforma o scan em leitura, não em sorte.
- A criatura no auge deve **parecer** perigosa: aproximar-se dela é uma decisão.
- A reação a uma provocação acontece em até 0,5 s (0,25 s enfurecida, R8) (`provocacao-e-estimulos.md`) e o anúncio dura sempre 0,6 s.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções R8, R11, R13, A1, A3 e A5 aplicadas aqui |
| `design/gdd/tempo-e-clima.md` | Índice de momento favorável; afinidades (≥ 1 período e 1 clima favoritos); viradas e ordem do quadro (R11) |
| `design/gdd/atributos-e-estado.md` | Estado no mundo; fator auge 1,1 |
| `design/gdd/dados-de-cartas.md` | `fator_estado` ferida 0,7 / auge 1,1 (o scan copia o estado); afinidades obrigatórias (R8) |
| `design/gdd/poderes-assinatura.md` | Habilidades da espécie, recarga, usos |
| `design/gdd/percepcao-e-furtividade.md` | Estados de alerta; modificadores de visão (auge × 1,25) e audição (sono × 0,5); impacto direto acorda com 60; chamado de alerta |
| `design/gdd/provocacao-e-estimulos.md` | Faixas notar / investigar / reagir; habituação; nada do explorador fere |
| `design/gdd/movimento-do-explorador.md` | Classes de dano 15 / 30 / 50; × 1,2 no auge; 1,0 s sem novo golpe (A5) |
| `design/gdd/scan-por-observacao.md` | Habilidade vista a partir do anúncio; leitura do estado no fim do quadro (R11) |
| `design/gdd/travessia-e-bloqueios.md` | Habilidades de criaturas abrem caminhos (regra 12, R13) |
| `design/gdd/camera-terceira-pessoa.md` | Lista de criaturas candidatas à trava |
| `design/gdd/fluxo-de-cenas.md` | Renascimento; fuga para o Portal |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. Os critérios 1–10 e 14–19 pedem teste automatizado; 11–13 pedem playtest.

1. **GIVEN** uma criatura em rotina sem estímulos, **WHEN** 35 s passam, **THEN** ela usou pelo menos 1 habilidade com anúncio de 0,6 s.
2. **GIVEN** uma criatura acordada, **WHEN** recebe um estímulo de 0,7, **THEN** usa a habilidade da tabela de reações em até 0,5 s (mais o anúncio).
3. **GIVEN** uma criatura de Maré com "elemento: brasa → encharcar" na tabela, **WHEN** a chave Queimar a atinge com 0,7, **THEN** ela usa a habilidade de encharcar.
4. **GIVEN** uma criatura Arisca, Territorial e Curiosa, cada uma em Alerta, **WHEN** o explorador está a 6 m, **THEN** a Arisca foge, a Territorial ataca e a Curiosa mantém 8–10 m sem atacar.
5. **GIVEN** uma criatura Curiosa em Alerta, **WHEN** o explorador chega a 2,5 m, **THEN** ela ataca com golpe leve (15).
6. **GIVEN** uma Territorial no auge, **WHEN** acerta uma habilidade de custo 4, **THEN** o explorador perde 60 de Fôlego.
7. **GIVEN** uma criatura com período noite e clima chuva favoritos, **WHEN** é noite com chuva, **THEN** está no auge (atributos × 1,1); à noite sem chuva, está normal, **mesmo enfurecida** (R8).
8. **GIVEN** a mesma criatura à noite sem chuva, **WHEN** reage com habilidade a 2 estímulos em 30 s, **THEN** fica enfurecida por 60 s: o estado continua normal, o intervalo da habilidade espontânea fica em 10–17,5 s (× 0,5) e a reação a um estímulo ≥ 0,6 vem em até 0,25 s (R8).
9. **GIVEN** 1000 renascimentos (semente fixa), **WHEN** contados, **THEN** 18–22% nasceram feridas, e nenhuma ferida estava no auge.
10. **GIVEN** uma criatura noturna em Rotina, **WHEN** o período vira para dia, **THEN** ela dorme (não usa habilidades); um impacto_direto a acorda com o medidor em 60 (Desconfiada, A5).
11. **GIVEN** 10 jogadores de playtest, **WHEN** observam uma criatura usar uma habilidade, **THEN** pelo menos 8 identificam qual habilidade foi (o anúncio é legível).
12. **GIVEN** uma criatura no auge e uma ferida da mesma espécie, **WHEN** o jogador as vê a 15 m, **THEN** sabe dizer qual é qual sem HUD.
13. **(interação) GIVEN** uma criatura que usa uma habilidade com anúncio, **WHEN** o explorador a está escaneando, **THEN** o Scan recebe o evento "habilidade anunciada" com o identificador da habilidade.
14. **(interação, R11) GIVEN** uma criatura com período favorito noite e clima chuva, chovendo ao entardecer, **WHEN** o período vira para noite no mesmo quadro em que o scan termina, **THEN** o estado vira auge no próprio sinal (antes do tick de 10 Hz) e a carta sai no auge.
15. **(A5) GIVEN** uma criatura diurna investigando quando o período vira para noite, **WHEN** a investigação termina e ela volta à Rotina, **THEN** adormece sem precisar de novo evento de virada.
16. **(A5) GIVEN** uma Arisca em fuga sendo escaneada, **WHEN** passa de 30 m, **THEN** é removida do mundo, o progresso do scan dela vai a 0 e, 60 s depois, ela reaparece no ponto de origem.
17. **(A5) GIVEN** uma criatura em "Reagindo", **WHEN** recebe um impacto_direto, **THEN** não começa outra reação, e o próximo impacto_direto em até 20 s é percebido com 0,49 (o descartado contou para a habituação).
18. **(R13) GIVEN** uma criatura de fogo perto de capim alto, **WHEN** usa a habilidade no mundo, **THEN** o uso de terreno se aplica (o capim pega fogo) como na luta.
19. **(A5) GIVEN** duas criaturas a 5 m uma da outra, **WHEN** uma usa uma habilidade, **THEN** a outra não recebe estímulo nem reage.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| Temperamento, afinidades (≥ 1 período e 1 clima favoritos, R8) e tabela de reações das 3 espécies do MVP | Design de conteúdo | Antes do MVP |
| ~~Intervalo espontâneo~~ — resolvido pelo protótipo: 20–35 s | — | — |
| Brigas visíveis entre criaturas (fonte de ferida) | William | Vertical Slice |
| A "rotina simplificada" acima de 12 criaturas é perceptível? | Perf / playtest | Vertical Slice |
| ~~Velocidade em Alerta e investigando?~~ **Decidido pelo Claude, 2026-12-12**: 5,0 m/s em Alerta (fugir, perseguir, seguir), entre o andar (3,5) e o correr (6,0) do explorador: correndo ele escapa, andando não; Desconfiada anda a 1,2 m/s até a direção percebida | — | — |
| ~~Como a Territorial ataca com habilidade?~~ **Decidido pelo Claude, 2026-12-12**: com o explorador a até 8 m e uma habilidade pronta, ela a usa mirando onde ele está; no fim do anúncio (0,6 s) acerta se ele ainda estiver no raio do efeito + 0,8 m (médio 30 / pesado 50 pelo custo). Mais perto que o alcance do corpo (1,6 m × escala), golpe leve a cada 1,5 s | — | — |
| ~~Curiosa provocada em Alerta?~~ **Decidido pelo Claude, 2026-12-12**: um impacto_direto numa Curiosa em Alerta a faz atacar (golpe leve) até sair do Alerta; em Alerta os estímulos só contam para a habituação | — | — |
| ~~Sono por período (regra 4)~~ **Ligado em 2026-12-12** (pedido do William): `RegrasCriatura.periodo_de_sono`, camada Dormindo do cérebro, `limiar_acordar` 0,6, `tempo_levantar` 2 s e `vigilia_apos_acordar` 20 s (em `AjustesCriatura`); pose achatada com respiração e "Z z z" no próprio nó Modelo, sem clipe por espécie. Arisca encurralada e habilidade de movimento na fuga ainda não entraram | Programação | Vertical Slice |
