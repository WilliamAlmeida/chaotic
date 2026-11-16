# Epic: Luta com a carta escaneada

> **Layer**: Core
> **GDD**: `design/gdd/atributos-e-estado.md`, `design/gdd/combate-na-rede.md`, `design/gdd/ia-de-duelista.md`,
> `design/gdd/cartas-e-mao.md`
> **Architecture Module**: `scripts/nucleo/` (`Atributos`, `Combate`), `scripts/luta/` (`Lutador`, `Batalha`, `ControleIA`)
> **Marco**: A (laço mínimo)
> **Status**: Ready
> **Stories**: 3 stories (ver tabela abaixo)

## Overview

É a metade "lutar" do laço, feita por **evolução do protótipo existente** (ADR-0001): o `Lutador` passa a ler a `ScanDados`,
as fórmulas viram funções puras, `randf`/`randi` saem da luta em favor de geradores injetados (determinismo), a
`Batalha` resolve rounds (melhor de 3, desempate semeado, fim de round no tick seguinte) contra o Novato, e o Resultado
fecha o ciclo (Revanche, Voltar ao Salão, registro da 1ª vitória). A última story é o fechamento do Marco A: um teste de
integração do laço e um playtest completo em build exportada. Teste de Ânimo, bônus de traço, passivas como dados,
Cântico, arenas vivas e os outros NPCs ficam para o Marco C.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| ADR-0003: Modelo de dados das cartas | O lutador lê a `ScanDados`; números de `Ajustes*` | MEDIUM |
| ADR-0005: Determinismo | RNG injetado por domínio; luta no `_physics_process`; ordem A/B | MEDIUM |
| ADR-0007: Física Jolt e ring-out | `CharacterBody3D`; fim de round resolvido no tick seguinte; KO + ring-out = empate | HIGH |
| ADR-0001: O GDD manda | Cada divergência é story de refatoração; `--autoteste` ao fim | LOW |
| ADR-0004: Fluxo de cenas | Resultado como camada; troca fora do callback de física | LOW |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-atributos-001 | Atributos 0–100 e derivados por fórmula pura | ❌ No ADR (ADR-0011 não escrita; vale o GDD e a ADR-0003) |
| TR-atributos-002 | Estado da carta ferida/normal/auge (0,7 / 1,0 / 1,1) | ❌ No ADR (ADR-0011) |
| TR-combate-002 | Fórmula de dano completa com mínimo de 1 antes do escudo, função pura | ❌ No ADR (ADR-0011) |
| TR-combate-003 | Melhor de 3, round refeito, desempate único em 4 critérios com sorteio semeado | ADR-0005 ✅ |
| TR-combate-004 | Empurrão até 33 m/s; ring-out; KO + ring-out no mesmo quadro = empate | ADR-0007 ✅ |
| TR-combate-006 | Lutas IA×IA com a mesma semente dão o mesmo resultado | ADR-0005 ✅ |
| TR-mao-002 | Descarte, reembaralho e reinício de monte/descarte/mão a cada round | ADR-0001 ✅, ADR-0005 ✅ |
| TR-iaduelista-001 | A IA usa as mesmas ações do jogador | ❌ No ADR (ADR-0011/0015) |
| TR-iaduelista-002 | Estilo por NPC e nível; o Novato erra de propósito | ❌ No ADR (ADR-0015) |
| TR-iaduelista-003 | Decisões com RNG semeado | ADR-0005 ✅ |
| TR-dados-004 | `NpcDados` com pasta fixa, 1 Local e nível | ADR-0003 ✅ |
| TR-scan-003 | A carta escaneada vira a carta da luta (fecha o laço) | ADR-0005 ✅ |

**Untraced Requirements**: `TR-atributos-001/002`, `TR-combate-002`, `TR-iaduelista-001/002` (ADRs 0011 e 0015 ainda não
escritas). Informação, não aviso, no nível `standard`; as stories seguem o GDD, a ADR-0003 e a ADR-0005.

## Definition of Done

- Todas as stories implementadas, revisadas e fechadas com `/story-done`
- Todo critério de aceitação dos GDDs recortado ao Marco A verificado
- Logic e Integration com testes em `prototipo/tests/` que passam; `--autoteste` limpo a cada story
- O laço do Marco A foi jogado em build exportada com capturas retidas e sign-off em `production/qa/evidence/`

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | Atributos puros, Lutador lê a ScanDados e RNG injetado na luta | Logic | Ready | ADR-0003 |
| 002 | Luta contra o Novato: melhor de 3, desempate e Resultado | Integration | Ready | ADR-0005 |
| 003 | Laço jogável do Marco A: explorar, escanear e lutar com a carta | Integration | Ready | ADR-0002 |
