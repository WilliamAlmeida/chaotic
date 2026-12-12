# Provocação e estímulos

> **Status**: Designed (aguardando `/design-review`)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (fazer a criatura mostrar a habilidade na hora certa); O Lugar Luta Junto (armadilhas e cenário como ferramentas)
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

O explorador provoca as criaturas para que elas **usem suas habilidades** sem que ele precise lutar:
arremessa pedras (que caem perto ou acertam a criatura), usa ecos e aciona armadilhas do cenário. Cada
provocação vira um **estímulo** com tipo, posição, intensidade e origem, que a IA de criatura transforma
em reação. Provocar demais do mesmo jeito cansa a criatura (habituação).

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Movimento do explorador`

## Overview

O maior risco do conceito é o scan por observação virar espera: ficar parado até a criatura decidir usar
uma habilidade. A Provocação é a resposta: ela dá ao jogador ferramentas para **causar** o momento. Uma pedra
que cai ao lado (a até ~2,5 m) faz a criatura investigar; uma pedra que a acerta faz ela reagir com força,
quase sempre com uma habilidade; um eco de fogo que explode a até ~3 m de uma criatura de Maré é uma provocação
forte e a faz apagar o fogo (A3). Este sistema **emite** os
estímulos e define a escala de intensidade; a **IA de criatura** decide qual habilidade cada espécie usa em
cada caso. A **Percepção** garante que provocar de longe não denuncia o explorador (só a direção de uma
pedra que acerta pode). O jogador sente esse sistema como a parte ativa da exploração: ele planeja a
provocação, escolhe o momento e se posiciona para escanear.

## Detailed Design

### Core Rules

**O estímulo** (contrato com a IA, `systems-index.md`: a Provocação emite, a IA consome)

1. Todo estímulo tem: **tipo**, **posição**, **intensidade** (0–1), **raio** (m), **elemento** (opcional) e **origem** (opcional: a posição de onde veio).
2. **Tipos** (lista fechada):

   | Tipo | Gerado por | Intensidade | Raio | Origem |
   |---|---|---|---|---|
   | som | pedra que cai, objeto que quebra | 0,4 | 10 m | não |
   | impacto_direto | pedra que **acerta** uma criatura | 1,0 | só a criatura atingida | **sim**: posição do explorador ao arremessar |
   | elemento | eco usado (fogo, água, vento, pedra erguida, rocha quebrada) | 0,8 | 12 m | não (a posição é o ponto do eco, nunca o explorador; A3) |
   | estrondo | armadilha acionada (desmoronamento, tronco que cai, gêiser) | 0,9 | 15 m | não |
   | isca | isca arremessada (**Vertical Slice**) | 0,6 | 8 m | não |

3. **Faixas da escala** (o significado que a IA deve respeitar; a reação exata de cada espécie é da IA):
   - **< 0,3 — notar**: a criatura olha para o ponto;
   - **0,3 a 0,6 — investigar**: vai até o ponto ou o observa de perto;
   - **≥ 0,6 — reagir**: usa uma habilidade (defender-se, marcar território, apagar/acender, fugir com habilidade de movimento).

   Na prática, com céu limpo e sem habituação (A3): a **pedra** que cai faz a criatura **investigar** se cair a até **~2,5 m** dela; o **eco** é provocação **forte** (reagir) se explodir a até **~3 m**. Os números vêm da fórmula (Formulas) e não mudam.

   **Só o explorador provoca** (A5): no MVP, as habilidades das criaturas **não** são estímulos para outras criaturas (sem cadeias de reações).
4. **Intensidade percebida**: cada criatura dentro do raio recebe o estímulo atenuado pela distância, pela habituação e, para estímulos de som, pela chuva e pelo vento (Formulas). Estímulos de **elemento** são vistos e ouvidos, e não sofrem a atenuação de clima.
5. **Não denuncia** (`percepcao-e-furtividade.md`, regra 9): nenhum estímulo enche o medidor de alerta sobre o explorador. A exceção é a **origem** do impacto_direto: a criatura atingida vira para a posição de onde a pedra veio, e se o explorador estiver ali, à vista, a **Percepção** passa a vê-lo normalmente.

**Arremesso**

6. **Pedra infinita** (decisão de 2026-11-15): o explorador sempre tem uma pedra; não há inventário de pedras.
7. **Mirar e soltar**: segurar F / Y mostra a trajetória em arco e o ponto de queda; soltar arremessa. Soltar Mirar do scanner não é necessário: dá para arremessar sem mirar o scanner. **Cancelar = Interagir (E / X)** enquanto segura F / Y (A2): a mira some e nenhuma pedra é arremessada. B e o botão direito **não** cancelam mais. Enquanto o jogador mira o arremesso, E / X cancela a mira e não aciona uma armadilha.
8. **Alcance**: até **15 m**; trajetória balística com velocidade fixa. Recarga de **1,5 s** entre arremessos.
9. **Ao arremessar**: o explorador para de se mover durante a animação (0,4 s) (`movimento-do-explorador.md`, regra 12), fica **revelado** por 1 s se estava escondido (`percepcao-e-furtividade.md`, regra 3) e faz um ruído próprio de raio **3 m**.
10. **A pedra**: ao tocar o chão ou um objeto, gera um estímulo **som** e some após 5 s. Se acertar uma criatura, gera **impacto_direto** nela (e um **som** fraco em volta, intensidade 0,2) e **não** causa dano.
11. **Acertar é permitido** (decisão de 2026-11-15): é a provocação mais forte e mais arriscada (a criatura vira para a origem).

**Outras fontes**

12. **Ecos** (`poderes-assinatura.md`, regra 17): cada uso emite **um** estímulo **elemento** com o elemento do eco, no **ponto do eco** (A3). A Provocação é a dona desse contrato; o alcance do eco (**12 m**) e a névoa aberta por **30 s** são definidos em Habilidades inatas. A origem do estímulo é o ponto do eco, **não** o explorador. Um eco que **abre um bloqueio** (rocha quebrada, por exemplo) emite **só** o estímulo do eco, não um segundo estímulo (som ou estrondo) pelo bloqueio.
13. **Armadilhas acionáveis**: elementos do cenário marcados como acionáveis (marca dourada) que o explorador dispara com Interagir (E / X) ou acertando com uma pedra. Emitem **estrondo** e o efeito do cenário (rocha cai, gêiser sobe). Uma armadilha pode **atordoar** ou **assustar** criaturas no raio, mas **não as fere**.
14. **Nenhuma ação do explorador fere uma criatura.** Pedra, eco e armadilha não causam dano. O estado "ferida" de uma criatura vem de outras causas (brigas entre criaturas, perigos naturais), definidas no GDD de IA de criatura. Isso protege a fantasia de escanear sem lutar e impede o atalho de enfraquecer para escanear.
15. **Iscas** (**Vertical Slice**): itens coletáveis arremessáveis que atraem espécies específicas (estímulo **isca**, com afinidade por espécie). Fora do MVP.

**Habituação** (decisão de 2026-11-15)

16. Cada criatura conta os estímulos que **recebeu** por tipo nos últimos **20 s**. Cada estímulo anterior do **mesmo tipo** nessa janela reduz a intensidade percebida em **30%** (multiplicativo). Tipos diferentes não se afetam: variar a provocação funciona. Um estímulo que chega enquanto a criatura está **"Reagindo"** é descartado pela IA, mas **conta** para a habituação (A5).

### States and Transitions

O sistema não tem estados próprios além do arremesso:

| Estado do arremesso | Entra quando | Sai quando |
|---|---|---|
| Pronto | Fim da recarga | Segurar F / Y |
| Mirando | Segurar F / Y | Soltar (arremessa) ou cancelar com Interagir (E / X) enquanto segura (A2) → Pronto |
| Arremessando | Soltar | 0,4 s |
| Recarregando | Fim do arremesso | 1,5 s |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Movimento do explorador | → Provocação | posição e direção do arremesso; o arremesso para o movimento |
| Entrada e controle | → Provocação | Provocar (F / Y) segurar e soltar; Interagir (E / X): armadilhas e, mirando, cancelar o arremesso (A2) |
| Habilidades inatas | → Provocação | uso de eco (elemento, ponto do eco); um eco = um estímulo, mesmo abrindo um bloqueio (A3) |
| Cenário / Travessia | ↔ Provocação | armadilhas acionáveis, objetos quebráveis |
| Tempo e clima | → Provocação | chuva e vento atenuam estímulos de som |
| Percepção e furtividade | Provocação → Percepção | revelar o explorador ao arremessar; origem do impacto_direto |
| IA de criatura no mundo | Provocação → IA | estímulos (tipo, posição, intensidade percebida, elemento, origem); os descartados em "Reagindo" contam para a habituação (A5) |
| HUD de exploração | Provocação → HUD (a HUD usa) | trajetória e ponto de queda; recarga (A1) |

## Formulas

The **intensidade_percebida** formula is defined as:

`intensidade_percebida = intensidade × (1 − d / raio) × f_clima_som × 0,7^n`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| intensidade | float | 0–1 | data file (tipo) | intensidade base do tipo (tabela da regra 2) |
| d | float (m) | 0–raio | calculated | distância da criatura ao estímulo (impacto_direto: d = 0) |
| raio | float (m) | 8–15 | data file (tipo) | raio do tipo |
| f_clima_som | float | 0,6–1 | data file | só para **som** e **estrondo**: chuva 0,6, vento 0,8, outros 1 (o mesmo `f_audicao` da Percepção, ignorado com afinidade) |
| n | int | 0–∞ | calculated | estímulos anteriores do mesmo tipo recebidos por esta criatura nos últimos 20 s |

**Output Range:** 0 a 1. Faixas: < 0,3 notar; 0,3–0,6 investigar; ≥ 0,6 reagir. Distâncias-limite com céu limpo e `n = 0` (A3): pedra (som 0,4, raio 10) investiga a até 2,5 m; eco (0,8, raio 12) faz reagir a até 3 m.
**Example:** pedra caindo a 3 m de uma criatura, céu limpo, primeira vez → 0,4 × 0,7 = 0,28 (notar); acertar a criatura → 1,0 (reagir); acertar pela 3ª vez em 20 s → 1,0 × 0,49 = 0,49 (só investigar).

---

The **habituacao** formula is defined as:

`fator_habito = 0,7^n`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| base_habito | float | 0,5–0,9 | data file | 0,7 (cada repetição reage 30% menos) |
| janela_habito | float (s) | 10–40 | data file | 20 |

**Output Range:** 1 (primeiro) → 0,7 → 0,49 → 0,34 → 0,24. Com impacto_direto, a 2ª pedra ainda faz reagir (0,7), a 3ª não (0,49).
**Example:** um eco de fogo (0,8) a 4 m, raio 12, segunda vez em 20 s → 0,8 × 0,67 × 0,7 ≈ 0,37 (investigar).

---

The **trajetoria_arremesso** formula is defined as:

`v0 = sqrt(g × alcance_max)` (ângulo de 45°); o jogador escolhe o ponto até `alcance_max`, e o ângulo é calculado para aquele ponto com `v0` fixo

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| alcance_max | float (m) | 8–20 | data file | 15 |
| g | float (m/s²) | — | constant | a gravidade do mundo (24, a mesma do Lutador) |
| recarga_arremesso | float (s) | 0,5–3 | data file | 1,5 |

**Output Range:** `v0 = sqrt(24 × 15) ≈ 19 m/s`; tempo de voo até 15 m ≈ 1,1 s.
**Example:** ponto a 8 m no mesmo nível → a pedra cai em ≈ 0,6 s.

> **Lente de sistemas (lean, Section D):** limites conferidos. `d = raio` → 0 (sem efeito, correto); `d > raio` não recebe. A habituação impede o laço "spam de pedra = reação infinita": depois de 3 pedras em 20 s a criatura não reage mais com habilidade. A recarga de 1,5 s + habituação + o risco da origem do impacto_direto tornam o arremesso uma decisão, não uma metralhadora.

## Edge Cases

- **If a pedra acertar uma criatura escondida (no capim)**: o impacto_direto vale; a pedra revela a posição dela para o jogador (a criatura reage e se move).
- **If a pedra acertar duas criaturas**: só a primeira recebe impacto_direto; a pedra para nela.
- **If um estímulo cair no raio de várias criaturas**: cada uma calcula a própria intensidade percebida; a habituação é por criatura.
- **If o explorador estiver à vista quando a criatura vira para a origem do impacto_direto**: a Percepção o vê normalmente (pode subir o medidor rápido); se estiver escondido ou atrás de cobertura, não.
- **If o jogador arremessar para um ponto fora do alcance**: o ponto de queda fica preso em 15 m na direção da mira.
- **If uma armadilha atordoar uma criatura no meio do uso de uma habilidade**: a habilidade é interrompida; se já tinha passado o anúncio, a habilidade **conta** para o scan, porque o anúncio foi visto e a habilidade começou (A3; regra do GDD de Scan).
- **If a armadilha acionada já foi usada**: armadilhas têm recarga própria ou são de uso único (definido no cenário). As de uso único **voltam quando a região é recarregada** (A3); só os **caminhos abertos** persistem (`fluxo-de-cenas.md`, regra 10).
- **If um eco abrir um bloqueio**: emite só o estímulo elemento do eco, não um segundo estímulo pelo bloqueio (A3).
- **If o jogador apertar Interagir (E / X) mirando perto de uma armadilha**: a mira é cancelada e a armadilha não é acionada (A2); para acioná-la, solte F / Y e aperte E / X de novo.
- **If um estímulo chegar enquanto a criatura está "Reagindo"**: é descartado, mas conta para a habituação (A5).
- **If o jogador arremessar enquanto mira o scanner**: permitido; a mira do scanner é suspensa durante a animação de 0,4 s.
- **If chover**: estímulos de som e estrondo têm a intensidade multiplicada por `f_clima_som` = 0,6 (o raio não muda); os de elemento não são atenuados.

## Dependencies

Referência: coluna **Depends On** do `systems-index.md` (A1). "Depende de" = não funciona sem; "usa" = lê dados de forma opcional.

- **Depende de**: Movimento do explorador (dura: arremesso, posição).
- **Dependem deste**: IA de criatura no mundo (dura: consome estímulos).
- **Usam este**: Percepção e furtividade (estímulos para investigar; impacto_direto), Scan por observação (indireto: provocar é como o jogador faz a criatura usar habilidades), HUD de exploração (trajetória, A1).
- **Usa**: Entrada e controle, Habilidades inatas (ecos como estímulo), Tempo e clima (atenuação), Percepção (revelar, origem), cenário (armadilhas).
- **Bidirecionalidade**: `percepcao-e-furtividade.md`, `poderes-assinatura.md`, `movimento-do-explorador.md`, `ia-de-criatura.md` e `entrada-e-controle.md` citam a Provocação.

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- Trajetória em arco tracejado com o ponto de queda marcado ao segurar F / Y.
- Pedra que cai: pequena nuvem de poeira e som; pedra que acerta: som de impacto distinto e a criatura com reação de susto.
- Armadilhas acionáveis com a marca dourada e um "clique" sonoro ao armar/disparar.
- Nada indica a intensidade percebida na tela: o jogador lê a reação da criatura (olhar, ir até lá, usar habilidade).

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:provocacao-e-estimulos` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- Mirar o arremesso é rápido e preciso: a trajetória aparece no mesmo quadro em que o botão é segurado.
- A reação da criatura acontece em até **0,5 s** depois do estímulo, para o jogador ligar causa e efeito.
- Acertar a criatura é **arriscado e recompensador**: quase sempre ela usa uma habilidade, mas vira para você.

## UI Requirements

- Trajetória e ponto de queda (HUD de exploração).
- Recarga do arremesso (anel discreto).
- Aviso de botão nas armadilhas acionáveis ao alcance.

> **📌 UX Flag — Provocação e estímulos**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções A1, A2, A3 e A5 aplicadas aqui |
| `design/gdd/systems-index.md` | Contrato: a Provocação emite estímulos, a IA consome |
| `design/gdd/percepcao-e-furtividade.md` | Estímulos não denunciam; revelar ao arremessar; `f_audicao`; impacto_direto acorda (medidor 60) |
| `design/gdd/poderes-assinatura.md` | Eco: alcance 12 m, névoa aberta 30 s, um estímulo no ponto do eco; ecos não ferem criaturas |
| `design/gdd/ia-de-criatura.md` | Reação por faixa; estímulo descartado em "Reagindo" conta para a habituação |
| `design/gdd/scan-por-observacao.md` | Habilidade interrompida depois do anúncio conta como vista |
| `design/gdd/movimento-do-explorador.md` | Arremesso para o movimento; ruído |
| `design/gdd/entrada-e-controle.md` | Provocar em F / Y; Interagir em E / X (também cancela a mira, A2) |
| `design/gdd/game-concept.md` | Risco "o scan virar espera"; provocação acelera |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. Os critérios 1–8 e 12–15 pedem teste automatizado; 9–11 pedem playtest.

1. **GIVEN** uma pedra que cai a 3 m de uma criatura, céu limpo, sem estímulos anteriores, **WHEN** a pedra toca o chão, **THEN** a criatura recebe um estímulo som com intensidade percebida 0,28 (±0,01) e nenhum ganho no medidor de alerta.
2. **GIVEN** uma pedra que acerta uma criatura, **WHEN** o impacto acontece, **THEN** a criatura recebe impacto_direto 1,0 com a origem = posição do explorador no arremesso, e não perde vida.
3. **GIVEN** três pedras acertando a mesma criatura em 20 s, **WHEN** a terceira acerta, **THEN** a intensidade percebida é 0,49 (±0,01).
4. **GIVEN** uma pedra acertando e, 5 s depois, um eco de fogo a 4 m, **WHEN** o eco é usado, **THEN** a intensidade do eco não sofre habituação (tipo diferente): 0,8 × 0,67 ≈ 0,53.
5. **GIVEN** chuva, **WHEN** uma pedra cai a 3 m, **THEN** a intensidade percebida é 0,28 × 0,6 ≈ 0,17; um eco no mesmo ponto não é atenuado.
6. **GIVEN** o explorador escondido no capim, **WHEN** ele arremessa, **THEN** fica revelado por 1 s e emite ruído de raio 3 m.
7. **GIVEN** o jogador segurando F / Y, **WHEN** mira além de 15 m, **THEN** o ponto de queda fica a 15 m; ao soltar, a pedra cai nele em ≈ 1,1 s.
8. **GIVEN** um arremesso feito, **WHEN** o jogador tenta outro antes de 1,5 s, **THEN** nada acontece.
9. **GIVEN** uma criatura calma, **WHEN** o jogador a acerta com uma pedra, **THEN** ela reage em até 0,5 s (com a IA implementada, usa uma habilidade).
10. **GIVEN** uma armadilha acionável perto de uma criatura, **WHEN** o explorador a dispara, **THEN** a criatura recebe estrondo (≥ 0,6 se a até 5 m) e não perde vida.
11. **(interação) GIVEN** o explorador atrás de uma rocha acertando uma criatura, **WHEN** ela vira para a origem, **THEN** a Percepção não o vê (linha de visão bloqueada) e o medidor não sobe.
12. **(A2) GIVEN** o jogador segurando F / Y, **WHEN** aperta Interagir (E / X), **THEN** a mira é cancelada e nenhuma pedra sai; apertar B ou o botão direito mirando não cancela.
13. **(A3) GIVEN** um eco de fogo usado a 2,5 m de uma criatura, céu limpo, sem estímulos anteriores, **WHEN** o eco explode, **THEN** ela recebe **um** estímulo elemento ≥ 0,6 (reagir) com posição no ponto do eco; a 4 m, recebe ≈ 0,53 (investigar).
14. **(A3) GIVEN** um eco que quebra uma rocha-bloqueio perto de uma criatura, **WHEN** o bloqueio se abre, **THEN** ela recebe só 1 estímulo (o elemento do eco).
15. **(A3) GIVEN** uma armadilha de uso único já acionada, **WHEN** a região é recarregada, **THEN** a armadilha está pronta de novo; um caminho aberto continua aberto.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| Que habilidade cada espécie usa em cada faixa (notar / investigar / reagir)? | GDD de IA de criatura (tabela de reações por espécie, conteúdo das 3 espécies do MVP) | Antes do protótipo do scan |
| As faixas 0,3 / 0,6 e a habituação de 30% dão ritmo bom ao scan? | Protótipo do scan | MVP |
| Quais iscas existem e que espécies atraem? | GDD de IA de criatura / conteúdo | Vertical Slice |
| Armadilhas: quais tipos no bosque do MVP? | Level design / GDD de Travessia | MVP |
| ~~Estímulo do eco no protótipo~~ **Decidido pelo Claude, 2026-12-12**: o `Estimulo` ganhou o tipo `elemento` e o campo `elemento`; cada uso de eco emite um, no ponto do eco (0,8, raio 12 m, sem origem), para as criaturas ativas; a IA o trata como qualquer estímulo (faixas e habituação) | — | — |

> **Desvio registrado (2026-11-22, rodada pós-playtest)**: a intensidade do som da pedra que cai perto passou de 0,4 para **0,8** (`AjustesCriatura`), para a pedra que cai a até 2,5 m fazer a criatura reagir com habilidade. Motivo: no playtest de 2026-11-21 o scan virou espera. Rever no `/balance-check`.
