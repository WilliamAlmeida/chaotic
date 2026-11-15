# IA de criatura no mundo

> **Status**: Designed (aguardando `/design-review`)
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (estados ferida / normal / auge); Kit Multiuso (a criatura usa os poderes no mundo); O Lugar Luta Junto
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

As criaturas selvagens de Teralume vivem uma rotina (ativas nos seus períodos favoritos, dormindo no
oposto), usam seus poderes de forma **legível**, reagem às provocações e, quando notam o explorador,
agem conforme o **temperamento** da espécie: a **Arisca** foge, a **Territorial** ataca e a **Curiosa**
segue de longe. Cada criatura está **ferida**, **normal** ou **no auge**, e é esse estado que o scan grava
na carta.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Tempo e clima do mundo, Atributos e estado da criatura, Poderes-assinatura, Percepção e furtividade, Provocação e estímulos`

## Overview

Este é o sistema que dá vida ao mundo e que torna o scan possível: o jogador precisa **ver** cada
criatura usar seus poderes, e a IA garante que ela os use de forma clara (com um anúncio antes do
efeito), por conta própria de tempos em tempos e, principalmente, quando provocada. Ela também decide o
**estado** da criatura (o que o scan captura): o auge vem do momento certo (período e clima favoritos)
ou de uma criatura provocada demais; a ferida vem de brigas fora de cena e de perigos naturais, nunca
do explorador. Para manter o custo baixo, o comportamento é montado a partir de **3 temperamentos** e de
dados por espécie (poderes, afinidades, valores), não de uma IA escrita para cada espécie.

## Detailed Design

### Core Rules

**Camadas de comportamento** (a de maior prioridade que se aplica vence; decisões a 10 Hz)

1. **Dormindo** → 2. **Alerta** (temperamento) → 3. **Reagir** a um estímulo forte → 4. **Investigar** (Desconfiada ou estímulo médio) → 5. **Rotina**.

**Rotina**

2. **Pontos de interesse.** Cada criatura nasce num **ponto de origem** da região e circula entre 2 a 4 pontos de interesse próximos (comer, beber, descansar), com pausas.
3. **Uso espontâneo de poder.** Na rotina, a criatura usa um poder de tempos em tempos (Formulas), quase sempre o uso de **terreno** (ex.: acender a própria toca, quebrar uma rocha para comer o que está dentro). Isso garante que o scan é possível sem provocar, só mais lento.
4. **Sono** (decisão de 2026-11-15). Uma espécie com **período favorito** fica **ativa** nele e **dorme** no período **oposto** (noite ↔ dia; amanhecer ↔ entardecer). Espécies sem período favorito não dormem. Dormindo: não usa poderes, visão desligada, audição × 0,5 (`percepcao-e-furtividade.md`); um estímulo de intensidade percebida ≥ 0,6 ou o medidor de alerta chegando a 40 a acorda (2 s para levantar, entra Desconfiada).

**Legibilidade dos poderes** (crítico para o scan)

5. **Anúncio.** Todo uso de poder por uma criatura selvagem tem um **anúncio** de **0,6 s** antes do efeito (pose e brilho na cor do elemento), igual em todas as espécies. O Scan conta um poder como "visto" a partir do anúncio (regra do GDD de Scan).
6. **Um poder por vez.** A criatura não encadeia poderes: entre dois usos há pelo menos a recarga do poder (Formulas).

**Estímulos** (`provocacao-e-estimulos.md`)

7. **Faixas.** Para cada estímulo recebido:
   - **< 0,3 — notar**: vira a cabeça para o ponto por 1,5 s;
   - **0,3 a 0,6 — investigar**: vai até o ponto (ou até 3 m dele) e observa por 4 s;
   - **≥ 0,6 — reagir**: usa um poder, escolhido pela **tabela de reações** da espécie.
8. **Tabela de reações** (dado por espécie): o poder usado em **reagir** depende do estímulo:
   - **elemento** com um elemento listado na tabela (ex.: uma criatura de Maré contra fogo → seu poder de encharcar);
   - **impacto_direto** → o poder de **defesa** da espécie (por padrão a assinatura 1), mirado na **origem** do arremesso;
   - qualquer outro → a assinatura 1.
   Espécies com 2 assinaturas podem usar a 2ª em reações específicas da tabela.

**Percepção** (`percepcao-e-furtividade.md`)

9. **Desconfiada**: para a rotina, vira para a direção percebida e anda devagar até ela (investiga); procurando, vai à última posição vista e examina por 10 s.
10. **Alerta**: age conforme o **temperamento** da espécie (decisão de 2026-11-15):
    - **Arisca**: foge para longe do explorador; se tiver poder de movimento (investir, saltar alto), usa-o na fuga (um poder visível para o scan). Passando de 30 m, some e volta ao ponto de origem depois de 60 s.
    - **Territorial**: ataca o explorador (regra 12) até ele passar de 30 m ou ficar 4 s fora de vista; depois volta a Desconfiada.
    - **Curiosa**: segue o explorador a 8–10 m e observa; ataca só se ele chegar a menos de **3 m** (encurralada) ou se receber um impacto_direto, e então com golpe leve.
11. **Ferida muda o temperamento**: uma criatura ferida age como **Arisca** em Alerta, qualquer que seja a espécie.

**Ataques ao explorador**

12. **Classes de golpe** (`movimento-do-explorador.md`): **leve** (15 de Fôlego) = golpe corpo a corpo da criatura; **médio** (30) = poder de custo 0–2; **pesado** (50) = poder de custo 3–5. No **auge**, × 1,2. Uma criatura Territorial golpeia no máximo a cada 1,5 s; poderes seguem a recarga (Formulas). Os poderes atacam com o **uso de combate** (é a criatura, não o explorador).

**Estados** (`atributos-e-estado.md`, pilar *Momento Capturado*)

13. **Ferida** (decisão de 2026-11-15):
    - ao renascer, cada criatura tem **20%** de chance de nascer ferida (brigou fora de cena);
    - perigos naturais a ferem: cair na lava, cair de mais de 5 m, ser atingida por uma armadilha que **a natureza** dispara (rocha que cai sozinha). Uma armadilha disparada pelo explorador **não** fere (`provocacao-e-estimulos.md`, regra 14);
    - dura até a região ser recarregada; atributos × **0,7**, velocidade × 0,8.
14. **Auge** (decisão de 2026-11-15): uma criatura **não ferida** está no auge quando:
    - o **índice de momento favorável** é **2** (período **e** clima favoritos; `tempo-e-clima.md`) — dura enquanto o índice for 2; **ou**
    - o índice é **1** e ela está **enfurecida**: reagiu com poder a **2 estímulos em 30 s** — dura **60 s**.
    No auge: atributos × **1,1**, ataques × 1,2, recarga dos poderes × 0,8 e taxa de visão × 1,25 (mais perigosa e mais atenta).
15. **Normal**: qualquer outro caso.
16. **Ferida vence auge**: uma criatura ferida nunca entra em auge.

**Ciclo de vida**

17. **Renascimento** (`fluxo-de-cenas.md`, regra 10): ao carregar a região, cada criatura nasce no ponto de origem, com estado novo (20% ferida; senão auge ou normal pelo momento atual), medidor 0 e habituação zerada.
18. **Criaturas não são derrotadas** no mundo: nada do explorador as fere, e os perigos só as deixam feridas.
19. **Arquétipos de comportamento**: 3 temperamentos × 2 locomoções (chão, voo). Voadores pairam a 1,6 m, fogem para o alto e ignoram água e lava (como na luta). Tudo o que muda por espécie é **dado**: temperamento, locomoção, poderes, tabela de reações, afinidades, visão e audição, pontos de interesse.

### States and Transitions

| Comportamento | Entra quando | Sai quando |
|---|---|---|
| Rotina | Nada acima se aplica | Qualquer camada acima |
| Dormindo | Período oposto ao favorito começa (estando em Rotina) | Período deixa de ser o oposto; estímulo ≥ 0,6; medidor ≥ 40 |
| Investigando | Desconfiada, ou estímulo 0,3–0,6 | Fim da investigação (4 s / 10 s); Alerta; estímulo ≥ 0,6 |
| Reagindo | Estímulo ≥ 0,6 | Fim do poder (anúncio + execução) |
| Alerta — fuga / ataque / seguir | Medidor = 100 | Medidor < 100 (Percepção) |

| Estado | Entra quando | Sai quando |
|---|---|---|
| Ferida | Nasce ferida (20%); perigo natural | Região recarregada |
| Auge | Índice 2; ou índice 1 + enfurecida | Índice cai; 60 s da fúria acabam; ficar ferida |
| Normal | Nenhum dos dois | — |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Tempo e clima | → IA | período, clima, índice de momento favorável, viradas de período |
| Atributos e estado | ↔ IA | atributos base da espécie; a IA define o estado no mundo (ferida / normal / auge) |
| Poderes-assinatura | → IA | os poderes da espécie (usos de combate, terreno, movimento), recargas |
| Percepção e furtividade | → IA | Calma / Desconfiada / Alerta / Procurando, direção percebida, última posição vista; IA → Percepção: dormindo |
| Provocação e estímulos | → IA | estímulos (tipo, intensidade percebida, elemento, origem) |
| Movimento do explorador | IA → Movimento | dano ao Fôlego (leve / médio / pesado, × 1,2 no auge) |
| Scan por observação | IA → Scan | anúncio de poder (qual poder, momento), estado atual da criatura |
| Fluxo de cenas | → IA | carregar região (renascer), descarregar |
| Cenário | → IA | pontos de origem e de interesse, perigos naturais, navegação |
| Câmera | IA → Câmera | lista de criaturas visíveis (trava no mundo) |

## Formulas

The **intervalo_poder_espontaneo** formula is defined as:

`intervalo = aleatorio(min_espontaneo, max_espontaneo) × (0,7 se auge, senão 1)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| min_espontaneo | float (s) | 10–60 | data file (espécie) | menor intervalo (padrão 20; protótipo) |
| max_espontaneo | float (s) | 20–120 | data file (espécie) | maior intervalo (padrão 35; protótipo) |

**Output Range:** 20–35 s em rotina (14–24,5 s no auge); o primeiro uso após nascer vem em 12–20 s. Valores do protótipo (`prototypes/scan-observacao-concept/REPORT.md`): 45–90 s pareceu espera. Provocar encurta muito esse tempo (regra 7), e é essa a ferramenta principal.
**Example:** uma criatura de 2 poderes em rotina mostra os dois sozinha em ~40–70 s; com provocação, em ~20 s.

---

The **recarga_poder_criatura** formula is defined as:

`recarga = recarga_base × max(0,4; 1 − mente × 0,004) × (0,8 se auge, senão 1)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| recarga_base | float (s) | 6–12 | data file (poder) | a mesma de `poderes-assinatura.md` |
| mente | float | 0–100 | calculated | Mente da espécie no estado atual |

**Output Range:** 2,4–12 s; típico 4–8 s.
**Example:** poder de 9 s, Mente 63, no auge → 9 × 0,748 × 0,8 ≈ 5,4 s.

---

The **dano_ataque_criatura** formula is defined as:

`dano = classe × (1,2 se auge, senão 1)`, com `classe` = 15 (leve), 30 (médio: poder de custo 0–2), 50 (pesado: poder de custo 3–5)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| classe | int | 15 / 30 / 50 | data file | dano por classe (`movimento-do-explorador.md`) |

**Output Range:** 15 a 60 de Fôlego. Dois golpes pesados no auge (120) derrotam; três leves (45) não.
**Example:** criatura Territorial no auge acerta um poder de custo 4 → 60.

---

The **estado_mundo** rule is defined as:

`estado = ferida se ferida; senão auge se (indice_momento = 2) ou (indice_momento = 1 e enfurecida); senão normal`, com `enfurecida = (reações com poder nos últimos 30 s ≥ 2)` e duração da fúria de 60 s

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| indice_momento | int | 0–2 | calculated (`tempo-e-clima.md`, registro `indice_momento`) | período e clima favoritos |
| chance_ferida_nascer | float | 0–0,5 | data file | 0,2 |
| reacoes_para_furia | int | 1–4 | data file | 2 |
| janela_furia | float (s) | 15–60 | data file | 30 |
| duracao_furia | float (s) | 30–120 | data file | 60 |
| fator_ferida / fator_auge | float | 0,7 / 1,1 | data file | multiplicadores de atributos (os mesmos da carta em `dados-de-cartas.md`) |

**Output Range:** um dos 3 estados.
**Example:** criatura noturna e de chuva, de noite sem chuva (índice 1), acertada por duas pedras em 20 s que a fazem reagir → enfurecida → auge por 60 s. Com a habituação, a 3ª pedra não faria reagir (`provocacao-e-estimulos.md`): o jogador precisa variar (pedra + eco) ou aceitar 2 reações.

> **Lente de sistemas (lean, Section D):** limites conferidos. Índice 0 nunca dá auge (só com momento). A fúria exige 2 reações em 30 s, que com a habituação exige variar o estímulo ou acertar a criatura duas vezes (a 2ª pedra ainda reage, 0,7). Laço: provocar → auge → mais perigosa — intencional (risco e recompensa). Dano máximo 60 por golpe: o explorador com Fôlego cheio sempre aguenta 1 golpe pesado no auge.

## Edge Cases

- **If uma criatura estiver dormindo e no momento perfeito** (índice 2 no período oposto ao favorito é impossível: período favorito ≠ oposto). Se o **clima** favorito vier durante o sono, ela continua dormindo; o auge (índice 1 + clima) só vale acordada.
- **If uma criatura for acordada por um impacto_direto**: acorda Desconfiada (60) e vira para a origem; a reação com poder só acontece depois de levantar (2 s).
- **If uma criatura Arisca for encurralada** (sem rota de fuga a mais de 5 m): ataca com golpe leve até abrir rota.
- **If uma criatura Territorial perseguir o explorador até um Nó**: ele pode entrar; a região é descarregada e a criatura renasce (`fluxo-de-cenas.md`).
- **If uma criatura cair na lava ao fugir**: fica ferida (perigo natural) e continua fugindo.
- **If a tabela de reações não tiver o elemento do estímulo**: usa a reação padrão (assinatura 1).
- **If a criatura ficar enfurecida e o índice subir para 2**: continua no auge (agora pelo momento); a fúria só importa se o índice cair para 1.
- **If o explorador for derrotado**: as criaturas voltam à rotina; a região é recarregada no retorno.
- **If houver mais de 12 criaturas ativas** (limite de desempenho): as mais distantes do explorador (> 60 m) ficam em rotina simplificada (sem decisões a 10 Hz, só deslocamento) até ele se aproximar.
- **If um voador estiver em Alerta Arisco sobre água funda**: foge pelo ar; não há perseguição possível (o jogador espera ou provoca de novo depois).

## Dependencies

- **Depende de**: Tempo e clima (dura), Atributos e estado (dura), Poderes-assinatura (dura), Percepção e furtividade (dura), Provocação e estímulos (dura).
- **Dependem deste**: Scan por observação (dura), Onboarding (VS), Ecodex (indireto).
- **Recebe**: Fluxo de cenas (renascer), cenário (pontos, perigos, navegação).
- **Bidirecionalidade**: `tempo-e-clima.md`, `atributos-e-estado.md`, `poderes-assinatura.md`, `percepcao-e-furtividade.md`, `provocacao-e-estimulos.md`, `movimento-do-explorador.md` e `fluxo-de-cenas.md` já citam a IA de criatura.

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- **Anúncio de poder** (0,6 s): pose da espécie + brilho na cor do elemento + som de "carga" — o mesmo padrão em todas as espécies, para o jogador aprender a ler.
- **Estado visível**: ferida (manca, marcas, cor mais apagada); auge (aura na cor do elemento, olhos brilhando, postura alta). O jogador precisa ver o estado **antes** de escanear.
- **Temperamento legível**: Arisca (orelhas/cabeça alertas, recua), Territorial (postura de ameaça, rugido), Curiosa (inclina a cabeça, segue).
- **Dormindo**: pose de descanso e som de respiração.

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:ia-de-criatura` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- O jogador deve conseguir **prever** a criatura depois de vê-la uma ou duas vezes: temperamento, horário, reação ao fogo. É isso que transforma o scan em leitura, não em sorte.
- A criatura no auge deve **parecer** perigosa: aproximar-se dela é uma decisão.
- A reação a uma provocação acontece em até 0,5 s (`provocacao-e-estimulos.md`) e o anúncio dura sempre 0,6 s.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/tempo-e-clima.md` | Índice de momento favorável; afinidades; viradas |
| `design/gdd/atributos-e-estado.md` | Estado no mundo; fator auge 1,1 |
| `design/gdd/dados-de-cartas.md` | `fator_estado` ferida 0,7 / auge 1,1 (o scan copia o estado) |
| `design/gdd/poderes-assinatura.md` | Poderes da espécie, recarga, usos |
| `design/gdd/percepcao-e-furtividade.md` | Estados de alerta; sono reduz sentidos; chamado de alerta |
| `design/gdd/provocacao-e-estimulos.md` | Faixas notar / investigar / reagir; habituação; nada do explorador fere |
| `design/gdd/movimento-do-explorador.md` | Classes de dano 15 / 30 / 50; × 1,2 no auge |
| `design/gdd/fluxo-de-cenas.md` | Renascimento; fuga para o Nó |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. Os critérios 1–10 pedem teste automatizado; 11–13 pedem playtest.

1. **GIVEN** uma criatura em rotina sem estímulos, **WHEN** 35 s passam, **THEN** ela usou pelo menos 1 poder com anúncio de 0,6 s.
2. **GIVEN** uma criatura acordada, **WHEN** recebe um estímulo de 0,7, **THEN** usa o poder da tabela de reações em até 0,5 s (mais o anúncio).
3. **GIVEN** uma criatura de Maré com "elemento: brasa → encharcar" na tabela, **WHEN** um eco de fogo a atinge com 0,7, **THEN** ela usa o poder de encharcar.
4. **GIVEN** uma criatura Arisca, Territorial e Curiosa, cada uma em Alerta, **WHEN** o explorador está a 6 m, **THEN** a Arisca foge, a Territorial ataca e a Curiosa mantém 8–10 m sem atacar.
5. **GIVEN** uma criatura Curiosa em Alerta, **WHEN** o explorador chega a 2,5 m, **THEN** ela ataca com golpe leve (15).
6. **GIVEN** uma Territorial no auge, **WHEN** acerta um poder de custo 4, **THEN** o explorador perde 60 de Fôlego.
7. **GIVEN** uma criatura com período noite e clima chuva favoritos, **WHEN** é noite com chuva, **THEN** está no auge (atributos × 1,1); à noite sem chuva, normal até ser enfurecida.
8. **GIVEN** a mesma criatura à noite sem chuva, **WHEN** reage com poder a 2 estímulos em 30 s, **THEN** fica no auge por 60 s.
9. **GIVEN** 1000 renascimentos (semente fixa), **WHEN** contados, **THEN** 18–22% nasceram feridas, e nenhuma ferida estava no auge.
10. **GIVEN** uma criatura noturna, **WHEN** o período vira para dia, **THEN** ela dorme (não usa poderes); um impacto_direto a acorda Desconfiada.
11. **GIVEN** 10 jogadores de playtest, **WHEN** observam uma criatura usar um poder, **THEN** pelo menos 8 identificam qual poder foi (o anúncio é legível).
12. **GIVEN** uma criatura no auge e uma ferida da mesma espécie, **WHEN** o jogador as vê a 15 m, **THEN** sabe dizer qual é qual sem HUD.
13. **(interação) GIVEN** uma criatura que usa um poder com anúncio, **WHEN** o explorador a está escaneando, **THEN** o Scan recebe o evento "poder anunciado" com o identificador do poder.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| Temperamento, afinidades e tabela de reações das 3 espécies do MVP | Design de conteúdo | Antes do MVP |
| ~~Intervalo espontâneo~~ — resolvido pelo protótipo: 20–35 s | — | — |
| Brigas visíveis entre criaturas (fonte de ferida) | William | Vertical Slice |
| A "rotina simplificada" acima de 12 criaturas é perceptível? | Perf / playtest | Vertical Slice |
