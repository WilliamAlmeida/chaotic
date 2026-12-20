# Habilidades inatas

> **Status**: Designed (aguardando `/design-review`)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Kit Multiuso; Combinação Vence Força; Momento Capturado (a habilidade é registrada ao ser vista)
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Cada espécie tem 1 ou 2 **habilidades inatas**, e cada habilidade tem três usos: **combate** (dano e controle),
**terreno** (queimar, quebrar, encharcar, erguer, soprar) e **movimento** (investir, saltar alto,
planar, ponte). Na luta, a criatura usa as próprias habilidades no LT/L3 e monta a mão com **habilidades
escaneadas de outras criaturas**. No mundo, o explorador leva até 3 dessas habilidades como **ecos** no
scanner e usa só os usos de terreno e movimento para abrir caminhos.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Dados de cartas e catálogo, Atributos e estado da criatura`

## Overview

As habilidades são a "voz" de cada criatura: o que ela faz de especial, no mundo e na Rede. O jogador as
descobre observando (o Scan registra uma habilidade quando vê a criatura usá-la) e depois as usa de três
jeitos. A criatura que ele virou na Rede luta com suas **habilidades inatas**, sempre disponíveis com
recarga, e com uma **mão de cartas** montada a partir de habilidades que ele escaneou de **outras**
espécies: é aí que a Formação vira combinação (pilar *Combinação Vence Força*). No mundo, o explorador
projeta essas mesmas habilidades como **ecos** para queimar espinheiros, encher poços e saltar bordas
altas (pilar *Kit Multiuso*). Este GDD substitui as **cartas de Ataque genéricas** do protótipo: elas
passam a ser habilidades com origem numa espécie.

## Detailed Design

### Core Rules

**A habilidade**

1. **Uma habilidade** é um recurso de dados (`PoderDados`, que substitui `AtaqueDados`) com:
   - **origem**: a espécie que a tem como habilidade inata (ou "Rede", para as habilidades neutras iniciais);
   - **uso de combate**: arquétipo (`projetil`, `area`, `investida`, `salto`), dano base, bônus por elemento, condição (Duelo/Requisito/Brecha) e efeito — o mesmo modelo das cartas atuais;
   - **uso de terreno**: um efeito da lista fechada (regra 5) com alcance e raio;
   - **uso de movimento**: um efeito da lista fechada (regra 6), ou nenhum;
   - **custo** (0–5) para o orçamento do deck;
   - **recarga base** (6–12 s, A3) quando usada como habilidade inata.
2. **Habilidade inata.** Cada espécie tem **1 ou 2** habilidades inatas (decisão de 2026-11-15). Toda espécie tem pelo menos 1.
3. **Registro.** Uma habilidade entra na coleção do jogador quando o **Scan** registra o jogador vendo a criatura usá-la (regras de leitura no GDD de Scan). Uma habilidade interrompida **depois do anúncio** conta como vista, porque o anúncio apareceu e a habilidade começou (A3). A habilidade é **conhecimento**: registrada uma vez, fica para sempre e não tem variação de momento (a variação de momento fica na carta de criatura, `ScanDados`).
4. **Habilidades básicas.** Todo jogador começa com **3 habilidades básicas** neutras, sem elemento e sem uso de terreno ou movimento relevante: um projétil, uma área e uma investida. Elas garantem o deck mínimo de 3 antes dos primeiros scans (mesmo princípio da carta de Cenário Santuário, `fluxo-de-cenas.md`). São uma exceção do MVP ao pilar *Kit Multiuso*: podem ser só de combate (A8).

**Os usos**

5. **Efeitos de terreno** (lista fechada; o cenário marca o que reage a cada um):

   | Efeito | Elemento típico | No cenário |
   |---|---|---|
   | incendiar | Brasa | queima capim e espinheiro (abre passagem, remove esconderijo), acende tochas, ilumina caverna por 20 s. Capim **em chamas** é perigo: tira **10 de Fôlego/s** de quem está dentro (R13a); capim em chamas e capim queimado **não escondem** (R13b); o capim queimado **volta quando a região é recarregada** (R13c). Com chuva, o fogo apaga em 5 s (A3) |
   | quebrar | Pedra | destrói rocha frágil e obstáculos destrutíveis |
   | encharcar | Maré | apaga fogo, enche poço (vira plataforma flutuante), torna o chão escorregadio |
   | erguer | Pedra | cria um pilar de pedra temporário (8 s): degrau, cobertura ou bloqueio |
   | soprar | Tempestade | dispersa névoa (a névoa fica **aberta por 30 s**, A3; névoa aberta **não esconde**, R13b), move objetos leves, acende/apaga chamas pequenas |

6. **Efeitos de movimento** (lista fechada):

   | Efeito | O que permite |
   |---|---|
   | investir | avançar até 6 m em linha reta, cruzando vãos de até 5,5 m (só do chão firme) |
   | saltar_alto | alcançar bordas de até 4 m (a escalada normal vai até 1,8 m; 1,2 m no protótipo) (só do chão firme) |
   | planar | descer devagar: quedas com planar não causam dano |
   | ponte | cria uma passarela temporária (8 s) sobre água funda, até 8 m |
   | nenhum | a habilidade não tem uso de movimento |

7. **Kit multiuso.** Toda habilidade inata tem uso de combate **e** uso de terreno; o de movimento é opcional (pilar *Kit Multiuso*: "entre uma habilidade nova só de dano e uma com uso de terreno, escolhemos a de terreno").

**Na luta (Rede)**

8. **Habilidade inata no LT / L3.** A primeira habilidade inata fica no **LT** (E no teclado); a segunda, quando existe, no **L3** (F no teclado) (`entrada-e-controle.md`).
9. **Recarga da habilidade inata.** Após o uso, a habilidade inata recarrega por `recarga_poder` (Formulas), encurtada pela Mente com o mesmo fator das cartas. Não há cargas: ela sempre volta. A recarga base vai de **6 a 12 s**, comparável às cartas médias e caras (A3). A **2ª habilidade inata** (L3) tem recarga **×1,5** (A3). A habilidade inata fica pronta no início de cada rodada, inclusive numa rodada refeita (R15).
10. **Terreno também na luta.** Usada na arena, a habilidade aplica o uso de **combate** e o uso de **terreno** (ex.: a Rajada de Brasa fere o oponente e incendeia o capim da arena), conforme o que a arena tem (GDD de Arenas e cenários vivos). O uso de movimento vale na luta só quando faz sentido no arquétipo (investir e saltar_alto já deslocam; planar e ponte não têm efeito na arena no MVP).
11. **Deck da mão.** O deck da mão (LB / Y / RB) é feito de habilidades registradas de **outras espécies** e das habilidades básicas:
    - **3 a 8 cartas**, **orçamento de 20** pontos (substitui a regra antiga de 6–10, decisão de 2026-11-15; R4);
    - no máximo **uma cópia** de cada habilidade;
    - **não** pode conter uma habilidade inata da própria espécie da criatura (ela já a tem no LT/L3).
11a. **Cartas exclusivas da espécie (2026-12-20).** Além das 1 a 2 habilidades inatas, uma espécie pode ter **cartas exclusivas** (`MonstroDados.cartas_exclusivas`, `PoderDados.exclusiva`): cartas do deck da mão que **só a própria espécie** pode levar (o contrário da inata, que não entra no deck dela). Cada uma tem animação própria da criatura. O jogador ganha **uma por scan repetido**: ao concluir o scan de uma criatura cujas habilidades inatas ele já tinha registrado, entra a primeira exclusiva que ainda não tem (`RegrasScan.exclusiva_a_ganhar`). A Pasta recusa a exclusiva no deck de outra espécie (motivo "carta exclusiva de outra espécie") e o deck sugerido só a usa na dona. Valores copiados de cartas parecidas; o equilíbrio fica para depois.
12. **Mão.** A mão de 3, a reposição e a recarga das cartas seguem o sistema Cartas de Ataque e mão (fórmula atual: `(2,8 + custo × 1,1) × fator_mente`). As cartas usadas vão para o descarte e, **a cada rodada**, monte, descarte e mão são reembaralhados juntos (R1, `cartas-e-mao.md`).
13. **Dano e condições.** O dano de uma habilidade (habilidade inata ou carta) segue o Combate: `dano_base + bônus elemental (se o monstro tem o elemento) + bônus do Local`, condições e efeitos como hoje (`atributos-e-estado.md`, `dados-de-cartas.md`).

**No mundo (exploração)**

14. **Ecos.** O explorador equipa até **3 habilidades registradas** como **ecos** no scanner (qualquer habilidade registrada: habilidades inatas de espécies escaneadas e as da Rede).
15. **Usar e trocar um eco.** LB / Q usa o eco ativo. **Tocar** RB / roda do mouse passa para o próximo dos equipados (1, 2 e 3 escolhem direto no teclado). **Segurar** RB, LB ou Q abre a **roda de ecos** com todas as habilidades registradas que servem de eco; o tempo desacelera para 30%, aponta-se com o analógico ou o mouse e soltar equipa a apontada: se já está equipada, vira a ativa; se há lugar vago, entra nele; com os 3 cheios, entra no lugar da ativa. Ao registrar uma habilidade nova com os ecos cheios, nenhum eco sai sozinho: o HUD avisa "Eco novo: X. Segure … para equipar". (Playtest de 2026-12-12: "trocar no jogo mesmo, com LB e RB"; substitui o equipar no Acervo.)
16. **Só terreno e movimento.** No mundo, o eco aplica **apenas** os usos de terreno e movimento, com **alcance de 12 m** (A3). O uso de combate fica desligado: ecos **não causam dano a criaturas**. Isso impede enfraquecer uma criatura com uma habilidade para conseguir um scan barato (o "ferida" vem de outras causas) e mantém a fantasia de explorar sem lutar.
17. **Eco como estímulo (A3).** Usar um eco emite **um** estímulo do tipo **elemento** (o contrato é da Provocação, `provocacao-e-estimulos.md`), com origem no **ponto do eco** (onde o efeito acontece), não no explorador. O eco é "provocação forte" se explodir a até **~3 m** de uma criatura. Abrir um bloqueio com um eco emite **só** o estímulo do eco, não dois.
18. **Recarga no mundo.** Cada eco tem recarga fixa de **3 s** no mundo (sem fator de Mente: o explorador não tem atributos).
19. **Habilidade de criatura selvagem no mundo (R13d, A5).** Quando uma criatura selvagem usa uma habilidade no mundo, ela aplica o **uso de terreno** como na luta (ex.: incendiar queima o capim em volta). É assim que as criaturas abrem caminhos (`travessia-e-bloqueios.md`, regra 12). No MVP, a habilidade de uma criatura **não é estímulo** para outras criaturas (sem cadeias, A5).

### States and Transitions

| Estado (por habilidade) | Entra quando | Sai quando |
|---|---|---|
| Pronta | Fim da recarga; início de cada rodada, inclusive a refeita (ver iniciativa; R15) | Usada |
| Executando | Usada (duração do arquétipo ou do efeito) | Fim da execução; interrupção (atordoado, derrota) |
| Recarregando | Fim da execução | Fim da recarga |

**Iniciativa** (`atributos-e-estado.md`): quem perde a iniciativa começa com a mão recarregando 2,5 s; a **habilidade inata começa pronta** para os dois (é a identidade da criatura, disponível desde o primeiro segundo). *(Decisão proposta neste GDD.)*

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Dados de cartas e catálogo | Este define | `PoderDados` (substitui `AtaqueDados`); espécie ganha `poderes_assinatura` (1–2); coleção do jogador ganha `poderes_registrados` e `ecos_equipados` (até 3) |
| Atributos e estado | Atributos → Este | fator de Mente para a recarga; elementos da criatura para o bônus |
| Combate na Rede | Este → Combate | usos de combate (dano, condição, arquétipo) |
| Cartas de Ataque e mão | Este → Mão | as cartas da mão são habilidades; deck 3–8, orçamento 20 (R4) |
| Scan por observação | Este → Scan | o Scan lê `poderes_assinatura` da espécie e registra uma habilidade quando a vê em uso (A1) |
| Travessia e bloqueios | Este → Travessia | efeitos de terreno e movimento (do eco e das criaturas selvagens, R13d); a Travessia define quais obstáculos cada efeito abre |
| Arenas e cenários vivos | Este → Arenas | efeitos de terreno usados na luta |
| Provocação / Percepção | Este → Provocação | um estímulo `elemento` por eco, com origem no ponto do eco (A3); capim em chamas, queimado e névoa aberta não escondem (R13b) |
| Movimento do explorador | Este → Movimento | capim em chamas tira 10 de Fôlego/s (R13a); planar anula o dano de queda |
| IA de criatura no mundo | Este → IA | a criatura selvagem usa suas próprias habilidades (combate contra o explorador, terreno no mundo, R13d) — a IA decide quando; habilidades de criaturas não são estímulos (A5) |
| IA de duelista na Rede | Este → IA de duelista | habilidades inatas e recargas para a decisão tática (A1) |
| Acervo e Formação (loadout) | Este → Acervo | validação do deck e dos ecos |
| Entrada e controle | Entrada → Este | LT, L3 (luta); LB apertar / segurar (mundo) |
| HUD de luta / HUD de exploração | Este → HUDs | ícones e recargas das habilidades inatas; eco ativo e recarga de 3 s |

## Formulas

The **recarga_poder** formula is defined as:

`recarga_poder = recarga_base × mult_slot × max(0,4; 1 − mente × 0,004)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| recarga_base | float (s) | 6–12 | data file (habilidade) | recarga da habilidade inata sem Mente |
| mult_slot | float | 1 / 1,5 | data file (constante) | 1 para a 1ª habilidade inata (LT); **1,5** para a 2ª (L3) (A3) |
| mente | float | 0–100 | calculated (atributos do lutador) | Mente da criatura (com equipamento e bônus de luta) |

**Output Range:** com recarga_base 6–12 s e a faixa de Mente do elenco (40–96): 1ª habilidade inata de 3,7 s a 10,1 s; 2ª habilidade inata de 5,5 s a 15,1 s. Com Mente ≥ 150 (impossível hoje) o fator para em 0,4.
**Example:** habilidade de 9 s numa criatura com Mente 63 → 9 × (1 − 0,252) = 6,7 s; a mesma habilidade como 2ª habilidade inata → 9 × 1,5 × 0,748 = 10,1 s.
> Mesmo fator das cartas (`atributos-e-estado.md`): Mente encurta tudo igualmente. A recarga base de 6–12 s é comparável às cartas médias e caras (antes da Mente: custo 3 = 6,1 s; custo 5 = 8,3 s) (A3).

---

The **validade_deck** formula is defined as:

`deck_valido = (3 ≤ n_cartas ≤ 8) ∧ (Σ custo ≤ 20) ∧ (sem cópias) ∧ (nenhuma carta é assinatura da espécie do monstro)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| n_cartas | int | 0–8 | calculated | cartas no deck |
| custo | int | 0–5 | data file (habilidade) | custo de cada habilidade |
| deck_min / deck_max | int | 3 / 8 | data file | limites do deck (constantes registradas) |
| orcamento | int | 20 | data file | orçamento do deck (constante registrada) |

**Output Range:** verdadeiro ou falso. Com as 3 habilidades básicas (custo 1 cada), o deck inicial vale 3 cartas / 3 pontos.
**Example:** 6 cartas de custo 3 + 1 de custo 2 = 20 pontos, 7 cartas → válido; trocar a de custo 2 por uma de custo 3 → 21 pontos → inválido.

---

The **alcance_movimento** values are defined as constants of the effect list:

`investir: 6 m (vão até 5,5 m) · saltar_alto: borda até 4 m · ponte: até 8 m por 8 s · erguer: pilar de 2 m por 8 s · incendiar (luz): 20 s · soprar (névoa aberta): 30 s · alcance do eco: 12 m` (A3)

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| cada valor acima | float | ±50% do valor | data file | tuning por efeito (a Travessia usa esses números para desenhar obstáculos) |

**Output Range:** como listado; a Travessia **não** pode criar obstáculos que exijam mais que esses valores.
**Example:** um vão de 6 m só é atravessável com ponte (não com investir, que vai até 5,5 m). Investir e saltar_alto
só saem com os pés no chão firme (`travessia-e-bloqueios.md`, regra 4; playtest de 2026-12-13).

> **Lente de sistemas (lean, Section D):** limites conferidos. Mente 0 → fator 1 (recarga cheia); a recarga nunca é zero (mínimo 0,4 × 6 = 2,4 s). Deck com 0 cartas é impossível (mínimo 3, e o kit inicial garante 3). Laço positivo possível: uma criatura de Mente alta com habilidade inata de recarga baixa pode encadear a habilidade a cada ~2,5 s — o teto de 0,4 e a faixa de recarga_base ≥ 6 s limitam; vigiar no `/balance-check`.

## Edge Cases

- **If a espécie da criatura não tiver nenhuma habilidade inata nos dados**: erro de dados; a espécie não pode ser usada no Acervo até ter pelo menos 1 (regra 2).
- **If o jogador tentar pôr no deck a habilidade inata da própria espécie**: o Acervo recusa e explica (regra 11).
- **If o deck ficar inválido ao trocar de criatura** (a nova criatura tem como habilidade inata uma habilidade que está no deck): a carta é retirada do deck automaticamente e o Acervo avisa; se o deck cair abaixo de 3, o **Lutar** da Preparação fica bloqueado até corrigir. **Desafiar** continua abrindo a Preparação (A6).
- **If o jogador usar um eco sem nenhum eco equipado**: nada acontece e um som curto de "sem eco" toca.
- **If um eco com uso de movimento "nenhum" e terreno sem alvo for usado** (ex.: quebrar no ar livre): o efeito visual acontece, a recarga de 3 s começa, nada no cenário muda.
- **If o explorador usar planar e pousar**: a queda não causa dano mesmo acima de 12 m (`movimento-do-explorador.md`, regra 11 tem exceção para planar).
- **If a ponte ou o pilar erguido sumirem com o explorador em cima**: ele cai normalmente (aplica dano de queda se a altura passar de 5 m; água funda: volta à borda).
- **If um eco atingir uma criatura**: nenhum dano; a criatura recebe o estímulo `elemento` do eco, que é provocação forte por ter explodido a até ~3 m dela (regras 16–17, A3).
- **If um eco abrir um bloqueio** (ex.: queimar um espinheiro): emite só o estímulo do eco, com origem no ponto do eco; o bloqueio aberto não gera um segundo estímulo (A3).
- **If o explorador estiver escondido no capim que pega fogo**: perde o "escondido" na hora e perde 10 de Fôlego por segundo enquanto estiver dentro do capim em chamas (R13a, R13b).
- **If o explorador voltar a uma região onde queimou o capim**: depois de recarregada a região, o capim volta (R13c); caminhos abertos de Travessia continuam abertos.
- **If o eco incendiar usado com chuva**: o fogo apaga em 5 s; a chuva prevalece sobre o capim seco (A3).
- **If uma criatura selvagem usar uma habilidade de terreno perto de outra criatura**: o terreno muda (R13d), mas a habilidade não é estímulo para a outra criatura (A5).
- **If a 2ª habilidade inata for usada**: recarrega com `mult_slot` 1,5 (A3).
- **If o lutador for atordoado durante a execução da habilidade inata**: a execução é interrompida e a recarga começa cheia (a habilidade foi gasta).
- **If os dois lutadores usarem efeitos de terreno opostos no mesmo ponto** (incendiar e encharcar): vale o último a chegar; encharcar apaga o fogo, incendiar não queima chão encharcado por 10 s.

## Dependencies

- **Depende de**: Dados de cartas e catálogo (dura: formato `PoderDados`, espécie, coleção), Atributos e estado da criatura (dura: Mente, elementos).
- **Dependem deste** (A1, conforme o `systems-index.md`): Combate na Rede, IA de criatura no mundo (as criaturas usam as próprias habilidades), Scan por observação (lê `poderes_assinatura` e registra habilidades), Travessia e bloqueios (efeitos de terreno e movimento).
- **Usam este** (leitura opcional, A1): Cartas de Ataque e mão (as cartas são habilidades), Arenas e cenários vivos (terreno na luta), Provocação e estímulos (eco como estímulo), Acervo (montagem do deck e dos ecos), IA de duelista na Rede, HUD de luta e HUD de exploração.
- **Usa**: Entrada e controle (LT, L3, LB/Q), Movimento do explorador (escalada, queda e Fôlego que os efeitos estendem).
- **Mudanças em outros GDDs** feitas junto com este:
  - `dados-de-cartas.md`: `AtaqueDados` → `PoderDados`; deck **3–8, orçamento 20** (sai de "em revisão"); espécie ganha `poderes_assinatura`.
  - `entrada-e-controle.md`: LT confirmado para a 1ª habilidade, L3 / F para a 2ª; LB / Q tocar usa o eco, segurar abre o seletor.
  - `movimento-do-explorador.md`: planar anula o dano de queda.

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- Cada efeito de terreno tem uma leitura visual própria no cenário (fogo que se espalha no capim, rocha rachando, água subindo no poço, pilar surgindo, névoa abrindo).
- O que pode reagir a um efeito leva a **marca dourada** de acionável (âncora "Anime legível") e, com o eco ativo, um brilho na cor do elemento do eco.
- Habilidade inata na luta: um efeito de "carga" no corpo da criatura ao usar (aviso para o oponente, pilar *Leitura no Grande*).
- Os ecos no mundo usam a mesma animação de arquétipo, com o visual "fantasmagórico" do scanner (projeção do Eco), para diferenciar da criatura real.
  - **Disparo (playtest de 2026-12-13, direção "1 + 3", `docs/gui-conceito/eco-disparo-conceitos.jpg`):** o braço do
    scanner sobe e dá um tranco; o aparelho do pulso dispara um projétil fantasma na cor do elemento (núcleo claro,
    casca na cor, rastro de partículas), num arco leve, a 30 m/s. No ponto do eco acende um **selo de runas** no chão
    (o raio do efeito) e o impacto da própria habilidade irrompe dele (o mesmo desenho da luta, no chão do mundo).
    Salto alto, avanço e planar têm um impulso no pé do explorador. O som de lançamento e o de impacto são os da
    habilidade. Eco que não sai (recarga, sem chão firme) solta uma faísca cinza no aparelho.
  - **HUD:** a recarga, que é uma só, escurece todas as cartas e a roda; a carta e a roda mostram os dois usos
    (terreno em cima, movimento menor embaixo).

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:poderes-assinatura` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- A habilidade inata é o "golpe grande" da criatura: aviso claro, compromisso de animação e impacto forte (pilar *Leitura no Grande*).
- Usar um eco no mundo responde **na hora** (sem carga); o resultado no cenário é visível em menos de 0,5 s.
- O seletor radial de ecos desacelera o tempo para 30% e fecha ao soltar: trocar não deve custar a vida numa fuga.

## UI Requirements

- HUD de luta: ícone(s) da habilidade inata junto ao LT/L3 com a recarga circular.
- HUD de exploração: eco ativo e os outros dois equipados; recarga de 3 s.
- Seletor radial de ecos (segurar LB / Q).
- Acervo: abas "Habilidade inata" (só leitura), "Deck" (3–8, orçamento 20) e "Ecos" (até 3), com os motivos de bloqueio.

> **📌 UX Flag — Habilidades inatas**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/game-concept.md` | Pilar *Kit Multiuso*; exemplos Rajada de Brasa, Investida, Pulso de Maré |
| `design/gdd/dados-de-cartas.md` | `PoderDados` (A3), `CondicaoDados`, `poderes_assinatura`, deck (3–8, orçamento 20, R4) |
| `design/gdd/atributos-e-estado.md` | Fator de Mente da recarga; elementos; iniciativa |
| `design/gdd/entrada-e-controle.md` | LT / L3 na luta; LB / Q no mundo |
| `design/gdd/movimento-do-explorador.md` | Escalada até 1,8 m (saltar_alto vai até 4 m); queda e planar; água funda (ponte); Fôlego no capim em chamas (R13a) |
| `design/gdd/fluxo-de-cenas.md` | Kit inicial (Santuário); Acervo no Salão (R3) |
| `design/gdd/cartas-e-mao.md` | Mão de 3, descarte e reembaralho a cada rodada (R1) |
| `design/gdd/provocacao-e-estimulos.md` | Contrato do estímulo `elemento` do eco (A3) |
| `design/gdd/percepcao-e-furtividade.md` | Capim em chamas/queimado e névoa aberta não escondem (R13b) |
| `design/gdd/travessia-e-bloqueios.md` | Obstáculos abertos por efeito; criaturas abrem caminhos (regra 12, R13d) |
| `design/gdd/ia-de-criatura.md` | Criatura selvagem usa habilidades no mundo; habilidades não são estímulos (A5) |
| `design/gdd/gdd-cross-review-2026-11-15.md` | Origem das resoluções R1, R3, R4, R13, R15, A1, A3, A5, A6, A8 |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. Os critérios 1–8, 13, 16 e 17 pedem teste automatizado; 9–12, 14 e 15 pedem playtest ou captura de tela.

1. **GIVEN** uma criatura com Mente 63 e habilidade inata de recarga_base 9 s, **WHEN** ela usa a habilidade inata, **THEN** ela volta a ficar pronta em 6,7 s (±0,1); com Mente 0, em 9,0 s.
2. **GIVEN** uma espécie com 2 habilidades inatas, **WHEN** a luta começa, **THEN** a primeira está no LT e a segunda no L3, ambas prontas (inclusive para quem perdeu a iniciativa); usada com Mente 63 e recarga_base 9 s, a do L3 volta em 10,1 s (±0,1) (A3).
3. **GIVEN** um deck de 7 cartas e 20 pontos, **WHEN** o jogador tenta adicionar uma 8ª carta de custo 1, **THEN** o Acervo recusa por orçamento; com um deck de 8 cartas e 15 pontos, recusa por tamanho.
4. **GIVEN** uma criatura da espécie X, **WHEN** o jogador tenta pôr a habilidade inata de X no deck, **THEN** o Acervo recusa e mostra o motivo.
5. **GIVEN** um jogador novo, **WHEN** ele abre o Acervo pela primeira vez, **THEN** tem as 3 habilidades básicas e o deck inicial é válido (3 cartas).
6. **GIVEN** o explorador com o eco "incendiar" ativo e uma criatura no alcance (até 12 m), **WHEN** ele usa o eco a até 3 m dela, **THEN** a criatura não perde vida e recebe **um** estímulo `elemento` com origem no ponto do eco, classificado como provocação forte (A3).
7. **GIVEN** 3 ecos equipados, **WHEN** o jogador segura LB, **THEN** o seletor radial abre, o tempo fica em 30% e soltar sobre um eco o torna ativo.
8. **GIVEN** um eco usado no mundo, **WHEN** o jogador tenta usar de novo, **THEN** só funciona após 3 s.
9. **GIVEN** um espinheiro marcado como inflamável, **WHEN** o explorador usa um eco com incendiar, **THEN** o espinheiro queima e a passagem abre em menos de 0,5 s de reação visual.
10. **GIVEN** um vão de 5,2 m, **WHEN** o explorador usa um eco com investir na direção do vão, do chão, **THEN** ele cruza; no ar, o eco não sai.
11. **GIVEN** uma luta numa arena com capim, **WHEN** o lutador usa uma habilidade inata de Brasa com incendiar perto do capim, **THEN** o oponente sofre o dano do uso de combate e o capim pega fogo.
12. **(interação) GIVEN** o Scan registra uma habilidade ao ver uma criatura usá-la, **WHEN** o jogador abre o Acervo, **THEN** a habilidade aparece disponível para o deck (se não for habilidade inata da criatura atual) e para os ecos.
13. **(A3) GIVEN** um espinheiro inflamável, **WHEN** o explorador o queima com um eco, **THEN** a Provocação recebe exatamente 1 estímulo, com origem no espinheiro.
14. **(R13) GIVEN** o explorador escondido no capim, **WHEN** o capim pega fogo, **THEN** ele deixa de estar escondido no mesmo quadro e perde 10 de Fôlego por segundo enquanto está dentro; ao recarregar a região, o capim queimado volta.
15. **(R13d) GIVEN** uma criatura selvagem com habilidade de incendiar perto de capim, **WHEN** ela usa a habilidade no mundo, **THEN** o capim pega fogo como na luta, e nenhuma outra criatura recebe estímulo dessa habilidade (A5).
16. **(R15) GIVEN** uma habilidade inata recarregando no fim de uma rodada, **WHEN** começa a rodada seguinte ou uma rodada refeita, **THEN** ela está pronta.
17. **(A6) GIVEN** um deck que caiu para 2 cartas ao trocar de criatura, **WHEN** o jogador usa Desafiar, **THEN** a Preparação abre, mas o Lutar fica bloqueado até o deck voltar a 3.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| ~~Distribuição dos 24 ataques do protótipo como habilidades inatas das 15 espécies (1–2 cada) e quais viram habilidades básicas~~ **Resolvida em 2026-11-22**: cada espécie tem 2 habilidades inatas novas e os 24 ataques ficam como cartas comuns da Rede (`design/conteudo/bestiario.md`). | Design de conteúdo (William + Claude) | Feito |
| Valores dos efeitos (6 m, 4 m, 8 s, 20 s) servem para o desenho das regiões? | GDD de Travessia / level design | Antes do MVP |
| A habilidade inata começar pronta para os dois, ignorando a iniciativa, enfraquece demais o Cenário? | `/balance-check` | MVP |
| Uma habilidade registrada pode ter variante (ex.: vista no auge = mais forte)? Hoje não. | William | Vertical Slice |
| ~~Usos de terreno e movimento de cada habilidade inata~~ **Decidido pelo Claude, 2026-12-12**: pelo elemento (Brasa incendiar, Pedra quebrar ou erguer, Maré encharcar, Tempestade soprar) e pelo arquétipo (investida investir, salto saltar_alto; as voadoras planam), seguindo o nome quando ele contradiz o bônus (Coro de Brasas e Risco Incandescente incendeiam; Maré Baixa encharca; Passo de Vendaval sopra). Resultado: incendiar 9, soprar 8, quebrar 6, encharcar 5, erguer 2 (Pilar Erguido, Prisma Fincado); investir 7, saltar_alto 4 (Âncora Viva, Bote na Fumaça, Mergulho em Brasa, Miragem Cortante), planar 2 (Rasante, Pena Cadente), ponte 2 (Maré Baixa, Pérola Guia). Campo novo `PoderDados.uso_terreno`; o de movimento é `efeito_movimento`; números de combate intocados | — | — |
| ~~Seletor radial de ecos no protótipo~~ **Decidido com o William, 2026-12-12**: regra 15 (RB troca, segurar abre a roda de ecos a 30%, escanear com os ecos cheios não tira nenhum) | — | — |
| ~~Equipar ecos sem a aba Ecos do Acervo~~ **Decidido pelo Claude, 2026-12-12** (provisório): ao concluir um scan, cada habilidade nova com uso de travessia entra como eco no lugar vago; com 3 equipados, no lugar do mais antigo (`Colecao.ecos`, escrita por `Jogo.definir_ecos`) | — | — |
| ~~Como o saltar_alto pousa na borda~~ **Decidido pelo Claude, 2026-12-12**: sobe reto até ~4,35 m, paira 0,25 s no alto e avança a 4 m/s; investir avança a 16 m/s sem gravidade (6 m); planar segura a queda em 2,2 m/s; ponte 1,6 m de largura (`dados/ajustes/travessia.tres`) | — | — |
