# Story 003: Laço jogável do Marco A — explorar, escanear e lutar com a carta

> **Epic**: Luta com a carta escaneada
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: M
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/game-concept.md` (laço central), `design/gdd/scan-por-observacao.md`,
`design/gdd/fluxo-de-cenas.md` (AC 1, 4, 9, 10, 17), `design/gdd/combate-na-rede.md`
**Requirement**: `TR-scan-003`, `TR-fluxo-001`, `TR-fluxo-004`, `TR-plataforma-001`, `TR-atributos-001`
*(provisórios; esta story é o fechamento do Marco A em `architecture.md`, "Ordem de implementação: o laço primeiro (D17)")*

**ADR Governing Implementation**: ADR-0002 (a ponte entre as famílias é só de dados); também ADR-0004, ADR-0005, ADR-0008
**ADR Decision Summary**: as famílias Exploração e Rede não se enxergam: o Scan cria a `ScanDados` no `EstadoJogo` e a
Pasta a coloca na `ConfigPartida`; o orçamento de desempenho é validado em build exportada, p95, não no editor.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (soma dos riscos de física, entrada e UI)
**Engine Notes**: esta story roda o jogo inteiro numa build exportada com os templates do 4.7.2; qualquer item
**NOT SOURCEABLE** das ADRs 0004–0007 ainda aberto aqui precisa estar fechado.

**Control Manifest Rules (this layer)**:
- Required: troca de cena só pelo `Fluxo`; `Jogo` como único ponto de escrita do `EstadoJogo`; medição em build exportada
  em release, p95
- Forbidden: validar orçamento no editor; recurso proibido pelo ADR-0008; `import` entre `scripts/mundo/` e
  `scripts/luta/`
- Guardrail: Região → Salão e entrada na Rede ≤ 3,0 s (GDD; ADR-0008 mira 2 s); quadro 16,67 ms no PC

---

## Acceptance Criteria

*Pronto quando a carta escaneada entra na luta e os atributos capturados mudam o resultado (`architecture.md`, Marco A):*

- [ ] **Teste de integração do laço**: um scan simulado (poder anunciado injetado no Scan) conclui → `Jogo.registrar_scan`
  → o Salão abre o painel de carta nova → a Pasta valida e monta a `ConfigPartida` com essa carta → `Fluxo.iniciar_luta`
  → `Batalha` termina com um `ResultadoLuta` → `Jogo.registrar_vitoria` ou derrota → Voltar ao Salão com a coleção intacta
- [ ] **Os atributos capturados mudam o resultado**: com duas `ScanDados` da mesma espécie (Força/Agilidade baixos e
  altos) e 20 lutas `--simular` semeadas contra o Novato, a taxa de vitória da carta forte é maior que a da fraca; os
  números ficam no documento de evidência
- [ ] **Playtest completo em build exportada**: o jogador abre o jogo, anda na Região cinza, mira e escaneia a criatura
  até a carta concluir, vai ao Salão, vê o painel de carta nova, monta a pasta (Sugerir), desafia o Novato, luta a
  melhor de 3, vê o Resultado e usa Revanche e Voltar ao Salão; sem erro no console
- [ ] **Capturas retidas** de cada etapa (Região com a barra do scan, carta nova, Pasta, Pré-luta, Luta com a carta
  escaneada, Resultado) em `production/qa/evidence/laco-marco-a-*.webp`, com sign-off em
  `production/qa/evidence/laco-marco-a-evidence.md`
- [ ] **Tempos**: Região → Salão e a entrada na Rede cronometrados no PC de desenvolvimento em build exportada (≤ 3,0 s
  cada, GDD) e o tempo de quadro do laço registrado; o hardware (CPU, GPU, RAM) é anotado para a ADR-0008. Draw calls e
  memória continuam **NOT ASSESSED** (a medição formal por `--medir` fica fora do Marco A: ver índice dos epics)
- [ ] `--autoteste`, `--simular` e a suíte gdUnit4 completa (`GdUnitCmdTool`) passam; o smoke check
  `production/qa/smoke-*.md` do Marco A é rodado e o resultado fica retido

---

## Implementation Notes

*Derivadas de `architecture.md` (Marco A) e das ADRs 0002, 0004 e 0008:*

- Esta story **não cria sistema novo**: ela fecha o que as anteriores deixaram solto (ligações, placeholders, caminhos de
  cena, contexto de entrada) e corrige o que o playtest mostrar. Se o playtest revelar um sistema faltando, criar uma
  story nova em vez de crescer esta.
- O teste de integração usa a API pública (`Scan.configurar`, `Jogo`, `Pasta`, `Fluxo`) com um poder anunciado
  injetado; o playtest manual cobre o que o teste não vê.
- Registrar no relatório quais pendências ficaram (Percepção, relógio, estado auge/ferida, ecos, Duelista/Mestre) para o
  planejamento do Marco B.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- Marco B (momento: relógio, clima, estado ferida/normal/auge, Percepção, Provocação, IA completa, Travessia) e Marco C
  (Rede viva)
- Harness `--medir=<cenario>` e os tetos de draw calls e memória (ADR-0008 §6–7): story própria no início do Marco B

---

## Files

- `prototipo/tests/integration/laco/laco_marco_a_test.gd`
- `prototipo/tests/integration/laco/atributos_mudam_resultado_test.gd`
- `production/qa/evidence/laco-marco-a-evidence.md` e capturas
- `production/qa/smoke-<data>.md`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `prototipo/tests/integration/laco/` existe e passa, **ou** o documento de playtest
  `production/qa/evidence/laco-marco-a-evidence.md`; como a story muda algo observável, as capturas retidas também são
  exigidas

**Status**: [x] `prototipo/tests/integration/laco/` (2 testes) + `production/qa/evidence/laco-marco-a-evidence.md` e 11 capturas

---

## Dependencies

- Depends on: `production/epics/luta-com-carta/story-002-novato-melhor-de-3-e-resultado.md`,
  `production/epics/pasta-e-salao/story-002-salao-pre-luta-e-carta-nova.md`,
  `production/epics/exploracao-e-scan/story-003-scan-por-observacao.md`
- Unlocks: o planejamento do Marco B
