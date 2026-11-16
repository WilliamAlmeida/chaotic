# Story 001: EstadoJogo e a autoload Jogo

> **Epic**: Estado de jogo, entrada e fluxo de cenas
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-11-16
> **Last Updated**: —

## Context

**GDD**: `design/gdd/fluxo-de-cenas.md` (AC 3, 15, 16, 17), `design/gdd/pasta.md` (coleção)
**Requirement**: `TR-fluxo-003`, `TR-fluxo-004`, `TR-dados-002`, `TR-pasta-001`, `TR-plataforma-003`
*(provisórios)*

**ADR Governing Implementation**: ADR-0002 (autoloads, `EstadoJogo` e sinais)
**ADR Decision Summary**: o estado que atravessa as cenas é um único `EstadoJogo` (Resource só de dados) mantido pela
autoload `Jogo`; a escrita passa só pelos métodos de `Jogo`; o que vem do catálogo entra como cópia.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: MEDIUM (`duplicate_deep()` do 4.5)
**Engine Notes**: a ordem das autoloads em `project.godot` deve ser `Dados`, `Entrada`, `Jogo`, `Fluxo`; nesta story
registra-se `Jogo` logo depois de `Dados` e as stories seguintes inserem `Entrada` antes dele e `Fluxo` depois.

**Control Manifest Rules (this layer)**:
- Required: `EstadoJogo` só com tipos simples, `id`s e Resources de dados; escrita só por métodos de `Jogo`; dado do
  catálogo vira cópia por `duplicate_deep()`
- Forbidden: `Node`, `Callable`, `Signal` ou `PackedScene` no `EstadoJogo`; `Jogo.estado.*` alterado fora de `Jogo`;
  regra de `nucleo/` acessando autoload
- Guardrail: `EstadoJogo` do MVP cabe em poucos KB; sem custo por quadro

---

## Acceptance Criteria

*De `fluxo-de-cenas.md` (AC 15, 16, 17) e `pasta.md` (AC 13), recortados ao que o estado de jogo garante:*

- [ ] `Jogo.novo_jogo(semente)` cria um `EstadoJogo` com `semente_mundo` e já registra o Nó inicial em `ultimo_no`
  (R10); uma coleção vazia; nenhuma carta de monstro
- [ ] `Jogo.registrar_scan(scan)` põe uma **cópia** da `ScanDados` na coleção com `nova = true` e em
  `cartas_novas_pendentes` (R12); alterar o objeto original depois não muda a cópia; emite `scan_registrado`
- [ ] `Jogo.registrar_vitoria(npc)` devolve `true` na 1ª vitória sobre o NPC e põe o `LocalDados` dele na coleção (R9);
  na 2ª vitória devolve `false` e a coleção não muda; emite `vitoria_registrada(npc, primeira)`
- [ ] `Jogo.estado_regiao(id)` cria um `EstadoRegiao` vazio se não existir; `salvar_estado_regiao` o grava; `registrar_no`
  atualiza `ultimo_no`
- [ ] Um teste varre as propriedades de `EstadoJogo` e seus Resources aninhados e falha se alguma for `Node`,
  `Callable`, `Signal` ou `PackedScene`

---

## Implementation Notes

*Derivadas das Implementation Guidelines da ADR-0002:*

- `scripts/nucleo/estado_jogo.gd`, `colecao.gd`, `montagem.gd`, `estado_regiao.gd` (`extends Resource`); `scripts/jogo.gd`
  como autoload (`extends Node`). A Região e o Salão ainda não existem: `registrar_no` e `estado_regiao` são testados
  direto.
- A semente do mundo vem do relógio do sistema **uma única vez** em `novo_jogo` (exceção da ADR-0005); em teste é
  passada.
- `Jogo` **não** cria o `RelogioMundo` no Marco A (entra no Marco B); deixar um comentário no ponto de criação.
- O sinal `scan_registrado` serve a HUD e ao Salão; quem grava é só `Jogo`.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/jogo-e-fluxo/story-002-autoload-entrada-e-input-map.md`: autoload `Entrada`
- `production/epics/jogo-e-fluxo/story-003-fluxo-moldura-e-troca-de-cena.md`: autoload `Fluxo` e quem chama
  `registrar_no`/`salvar_estado_regiao` no fluxo real
- Gravação em disco (save): Vertical Slice (ADR-0018 futura)

---

## Files

- `prototipo/scripts/jogo.gd`
- `prototipo/scripts/nucleo/estado_jogo.gd`, `colecao.gd`, `montagem.gd`, `estado_regiao.gd`
- `prototipo/project.godot` (autoload `Jogo`)
- `prototipo/tests/unit/jogo/estado_jogo_test.gd`
- `prototipo/tests/unit/jogo/jogo_registro_test.gd`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: testes em `prototipo/tests/unit/jogo/` que existem e passam

**Status**: [x] Criado e passando: prototipo/tests/unit/jogo/estado_jogo_test.gd e jogo_registro_test.gd

---

## Dependencies

- Depends on: `production/epics/dados-de-cartas/story-001-tipos-de-dados-e-api-dados.md`
- Unlocks: `production/epics/jogo-e-fluxo/story-002-autoload-entrada-e-input-map.md`,
  `production/epics/exploracao-e-scan/story-003-scan-por-observacao.md`,
  `production/epics/pasta-e-salao/story-001-pasta-logica.md`
