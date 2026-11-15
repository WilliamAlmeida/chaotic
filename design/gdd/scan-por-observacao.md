# Scan por observação

> **Status**: Designed (aguardando `/design-review`)
> **Author**: William + Claude (`/design-system`, informado pelo protótipo `prototypes/scan-observacao-concept/`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (pilar central); Kit Multiuso (registrar os poderes)
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Escanear é "tirar a foto" de uma criatura em dois passos: **marcar** (enquadrar no visor e segurar Escanear
cerca de 1,2 s) e **acompanhar** (todo poder que ela usar com ela visível na tela é registrado sozinho). Com
todos os poderes registrados, sai a carta, que guarda o **estado** (ferida / normal / auge) e os **traços**
(período e clima) do instante em que o scan terminou. O jogador pode guardar várias cartas da mesma espécie, mas
só uma delas pode ser levada para cada luta. Validado no protótipo: PROCEED.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Dados de cartas e catálogo, Tempo e clima do mundo, Atributos e estado da criatura, IA de criatura no mundo`

## Overview

O scan é o verbo central do jogo: é como o jogador consegue cartas. Ele não exige lutar nem acertar um
instante exato: o jogador **marca** a criatura (enquadra no visor [ ] e segura Escanear até a barra encher)
e depois **acompanha** — vê a criatura usar cada poder, por conta própria, provocada ou atacando. O que torna
o scan uma decisão é o **momento**: a carta copia o estado da criatura no instante em que o último poder é
registrado. Uma criatura ferida rende uma carta fraca; uma no auge (noite com chuva, ou enfurecida) rende a
melhor carta, ao custo de estar perto dela quando ela está mais perigosa. Cada scan gera uma **carta nova**: a
coleção pode ter várias da mesma espécie (de momentos diferentes), mas **só uma por espécie** vai para a luta. O protótipo mostrou que esse formato é
fácil de aprender (uma criança de 6 anos aprendeu só com os comandos) e que a versão anterior — ler no
instante do poder — era impraticável.

## Detailed Design

### Core Rules

**Marcar**

1. O jogador **mira** com o visor [ ] (centro horizontal da tela, a 40% da altura; `camera-terceira-pessoa.md`).
2. **Segurando Escanear** com a criatura **dentro do visor** (até 12° do eixo da mira), a até **30 m**, com linha
   de visão, a barra de marcação enche em **1,2 s**. Fora dessas condições, a barra **esvazia devagar** (0,5 por
   segundo de barra cheia), não zera de uma vez.
3. **Acompanhar com o dedo/mira:** enquanto segura Escanear, o jogador pode continuar girando a câmera (no toque,
   arrastando o mesmo dedo; `entrada-e-controle.md`).
4. **Assistência de mira:** segurando Escanear antes de marcar, com a criatura a até 20° da mira e linha de visão,
   a câmera gira suavemente em direção a ela (Formulas).
5. Ao encher, a criatura fica **marcada** (texto "MARCADA!" e som). Só uma criatura pode estar marcada por vez;
   marcar outra solta a anterior (os poderes registrados da anterior se perdem, regra 9).

**Acompanhar**

6. Com a criatura marcada, cada **anúncio de poder** (`ia-de-criatura.md`, regra 5) é avaliado na hora:
   - criatura **visível na tela** (dentro do campo da câmera), a até **35 m**, com linha de visão a partir da
     câmera ou do explorador → o poder é **registrado** ("REGISTRADO: [poder]");
   - fora disso → não conta ("[poder] fora da tela: não contou").
   O jogador **não precisa** mirar nem segurar Escanear para acompanhar.
7. **Em Alerta também conta.** Uma criatura que notou o explorador e ataca usa poderes; se estiver marcada e na
   tela, eles são registrados. O jogo avisa isso ao entrar em Alerta.
8. **Perder a marca:** se o explorador ficar a mais de 35 m da criatura marcada por **5 s** seguidos, a marca se
   perde (aviso antes, com contagem). Os poderes já registrados **continuam** para aquela criatura.
9. **O progresso é da criatura, não da espécie.** Os poderes registrados pertencem àquela criatura enquanto ela
   existir. Se a região for recarregada (ela renasce, `fluxo-de-cenas.md`), se o explorador for derrotado ou se
   outra criatura for marcada, o progresso dela se perde.

**A carta**

10. Quando **todos** os poderes-assinatura da espécie (1 ou 2) estão registrados, o scan **termina** naquele
    instante e gera uma `ScanDados` (`dados-de-cartas.md`) com:
    - o **estado** da criatura naquele instante (ferida / normal / auge; `ia-de-criatura.md`);
    - os **atributos capturados** = atributos da espécie × fator do estado (Formulas), já calculados;
    - os **traços**: período e clima vigentes, e a região (`tempo-e-clima.md`, regra 11);
    - os poderes registrados entram em `poderes_registrados` do jogador (para o deck e os ecos;
      `poderes-assinatura.md`).
11. **Várias na coleção, uma na luta** (decisão de 2026-11-15, corrigida pelo usuário). Cada scan concluído gera
    uma **carta nova** e a guarda na coleção, mesmo que já exista outra da mesma espécie; a tela da carta nova mostra a
    **comparação** com a melhor carta que o jogador já tem daquela espécie. Na **Pasta**, só **uma carta por espécie**
    pode ser escolhida para a luta (hoje a luta é 1 contra 1; a regra importa quando houver equipe/tabuleiro). Não há
    limite de cartas por espécie na coleção; o jogador pode **descartar** cartas.
12. **Primeira carta da espécie** também registra a espécie no **Ecodex** (Vertical Slice).

**Na luta** (decisões de 2026-11-15)

13. **A carta guarda o número.** Os atributos capturados já embutem o estado. Na luta, o lutador começa **neutro em
    relação à própria carta** (sem novo ±10%); só o **Teste de Ânimo** muda o estado durante a luta
    (`atributos-e-estado.md`). Não há penalidade dobrada.
14. **Bônus de traço.** Se **algum** traço da carta combina com a arena da luta (mesmo período ou mesmo clima do
    estado da arena), o lutador ganha **+10%** nos atributos naquela luta. Não acumula: dois traços combinando
    continuam dando +10%.

**Locais e itens** (Vertical Slice)

15. **Scan de local:** em pontos marcados da região (mirantes, ruínas), segurar Escanear **3 s** registra a carta de
    Local com o período e o clima do instante (a arena começa nesse estado; `tempo-e-clima.md`, regra 12).
16. **Scan de item:** itens/equipamentos encontrados no mundo são registrados segurando Escanear **1,2 s** sobre eles
    (sem acompanhamento; itens não têm momento no MVP).

### States and Transitions

| Estado (por criatura) | Entra quando | Sai quando |
|---|---|---|
| Não marcada | Início; marca perdida; outra marcada | Barra de marcação enche |
| Marcando | Segurar Escanear com a criatura no visor | Barra enche (→ Marcada); soltar/perder a mira (barra esvazia) |
| Marcada | Barra cheia | Todos os poderes registrados (→ Concluída); > 35 m por 5 s (→ Não marcada, poderes mantidos); renasceu / derrota / outra marcada (→ Não marcada, poderes perdidos) |
| Concluída | Último poder registrado | Carta gerada (e comparação, se houver carta da espécie) |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| IA de criatura no mundo | IA → Scan | anúncio de poder (qual poder, instante); estado atual da criatura |
| Tempo e clima | → Scan | período e clima no instante da conclusão |
| Câmera em 3ª pessoa | ↔ Scan | raio da mira (visor a 40%), campo de visão (na tela), assistência de mira |
| Entrada e controle | → Scan | Escanear segurado (RT / botão esquerdo / E); arrastar no toque |
| Percepção e furtividade | → Scan | nada bloqueia o scan; Alerta só muda o aviso |
| Dados de cartas | Scan → Dados | cria/substitui `ScanDados`; adiciona `poderes_registrados` |
| Poderes-assinatura | Scan → Poderes | poderes registrados disponíveis para deck e ecos |
| Combate na Rede | Scan → Combate | atributos capturados; bônus de traço na arena |
| Pasta | Scan → Pasta | carta nova / comparação de troca |
| Ecodex (VS) | Scan → Ecodex | espécie registrada |
| HUD de exploração | Scan → HUD | barra (visor e topo), segmentos [Marca][Poder 1][Poder 2], status, textos |

## Formulas

The **progresso_marcacao** formula is defined as:

`progresso = clamp(progresso + delta / tempo_marcar, 0, 1)` enquanto na mira e segurando; senão `progresso = max(0, progresso − taxa_esvaziar × delta)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| tempo_marcar | float (s) | 0,6–2,5 | data file | tempo segurando para marcar (protótipo: 1,2) |
| taxa_esvaziar | float (/s) | 0,2–2 | data file | quanto a barra esvazia fora da mira (protótipo: 0,5) |
| angulo_visor | float (°) | 6–20 | data file | tolerância em volta do eixo da mira (protótipo: 12) |
| alcance_marcar | float (m) | 15–40 | data file | 30 |

**Output Range:** 0 a 1. Perder a mira por 0,5 s no meio custa 0,25 da barra, não tudo.
**Example:** segurar 0,8 s (0,67), perder a mira 0,4 s (−0,2 → 0,47), voltar 0,64 s → cheia.

---

The **assistencia_mira** formula is defined as:

`yaw += erro_yaw × min(1, k_assist × delta)` e `pitch += erro_pitch × min(1, k_assist × delta)`, só se `angulo(mira, criatura) ≤ angulo_assist`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| k_assist | float (1/s) | 1–8 | data file | força da puxada (protótipo: 4) |
| angulo_assist | float (°) | 10–30 | data file | alcance da assistência (protótipo: 20) |

**Output Range:** com k = 4, 63% do erro corrigido em 0,25 s; nunca puxa com a criatura fora de 20°.
**Example:** criatura a 10° da mira → após 0,25 s está a ~3,7°, dentro do visor de 12°.

---

The **atributo_capturado** formula is defined as:

`atributo_capturado = min(100, round(atributo_especie × fator_estado))`; a Energia usa a mesma regra sem o teto de 100

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| atributo_especie | int | 0–100 | data file (`MonstroDados`) | valor de base da espécie |
| fator_estado | float | 0,7 / 1,0 / 1,1 | data file (constantes registradas) | ferida / normal / auge |

**Output Range:** 0 a 100 (Energia sem teto). A diferença entre a pior e a melhor carta de uma espécie é ~57% (0,7 → 1,1).
**Example:** Brasaurio Agilidade 70: ferida 49, normal 70, auge 77.

---

The **bonus_traco** formula is defined as:

`atributo_na_luta = atributo_capturado × (1 + bonus_traco se algum traço combina com a arena, senão 1)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| bonus_traco | float | 0–0,2 | data file (constante registrada) | +0,10 |

**Output Range:** ×1,0 ou ×1,1. Teto efetivo de uma carta: espécie × 1,1 (auge) × 1,1 (traço) = ×1,21; com o Teste de Ânimo na luta, até ×1,33 (vigiar no `/balance-check`).
**Example:** carta de auge, noturna (Agilidade 77) numa arena à noite → 84,7.

> **Lente de sistemas (lean, Section D):** limites conferidos. `tempo_marcar` 0 marcaria na hora (fora da faixa
> mínima 0,6). `fator_estado` × `bonus_traco` × Teste de Ânimo empilham até ×1,33 — é o maior número do sistema;
> registrado para o `/balance-check` (o pilar *Combinação Vence Força* pede que a ressonância continue valendo
> mais que isso). Nenhum laço infinito: só uma carta por espécie entra em cada luta.

## Edge Cases

- **If a criatura usar um poder durante a marcação (antes de a barra encher)**: não conta (ainda não está marcada).
  O texto diz "Marque a criatura para registrar".
- **If a criatura usar o mesmo poder duas vezes**: a segunda é ignorada ("já registrado").
- **If o último poder for registrado no mesmo quadro de uma virada de período**: a carta grava o período **novo**
  (`tempo-e-clima.md`: o estado lógico muda no instante da virada).
- **If o estado mudar entre o 1º e o último poder** (ex.: fica enfurecida no meio): vale o estado no instante do
  **último** poder (regra 10).
- **If o explorador for derrotado com a criatura marcada**: o progresso dela se perde (regra 9).
- **If o jogador tentar levar duas cartas da mesma espécie para uma luta em equipe**: a Pasta recusa e explica (uma por espécie por luta).
- **If o jogador descartar a única carta de uma espécie**: os poderes registrados continuam na coleção; a espécie continua no Ecodex.
- **If a espécie tiver só 1 poder**: o scan termina no primeiro poder registrado após a marcação.
- **If a criatura estiver dormindo**: pode ser marcada, mas não usa poderes até acordar (`ia-de-criatura.md`).
- **If o jogador marcar uma criatura e entrar no Salão**: a região é descarregada; progresso perdido (regra 9).
- **If a criatura estiver escondida no capim**: pode ser marcada se estiver no visor com linha de visão; a
  Câmera/Percepção não revelam a posição dela.
- **If a carta tiver traço "noite" e a arena estiver à noite com chuva e o traço "chuva" também combinar**: +10%
  (não acumula, regra 14).

## Dependencies

- **Depende de**: Dados de cartas e catálogo (dura), Tempo e clima (dura), Atributos e estado (dura), IA de
  criatura no mundo (dura). Usa: Câmera (mira e visibilidade), Entrada (Escanear), Percepção (aviso de Alerta).
- **Dependem deste**: Pasta (dura), HUD de exploração (dura), Ecodex (VS, dura), Salvar e carregar (VS),
  Poderes-assinatura (registro dos poderes), Combate na Rede (atributos capturados, bônus de traço), Onboarding (VS).
- **Mudanças em outros GDDs feitas junto com este**:
  - `dados-de-cartas.md`: `fator_estado` 0,7 / 1,0 / 1,1 deixa de ser proposta; várias cartas por espécie na
    coleção, **uma por espécie por luta**.
  - `atributos-e-estado.md`: o lutador começa **neutro** em relação à carta; só o Teste de Ânimo muda o estado
    na luta; bônus de traço +10%.
  - `ia-de-criatura.md`: poder espontâneo a cada **20–35 s** (protótipo).
  - `camera-terceira-pessoa.md`: obstáculos **transparentes**; só o terreno empurra a câmera (protótipo).

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- **Visor [ ]** de quatro cantos com contorno escuro; branco sem alvo, **verde** com a criatura enquadrada ou
  marcada; barra de marcação logo abaixo dele.
- "MARCADA!" e "REGISTRADO: [poder]" sobre a criatura, com som distinto para cada um; som curto de falha para
  "fora da tela".
- A carta nova aparece com o **estado em destaque** (ferida apagada, auge com brilho) e os ícones dos traços.
- Comparação lado a lado (melhor carta atual da espécie × nova), com setas verdes/vermelhas por atributo.

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:scan-por-observacao` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- Marcar é **rápido e perdoa**: 1,2 s, a barra não zera ao perder a mira por um instante, e a assistência ajuda
  com a criatura em movimento.
- Acompanhar é **livre**: depois de marcar, as mãos ficam livres para provocar, fugir e se esconder.
- Cada registro é uma **pequena vitória** (o melhor momento do playtest foi ver "REGISTRADO").

## UI Requirements

- HUD: segmentos **[Marca] [Poder 1] [Poder 2]**, barra no topo e no visor, linha de status ("Marcada e na tela:
  falta ver 1 poder. Provoque!", "fora da tela", "longe demais: volte em 4 s").
- Tela da carta nova com a comparação; na Pasta, aviso de "uma por espécie por luta".

> **📌 UX Flag — Scan por observação**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia |
|---|---|
| `prototypes/scan-observacao-concept/REPORT.md` | Validação (PROCEED), valores 1,2 s / 12° / 20° / 30 m / 35 m |
| `design/gdd/dados-de-cartas.md` | `ScanDados`, `fator_estado`, uma carta por espécie por luta |
| `design/gdd/ia-de-criatura.md` | Anúncio de 0,6 s; estados; poder espontâneo 20–35 s |
| `design/gdd/tempo-e-clima.md` | Traços período/clima; estado inicial da arena |
| `design/gdd/atributos-e-estado.md` | Luta começa neutra; Teste de Ânimo |
| `design/gdd/camera-terceira-pessoa.md` | Visor a 40% da altura; transparência |
| `design/gdd/poderes-assinatura.md` | Poderes registrados viram deck e ecos |
| `design/gdd/game-concept.md` | Pilar *Momento Capturado* |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. 1–9 automatizáveis; 10–12 playtest (como o do protótipo).

1. **GIVEN** a criatura a 20 m no visor com linha de visão, **WHEN** o jogador segura Escanear 1,2 s, **THEN** ela fica marcada.
2. **GIVEN** a barra em 0,67, **WHEN** a criatura sai do visor por 0,4 s, **THEN** a barra cai para 0,47 (±0,02) e volta a encher ao reenquadrar.
3. **GIVEN** a criatura a 35 m no visor, **WHEN** o jogador segura Escanear, **THEN** a barra não enche (alcance de marcar 30 m).
4. **GIVEN** a criatura marcada e visível na tela a 20 m, **WHEN** ela anuncia um poder, **THEN** o poder é registrado, mesmo sem segurar Escanear.
5. **GIVEN** a criatura marcada fora do campo da câmera, **WHEN** ela anuncia um poder, **THEN** não é registrado e aparece "fora da tela".
6. **GIVEN** a criatura marcada e em Alerta atacando, **WHEN** usa um poder na tela, **THEN** é registrado.
7. **GIVEN** a criatura marcada e o explorador a 40 m, **WHEN** passam 5 s, **THEN** a marca se perde e os poderes registrados continuam.
8. **GIVEN** uma espécie de 2 poderes com Agilidade 70 no auge, **WHEN** o 2º poder é registrado, **THEN** a carta tem Agilidade 77, estado auge e os traços do instante.
9. **GIVEN** o jogador já com uma carta normal da espécie, **WHEN** conclui um scan no auge, **THEN** fica com as duas cartas na coleção e vê a comparação; na Pasta, só uma delas pode ser escolhida para a luta.
10. **GIVEN** um jogador que nunca jogou, **WHEN** recebe só a explicação dos comandos, **THEN** completa um scan de 2 poderes (meta do protótipo: aprendido rapidamente, inclusive por uma criança).
11. **GIVEN** a criatura andando, **WHEN** o jogador marca segurando e arrastando no toque, **THEN** consegue encher a barra (assistência ativa).
12. **(interação) GIVEN** uma carta noturna numa arena à noite, **WHEN** a luta começa, **THEN** os atributos do lutador são os capturados × 1,1.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| A motivação de buscar o auge funciona quando a carta tem uso na luta? (não avaliada no protótipo) | Vertical slice | Vertical Slice |
| Empilhamento auge × traço × Teste de Ânimo (até ×1,33) é forte demais? | `/balance-check` | MVP |
| Scan de local e de item: tempos (3 s / 1,2 s) e onde ficam os pontos | GDD de Progressão de regiões / level design | Vertical Slice |
| Itens deveriam ter "momento" (estado) também? | William | Vertical Slice |
