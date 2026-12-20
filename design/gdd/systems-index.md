# Systems Index: Ecos de Aetheris

> **Status**: Draft
> **Created**: 2026-11-15
> **Last Updated**: 2026-11-15 (todos os 21 sistemas do MVP Designed; revisão cruzada `gdd-cross-review-2026-11-15.md` com FAIL e resoluções aplicadas no mesmo dia)
> **Source Concept**: design/gdd/game-concept.md

---

## Overview

Ecos de Aetheris tem duas metades ligadas pelo Acervo de scans: a **exploração** de regiões compactas
de Teralume, onde o jogador escaneia criaturas, itens e cenários sem precisar lutar, e o **duelo na
Rede**, onde ele vira a criatura escaneada e luta com ela. Os sistemas se dividem assim: uma fundação
de dados (cartas como Resources), entrada, fluxo de cenas e tempo/clima; um núcleo de atributos,
câmera, movimento e habilidades inatas que servem aos dois lados; e as camadas de exploração
(percepção, provocação, IA de criatura, scan, travessia) e de duelo (combate, mão de cartas, arenas
vivas, IA de duelista). Os pilares que mais pesam na ordem são *Momento Capturado* (o scan copia o
estado do momento, por isso Tempo e clima e Atributos e estado vêm cedo) e *Kit Multiuso* (as
habilidades inatas são um gargalo de que combate, IA, scan e travessia dependem).

Sistemas marcados com 🔷 **já existem em código** no `prototipo/`. O GDD deles é escrito por
documentação reversa (`/reverse-document design prototipo/scripts/...`) e depois ajustado ao conceito
novo. Os demais são design do zero.

**Por sistema (MVP):**
- **Dados de cartas e catálogo** 🔷: Resources tipados de criatura, habilidade (`PoderDados`), equipamento, Cântico (VS), cenário, facção e NPC, mais o catálogo. Agora precisa também do formato da carta escaneada (atributos e traços do momento).
- **Entrada e controle** 🔷: teclado/mouse e controle Xbox; o Mapa de Entrada já existe; falta o controle do explorador.
- **Fluxo de cenas**: transições região ↔ Portal da Rede ↔ arena, levando a Formação e devolvendo o resultado.
- **Tempo e clima**: hora do dia e clima que mudam e alteram o estado das criaturas; é o que torna o "momento" capturável.
- **Atributos e estado da criatura** 🔷: Agilidade, Força, Mente, Coragem, Vida; agora com estados ferida / normal / auge.
- **Câmera em 3ª pessoa** 🔷: a câmera orbital da luta; precisa servir à exploração em cavernas e penhascos.
- **Movimento do explorador**: o duelista com o scanner no mundo (andar, agachar, escalar bordas simples).
- **Habilidades inatas**: 1–2 por criatura, com uso de combate e o efeito de terreno do elemento.
- **Combate na Rede** 🔷: duelo em tempo real, básico e esquiva fluidos, golpes grandes com aviso, melhor de 3.
- **Percepção e furtividade**: visão, ruído e alerta das criaturas; esconderijos (capim, névoa, cavernas).
- **Provocação e estímulos**: o explorador emite estímulos (som, impacto, fogo) que fazem a criatura reagir.
- **IA de criatura no mundo**: comportamento selvagem legível que usa as habilidades sem lutar com o jogador.
- **Scan por observação**: cada habilidade vista avança o scan; a carta copia o estado e os traços do momento.
- **Travessia e bloqueios**: 4 chaves por elemento (Queimar, Quebrar, Soprar, Molhar), aprendidas no 1º scan de cada elemento, e os bloqueios e puzzles que elas abrem.
- **Cartas de Ataque e mão** 🔷: deck com orçamento, mão de 3, condições Duelo/Requisito/Brecha.
- **Arenas e cenários vivos** 🔷: obstáculos, perigos e esconderijos já existem; entram armadilhas acionáveis, queda e estados por rodada.
- **IA de duelista na Rede** 🔷: a IA de kiting e cobertura que já existe (o uso de Cântico fica para o VS, A4).
- **Acervo e Formação (loadout)** 🔷: escolher criatura, habilidade, item e cenário entre os scans feitos.
- **HUD de exploração e scanner**: barra do scan, estado da criatura e alerta de percepção.
- **HUD de luta** 🔷 e **Tela do Acervo** 🔷: já existem; ajustam-se aos dados novos.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Dados de cartas e catálogo | Core | MVP | Designed | design/gdd/dados-de-cartas.md | — |
| 2 | Entrada e controle (inferred) | Core | MVP | Designed | design/gdd/entrada-e-controle.md | — |
| 3 | Fluxo de cenas mundo-Portal-Rede (inferred) | Core | MVP | Designed | design/gdd/fluxo-de-cenas.md | — |
| 4 | Tempo e clima do mundo (inferred) | Gameplay | MVP | Designed | design/gdd/tempo-e-clima.md | — |
| 5 | Atributos e estado da criatura | Core | MVP | Designed | design/gdd/atributos-e-estado.md | Dados de cartas e catálogo |
| 6 | Câmera em 3ª pessoa (inferred) | Core | MVP | Designed | design/gdd/camera-terceira-pessoa.md | Entrada e controle |
| 7 | Movimento do explorador (inferred) | Core | MVP | Designed | design/gdd/movimento-do-explorador.md | Entrada e controle, Câmera em 3ª pessoa |
| 8 | Habilidades inatas | Gameplay | MVP | Designed | design/gdd/poderes-assinatura.md | Dados de cartas e catálogo, Atributos e estado da criatura |
| 9 | Combate na Rede | Gameplay | MVP | Designed | design/gdd/combate-na-rede.md | Entrada e controle, Fluxo de cenas mundo-Portal-Rede, Atributos e estado da criatura, Câmera em 3ª pessoa, Habilidades inatas |
| 10 | Percepção e furtividade (inferred) | Gameplay | MVP | Designed | design/gdd/percepcao-e-furtividade.md | Movimento do explorador, Tempo e clima do mundo |
| 11 | Provocação e estímulos | Gameplay | MVP | Designed | design/gdd/provocacao-e-estimulos.md | Movimento do explorador |
| 12 | IA de criatura no mundo (inferred) | Gameplay | MVP | Designed | design/gdd/ia-de-criatura.md | Tempo e clima do mundo, Atributos e estado da criatura, Habilidades inatas, Percepção e furtividade, Provocação e estímulos |
| 13 | Scan por observação | Gameplay | MVP | Designed | design/gdd/scan-por-observacao.md | Dados de cartas e catálogo, Tempo e clima do mundo, Atributos e estado da criatura, Habilidades inatas, IA de criatura no mundo |
| 14 | Travessia e bloqueios | Gameplay | MVP | Designed | design/gdd/travessia-e-bloqueios.md | Movimento do explorador, Habilidades inatas |
| 15 | Cartas de Ataque e mão | Gameplay | MVP | Designed | design/gdd/cartas-e-mao.md | Dados de cartas e catálogo, Combate na Rede |
| 16 | Arenas e cenários vivos | Gameplay | MVP | Designed | design/gdd/arenas-e-locais-vivos.md | Tempo e clima do mundo, Combate na Rede |
| 17 | IA de duelista na Rede | Gameplay | MVP | Designed | design/gdd/ia-de-duelista.md | Combate na Rede, Cartas de Ataque e mão, Arenas e cenários vivos |
| 18 | Acervo e Formação (loadout) | Progression | MVP | Designed | design/gdd/pasta.md | Dados de cartas e catálogo, Fluxo de cenas mundo-Portal-Rede, Scan por observação |
| 19 | HUD de exploração e scanner (inferred) | UI | MVP | Designed | design/gdd/hud-exploracao.md | Percepção e furtividade, Scan por observação |
| 20 | HUD de luta | UI | MVP | Designed | design/gdd/hud-luta.md | Combate na Rede, Cartas de Ataque e mão |
| 21 | Tela do Acervo | UI | MVP | Designed | design/gdd/tela-da-pasta.md | Acervo e Formação (loadout) |
| 22 | Equipamento multiuso | Gameplay | Vertical Slice | Designed | design/gdd/equipamento-multiuso.md | Dados de cartas e catálogo, Combate na Rede |
| 23 | Cântico | Gameplay | Vertical Slice | Implemented (sem GDD próprio; nas lutas desde o VS) | — | Dados de cartas e catálogo, Combate na Rede |
| 24 | Ressonância | Gameplay | Vertical Slice | Not Started | — | Dados de cartas e catálogo, Acervo e Formação (loadout) |
| 25 | Bestiário | Progression | Vertical Slice | Implemented (v1.0: tela de consulta na Pausa, 15 espécies) | — | Dados de cartas e catálogo, Scan por observação |
| 26 | Circuitos da Rede e chefes | Progression | Vertical Slice | Parcial (v1.0: escada de 6 rivais e final; sem circuitos) | — | Fluxo de cenas mundo-Portal-Rede, Combate na Rede, Arenas e cenários vivos, IA de duelista na Rede |
| 27 | Salvar e carregar (inferred) | Persistence | Vertical Slice | Designed | design/gdd/salvar-e-carregar.md | Dados de cartas e catálogo, Fluxo de cenas mundo-Portal-Rede, Tempo e clima do mundo, Scan por observação, Acervo e Formação (loadout), Bestiário |
| 28 | Áudio: SFX, música e Cântico (inferred) | Audio | Vertical Slice | Implemented (som sintetizado, provisório) | — | Combate na Rede, Cântico |
| 29 | Onboarding / primeiros 10 min (inferred) | Meta | Vertical Slice | In Progress (lições "faça para aprender" no protótipo: dados/licoes/licoes.tres) | — | Combate na Rede, Scan por observação, Travessia e bloqueios |
| 30 | Progressão de regiões | Progression | Alpha | Not Started | — | Travessia e bloqueios, Circuitos da Rede e chefes |
| 31 | Menus e configurações (inferred) | UI | Alpha | Implemented (v1.0: Opções na tela inicial e na Pausa) | — | Entrada e controle, Salvar e carregar |
| 32 | Lore e rivais da Rede | Narrative | Alpha | Not Started | — | Circuitos da Rede e chefes |
| 33 | Acessibilidade (inferred) | Meta | Alpha | Parcial (v1.0: texto ≥ 18 px, tremor e flash, sensibilidade, eixo Y) | — | Entrada e controle, Menus e configurações |

---

## Categories

| Category | Description | Typical Systems |
|----------|-------------|-----------------|
| **Core** | Foundation systems everything depends on | Dados de cartas, entrada, fluxo de cenas, atributos, câmera, movimento |
| **Gameplay** | The systems that make the game fun | Scan, IA de criatura, percepção, provocação, habilidades, combate, arenas |
| **Progression** | How the player grows over time | Acervo, Bestiário, circuitos, progressão de regiões |
| **Persistence** | Save state and continuity | Salvar e carregar |
| **UI** | Player-facing information displays | HUDs, tela do Acervo, menus |
| **Audio** | Sound and music systems | SFX, música, Cântico |
| **Narrative** | Story and dialogue delivery | Lore e rivais da Rede |
| **Meta** | Systems outside the core game loop | Onboarding, acessibilidade |

Economy não se aplica: as cartas vêm de scans, não de compra (antipilar "NOT gacha").

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Required for the core loop to function. Without these, you can't test "is this fun?" | First playable prototype | Design FIRST |
| **Vertical Slice** | Required for one complete, polished area. Demonstrates the full experience. | Vertical slice / demo | Design SECOND |
| **Alpha** | All features present in rough form. Complete mechanical scope, placeholder content OK. | Alpha milestone | Design THIRD |
| **Full Vision** | Polish, edge cases, nice-to-haves, and content-complete features. | Beta / Release | Design as needed |

**Por que cada tier:**
- **MVP (21)**: tudo o que a hipótese "escanear sem lutar, no momento escolhido, e depois lutar com aquela carta" exige. O Scan está aqui porque sem ele a hipótese não existe (Pilar 1, Momento Capturado); Tempo e clima porque sem ele não há "momento" a capturar; Arenas vivas com uma armadilha e queda (Pilar 3, O Lugar Luta Junto). Dos 21, 11 já existem no protótipo; os 10 novos são o trabalho real do MVP.
- **Vertical Slice (8)**: o que completa uma região. A Ressonância (Pilar 5, Combinação Vence Força) fica aqui porque só faz sentido com várias cartas e uma Formação maior.
- **Alpha (4)**: progressão entre regiões, menus, lore e acessibilidade.
- **Full Vision**: nenhum sistema novo agora; a quinta facção, o tabuleiro/expedição e o PvP ficam fora do índice até virarem escopo (ver `game-concept.md`).

---

## Dependency Map

### Foundation Layer (no dependencies)

1. Dados de cartas e catálogo — tudo que é carta (criatura, habilidade, item, cenário, scan) lê deste formato.
2. Entrada e controle — teclado/mouse e controle Xbox para os dois modos (explorador e criatura).
3. Fluxo de cenas mundo-Portal-Rede — a estrutura que alterna exploração e duelo.
4. Tempo e clima do mundo — define o "momento" que o scan captura e os estados das arenas.

### Core Layer (depends on foundation)

1. Atributos e estado da criatura — depends on: Dados de cartas e catálogo
2. Câmera em 3ª pessoa — depends on: Entrada e controle
3. Movimento do explorador — depends on: Entrada e controle, Câmera em 3ª pessoa
4. Habilidades inatas — depends on: Dados de cartas e catálogo, Atributos e estado da criatura
5. Combate na Rede — depends on: Entrada e controle, Fluxo de cenas, Atributos e estado da criatura, Câmera em 3ª pessoa, Habilidades inatas

### Feature Layer (depends on core)

1. Percepção e furtividade — depends on: Movimento do explorador, Tempo e clima do mundo (suave)
2. Provocação e estímulos — depends on: Movimento do explorador
3. IA de criatura no mundo — depends on: Tempo e clima, Atributos e estado, Habilidades inatas, Percepção e furtividade, Provocação e estímulos
4. Scan por observação — depends on: Dados de cartas, Tempo e clima, Atributos e estado, Habilidades inatas, IA de criatura
5. Travessia e bloqueios — depends on: Movimento do explorador, Habilidades inatas
6. Cartas de Ataque e mão — depends on: Dados de cartas, Combate na Rede
7. Arenas e cenários vivos — depends on: Tempo e clima, Combate na Rede
8. IA de duelista na Rede — depends on: Combate na Rede, Cartas de Ataque e mão, Arenas e cenários vivos
9. Acervo e Formação (loadout) — depends on: Dados de cartas, Fluxo de cenas, Scan por observação
10. Equipamento multiuso — depends on: Dados de cartas, Combate na Rede
11. Cântico — depends on: Dados de cartas, Combate na Rede
12. Ressonância — depends on: Dados de cartas, Acervo
13. Bestiário — depends on: Dados de cartas, Scan por observação
14. Circuitos da Rede e chefes — depends on: Fluxo de cenas, Combate na Rede, Arenas e cenários vivos, IA de duelista
15. Salvar e carregar — depends on: Dados de cartas, Fluxo de cenas, Tempo e clima, Scan por observação, Acervo, Bestiário
16. Progressão de regiões — depends on: Travessia e bloqueios, Circuitos da Rede e chefes

### Presentation Layer (depends on features)

1. HUD de exploração e scanner — depends on: Percepção e furtividade, Scan por observação
2. HUD de luta — depends on: Combate na Rede, Cartas de Ataque e mão
3. Tela do Acervo — depends on: Acervo
4. Áudio: SFX, música e Cântico — depends on: Combate na Rede, Cântico
5. Menus e configurações — depends on: Entrada e controle, Salvar e carregar

### Polish Layer (depends on everything)

1. Onboarding / primeiros 10 min — depends on: Combate na Rede, Scan por observação, Travessia e bloqueios
2. Lore e rivais da Rede — depends on: Circuitos da Rede e chefes
3. Acessibilidade — depends on: Entrada e controle, Menus e configurações

**Gargalos** (muitos dependentes; risco alto): Dados de cartas e catálogo, Atributos e estado da criatura,
Habilidades inatas, Combate na Rede (base de 8 sistemas) e IA de criatura no mundo (o scan inteiro depende dela).

**Folhas** (ninguém depende; podem ser desenhadas por último): HUDs, Lore e rivais, Acessibilidade, Onboarding.

---

## Recommended Design Order

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | Dados de cartas e catálogo 🔷 | MVP | Foundation | systems-designer, godot-specialist | M |
| 2 | Atributos e estado da criatura 🔷 | MVP | Core | systems-designer | M |
| 3 | Tempo e clima do mundo | MVP | Foundation | game-designer, level-designer | S |
| 4 | Entrada e controle 🔷 | MVP | Foundation | ux-designer, gameplay-programmer | S |
| 5 | Fluxo de cenas mundo-Portal-Rede | MVP | Foundation | game-designer, godot-specialist | S |
| 6 | Câmera em 3ª pessoa 🔷 | MVP | Core | gameplay-programmer | S |
| 7 | Movimento do explorador | MVP | Core | game-designer | M |
| 8 | Habilidades inatas | MVP | Core | game-designer, systems-designer | L |
| 9 | Combate na Rede 🔷 | MVP | Core | game-designer, systems-designer | L |
| 10 | Percepção e furtividade | MVP | Feature | game-designer, ai-programmer | M |
| 11 | Provocação e estímulos | MVP | Feature | game-designer | S |
| 12 | IA de criatura no mundo | MVP | Feature | ai-programmer, game-designer | L |
| 13 | Scan por observação | MVP | Feature | game-designer, systems-designer | L |
| 14 | Travessia e bloqueios | MVP | Feature | level-designer | M |
| 15 | Cartas de Ataque e mão 🔷 | MVP | Feature | systems-designer | M |
| 16 | Arenas e cenários vivos 🔷 | MVP | Feature | level-designer, game-designer | M |
| 17 | IA de duelista na Rede 🔷 | MVP | Feature | ai-programmer | M |
| 18 | Acervo e Formação (loadout) 🔷 | MVP | Feature | systems-designer | S |
| 19 | HUD de exploração e scanner | MVP | Presentation | ux-designer | S |
| 20 | HUD de luta 🔷 | MVP | Presentation | ux-designer | S |
| 21 | Tela do Acervo 🔷 | MVP | Presentation | ux-designer | S |
| 22 | Equipamento multiuso 🔷 | Vertical Slice | Feature | game-designer | M |
| 23 | Cântico 🔷 | Vertical Slice | Feature | game-designer, audio-director | M |
| 24 | Ressonância | Vertical Slice | Feature | systems-designer | M |
| 25 | Bestiário | Vertical Slice | Feature | systems-designer, ux-designer | S |
| 26 | Circuitos da Rede e chefes | Vertical Slice | Feature | game-designer, level-designer | L |
| 27 | Salvar e carregar | Vertical Slice | Feature | godot-specialist | S |
| 28 | Áudio: SFX, música e Cântico | Vertical Slice | Presentation | audio-director, sound-designer | M |
| 29 | Onboarding / primeiros 10 min | Vertical Slice | Polish | ux-designer, game-designer | M |
| 30 | Progressão de regiões | Alpha | Feature | game-designer, level-designer | M |
| 31 | Menus e configurações | Alpha | Presentation | ux-designer | S |
| 32 | Lore e rivais da Rede | Alpha | Polish | narrative-director, writer | M |
| 33 | Acessibilidade | Alpha | Polish | accessibility-specialist | S |

Effort: S = 1 sessão, M = 2–3 sessões, L = 4+ sessões. Sistemas 🔷 começam por `/reverse-document`.

---

## Circular Dependencies

- Nenhuma encontrada.
- Ciclo evitado: **IA de criatura ↔ Provocação**. Resolução por contrato: a Provocação só **emite
  estímulos** (som, impacto, fogo, com posição e intensidade); a IA **consome** estímulos sem conhecer
  a Provocação. O GDD da Provocação define o formato do estímulo; o da IA, a reação.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| Scan por observação | Design | ~~O scan virar espera~~ — mitigado: protótipo PROCEED com "marcar + acompanhar" (`prototypes/scan-observacao-concept/REPORT.md`) | Validar a motivação pelo auge no vertical slice |
| IA de criatura no mundo | Technical | Habilidades pouco legíveis, ou comportamento caro por espécie | Comportamentos por arquétipo de esqueleto, não por espécie |
| Câmera em 3ª pessoa / Movimento do explorador | Technical | Cavernas e penhascos quebram a câmera | Testar no bosque do MVP desde o início |
| Habilidades inatas | Design | ~~Convivência com as cartas de Ataque~~ resolvida: habilidade inata no LT/L3 + deck de habilidades escaneadas de outras espécies | Vigiar recarga mínima no `/balance-check` |
| Tempo e clima do mundo | Design | O bônus de "auge" dominar a Formação | Teto pequeno (~+10%) e variação como traço (ver Pilar 5) |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 33 |
| Design docs started | 21 |
| Design docs reviewed | 0 |
| Design docs approved | 0 |
| MVP systems designed | 21/21 |
| Vertical Slice systems designed | 0/8 |

---

## Next Steps

- [ ] Review and approve this systems enumeration
- [ ] `/prototype` do Scan por observação (alto risco) antes do GDD dele
- [ ] Design MVP-tier systems first (use `/design-system [system-name]`; 🔷 começam por `/reverse-document`)
- [ ] Run `/design-review` on each completed GDD
- [ ] Run `/gate-check technical-setup` when MVP systems are designed
- [ ] Validate the highest-risk systems with `/vertical-slice` before committing to Production
