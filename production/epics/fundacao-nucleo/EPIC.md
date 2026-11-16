# Epic: Fundação do núcleo (determinismo, física e organização)

> **Layer**: Foundation
> **GDD**: `design/gdd/combate-na-rede.md`, `design/gdd/tempo-e-clima.md` (infraestrutura; sem GDD próprio)
> **Architecture Module**: `scripts/nucleo/` (`Sorteio`, `Prioridades`, `Camadas`) e configuração de `project.godot`
> **Marco**: A (laço mínimo)
> **Status**: Ready
> **Stories**: 1 story (ver tabela abaixo)

## Overview

Cria a base que todas as outras stories do Marco A pressupõem: as pastas `scripts/nucleo/`, `scripts/mundo/` e
`scripts/luta/` (D13), o utilitário de sorteio com gerador por domínio e semente (D7), as constantes de ordem no quadro
(D8) e de camadas de colisão, e a configuração do projeto: Jolt fixado como motor 3D, 60 ticks com interpolação ligada
e GL Compatibility conferido (D9, D12). Fecha também três verificações **NOT SOURCEABLE** das ADRs 0005 e 0007 como
testes (ordem de `process_priority` entre ramos, estabilidade de `String.hash()` e tunelamento a 33 m/s no Jolt), o que
é o maior risco de engine que falta validar antes do Combate. Sem GDD próprio: os critérios vêm das ADRs.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| ADR-0001: O GDD manda e evolução do protótipo | Código novo em `nucleo/`, `mundo/`, `luta/`; testes em `prototipo/tests/` | LOW |
| ADR-0005: Determinismo, RNG e ordem no quadro | Um gerador por domínio; `process_priority` por `Prioridades` | MEDIUM |
| ADR-0007: Física Jolt, CharacterBody e ring-out | Jolt, 60 Hz com interpolação, camadas nomeadas, sem `RigidBody3D` | HIGH |
| ADR-0008: Orçamentos de desempenho | Renderer GL Compatibility; recursos proibidos no MVP | HIGH |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-combate-006 | Lutas IA×IA com a mesma semente dão o mesmo resultado | ADR-0005 ✅ |
| TR-combate-004 | Empurrão de 0,9 a 33 m/s; ring-out por queda; KO e ring-out no mesmo quadro = empate | ADR-0007 ✅ |
| TR-iaduelista-003 | Decisões da IA com RNG semeado | ADR-0005 ✅ |
| TR-tempo-003 | Ordem fixa no quadro: relógio → IA → Scan (R11) | ADR-0005 ✅ |
| TR-plataforma-001 | 60 fps / 16,67 ms no PC | ADR-0008 ✅ |

**Untraced Requirements**: nenhum.

## Definition of Done

- Todas as stories implementadas, revisadas e fechadas com `/story-done`
- Todo critério de aceitação verificado (as ADRs 0005 e 0007 são a fonte)
- Os testes Logic e Integration estão em `prototipo/tests/` e passam
- A chave de `project.godot` do motor 3D e as de interpolação foram conferidas no editor e anotadas

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | Núcleo determinístico, camadas de colisão e configuração de física/renderer | Logic | Ready | ADR-0005 |
