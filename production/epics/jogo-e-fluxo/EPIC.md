# Epic: Estado de jogo, entrada e fluxo de cenas

> **Layer**: Foundation
> **GDD**: `design/gdd/fluxo-de-cenas.md`, `design/gdd/entrada-e-controle.md` (estado de jogo é infraestrutura sem GDD próprio)
> **Architecture Module**: autoloads `Jogo`, `Entrada` e `Fluxo`; `main.tscn`
> **Marco**: A (laço mínimo)
> **Status**: Ready
> **Stories**: 3 stories (ver tabela abaixo)

## Overview

Entrega as 3 autoloads que faltam além de `Dados` (D2), na ordem de registro: `Jogo` (dono do `EstadoJogo`, a memória que
atravessa as cenas), `Entrada` (contexto de entrada e último dispositivo, mais a migração do Input Map) e `Fluxo`
(moldura fixa de `main.tscn`, troca de cena com carregamento em thread, camadas e Pausa). No Marco A as cenas de Região,
Salão, Pré-luta e Resultado entram como esqueletos que as próximas epics preenchem; `--autoteste` e `--simular` seguem
funcionando. `RelogioMundo` não é criado (Marco B).

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| ADR-0002: Autoloads, `EstadoJogo` e sinais | 4 autoloads; `EstadoJogo` só de dados; sem barramento global | LOW |
| ADR-0004: Fluxo de cenas | `CenaAtual`, camadas, carregamento em thread, Pausa; sem `change_scene_to_file` | LOW |
| ADR-0006: Entrada | Contextos, dispositivo por tipo de evento, ações por função, Pausa | HIGH |
| ADR-0005: Determinismo | Semente do mundo no `Jogo`; ordem de autoloads | MEDIUM |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-fluxo-001 | Uma cena de jogo por vez; Pré-luta, Resultado e Pausa como camadas | ADR-0004 ✅ |
| TR-fluxo-002 | `ConfigPartida` com Local sorteado; Revanche sorteia de novo | ADR-0004 ✅, ADR-0005 ✅ |
| TR-fluxo-003 | Estado persistente da região ao descarregar | ADR-0002 ✅ |
| TR-fluxo-004 | Último Nó, NPCs vencidos, carta nova adiada | ADR-0002 ✅ |
| TR-fluxo-005 | Transições fade → carga → fade | ADR-0004 ✅ |
| TR-fluxo-006 | `--autoteste` e `--simular=N` vão direto a lutas IA×IA | ADR-0004 ✅ |
| TR-fluxo-007 | Pausa por cima de qualquer cena jogável | ADR-0004 ✅ |
| TR-entrada-001 | Contextos Exploração / Rede / Interface, trocados pelo Fluxo | ADR-0006 ✅ |
| TR-entrada-002 | Teclado/mouse e controle Xbox; último dispositivo | ADR-0006 ✅ |
| TR-entrada-003 | Ações no Input Map; Pausa com Esc/Start | ADR-0006 ✅ |
| TR-entrada-004 | Ações de segurar e soltar | ADR-0006 ✅ |
| TR-dados-002 / TR-pasta-001 | Carta escaneada serializável; coleção no estado de jogo | ADR-0002 ✅ |
| TR-pasta-003 | A Pasta abre só no Salão e na Pré-luta | ADR-0004 ✅ |
| TR-plataforma-003 | Sem rede, single-player | ADR-0002 ✅ |

**Untraced Requirements**: nenhum.

## Definition of Done

- Todas as stories implementadas, revisadas e fechadas com `/story-done`
- Todo critério de aceitação de `fluxo-de-cenas.md` e `entrada-e-controle.md` recortado ao Marco A verificado
- Testes Logic e Integration em `prototipo/tests/` passam; o menu da Pausa tem captura retida; a verificação com o
  controle Xbox real está registrada em `production/qa/evidence/`

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | EstadoJogo e a autoload Jogo | Logic | Ready | ADR-0002 |
| 002 | Autoload Entrada, contextos e migração do Input Map | Integration | Ready | ADR-0006 |
| 003 | Fluxo: moldura do `main.tscn`, troca de cena, camadas e Pausa | Integration | Ready | ADR-0004 |
