# Story 002: Criatura mínima (Rotina e poder espontâneo com anúncio) e ExecutorPoder

> **Epic**: Exploração e Scan
> **Status**: Complete
> **Layer**: Feature
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/ia-de-criatura.md` (AC 1, 13), `design/gdd/poderes-assinatura.md`
**Requirement**: `TR-iacriatura-001` (parcial: Rotina e tick de 10 Hz), `TR-iacriatura-003`, `TR-iacriatura-006`
(parcial: renascimento semeado), `TR-poderes-002` (perfil CRIATURA)
*(provisórios)*

**ADR Governing Implementation**: ADR-0010 (IA de criatura); também ADR-0009 (executor de poder), ADR-0005, ADR-0007,
ADR-0003
**ADR Decision Summary**: a criatura é `CharacterBody3D` + `CerebroCriatura` + `NavigationAgent3D` + `ExecutorPoder`
(perfil CRIATURA); um `AgendadorIA` dá no máximo 1 tick de 0,1 s por criatura por quadro; o anúncio de poder é um sinal
emitido no início do anúncio.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: MEDIUM (`@abstract` do 4.5; override tipado do 4.7; escala da navegação)
**Engine Notes**: `NavigationAgent3D.target_position`, `get_next_path_position()`, `is_navigation_finished()`,
`navigation_layers` definido explicitamente; navmesh pré-assado no editor; avoidance desligado. `@abstract` e overrides
tipados com `return` explícito.

**Control Manifest Rules (this layer)**:
- Required: só o `AgendadorIA` chama `CerebroCriatura.tick()`; `AgendadorIA` com `process_priority = Prioridades.IA`;
  regras numéricas em `RegrasCriatura` (puras, com `rng` e `AjustesCriatura`); comportamento por dados; um único
  `ExecutorPoder`; criatura configurada por `configurar(...)` pela raiz
- Forbidden: decidir no `_process` da criatura; script por espécie; `randf()`/`randi()`; `navigation_layers` no padrão;
  estímulo emitido por poder de criatura; segunda implementação de poder
- Guardrail: IA ≤ 1,5 ms por quadro (12 ativas); aqui há 1 criatura, medir mesmo assim e registrar

---

## Acceptance Criteria

*De `ia-de-criatura.md` (AC 1 e 13) e da ADR-0010, recortados ao Marco A (sem Percepção, sem reação a estímulo):*

- [x] Uma criatura em Rotina na Região cinza (espécie da story `dados-de-cartas/story-002`) anda entre pontos de
  interesse pelo navmesh e, em 35 s sem estímulos, usa pelo menos 1 poder com anúncio de 0,6 s; o 1º uso cai entre 12 e
  20 s e os seguintes entre 20 e 35 s (`RegrasCriatura.intervalo_espontaneo` pura, testada com `rng` semeado)
- [x] O `ExecutorPoder` (perfil CRIATURA) emite `poder_anunciado(poder, criatura)` no **início** do anúncio e, se
  interrompido, o sinal já emitido continua valendo; a recarga é `RegrasPoder.recarga` pura; nenhum estímulo é emitido
- [x] O `AgendadorIA` dá no máximo 1 tick por criatura por quadro, em ordem fixa por índice, com defasagem inicial
  `fase = indice / N × 0,1 s`, e expõe `custo_ultimo_quadro_ms()`; `process_priority = Prioridades.IA`
- [x] O renascimento é semeado: com a mesma `semente_mundo` e o mesmo índice a criatura nasce igual (estado
  `normal` fixo no Marco A) e a posição de origem é a do ponto da Região
- [x] O anúncio é **legível**: o `Telegrafo` existente (ou equivalente) mostra qual poder vai sair durante o 0,6 s;
  captura retida em `production/qa/evidence/criatura-anuncio.webp`
- [x] Nenhum `randf`/`randi` global no código novo de `scripts/mundo/`; o perfil CRIATURA do executor **não** calcula
  dano (a criatura do Marco A não ataca o Explorador)

---

## Implementation Notes

*Derivadas das Implementation Guidelines da ADR-0010 e ADR-0009:*

- `scripts/mundo/criatura.gd`, `cerebro_criatura.gd`, `agendador_ia.gd`, `regras_criatura.gd`;
  `scripts/nucleo/poderes/executor_poder.gd` e `regras_poder.gd`; `cenas/mundo/criatura.tscn` (modelo da espécie
  escolhida, `NavigationAgent3D`, `ExecutorPoder`).
- No Marco A existe só a camada `Rotina` (e o esqueleto de `Reagindo` para o poder espontâneo); `Dormindo`, `Alerta`,
  `Investigando` e os 3 temperamentos são Marco B. Deixar a máquina por prioridade pronta para receber as outras.
- A raiz `Regiao` chama `criatura.configurar(especie, origem, pontos, relogio, canal, rng, ajustes_ia, agendador)`;
  `relogio` e `canal` são `null` no Marco A (documentar no `configurar`).
- **Desvio conhecido e aceito**: a ADR-0009 manda um só `ExecutorPoder` para todos os atores. O Marco A cria o
  executor com o perfil CRIATURA; o `Lutador` continua com o código de poder atual até o Marco C (migração para o
  perfil LUTA). Registrar em `docs/tech-debt-register.md` (`TD-` próprio) ao fechar a story.
- Navegação: ligar `is_navigation_finished()` antes de `get_next_path_position()`; voadores com altura de 1,6 m (só se a
  espécie escolhida voar).

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/exploracao-e-scan/story-003-scan-por-observacao.md`: quem escuta `poder_anunciado`
- Percepção, estímulos, `CanalEstimulos`, temperamentos, fúria, sono, LOD de 12 criaturas, fuga da Arisca: Marco B
- Ataque da criatura contra o Explorador e Fôlego: Marco B
- Migração do `Lutador` para o `ExecutorPoder`: Marco C

---

## Files

- `prototipo/scripts/mundo/criatura.gd`, `cerebro_criatura.gd`, `agendador_ia.gd`, `regras_criatura.gd`
- `prototipo/scripts/nucleo/poderes/executor_poder.gd`, `regras_poder.gd`
- `prototipo/cenas/mundo/criatura.tscn`, `prototipo/cenas/regiao_cinza.tscn` (alterado: criatura e navmesh)
- `prototipo/tests/unit/criatura/regras_criatura_test.gd`
- `prototipo/tests/integration/criatura/criatura_rotina_poder_test.gd`
- `production/qa/evidence/criatura-anuncio.webp`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `prototipo/tests/integration/criatura/criatura_rotina_poder_test.gd` (existe e passa) e o teste unitário
  de `RegrasCriatura`; mais a captura retida do anúncio

**Status**: [x] Criados e passando (ver Completion Notes)

---

## Dependencies

- Depends on: `production/epics/exploracao-e-scan/story-001-explorador-camera-regiao-cinza.md`,
  `production/epics/dados-de-cartas/story-002-conteudo-marco-a.md`
- Unlocks: `production/epics/exploracao-e-scan/story-003-scan-por-observacao.md`

## Completion Notes
- Custo da IA medido no teste de integração: no máximo 0,914 ms por quadro com 1 criatura (teto 1,5 ms, ADR-0008).
- Captura `production/qa/evidence/criatura-anuncio.webp` conferida pelo coordenador: rótulo "Garra Cinzenta" e telegrafo no chão visíveis.
- Pendente: sign-off de feel pelo lead e conferir o navmesh no editor.
