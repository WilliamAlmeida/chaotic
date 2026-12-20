# Scan por observação

> **Status**: Designed (aguardando `/design-review`)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`, informado pelo protótipo `prototypes/scan-observacao-concept/`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (pilar central); Kit Multiuso (registrar as habilidades)
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Escanear é "tirar a foto" de uma criatura em dois passos: **marcar** (mirar, enquadrar no visor e segurar Escanear
cerca de 1,2 s) e **acompanhar** (toda habilidade que ela usar com ela visível na tela é registrada sozinha). Com
todas as habilidades registradas, sai a carta, que guarda o **estado** (ferida / normal / auge) e os **traços**
(período e clima) do instante em que o scan terminou. O jogador pode guardar várias cartas da mesma espécie, mas
só uma delas pode ser levada para cada luta. Validado no protótipo: PROCEED.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Dados de cartas e catálogo, Tempo e clima do mundo, Atributos e estado da criatura, Habilidades inatas, IA de criatura no mundo`

## Overview

O scan é o verbo central do jogo: é como o jogador consegue cartas. Ele não exige lutar nem acertar um
instante exato: o jogador **marca** a criatura (mira, enquadra no visor [ ] e segura Escanear até a barra encher)
e depois **acompanha** — vê a criatura usar cada habilidade, por conta própria, provocada ou atacando. O que torna
o scan uma decisão é o **momento**: a carta copia o estado da criatura no instante em que a última habilidade é
registrado. Uma criatura ferida rende uma carta fraca; uma no auge (no período e no clima favoritos da espécie,
R8) rende a melhor carta, ao custo de estar perto dela quando ela está mais perigosa. Provocar acelera o scan; o
**momento** decide a qualidade da carta (R8). Cada scan gera uma **carta nova**: a coleção pode ter várias da
mesma espécie (de momentos diferentes), mas **só uma por espécie** vai para a luta. O protótipo mostrou que esse
formato é fácil de aprender (uma criança de 6 anos aprendeu só com os comandos) e que a versão anterior — ler no
instante da habilidade — era impraticável.

## Detailed Design

### Core Rules

**Marcar**

1. O jogador **mira** (botão direito / LT) com o visor [ ] (centro horizontal da tela, a 40% da altura;
   `camera-terceira-pessoa.md`) (A2).
2. **Segurando Escanear (botão esquerdo / RT) enquanto mira**, com a criatura **dentro do visor** (até 12° do eixo
   da mira), a até **30 m**, com linha de visão, a barra de marcação enche em **1,2 s**. Escanear só funciona
   mirando; não há tecla E para escanear (A2). Soltar a mira ou sair dessas condições **interrompe a marcação**: a
   barra **esvazia devagar** (0,5 por segundo de barra cheia), não zera de uma vez (A2).
   - **Anciã só de perto** (playtest de 2026-12-13): uma criatura anciã (o prêmio de um segredo) só se deixa marcar a
     até **10 m** (`alcance_marcar_ancia`), ou seja, de dentro do lugar dela. Antes, a Abissarca anciã era marcada do
     píer, a 14 m, sem cruzar a água. Com a anciã no visor e mais longe que isso, o visor mostra "chegue mais perto".
3. **Acompanhar com a mira:** enquanto mira e segura Escanear, o jogador pode continuar girando a câmera (mouse ou
   analógico direito; `entrada-e-controle.md`).
   > O MVP é **PC (teclado/mouse e controle)** (R5). O protótipo validou no celular mirar e escanear arrastando o
   > mesmo dedo; controles de toque só se houver versão móvel (fora do MVP).
4. **Assistência de mira:** mirando e segurando Escanear antes de marcar, com a criatura a até 20° da mira e linha
   de visão, a câmera gira suavemente em direção a ela (Formulas).
5. Ao encher, a criatura fica **marcada** (texto "MARCADA!" e som). Só uma criatura pode estar marcada por vez;
   marcar outra solta a anterior (as habilidades registradas da anterior se perdem, regra 9).

**Acompanhar**

6. Com a criatura marcada, cada **anúncio de habilidade** (`ia-de-criatura.md`, regra 5) é avaliado na hora:
   - criatura **visível na tela** (dentro do campo da câmera), a até **35 m**, com linha de visão a partir da
     câmera ou do explorador → a habilidade é **registrada** ("REGISTRADO: [habilidade]");
   - fora disso → não conta ("[habilidade] fora da tela: não contou").
   O jogador **não precisa** mirar nem segurar Escanear para acompanhar (A2). Uma habilidade interrompida depois do
   anúncio **conta**, porque o anúncio foi visto e a habilidade começou (A3).
7. **Em Alerta também conta.** Uma criatura que notou o explorador e ataca usa habilidades; se estiver marcada e na
   tela, eles são registrados. O jogo avisa isso ao entrar em Alerta.
8. **Perder a marca:** se o explorador ficar a mais de 35 m da criatura marcada por **5 s** seguidos, a marca se
   perde (aviso antes, com contagem). As habilidades já registradas **continuam** para aquela criatura.
9. **O progresso é da criatura, não da espécie.** As habilidades registradas pertencem àquela criatura enquanto ela
   existir. Se a região for recarregada (ela renasce, `fluxo-de-cenas.md`), se o explorador for derrotado ou se
   outra criatura for marcada, o progresso dela se perde. Exceção: se o scan **termina no mesmo quadro da
   derrota**, a conclusão tem prioridade e a carta fica com o jogador (R12, ver Edge Cases).

**A carta**

10. Quando **todas** as habilidades inatas da espécie (1 ou 2, lidas de `poderes_assinatura` da espécie;
    `poderes-assinatura.md`) estão registrados, o scan **termina** naquele instante e gera uma `ScanDados`
    (`dados-de-cartas.md`) com:
    - o **estado** da criatura naquele instante (ferida / normal / auge; `ia-de-criatura.md`). O auge é
      `indice_momento = 2` (período e clima favoritos); a fúria **não** dá auge, só muda o comportamento (R8);
    - os **atributos capturados** = atributos da espécie × fator do estado (Formulas), já calculados;
    - os **traços**: período e clima vigentes, e a região (`tempo-e-clima.md`, regra 11);
    - se o estado for **ferida**, o traço **"Calejada"**: na luta, o Teste de Coragem dessa carta nunca dá o
      resultado ruim (falhar = neutro; `atributos-e-estado.md`). É uma carta mais fraca, mas boa de virada (R8);
    - as habilidades registradas entram em `poderes_registrados` do jogador (para o deck;
      `poderes-assinatura.md`).
    O estado e os traços são lidos **no fim do quadro** em que a última habilidade é registrada, para virem sempre do
    mesmo instante (R11, ver Edge Cases).
11. **Várias na coleção, uma na luta** (decisão de 2026-11-15, corrigida pelo usuário). Cada scan concluído gera
    uma **carta nova** e a guarda na coleção, mesmo que já exista outra da mesma espécie; a tela da carta nova mostra a
    **comparação** com a melhor carta que o jogador já tem daquela espécie. No **Acervo**, só **uma carta por espécie**
    pode ser escolhida para a luta (hoje a luta é 1 contra 1; a regra importa quando houver equipe/tabuleiro). Não há
    limite de cartas por espécie na coleção; o jogador pode **descartar** cartas (com confirmação; A6).
    **Cartas repetidas não entram** (decisão de 2026-12-13): os atributos saem só de espécie e estado, então um scan
    igual a uma carta que o jogador já tem (mesma espécie, estado e números; momento e traços não contam) não gera
    carta; a HUD avisa "Você já tem esta carta" e sugere escanear em outro estado. Os poderes do scan ainda são
    registrados. Ao carregar um save antigo, as cópias somem (fica a primeira).
12. **Primeira carta da espécie** também registra a espécie no **Bestiário** (Vertical Slice).
12a. **Chave do elemento** (2026-12-20): o primeiro scan concluído de uma criatura de um elemento (o **principal** da
    espécie) ensina a **chave** desse elemento (Queimar, Quebrar, Soprar, Molhar) e a HUD anuncia "Nova chave: X".
    Vale mesmo quando o scan não gera carta (repetida). Regras das chaves em `travessia-e-bloqueios.md`.

**Na luta** (decisões de 2026-11-15)

13. **A carta guarda o número.** Os atributos capturados já embutem o estado. Na luta, o lutador começa **neutro em
    relação à própria carta** (sem novo ±10%); só o **Teste de Coragem** muda o lutador durante a luta, com os
    resultados **"inspirada" (+10%)** e **"abalada" (−10%)** (`atributos-e-estado.md`; A3). Os nomes
    ferida/normal/auge ficam só para o estado capturado na carta. Não há penalidade dobrada.
14. **Bônus de traço.** Se **algum** traço da carta (período ou clima) combina com o **estado inicial do Cenário** da
    luta (mesmo período ou mesmo clima), o lutador ganha **+10%** nos atributos naquela luta (R14). Não acumula:
    dois traços combinando continuam dando +10%. Regras:
    - o bônus é **avaliado uma vez, no início da luta**, e fica **fixo** durante toda a luta, mesmo que os estados
      por rodada mudem o clima da arena (R14);
    - um Cenário **sem traços declarados** (como o Santuário) **nunca** dá bônus de traço (R14);
    - o Cenário da luta é **sorteado** entre a carta de Cenário do jogador e a do oponente (R7), então o traço **não é
      garantido** (R8);
    - o bônus de traço e o Teste de Coragem **somam** e têm **teto conjunto de +10%** (`bonus_luta_max = 0,10`; R8;
      dono: `atributos-e-estado.md`);
    - o traço Calejada não combina com Cenário (só período e clima contam).

**Cenários e itens** (Vertical Slice)

15. **Scan de Cenário:** em pontos marcados da região (mirantes, ruínas), mirar e segurar Escanear **3 s** registra a
    carta de Cenário com o período e o clima do instante (a arena começa nesse estado; `tempo-e-clima.md`, regra 12).
16. **Scan de item:** itens/equipamentos encontrados no mundo são registrados mirando e segurando Escanear **1,2 s**
    sobre eles (sem acompanhamento; itens não têm momento no MVP).

### States and Transitions

| Estado (por criatura) | Entra quando | Sai quando |
|---|---|---|
| Não marcada | Início; marca perdida; outra marcada | Barra de marcação enche |
| Marcando | Mirar e segurar Escanear com a criatura no visor (A2) | Barra enche (→ Marcada); soltar Escanear ou a mira, ou perder o enquadramento (barra esvazia devagar, A2) |
| Marcada | Barra cheia | Todas as habilidades registradas (→ Concluída); > 35 m por 5 s (→ Não marcada, habilidades mantidas); renasceu / derrota / outra marcada (→ Não marcada, habilidades perdidas; se o scan concluir no quadro da derrota, → Concluída, R12) |
| Concluída | Última habilidade registrada | Carta gerada com estado e traços lidos no fim do quadro (R11), e comparação, se houver carta da espécie; painel adiado até o Salão se houve derrota no mesmo quadro (R12) |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| IA de criatura no mundo | IA → Scan | anúncio de habilidade (qual habilidade, instante); estado atual da criatura (recalculado no próprio sinal de virada de período, R11) |
| Tempo e clima | → Scan | período e clima no instante da conclusão, lidos no fim do quadro (R11) |
| Câmera em 3ª pessoa | ↔ Scan | raio da mira (visor a 40%), campo de visão (na tela), assistência de mira |
| Entrada e controle | → Scan | Mirar (botão direito / LT) e Escanear (botão esquerdo / RT), Escanear só enquanto mira (A2) |
| Percepção e furtividade | → Scan (usa) | nada bloqueia o scan; Alerta só muda o aviso (A1) |
| Dados de cartas | Scan → Dados | cria `ScanDados` (estado, atributos, traços, Calejada); adiciona `poderes_registrados` |
| Habilidades inatas | ↔ Scan | Habilidades → Scan: `poderes_assinatura` da espécie (A1); Scan → Habilidades: habilidades registradas disponíveis para deck e ecos |
| Combate na Rede | Scan → Combate (usa, via Atributos) | atributos capturados; bônus de traço avaliado no início da luta pelo estado inicial do Cenário (R14) |
| Acervo | Scan → Acervo | carta nova (selo "NOVA", R12) / comparação |
| Fluxo de cenas | Fluxo → Scan | recarga da região e derrota (progresso perdido); chegada ao Salão (painel de carta nova adiado, R12) |
| Bestiário (VS) | Scan → Bestiário | espécie registrada |
| HUD de exploração | Scan → HUD | barra (visor e topo), segmentos [Marca][Habilidade 1][Habilidade 2], status, textos, painel de carta nova |

## Formulas

The **progresso_marcacao** formula is defined as:

`progresso = clamp(progresso + delta / tempo_marcar, 0, 1)` enquanto mira, com a criatura no visor, e segura Escanear; senão `progresso = max(0, progresso − taxa_esvaziar × delta)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| tempo_marcar | float (s) | 0,6–2,5 | data file | tempo segurando para marcar (protótipo: 1,2) |
| taxa_esvaziar | float (/s) | 0,2–2 | data file | quanto a barra esvazia fora da mira (protótipo: 0,5) |
| angulo_visor | float (°) | 6–20 | data file | tolerância em volta do eixo da mira (protótipo: 12) |
| alcance_marcar | float (m) | 15–40 | data file | 30 |
| alcance_marcar_ancia | float (m) | 6–14 | data file | 10 (anciãs; menor que a distância da beira até a anciã em cada segredo) |

**Output Range:** 0 a 1. Perder a mira (ou soltá-la) por 0,5 s no meio custa 0,25 da barra, não tudo (A2).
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

`atributo_capturado = min(100, round(atributo_especie × fator_estado))`; a Vida usa a mesma regra sem o teto de 100

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| atributo_especie | int | 0–100 | data file (`MonstroDados`) | valor de base da espécie |
| fator_estado | float | 0,7 / 1,0 / 1,1 | data file (constantes registradas) | ferida / normal / auge (auge = 1,1 fixo, A3) |

**Output Range:** 0 a 100 (Vida sem teto). A diferença entre a pior e a melhor carta de uma espécie é ~57% (0,7 → 1,1).
**Example:** Brasaurio Agilidade 70: ferida 49, normal 70, auge 77.

---

The **bonus_luta** formula (traço + Teste de Coragem, R8) is defined as:

`bonus_luta = min(bonus_luta_max, bonus_traco_ativo + bonus_animo)` e `atributo_na_luta = atributo_capturado × (1 + bonus_luta)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| bonus_traco | float | 0–0,2 | data file (constante registrada) | +0,10 |
| bonus_traco_ativo | float | 0 ou bonus_traco | calculated (uma vez, no início da luta) | `bonus_traco` se algum traço de período ou clima combina com o estado inicial do Cenário; 0 se não combina ou se o Cenário não tem traços (R14) |
| bonus_animo | float | −0,10 / 0 / +0,10 | `atributos-e-estado.md` | abalada / neutra / inspirada (A3); com a Calejada, nunca −0,10 (R8) |
| bonus_luta_max | float | 0,10 | data file (constante registrada, dona: `atributos-e-estado.md`) | teto conjunto de traço + Teste de Coragem (R8) |

**Output Range:** `bonus_luta` de −0,10 a +0,10, ou seja ×0,9 a ×1,1 sobre a carta. Em relação à espécie (R8): o
teto é **auge com traço = ×1,21** (1,1 × 1,1); a ferida abalada daria ×0,63 (0,7 × 0,9), mas a Calejada impede que a ferida
fique abalada, e ela fica em ×0,7.
**Example:** carta de auge, noturna (Agilidade 77) num Cenário que começa à noite → 84,7. Se ela também ficar
inspirada, continua 84,7 (teto de +10%). Se ficar abalada, 77 (+0,10 − 0,10).

> **Lente de sistemas (lean, Section D):** limites conferidos. `tempo_marcar` 0 marcaria na hora (fora da faixa
> mínima 0,6). Com o teto conjunto de +10% (R8), `fator_estado` × bônus de luta empilham até ×1,21 — é o maior
> número do sistema (o pilar *Combinação Vence Força* pede que a ressonância, no VS, continue valendo mais que
> isso). Nenhum laço infinito: só uma carta por espécie entra em cada luta.

## Edge Cases

- **If a criatura usar uma habilidade durante a marcação (antes de a barra encher)**: não conta (ainda não está marcada).
  O texto diz "Marque a criatura para registrar".
- **If a criatura usar a mesma habilidade duas vezes**: a segunda é ignorada ("já registrada").
- **If a habilidade for interrompida depois do anúncio**: conta para o scan, porque o anúncio foi visto e a habilidade
  começou (A3).
- **If o jogador soltar a mira com a criatura já marcada**: a marca continua; acompanhar não exige mirar (A2).
- **If o jogador apertar Escanear sem mirar**: nada acontece; Escanear só funciona enquanto mira (A2).
- **If a última habilidade for registrada no mesmo quadro de uma virada de período**: a ordem no quadro é fixa (R11):
  1. o Tempo e clima emite o sinal de virada;
  2. a IA de criatura recalcula o estado **no próprio sinal** (não espera o tick de 10 Hz);
  3. o Scan lê o estado e os traços **no fim do quadro**.
  A carta grava o período **novo** e o estado recalculado, vindos do mesmo instante.
- **If o estado mudar entre a 1ª e a última habilidade** (ex.: o clima vira para o favorito e ela entra no auge): vale o
  estado no instante da **última** habilidade (regra 10).
- **If a criatura estiver enfurecida quando o scan termina**: a fúria não dá auge (R8); o estado da carta segue o
  `indice_momento`. A fúria só faz a criatura reagir mais rápido e usar habilidades com mais frequência, o que acelera o
  scan.
- **If o explorador for derrotado com a criatura marcada**: o progresso dela se perde (regra 9).
- **If o scan terminar no mesmo quadro da derrota**: a conclusão tem prioridade e a carta fica com o jogador (R12).
  O painel de carta nova fica adiado e aparece **ao chegar ao Salão**; a carta também ganha o selo "NOVA" no Acervo.
- **If o scan terminar com a criatura ferida**: a carta sai com o traço Calejada (regra 10; R8).
- **If o jogador tentar levar duas cartas da mesma espécie para uma luta em equipe**: o Acervo recusa e explica (uma por espécie por luta).
- **If o jogador descartar a única carta de uma espécie**: pede confirmação (A6); as habilidades registradas continuam
  na coleção; a espécie continua no Bestiário.
- **If a espécie tiver só 1 habilidade**: o scan termina na primeira habilidade registrada após a marcação.
- **If a criatura estiver dormindo**: pode ser marcada, mas não usa habilidades até acordar (`ia-de-criatura.md`).
- **If o jogador marcar uma criatura e entrar no Salão**: a região é descarregada; progresso perdido (regra 9).
- **If a criatura estiver escondida no capim**: pode ser marcada se estiver no visor com linha de visão; a
  Câmera/Percepção não revelam a posição dela.
- **If a carta tiver traço "noite" e o Cenário começar à noite com chuva e o traço "chuva" também combinar**: +10%
  (não acumula, regra 14).
- **If os estados por rodada mudarem o clima da arena** (ex.: o Cenário começa limpo e chove na rodada 2): o bônus de
  traço não muda; ele foi avaliado no início da luta pelo estado inicial do Cenário (R14).
- **If a luta for no Santuário (ou em outro Cenário sem traços declarados)**: nunca há bônus de traço (R14).
- **If a carta tiver bônus de traço e o Teste de Coragem der inspirada**: o total fica em +10% (teto conjunto, R8).

## Dependencies

- **Depende de**: Dados de cartas e catálogo (dura), Tempo e clima (dura), Atributos e estado (dura),
  Habilidades inatas (dura: o Scan lê `poderes_assinatura` da espécie; A1), IA de criatura no mundo (dura).
  Usa: Câmera (mira e visibilidade), Entrada (Mirar e Escanear), Percepção (aviso de Alerta; A1).
- **Dependem deste**: Acervo (dura), Travessia e bloqueios (dura: o scan concluído ensina a chave do elemento, regra 12a), HUD de exploração (dura), Bestiário (VS, dura), Salvar e carregar (VS),
  Onboarding (VS). **Usa este**: Combate na Rede (atributos capturados via Atributos, bônus de traço; A1).
  Habilidades inatas não é dependente do Scan: é o Scan que depende dele (A1).
- **Mudanças em outros GDDs feitas junto com este**:
  - `dados-de-cartas.md`: `fator_estado` 0,7 / 1,0 / 1,1 deixa de ser proposta; várias cartas por espécie na
    coleção, **uma por espécie por luta**.
  - `atributos-e-estado.md`: o lutador começa **neutro** em relação à carta; só o Teste de Coragem (inspirada /
    abalada, A3) muda o lutador na luta; bônus de traço +10% com teto conjunto (R8); traço Calejada (R8).
  - `ia-de-criatura.md`: habilidade espontânea a cada **20–35 s** (protótipo).
  - `camera-terceira-pessoa.md`: obstáculos **transparentes**; só o terreno empurra a câmera (protótipo).

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- **Visor [ ]** de quatro cantos com contorno escuro; branco sem alvo, **verde** com a criatura enquadrada ou
  marcada; barra de marcação logo abaixo dele.
- "MARCADA!" e "REGISTRADO: [habilidade]" sobre a criatura, com som distinto para cada um; som curto de falha para
  "fora da tela".
- **Luz do scanner no mundo** (playtest de 2026-12-13, direção "2 + 4", `docs/gui-conceito/scanner-feixe-conceitos.jpg`;
  `EfeitoScanner`): enquanto marca, um feixe fino ciano sai do aparelho do pulso até a criatura e um anel
  holográfico com marcas sobe pelo corpo dela conforme a barra enche; ao marcar, o anel pulsa nos pés dela; a cada
  habilidade registrada, partículas voltam da criatura para o aparelho; ao concluir, o aparelho dá um clarão.
  Perder ou zerar apaga tudo. Só materiais aditivos (renderer Compatibility, sem luzes).
- A carta nova aparece com o **estado em destaque** (ferida apagada, auge com brilho) e os ícones dos traços; a
  carta ferida mostra o ícone do traço **Calejada** (R8).
- Comparação lado a lado (melhor carta atual da espécie × nova), com setas verdes/vermelhas por atributo.

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:scan-por-observacao` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- Marcar é **rápido e perdoa**: 1,2 s, a barra não zera ao perder a mira por um instante, e a assistência ajuda
  com a criatura em movimento.
- Acompanhar é **livre**: depois de marcar, as mãos ficam livres para provocar, fugir e se esconder.
- Cada registro é uma **pequena vitória** (o melhor momento do playtest foi ver "REGISTRADO").

## UI Requirements

- HUD: segmentos **[Marca] [Habilidade 1] [Habilidade 2]**, barra no topo e no visor, linha de status ("Marcada e na tela:
  falta ver 1 habilidade. Provoque!", "fora da tela", "longe demais: volte em 4 s").
- Tela da carta nova com a comparação; no Acervo, aviso de "uma por espécie por luta".
- Se o scan terminou no quadro da derrota, o painel de carta nova aparece ao chegar ao Salão, e a carta tem o selo
  "NOVA" no Acervo (R12).

> **📌 UX Flag — Scan por observação**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia |
|---|---|
| `prototypes/scan-observacao-concept/REPORT.md` | Validação (PROCEED), valores 1,2 s / 12° / 20° / 30 m / 35 m |
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções R5, R7, R8, R11, R12, R14, A1, A2, A3, A6 citadas no texto |
| `design/gdd/dados-de-cartas.md` | `ScanDados`, `fator_estado` (auge 1,1 fixo), uma carta por espécie por luta |
| `design/gdd/ia-de-criatura.md` | Anúncio de 0,6 s; estados; auge = índice 2, fúria só muda comportamento (R8); recálculo no sinal de virada (R11); habilidade espontânea 20–35 s |
| `design/gdd/tempo-e-clima.md` | Traços período/clima; ordem no quadro da virada (R11); estado inicial do Cenário (R14) |
| `design/gdd/atributos-e-estado.md` | Luta começa neutra; Teste de Coragem inspirada/abalada (A3); teto conjunto +10% e Calejada (R8) |
| `design/gdd/poderes-assinatura.md` | `poderes_assinatura` da espécie (A1); habilidades registradas viram deck e ecos |
| `design/gdd/camera-terceira-pessoa.md` | Visor a 40% da altura (A2); transparência |
| `design/gdd/entrada-e-controle.md` | Mirar (botão direito / LT) e Escanear (botão esquerdo / RT) (A2); MVP só PC (R5) |
| `design/gdd/fluxo-de-cenas.md` | Derrota, recarga da região, painel adiado no Salão (R12); Cenário sorteado (R7) |
| `design/gdd/arenas-e-locais-vivos.md` | Estado inicial do Cenário; estados por rodada (R14) |
| `design/gdd/pasta.md` | Uma carta por espécie por luta; selo "NOVA" (R12); descarte com confirmação (A6) |
| `design/gdd/game-concept.md` | Pilar *Momento Capturado* |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. 1–9 e 13–19 automatizáveis; 10–12 playtest/manual (como o do protótipo).

1. **GIVEN** a criatura a 20 m no visor com linha de visão, **WHEN** o jogador mira e segura Escanear 1,2 s, **THEN** ela fica marcada.
2. **GIVEN** a barra em 0,67, **WHEN** a criatura sai do visor (ou o jogador solta a mira) por 0,4 s, **THEN** a barra cai para 0,47 (±0,02) e volta a encher ao reenquadrar mirando (A2).
3. **GIVEN** a criatura a 35 m no visor, **WHEN** o jogador mira e segura Escanear, **THEN** a barra não enche (alcance de marcar 30 m).
3a. **GIVEN** a Abissarca anciã na ilhota e o explorador no píer (14 m), **WHEN** o jogador mira e segura Escanear, **THEN** a barra não enche e o visor mostra "chegue mais perto"; **AND** a 3 m, em cima da ilhota, marca.
4. **GIVEN** a criatura marcada e visível na tela a 20 m, **WHEN** ela anuncia uma habilidade, **THEN** a habilidade é registrada, mesmo sem mirar nem segurar Escanear.
5. **GIVEN** a criatura marcada fora do campo da câmera, **WHEN** ela anuncia uma habilidade, **THEN** não é registrada e aparece "fora da tela".
6. **GIVEN** a criatura marcada e em Alerta atacando, **WHEN** usa uma habilidade na tela, **THEN** é registrada.
7. **GIVEN** a criatura marcada e o explorador a 40 m, **WHEN** passam 5 s, **THEN** a marca se perde e as habilidades registradas continuam.
8. **GIVEN** uma espécie de 2 habilidades com Agilidade 70 no auge, **WHEN** a 2ª habilidade é registrada, **THEN** a carta tem Agilidade 77, estado auge e os traços do instante.
9. **GIVEN** o jogador já com uma carta normal da espécie, **WHEN** conclui um scan no auge, **THEN** fica com as duas cartas na coleção e vê a comparação; no Acervo, só uma delas pode ser escolhida para a luta.
10. **GIVEN** um jogador que nunca jogou, **WHEN** recebe só a explicação dos comandos, **THEN** completa um scan de 2 habilidades (meta do protótipo: aprendido rapidamente, inclusive por uma criança).
11. **GIVEN** a criatura andando, **WHEN** o jogador marca com mouse ou controle, mirando e girando a câmera enquanto segura Escanear, **THEN** consegue encher a barra (assistência ativa) (R5).
12. **(interação) GIVEN** uma carta noturna e um Cenário cujo estado inicial é noite, **WHEN** a luta começa, **THEN** os atributos do lutador são os capturados × 1,1.
13. **GIVEN** a criatura no visor a 20 m, **WHEN** o jogador segura Escanear sem mirar, **THEN** a barra não enche (A2).
14. **(interação) GIVEN** uma criatura marcada com 1 habilidade faltando, de espécie com período favorito noite e clima favorito chuva, numa região cujo único clima com peso > 0 é chuva, **WHEN** a última habilidade é registrada no mesmo quadro da virada para a noite, **THEN** a carta tem traço noite e estado auge (R11).
15. **(interação) GIVEN** uma criatura marcada com 1 habilidade faltando, **WHEN** a última habilidade é registrada no mesmo quadro da derrota do explorador, **THEN** a carta está na coleção com o selo "NOVA" e o painel de carta nova aparece ao chegar ao Salão (R12).
16. **GIVEN** uma luta com bônus de traço ativo (Cenário começa limpo, carta com traço limpo), **WHEN** a rodada 2 muda o clima da arena para chuva, **THEN** o bônus de +10% continua; **e GIVEN** uma luta no Santuário, **THEN** nenhuma carta recebe bônus de traço (R14).
17. **GIVEN** uma carta com bônus de traço ativo, **WHEN** o Teste de Coragem dá inspirada, **THEN** os atributos ficam em capturados × 1,1, não × 1,2 (R8).
18. **GIVEN** uma criatura ferida marcada com 1 habilidade faltando, **WHEN** a última habilidade é registrada, **THEN** a carta tem estado ferida e o traço Calejada (R8).
19. **GIVEN** uma criatura enfurecida com `indice_momento` = 1, **WHEN** o scan termina, **THEN** a carta tem estado normal, não auge (R8).

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| A motivação de buscar o auge funciona quando a carta tem uso na luta? (não avaliada no protótipo) | Vertical slice | Vertical Slice |
| Scan de Cenário e de item: tempos (3 s / 1,2 s) e onde ficam os pontos | GDD de Progressão de regiões / level design | Vertical Slice |
| Itens deveriam ter "momento" (estado) também? | William | Vertical Slice |
| ~~Derrota no quadro da conclusão (R12) no código?~~ **Decidido pelo Claude, 2026-12-12**: `Scan.processar_derrota()` conclui a carta pendente antes de zerar; a raiz da Região chama na derrota (AC 15 coberto por `tests/integration/percepcao/derrota_explorador_test.gd`) | — | — |
