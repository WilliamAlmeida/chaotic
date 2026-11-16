# Epic: Pasta e Salão

> **Layer**: Feature (Pasta) + Presentation (telas)
> **GDD**: `design/gdd/pasta.md`, `design/gdd/tela-da-pasta.md`, `design/gdd/hud-exploracao.md` (painel de carta nova),
> `design/gdd/fluxo-de-cenas.md`
> **Architecture Module**: `scripts/nucleo/pasta.gd` (lógica pura) e `scripts/ui/` (Salão, Tela da pasta, Pré-luta)
> **Marco**: A (laço mínimo)
> **Status**: Ready
> **Stories**: 2 stories (ver tabela abaixo)

## Overview

É a ponte entre as duas metades do jogo, feita só de dados: a Pasta valida uma montagem, sugere um deck e monta a
`ConfigPartida` (sorteando o Local entre o do jogador e o do Novato); o Salão, a Tela da pasta, a Pré-luta e o painel de
carta nova deixam o jogador ir do scan à luta. No Marco A há uma montagem, sem ecos, sem comparação de duplicatas e sem
Descansar.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| ADR-0003: Modelo de dados das cartas | `ConfigLutador.monstro` é `ScanDados`; limites vêm de `AjustesMao` | MEDIUM |
| ADR-0002: Autoloads e sinais | Regra pura não acessa autoload; HUD reage a sinais | LOW |
| ADR-0005: Determinismo | Sorteio do Local com o gerador `&"partidas"` | MEDIUM |
| ADR-0004: Fluxo de cenas | Pré-luta e estações são camadas por `Fluxo.abrir_camada()` | LOW |
| ADR-0006: Entrada | Foco ao abrir; contexto Interface; telas testadas só com controle | HIGH |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-pasta-001 | Coleção e montagens salvas | ADR-0002 ✅ |
| TR-pasta-002 | Validação e estados (inválida, Incompleta), Sugerir, descarte com confirmação | ADR-0003 ✅ (lógica); ❌ No ADR (UI: ADR-0016 não escrita) |
| TR-pasta-003 | A Pasta abre só no Salão e na Pré-luta | ADR-0004 ✅ |
| TR-dados-007 | Validação do deck: 3–8 cartas, orçamento 20, sem cópia, sem assinatura própria | ADR-0001 ✅ |
| TR-fluxo-002 | Local sorteado entre os dois candidatos | ADR-0005 ✅ |
| TR-fluxo-004 | Último Nó e carta nova adiada para o Salão | ADR-0002 ✅ |
| TR-hudexp-002 | Painel de carta nova adiado para o Salão | ❌ No ADR (ADR-0016) |
| TR-telapasta-001 | Navegação completa por controle (foco duplo do 4.6) | ADR-0006 ✅ |
| TR-telapasta-002 | Mostra os dois candidatos a Local | ❌ No ADR (ADR-0016) |

**Untraced Requirements**: `TR-pasta-002` (parte de UI), `TR-hudexp-002` e `TR-telapasta-002` (ADR-0016 ainda não escrita).
Informação, não aviso, no nível `standard`.

## Definition of Done

- Todas as stories implementadas, revisadas e fechadas com `/story-done`
- Todo critério de aceitação de `pasta.md` e `fluxo-de-cenas.md` recortado ao Marco A verificado
- Logic com testes em `prototipo/tests/unit/pasta/`; UI com capturas retidas de cada tela em `production/qa/evidence/`

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | Pasta: validar, sugerir e montar a ConfigPartida | Logic | Ready | ADR-0003 |
| 002 | Salão mínimo, Tela da pasta, Pré-luta e painel de carta nova | UI | Ready | ADR-0004 |
