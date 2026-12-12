# Percepção e furtividade

> **Status**: Designed (aguardando `/design-review`)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (chegar perto no momento certo); O Lugar Luta Junto (capim, névoa, cavernas e noite como ferramentas)
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Cada criatura selvagem tem um **medidor de alerta** que enche quando ela vê ou ouve o explorador e
esvazia sozinho. Ela passa de **Calma** a **Desconfiada** e a **Alerta**. Agachar, se esconder no capim,
na névoa ou numa caverna, e escolher a noite ou a chuva deixam o explorador chegar mais perto. Quebrar a
visão por 4 s faz a criatura perder o rastro.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Movimento do explorador, Tempo e clima do mundo`

## Overview

Escanear sem lutar só funciona se o jogador conseguir se aproximar. Este sistema decide **se e quanto**
cada criatura percebe o explorador: pela visão (um cone à frente, mais curto à noite e na névoa), pela
audição (os passos e o ruído publicados pelo Movimento, abafados pela chuva) e pela proximidade. O
resultado é um medidor de 0 a 100 por criatura, mostrado como um ícone sobre ela. **Como** a criatura
reage a cada estado (investigar, fugir, atacar) é da IA de criatura; este sistema só entrega o estado e
a última posição em que o explorador foi percebido. A furtividade é o "jogo dentro do jogo" da
exploração: o jogador sente diretamente cada passo que dá perto de uma criatura.

## Detailed Design

### Core Rules

1. **Medidor de alerta.** Cada criatura tem um medidor de **0 a 100** sobre o explorador. Faixas:
   - **Calma**: 0–39;
   - **Desconfiada**: 40–99;
   - **Alerta**: 100 (notou o explorador).
2. **Visão.** A criatura vê o explorador se ele estiver dentro do **cone de visão** (120° à frente da cabeça) e do **alcance efetivo** (Formulas), com linha de visão livre. Ver enche o medidor por segundo, mais rápido quanto mais perto e mais devagar se o explorador estiver agachado.
3. **Escondido.** O explorador **escondido** não pode ser visto a mais de **3 m**. Ele está escondido quando:
   - está **agachado** dentro de **capim alto**; ou
   - está dentro de **névoa densa** (zona de névoa do cenário) e não está correndo; ou
   - está numa **zona de sombra** de caverna e agachado.
   Usar um eco ou arremessar algo **revela** por 1 s (o explorador deixa de estar escondido nesse tempo).
   **Não escondem** (R13): capim **em chamas**, capim **queimado** e névoa **aberta** (um eco abre a névoa por **30 s**, `poderes-assinatura.md`, A3). Quem está num desses lugares perde o "escondido" na hora. O capim em chamas também é perigo do ambiente: tira **10 de Fôlego por segundo** de quem está dentro (`movimento-do-explorador.md`). O capim queimado volta quando a região é recarregada.
4. **Audição.** Cada passo, pulo ou aterrissagem do explorador é um evento de ruído com posição e raio (`movimento-do-explorador.md`). A criatura que estiver dentro do **raio efetivo** ouve e soma pontos ao medidor, mais quanto mais perto. Ouvir **não** precisa de linha de visão.
5. **Proximidade.** A até **1,5 m** a criatura sente o explorador mesmo sem ver nem ouvir (exceto escondido parado).
6. **Esvaziar.** Sem perceber o explorador por **1 s**, o medidor cai **10 por segundo**.
7. **Alerta e perda do rastro.** Em Alerta, o medidor fica em 100 enquanto a criatura **vê** o explorador. Se ela o perder de vista (fora do cone, sem linha de visão ou escondido) por **4 s**, o medidor cai para **60** (Desconfiada) e ela recebe a **última posição vista** para procurar (a IA decide como). Fugir para além de **30 m** também solta o Alerta na hora (vai a 60).
   **Território (playtest 2026-12-12).** Desconfiada, Procurando ou em Alerta, a criatura que se afasta mais de
   **35 m** (`raio_territorio`) da própria origem **desiste**: o medidor vai a 0 (Calma) e, por **8 s**
   (`calma_apos_desistir`), ela não percebe nada nem atende chamados; a rotina a leva de volta. Sem isso, uma
   criatura mais rápida que o explorador a pé o perseguia para sempre.
8. **Momento** (decisão de 2026-11-15): o período e o clima mudam os sentidos (Formulas): noite e névoa reduzem a visão; chuva e vento reduzem a audição. Uma espécie que tem o **período ou o clima atual entre os favoritos** (`tempo-e-clima.md`) **ignora** a penalidade correspondente: uma criatura da noite enxerga bem à noite.
9. **Estímulos não denunciam.** Os estímulos da Provocação e dos ecos (pedra arremessada, fogo, impacto) **não** enchem o medidor sobre o explorador: eles fazem a criatura **investigar o ponto do estímulo** (a IA decide). Só o que vem do explorador (vê-lo, ouvir seus passos, senti-lo perto) enche o medidor. Assim, provocar de longe é a forma segura de fazer a criatura agir. O estímulo de um eco nasce no **ponto do eco**, não no explorador (A3). **Exceção** (A5): um **impacto_direto** numa criatura **dormindo** põe o medidor em **60** (Desconfiada) e a acorda.
10. **Chamado de alerta.** Quando uma criatura entra em Alerta, criaturas da **mesma espécie** a até **15 m** ganham **+40** no medidor (ficam no mínimo Desconfiadas).
11. **Independência.** Cada criatura tem o próprio medidor; o jogador pode estar Alerta para uma e invisível para outra.
12. **Só no mundo.** Este sistema vale na exploração. Na luta da Rede, a regra de esconder no capim e na névoa é do Combate (`combate-na-rede.md`, regra 18): lá, quem está escondido é revelado se o oponente chegar a até 4 m, e nos últimos 15 s da rodada o capim e a névoa não escondem (A7).
13. **Modificadores do estado da criatura** (A3: a Percepção é a dona destes valores; a IA só cita). O estado vem da IA (`ia-de-criatura.md`):
    - **auge**: taxa de visão × **1,25** (mais atenta);
    - **dormindo**: visão desligada e audição × **0,5** (raio efetivo pela metade; ela acorda com ruído forte, com estímulo ≥ 0,6 ou com o medidor em 40).

### States and Transitions

| Estado | Entra quando | Sai quando | Entrega à IA |
|---|---|---|---|
| Calma | medidor < 40 | medidor ≥ 40 | nada (rotina normal) |
| Desconfiada | 40 ≤ medidor < 100 | medidor < 40 (esvaziou) ou = 100 | direção do que percebeu (olhar, investigar) |
| Alerta | medidor = 100 | perde de vista por 4 s ou explorador a > 30 m → 60 | posição atual do explorador |
| Procurando (sub-estado de Desconfiada) | saiu do Alerta | medidor < 40 ou vê o explorador | última posição vista |

A criatura **dormindo** (estado da IA) não vê e ouve com audição × 0,5 (regra 13). Um impacto_direto nela põe o medidor em 60 e ela entra Desconfiada (A5).

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Movimento do explorador | → Percepção | eventos de ruído (posição, raio), postura agachada, correndo, posição |
| Tempo e clima | → Percepção | período, clima, afinidades da espécie |
| Provocação e estímulos | → Percepção | estímulos (para "investigar", não para o medidor); impacto_direto numa criatura dormindo → medidor 60 (A5) |
| Habilidades inatas | → Percepção | uso de eco revela o explorador por 1 s; o eco abre a névoa por 30 s (A3) |
| Cenário (regiões) | → Percepção | zonas de capim alto, névoa densa, sombra de caverna; capim em chamas ou queimado e névoa aberta, que não escondem (R13); colisores para linha de visão |
| IA de criatura no mundo | ↔ Percepção | Percepção → IA: estado (Calma / Desconfiada / Alerta / Procurando), medidor, direção percebida, última posição vista. IA → Percepção: dormindo, auge (modificadores da regra 13) |
| Scan por observação | Percepção → Scan (o Scan usa) | estado da criatura (aviso de Alerta; o Scan decide se o Alerta interrompe a leitura) (A1) |
| HUD de exploração | Percepção → HUD (a HUD usa) | ícone de alerta por criatura (A1) |

## Formulas

The **alcance_visao** formula is defined as:

`alcance_visao = visao_base × f_periodo × f_clima`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| visao_base | float (m) | 10–35 | data file (espécie) | alcance de visão de dia, céu limpo (padrão 20) |
| f_periodo | float | 0,6–1 | data file | noite 0,6; entardecer e amanhecer 0,85; dia 1 — vale 1 se o período é favorito da espécie |
| f_clima | float | 0,5–1 | data file | névoa 0,5; chuva 0,85; outros 1 — vale 1 se o clima é favorito da espécie |

**Output Range:** de 3 m (`visao_base` mínima 10, noite com névoa: 10 × 0,6 × 0,5) a 35 m (A3). Com a base padrão 20: dia limpo 20 m; noite 12 m; noite com névoa 6 m.
**Example:** criatura de base 20 à noite na chuva, sem afinidade → 20 × 0,6 × 0,85 = 10,2 m.

---

The **ganho_visao** formula is defined as:

`ganho_visao (por s) = taxa_visao × f_auge_visao × (1 − d / alcance_visao) × f_postura`, se visto; 0 caso contrário (e sempre 0 com a criatura dormindo)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| taxa_visao | float (/s) | 30–120 | data file (espécie) | ganho máximo a distância zero (padrão 60) |
| f_auge_visao | float | 1–1,5 | data file | 1,25 se a criatura está no auge, senão 1 (A3; dono: Percepção) |
| d | float (m) | 0–alcance | calculated | distância criatura → explorador |
| f_postura | float | 0,5 / 1 | data file | 0,5 agachado, 1 em pé |

**Output Range:** 0 a 60/s com o padrão (75/s no auge). De 0 a 100 (Alerta) em pé a 2 m de alcance 20: ≈ 1,9 s; agachado a 10 m: ≈ 6,7 s; na borda do alcance, nunca.
**Example:** em pé a 10 m, alcance 20 → 60 × 0,5 × 1 = 30/s → Desconfiada em 1,3 s, Alerta em 3,3 s.

---

The **ganho_ruido** formula is defined as:

`ganho_ruido (por evento) = pontos_ruido × (1 − d / raio_efetivo)`, com `raio_efetivo = raio_ruido × f_audicao × f_sono`; 0 se `d ≥ raio_efetivo`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| raio_ruido | float (m) | 2,4–16 | calculated (`movimento-do-explorador.md`) | raio do passo, pulo ou aterrissagem |
| f_audicao | float | 0,6–1 | data file | chuva 0,6; vento 0,8; outros 1 — vale 1 se o clima é favorito da espécie |
| f_sono | float | 0,3–1 | data file | 0,5 se a criatura está dormindo, senão 1 (A3; dono: Percepção) |
| pontos_ruido | float | 5–25 | data file | pontos de um evento a distância zero (padrão 12) |
| d | float (m) | — | calculated | distância criatura → origem do ruído |

**Output Range:** 0 a 12 por evento. Correndo (cerca de 3 passos/s) a 5 m, raio 16 → 12 × 0,69 × 3 ≈ 25/s; agachado a 2 m, raio 2,4 → 12 × 0,17 × ~1,5 ≈ 3/s (menos que o esvaziamento: agachado não enche pelo som).
**Example:** andando (raio 7,2) a 4 m, céu limpo → 12 × 0,44 = 5,3 por passo, ~2 passos/s → ~10,7/s; com chuva (raio 4,3) → 12 × 0,07 ≈ 0,8 por passo.

---

The **esvaziamento** formula is defined as:

`medidor = max(0, medidor − taxa_esvazia × delta)` quando nada foi percebido há ≥ `espera_esvazia`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| taxa_esvazia | float (/s) | 5–25 | data file | padrão 10 |
| espera_esvazia | float (s) | 0,5–3 | data file | padrão 1 |

**Output Range:** de Desconfiada (99) a Calma (< 40) em ~7 s sem estímulo.
**Example:** medidor 70, o explorador some de vista → após 1 s começa a cair; em 3,1 s chega a 39 (Calma).

> **Lente de sistemas (lean, Section D):** limites conferidos. `alcance_visao` nunca é 0 (mínimo 0,5 × 0,6 × 10 = 3 m); `raio_efetivo` 0 não ocorre (raio mínimo 2,4 m × 0,6 = 1,4 m). Agachado e lento, o ruído (≈3/s) não supera o esvaziamento (10/s): intencional — é o jeito garantido de chegar perto. Correr perto (≈25/s) supera: correr perto de uma criatura sempre a assusta. Laço positivo: o chamado de alerta (+40) pode encadear um grupo inteiro; limitado à mesma espécie e a 15 m.

## Edge Cases

- **If o explorador estiver escondido e parado a menos de 1,5 m**: não é sentido pela proximidade (regra 5); a criatura pode pisar ao lado dele sem notar.
- **If o explorador estiver escondido mas correr**: correr no capim faz ruído normal (o capim só esconde da visão) e na névoa deixa de estar escondido.
- **If ver e ouvir acontecerem no mesmo quadro**: os ganhos somam.
- **If a criatura estiver em Alerta e o explorador entrar no capim agachado à vista dela**: ela continua vendo até ele sair do cone; esconder-se **diante** da criatura não funciona (o "perder de vista" exige 4 s fora de vista).
- **If o explorador usar um eco escondido**: fica revelado por 1 s (regra 3); se houver uma criatura olhando no alcance, ela pode vê-lo nesse segundo.
- **If o explorador for derrotado**: todos os medidores vão a 0 (a região é recarregada no retorno, `fluxo-de-cenas.md`).
- **If uma criatura estiver dormindo** (comportamento da IA): a visão fica desligada e a audição usa `f_sono = 0,5` (regra 13; ela acorda com ruído forte).
- **If uma criatura dormindo levar um impacto_direto** (A5): o medidor vai a 60 (Desconfiada) e ela acorda; os outros estímulos continuam sem mexer no medidor.
- **If o explorador estiver escondido no capim e o capim pegar fogo** (por um eco ou pela habilidade de uma criatura, R13): ele perde o "escondido" no mesmo quadro e perde 10 de Fôlego por segundo enquanto ficar dentro; depois de apagado, o capim queimado também não esconde até a região ser recarregada.
- **If chover sobre capim em chamas**: a chuva prevalece e o fogo apaga em 5 s (A3); o capim fica queimado e continua sem esconder.
- **If o explorador estiver na névoa densa e um eco abrir a névoa** (A3): a névoa aberta não esconde por 30 s (R13); depois ela volta a esconder.
- **If o período virar com a criatura Desconfiada**: o alcance muda no mesmo quadro (`tempo-e-clima.md`, regra 8); o medidor não muda.
- **If duas criaturas de espécies diferentes estiverem perto quando uma entra em Alerta**: o chamado não afeta a outra espécie (regra 10).

## Dependencies

Referência: coluna **Depends On** do `systems-index.md` (A1). "Depende de" = não funciona sem; "usa" = lê dados de forma opcional.

- **Depende de**: Movimento do explorador (dura: ruído e postura), Tempo e clima do mundo (suave: período, clima e afinidade).
- **Usa**: Provocação e estímulos (estímulos para investigar; impacto_direto que acorda), Habilidades inatas (eco revela e abre a névoa), IA de criatura (estado dormindo / auge para os modificadores) e o cenário (zonas de capim alto, névoa densa e sombra; capim em chamas ou queimado; colisores para linha de visão).
- **Dependem deste**: IA de criatura no mundo (dura), HUD de exploração e scanner (dura: ícone de alerta, conforme o `systems-index.md`).
- **Usam este**: Scan por observação (aviso de Alerta, A1).
- **Bidirecionalidade**: `movimento-do-explorador.md`, `tempo-e-clima.md`, `ia-de-criatura.md`, `scan-por-observacao.md` e `hud-exploracao.md` citam a Percepção. Os valores de dano ao explorador quando a criatura ataca ficam no Movimento (leve 15 / médio 30 / pesado 50; 10 de Fôlego/s no capim em chamas) e o ataque em si na IA.

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- Ícone sobre a criatura: um **"?" amarelo** que enche como um anel (Desconfiada) e vira **"!" vermelho** (Alerta); some em Calma.
- A cabeça e o corpo da criatura **viram** para o que ela percebeu, para o jogador ler a direção da atenção sem cone desenhado.
- Som curto ao entrar em Desconfiada e um som forte ao entrar em Alerta; o chamado de alerta tem som próprio por espécie.
- O capim alto e a névoa densa são reconhecíveis à primeira vista (esconderijo é um lugar, não um detalhe).

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:percepcao-e-furtividade` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- O jogador deve sempre entender **por que** foi notado: o "?" aparece antes do "!" (a menos que esteja correndo colado na criatura) e a criatura olha na direção certa.
- Agachado e devagar é **confiável**: o jogador aprende que essa é a forma segura de chegar perto, e a tensão vem da visão, não de sorte.
- Perder o rastro é **alcançável**: 4 s fora de vista, sem exigir fugir para longe.

## UI Requirements

- Ícone de alerta por criatura (regra de HUD de exploração); visível a até 30 m, também quando a criatura está fora da tela (seta na borda se Desconfiada ou Alerta).
- Indicação de "escondido" no explorador (ícone discreto ou efeito no personagem).

> **📌 UX Flag — Percepção e furtividade**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções R13, A1, A3, A5 e A7 aplicadas aqui |
| `design/gdd/movimento-do-explorador.md` | Raios de ruído (2,4 / 7,2 / 16 m), postura, dano dos ataques; capim em chamas tira 10 de Fôlego/s (R13) |
| `design/gdd/tempo-e-clima.md` | Períodos, climas, afinidade (favoritos) |
| `design/gdd/poderes-assinatura.md` | Eco como estímulo (no ponto do eco); eco abre a névoa por 30 s; ecos não ferem criaturas |
| `design/gdd/ia-de-criatura.md` | Estado da criatura (dormindo, auge); a IA cita os modificadores de visão e audição |
| `design/gdd/provocacao-e-estimulos.md` | Estímulos não denunciam; impacto_direto e origem |
| `design/gdd/scan-por-observacao.md` | Usa o estado de Alerta |
| `design/gdd/camera-terceira-pessoa.md` | A câmera não revela criaturas escondidas; trava solta após 2 s fora de vista |
| `design/gdd/combate-na-rede.md` | Esconder no capim/névoa na luta é regra do Combate (revelado a 4 m; não esconde nos últimos 15 s, A7) |
| `design/gdd/game-concept.md` | "Ser notado obriga a fugir ou se esconder" |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. Os critérios 1–9 e 13–16 pedem teste automatizado; 10–12 pedem playtest.

1. **GIVEN** uma criatura de visão base 20 de dia, céu limpo, **WHEN** o explorador fica em pé a 10 m no cone dela, **THEN** ela fica Desconfiada em 1,3 s (±0,1) e Alerta em 3,3 s (±0,1).
2. **GIVEN** a mesma criatura à noite, sem afinidade, **WHEN** o explorador está a 13 m, **THEN** ela não o vê (alcance 12 m); com afinidade pela noite, vê.
3. **GIVEN** o explorador agachado no capim alto a 5 m, de frente para a criatura, **WHEN** ele fica parado, **THEN** o medidor não sobe.
4. **GIVEN** o explorador correndo a 5 m de uma criatura, de costas para ele, céu limpo, **WHEN** 2 s passam, **THEN** o medidor está acima de 40 (ouviu).
5. **GIVEN** o mesmo, com chuva, **WHEN** 2 s passam, **THEN** o ganho de ruído fica em cerca de 70% (±5%) do ganho do critério 4, como dá a fórmula: raio efetivo 9,6 m → ≈ 17/s contra ≈ 25/s (A3).
6. **GIVEN** uma criatura em Alerta vendo o explorador, **WHEN** ele sai da visão e fica 4 s fora de vista, **THEN** o medidor cai para 60 e a IA recebe a última posição vista.
7. **GIVEN** uma criatura em Alerta, **WHEN** o explorador passa de 30 m, **THEN** o medidor cai para 60 na hora.
7b. **GIVEN** uma criatura em Alerta a mais de 35 m da própria origem, **WHEN** ela percebe o próximo tick, **THEN** o medidor vai a 0, ela fica Calma e não percebe o explorador por 8 s, mesmo vendo-o.
8. **GIVEN** uma pedra arremessada que cai a 2 m de uma criatura Calma, **WHEN** o estímulo chega, **THEN** o medidor sobre o explorador não muda e a IA recebe o ponto do estímulo para investigar.
9. **GIVEN** duas criaturas da mesma espécie a 10 m uma da outra, **WHEN** uma entra em Alerta, **THEN** a outra ganha +40 no medidor.
10. **GIVEN** o explorador sendo notado, **WHEN** isso acontece sem ele estar correndo colado, **THEN** o "?" amarelo aparece antes do "!" vermelho (playtest).
11. **GIVEN** 10 jogadores de playtest, **WHEN** tentam se aproximar agachados a 3 m de uma criatura calma de dia, **THEN** pelo menos 8 conseguem sem ser notados após entender o ícone.
12. **(interação) GIVEN** uma criatura travada pela câmera, **WHEN** ela some no capim por 2 s, **THEN** a trava solta (Câmera) e a Percepção não revela a posição dela.
13. **(R13) GIVEN** o explorador agachado e escondido no capim alto, **WHEN** o capim pega fogo, **THEN** ele deixa de estar escondido no mesmo quadro e perde 10 de Fôlego por segundo enquanto ficar dentro; no capim queimado continua sem esconder.
14. **(R13) GIVEN** o explorador na névoa densa, **WHEN** um eco abre a névoa, **THEN** ele deixa de estar escondido por 30 s.
15. **(A5) GIVEN** uma criatura dormindo com o medidor em 0, **WHEN** leva um impacto_direto, **THEN** o medidor vai a 60 e ela fica Desconfiada.
16. **(A3) GIVEN** a mesma criatura de visão base 20, de dia, no auge, **WHEN** o explorador fica em pé a 10 m no cone dela, **THEN** o ganho de visão é 37,5/s (60 × 1,25 × 0,5); dormindo, o ganho de visão é 0 e o raio efetivo de um passo andando (7,2 m) cai para 3,6 m.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| Valores de visão (20 m, 60/s) e audição (12 pontos) por espécie | GDD de IA de criatura / playtest | Antes do protótipo do scan |
| Ícone visível a 30 m é generoso demais? | Playtest | MVP |
| O chamado de alerta deveria afetar outras espécies (predador/presa)? | William | Vertical Slice |
| ~~Valores por espécie no MVP?~~ **Decidido pelo Claude, 2026-12-12**: todas as espécies usam os padrões do GDD (visão 20 m, 60/s, 12 pontos de ruído) em `dados/ajustes/percepcao.tres`; campos por espécie entram quando o playtest pedir | — | — |
| ~~Quanto enche a proximidade (regra 5)?~~ **Decidido pelo Claude, 2026-12-12**: como a visão a distância zero, `taxa_visao × f_postura` por segundo (sem o fator de auge) | — | — |
| ~~Onde o explorador fica escondido no MVP?~~ **Decidido pelo Claude, 2026-12-12**: só agachado no **capim alto** (as moitas `MoitaCapim` do cenário). O cenário ainda não tem zonas de névoa densa nem de sombra de caverna: o clima névoa só reduz a visão (`f_clima`). Capim em chamas/queimado e névoa aberta (R13) entram junto com o fogo e os ecos no mundo; hoje só o arremesso da pedra revela por 1 s | — | Vertical Slice |
| ~~Arisca a 30 m: soltar o Alerta (regra 7) ou sair de cena (IA, A5)?~~ **Decidido pelo Claude, 2026-12-12**: a Arisca em fuga que chega a 30 m sai de cena **antes** de a Percepção soltar o Alerta pela mesma distância | — | — |
