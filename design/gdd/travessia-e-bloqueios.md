# Travessia e bloqueios

> **Status**: Designed (aguardando `/design-review`)
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Kit Multiuso (o poder escaneado é a chave); O Lugar Luta Junto
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

As regiões têm **bloqueios**, obstáculos que só um uso de terreno ou de movimento de um **eco** abre: espinheiro
seco (fogo), rocha rachada (quebrar), poço seco (água), borda alta (salto ou pilar), névoa (vento), vão (investida)
e água funda (ponte). Escanear uma criatura é o que dá ao jogador a chave para o próximo caminho.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Movimento do explorador, Poderes-assinatura`

## Overview

Travessia é o que faz o scan abrir o mundo: o jogador escaneia uma criatura, registra os poderes dela, equipa um
deles como **eco** no scanner e usa o **uso de terreno ou de movimento** desse poder para passar onde antes não
passava. Os bloqueios são marcados em dourado e, ao mirar, mostram o ícone do efeito que os abre; alguns aceitam
dois efeitos diferentes. O que é aberto fica aberto (exceto efeitos temporários, como a ponte). Este sistema define
o catálogo de bloqueios, as regras de abertura, a persistência e as regras de desenho que impedem o jogador de ficar
preso. A disposição concreta nas regiões é trabalho de level design.

## Detailed Design

### Core Rules

**Catálogo** (cada bloqueio é um elemento de cenário com tipo, tamanho e os efeitos que o abrem)

1. | Bloqueio | Abre com | Alternativa | Resultado | Persistência |
   |---|---|---|---|---|
   | Espinheiro seco | incendiar | quebrar (mais lento: 2 usos) | passagem livre; capim/espinho queimado | permanente |
   | Rocha rachada | quebrar | — | passagem livre | permanente |
   | Poço seco | encharcar | — | o poço enche e vira plataforma flutuante (alcança uma borda) | permanente |
   | Borda alta (2–4 m) | saltar_alto | erguer (pilar de 2 m como degrau) | o explorador sobe | — (efeito no explorador / pilar temporário) |
   | Névoa densa / corrente de vento | soprar | — | a névoa abre por 30 s, ou o vento para | névoa: temporária (volta em 30 s); vento: permanente |
   | Vão (até 4 m) | investir | ponte | o explorador atravessa | — (efeito no explorador / ponte temporária) |
   | Água funda (até 8 m) | ponte | — | passarela por 8 s | temporária |

2. **Alternativas** (decisão de 2026-11-15): alguns bloqueios aceitam **dois** efeitos (tabela acima). A alternativa
   pode ser mais cara (ex.: quebrar espinheiro pede 2 usos).
3. **Abrir**: o explorador mira o bloqueio (visor, `camera-terceira-pessoa.md`) e usa o eco ativo (LB / Q;
   `poderes-assinatura.md`). O efeito acontece no ponto da mira dentro do alcance do eco (12 m). Se o efeito não
   serve para aquele bloqueio, o eco acontece mesmo assim (recarga de 3 s), nada abre e o jogo mostra o ícone do
   efeito certo.
4. **Efeitos de movimento** (saltar_alto, investir, planar) agem **no explorador**: o eco é usado na direção da mira e
   desloca o explorador; não há "abrir" — o bloqueio continua lá e só é atravessado.
5. **Persistência** (decisão de 2026-11-15): espinheiro queimado, rocha quebrada, poço cheio e vento parado ficam
   assim para sempre (salvos com a região, `fluxo-de-cenas.md` regra 10). Ponte (8 s), pilar erguido (8 s) e névoa
   aberta (30 s) são temporários.
6. **Pistas** (decisão de 2026-11-15): todo bloqueio tem a **marca dourada** de acionável. Mirando nele (até 15 m),
   aparece o **ícone do(s) efeito(s)** que o abrem; o ícone fica **verde** se um dos ecos equipados serve e **branco**
   se nenhum serve ainda.

**Regras de desenho** (para o level design; evitam travar o jogador)

7. **Caminho obrigatório resolvível**: todo bloqueio no caminho principal exige um efeito cuja criatura dona está
   **antes** dele, na mesma região ou numa anterior, e é escaneável naquele ponto.
8. **Sem beco sem saída**: nenhum bloqueio de mão única (ex.: descer por um vão sem volta) leva a uma área de onde
   não se volta sem um eco que o jogador ainda não pode ter. Toda área tem saída com os ecos exigidos para entrar.
9. **Opcional = recompensa**: bloqueios fora do caminho principal levam a segredos (local escaneável, criatura rara,
   item); podem exigir efeitos de criaturas de regiões posteriores (revisitar).
10. **Medidas**: obstáculos respeitam os alcances de `poderes-assinatura.md` (vão ≤ 4 m para investir, borda ≤ 4 m
    para saltar_alto, água ≤ 8 m para ponte, borda ≤ 1,8 m sem eco). Nenhum bloqueio exige mais.
11. **MVP**: o bosque tem **1 bloqueio obrigatório** (espinheiro seco, aberto pelo incendiar de uma criatura do MVP) e
    **2 opcionais** (game-concept, MVP item 4).

**Criaturas e bloqueios**

12. Criaturas selvagens também usam poderes no mundo (`ia-de-criatura.md`): uma criatura de Brasa pode **queimar um
    espinheiro** sozinha. O resultado vale igual (o caminho abre e persiste). Isso é desejado: observar a criatura
    também ensina o que o poder faz.

### States and Transitions

| Bloqueio | Estados | Transições |
|---|---|---|
| Permanente (espinheiro, rocha, poço, vento) | Fechado → Aberto | efeito certo aplicado (ou 2 usos da alternativa cara) |
| Névoa | Densa → Aberta (30 s) → Densa | soprar; fim dos 30 s |
| Temporário criado (ponte, pilar) | Ausente → Presente (8 s) → Ausente | eco usado; fim dos 8 s |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Poderes-assinatura | → Travessia | efeito de terreno/movimento do eco, ponto da mira, alcance |
| Movimento do explorador | ↔ Travessia | escalada ≤ 1,8 m, água funda, quedas; os efeitos de movimento deslocam o explorador |
| Câmera | → Travessia | mira (visor) para mostrar o ícone do bloqueio |
| Provocação | Travessia → Provocação | abrir um bloqueio emite estímulo (elemento / estrondo) |
| IA de criatura | → Travessia | criaturas também podem abrir bloqueios com seus poderes |
| Fluxo de cenas / Save | ↔ Travessia | estado permanente dos bloqueios por região |
| Progressão de regiões (Alpha) | Travessia → Progressão | quais regiões são alcançáveis com quais ecos |
| HUD de exploração | Travessia → HUD | ícone do efeito (verde/branco) ao mirar |

## Formulas

The **alcance_travessia** rule is defined as:

`bloqueio_valido = medida_do_obstaculo ≤ alcance_do_efeito` para cada efeito que o abre

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| alcance_do_efeito | float (m) | investir 4; saltar_alto 4; ponte 8; erguer 2 (altura) | data file (`poderes-assinatura.md`) | o que cada efeito alcança |
| medida_do_obstaculo | float (m) | — | data file (cenário) | largura do vão, altura da borda, largura da água |
| escalada_sem_eco | float (m) | 1,8 | data file (`movimento-do-explorador.md`) | o que se sobe sem eco |

**Output Range:** verdadeiro/falso por bloqueio — uma checagem de dados (ferramenta de validação do level design).
**Example:** borda de 3,5 m: saltar_alto (4) serve; erguer (pilar 2 m + escalada 1,8 = 3,8 m) também serve; sem eco, não.

---

The **custo_alternativa** rule is defined as:

`usos_necessarios = 1 para o efeito principal; n_alt para a alternativa`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| n_alt | int | 1–3 | data file (bloqueio) | usos do efeito alternativo (espinheiro com quebrar: 2) |

**Output Range:** com recarga de eco de 3 s, uma alternativa de 2 usos custa ~3 s a mais.
**Example:** espinheiro com quebrar → 2 usos, ~3 s.

> **Lente de sistemas (lean, Section D):** limites conferidos. A regra de alcance é a garantia contra travamento por
> medida; a regra 7 é a garantia por progressão. Nenhum laço numérico.

## Edge Cases

- **If o jogador usar o eco errado num bloqueio**: o eco acontece (recarga de 3 s), nada abre e o ícone do efeito
  certo aparece por 2 s.
- **If a ponte sumir com o explorador em cima**: ele cai na água funda e volta à borda mais próxima, sem dano
  (`movimento-do-explorador.md`).
- **If o pilar erguido sumir com o explorador em cima**: ele cai; dano de queda só acima de 5 m (pilar tem 2 m: sem dano).
- **If uma criatura queimar o espinheiro antes do jogador**: o caminho abre e persiste normalmente (regra 12).
- **If o jogador sair da região com a névoa aberta**: ao voltar, a névoa está densa de novo (temporária).
- **If um bloqueio permanente for aberto e o jogador for derrotado em seguida**: continua aberto (persistência por
  região não depende de chegar a um Nó; é salva ao descarregar a região).
- **If o eco usado não alcançar o bloqueio (> 12 m)**: o efeito acontece no limite do alcance; o bloqueio não abre.
- **If um bloqueio aceitar dois efeitos e o jogador usar um de cada** (ex.: 1 quebrar + 1 incendiar no espinheiro):
  o incendiar abre (efeito principal), independente do quebrar anterior.

## Dependencies

- **Depende de**: Movimento do explorador (dura), Poderes-assinatura (dura).
- **Dependem deste**: Progressão de regiões (Alpha, dura), Onboarding (VS: o primeiro bloqueio ensina o eco),
  HUD de exploração (ícones).
- **Usa**: Câmera (mira), Provocação (estímulo ao abrir), IA de criatura (criaturas abrem bloqueios), Fluxo/Save
  (persistência).
- **Bidirecionalidade**: `poderes-assinatura.md` e `movimento-do-explorador.md` já citam a Travessia.

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- Cada bloqueio é legível de longe pelo **visual do material** (espinheiro seco marrom, rocha com rachaduras
  brilhando, poço vazio, névoa espessa) e pela **marca dourada**.
- Abrir tem um momento visual forte (fogo se espalhando, rocha explodindo, água subindo) e som próprio — é a
  recompensa de ter escaneado.
- Ícones de efeito (chama, martelo/rachadura, gota, seta para cima/pilar, redemoinho, seta de avanço, ponte).

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:travessia-e-bloqueios` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- Abrir um caminho deve dar a sensação de **"agora eu posso"**: o efeito responde em menos de 0,5 s
  (`poderes-assinatura.md`) e o caminho fica claramente livre.
- O ícone verde ao mirar transforma o bloqueio numa pergunta respondível, não num muro.

## UI Requirements

- Ícone do(s) efeito(s) sobre o bloqueio ao mirar (verde/branco).
- No seletor de ecos, destacar o eco que serve para o bloqueio mirado.

> **📌 UX Flag — Travessia e bloqueios**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/poderes-assinatura.md` | Efeitos de terreno e movimento, alcances, ecos |
| `design/gdd/movimento-do-explorador.md` | Escalada 1,8 m, água funda, quedas, planar |
| `design/gdd/fluxo-de-cenas.md` | Persistência de caminhos abertos |
| `design/gdd/game-concept.md` | MVP: "um poder multiuso que abre um caminho"; antipilar de mundo contínuo |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. 1–8 automatizáveis; 9–10 playtest.

1. **GIVEN** um espinheiro seco, **WHEN** o explorador usa um eco de incendiar mirando nele a até 12 m, **THEN** ele queima e a passagem abre.
2. **GIVEN** o mesmo espinheiro, **WHEN** o explorador usa quebrar uma vez, **THEN** não abre; **AND** com o segundo uso, abre.
3. **GIVEN** uma rocha rachada, **WHEN** o explorador usa incendiar nela, **THEN** nada abre e o ícone de "quebrar" aparece por 2 s.
4. **GIVEN** um espinheiro queimado, **WHEN** o jogador vai ao Salão e volta, **THEN** continua queimado.
5. **GIVEN** uma ponte criada sobre água funda, **WHEN** passam 8 s, **THEN** ela some.
6. **GIVEN** uma borda de 3,5 m, **WHEN** o explorador ergue um pilar e pula nele, **THEN** alcança o topo; com saltar_alto, também.
7. **GIVEN** o jogador mirando um bloqueio com um eco que serve equipado, **WHEN** o visor passa sobre ele, **THEN** o ícone do efeito aparece verde; sem eco que sirva, branco.
8. **GIVEN** os dados de uma região, **WHEN** a validação de alcance roda, **THEN** nenhum bloqueio exige mais que o alcance do seu efeito.
9. **GIVEN** o bosque do MVP, **WHEN** um jogador novo chega ao espinheiro obrigatório, **THEN** a criatura de Brasa que o abre já está escaneável antes dele.
10. **(interação) GIVEN** uma criatura de Brasa usando a Rajada perto de um espinheiro seco, **WHEN** o efeito acontece, **THEN** o espinheiro queima e o caminho abre como se fosse o jogador.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| Quais criaturas do MVP têm cada efeito (o bosque precisa de incendiar no caminho obrigatório) | Design de conteúdo | Antes do MVP |
| Ferramenta de validação de alcance (script no editor) | tools-programmer | Vertical Slice |
| Bloqueios que se refazem (descartado agora) podem voltar como variante de região? | William | Alpha |
