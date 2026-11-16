# Epic: Dados de cartas

> **Layer**: Foundation
> **GDD**: `design/gdd/dados-de-cartas.md`
> **Architecture Module**: `Dados` (autoload) e `scripts/recursos/`
> **Marco**: A (laço mínimo)
> **Status**: Ready
> **Stories**: 2 stories (ver tabela abaixo)

## Overview

Entrega o modelo de dados que o laço do Marco A usa: a `ScanDados` (carta escaneada, com `especie_id`, estado, atributos
capturados e traços), o `PoderDados` que substitui o `AtaqueDados`, o `NpcDados` do Novato e os Resources `Ajustes*`
que tiram os números de balanceamento do código. A segunda story é só conteúdo: a espécie escaneável, o Novato, o Local e
os valores dos ajustes. A migração das 15 passivas para `PassivaDados` e as 14 espécies restantes ficam para depois (lista
`ESPECIES_PENDENTES` do teste de validação, que só encolhe).

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| ADR-0003: Modelo de dados das cartas | Catálogo imutável por `id`; `ScanDados` por `especie_id`; `PoderDados`; `Ajustes*` | MEDIUM |
| ADR-0001: O GDD manda | `AtaqueDados` → `PoderDados` como story de refatoração | LOW |
| ADR-0002: Autoloads e `EstadoJogo` | Dado do catálogo guardado vira cópia por `duplicate_deep()` | LOW |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-dados-001 | Toda carta é Resource tipado `.tres`; `id` = nome do arquivo; catálogo manual ordenado | ADR-0003 ✅ |
| TR-dados-002 | Espécie (`MonstroDados`) separada da carta escaneada (`ScanDados`, serializável) | ADR-0003 ✅ |
| TR-dados-003 | `PoderDados` substitui `AtaqueDados` | ADR-0003 ✅, ADR-0001 ✅ |
| TR-dados-004 | `NpcDados` com pasta fixa, 1 Local e nível; escada de 3 NPCs (no Marco A só o Novato) | ADR-0003 ✅ |
| TR-dados-005 | Validação de conteúdo: espécie com 1–2 períodos e 1–2 climas favoritos | ADR-0003 ✅ |
| TR-dados-006 | As 15 passivas existem como dados | ADR-0003 ✅ (**fora do Marco A**, Marco C) |
| TR-dados-007 | Validação do deck: 3–8 cartas, orçamento 20 | ADR-0001 ✅ (lógica na Pasta, story `pasta-e-salao/001`) |

**Untraced Requirements**: nenhum. `TR-dados-006` está coberto por ADR e adiado por escopo.

## Definition of Done

- Todas as stories implementadas, revisadas e fechadas com `/story-done`
- Todo critério de aceitação de `design/gdd/dados-de-cartas.md` recortado ao Marco A verificado
- Os testes Logic estão em `prototipo/tests/unit/dados/` e passam; o smoke check do conteúdo existe

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | Tipos de dados (ScanDados, PoderDados, NpcDados, Ajustes*) e API do Dados | Logic | Ready | ADR-0003 |
| 002 | Conteúdo do Marco A (espécie escaneável, Novato, Local e Ajustes) | Config/Data | Ready | ADR-0003 |
