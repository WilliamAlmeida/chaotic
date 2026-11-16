# Story 001: Núcleo determinístico, camadas de colisão e configuração de física/renderer

> **Epic**: Fundação do núcleo
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/combate-na-rede.md` (determinismo, empurrão, ring-out), `design/gdd/fluxo-de-cenas.md`
(`--simular`), `design/gdd/tempo-e-clima.md` (ordem no quadro, R11)
**Requirement**: `TR-combate-006`, `TR-combate-004`, `TR-iaduelista-003`, `TR-tempo-003`, `TR-plataforma-001`
*(IDs provisórios de `architecture.md`; o texto vigente fica em `docs/architecture/tr-registry.yaml` depois do
`/architecture-review`)*

**ADR Governing Implementation**: ADR-0005 (determinismo e ordem no quadro); também ADR-0007 (física), ADR-0001
(pastas), ADR-0008 (renderer)
**ADR Decision Summary**: um `RandomNumberGenerator` por domínio, derivado de uma semente-mãe por `Sorteio.gerador`;
ordem no quadro por constantes de `Prioridades`; atores são `CharacterBody3D` no Jolt a 60 Hz; camadas de colisão
nomeadas e acessadas por `Camadas.*`; renderer fixado em GL Compatibility.
**ADR Version**: 2026-11-16 (ADR-0005, 0007, 0001, 0008)

**Engine**: Godot 4.7.2 | **Risk**: HIGH (ADR-0007: Jolt padrão do 4.6; interpolação refeita no 4.5)
**Engine Notes**: três pontos **NOT SOURCEABLE** viram teste aqui: (1) `process_priority` ordena `_process` entre ramos
diferentes da árvore; (2) `move_and_slide()` com Jolt a 33 m/s não atravessa colisor de 0,3 m; (3) `String.hash()`
estável entre execuções. O nome exato da chave de `project.godot` do motor 3D não está na referência: conferir no
editor (Project Settings → Physics → 3D → Physics Engine) e anotar a chave na story ao fechar.

**Control Manifest Rules (this layer)**:
- Required: um gerador por domínio com `Sorteio.gerador`; `process_priority` só com constantes de `Prioridades`;
  máscaras só com `Camadas.*`; Jolt fixado explicitamente, 60 ticks, interpolação ligada; renderer GL Compatibility
- Forbidden: `randf()`/`randi()`/`randomize()`/`seed()`/`Array.shuffle()`/`Array.pick_random()` em lógica;
  `RigidBody3D` para atores; `WorldBoundaryShape3D`; número solto em `process_priority`
- Guardrail: lógica GDScript ≤ 4 ms/quadro; física ≤ 2,5 ms; deslocamento máximo de 0,55 m por tick (33 m/s ÷ 60)

---

## Acceptance Criteria

*De `combate-na-rede.md` (AC 5 e 15, desempate semeado), `fluxo-de-cenas.md` (AC 8, `--simular`) e das Verification
Required das ADRs 0005 e 0007:*

- [x] `Sorteio.gerador(semente, dominio)` devolve sequências idênticas para a mesma semente e o mesmo domínio, e
  sequências diferentes para domínios diferentes; `embaralhar`, `escolher` e `chance` são determinísticos com a mesma
  semente; `String.hash()` dá o mesmo valor em duas execuções do processo (verificado fixando o valor esperado no teste)
- [x] `Prioridades.RELOGIO = -100`, `IA = 0` e `SCAN = 100` existem e um teste monta três nós em ramos diferentes da
  árvore (um deles filho de um nó no topo, como um autoload) e confirma que o `_process` roda nesta ordem
- [x] `Camadas.*` (TERRENO, ATORES, CRIATURAS, OBSTACULOS, ZONAS, FINO) existe e os nomes das 6 camadas 3D estão em
  `project.godot` (Layer Names); um teste lê `ProjectSettings` e confere nomes e ordem
- [x] `project.godot` fixa Jolt como motor 3D, 60 ticks/s, interpolação de física ligada e GL Compatibility (desktop e
  `rendering_method.mobile`); um teste lê as chaves de `ProjectSettings` e falha se qualquer uma divergir
- [x] Teste de tunelamento: um `CharacterBody3D` com cápsula de raio 0,35 m, a 33 m/s, contra uma parede de 0,3 m e
  contra uma `ZonaQueda` de 4 m, não atravessa a parede e entra na zona. Se falhar, esta story implementa a
  sub-divisão do movimento (flag em `AjustesCombate`, ADR-0007 §3) e o teste passa com ela ligada
- [x] Teste de varredura: nenhum arquivo novo em `scripts/nucleo/`, `scripts/mundo/` e `scripts/luta/` contém
  `randf(`, `randi(`, `randomize(`, `seed(`, `.shuffle(` nem `.pick_random(`

---

## Implementation Notes

*Derivadas das Implementation Guidelines da ADR-0005, ADR-0007 e ADR-0001:*

- Criar as pastas `prototipo/scripts/nucleo/`, `prototipo/scripts/mundo/` e `prototipo/scripts/luta/`. Nenhum
  arquivo legado muda de pasta nesta story.
- `scripts/nucleo/sorteio.gd` (`class_name Sorteio`, `extends RefCounted`): `gerador`, `embaralhar` (Fisher–Yates),
  `escolher`, `chance`. A semente do domínio é `("%d:%s" % [semente, dominio]).hash()`.
- `scripts/nucleo/prioridades.gd` e `scripts/nucleo/camadas.gd` com as constantes da ADR.
- A chave de Jolt, de `physics_ticks_per_second` e de interpolação são conferidas no editor; o teste de
  `ProjectSettings` usa as chaves reais confirmadas.
- O teste de tunelamento é de integração (cena mínima: parede, zona, corpo) e roda em `--headless`. Registrar o
  resultado e a decisão sobre sub-passos no próprio arquivo de teste.
- Doc comment (`##`) em toda classe e função pública.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/dados-de-cartas/story-001-tipos-de-dados-e-api-dados.md`: `AjustesCombate` como Resource (aqui
  só o flag, ou o valor mínimo necessário ao teste)
- `production/epics/luta-com-carta/story-001-atributos-e-lutador-le-scandados.md`: trocar os `randf`/`randi` do
  código legado (`batalha`, `lutador`, `controle_ia`, `perigo`, `dados`) por geradores injetados
- `RelogioMundo` e o teste de ordem R11 com o relógio real: Marco B

---

## Files

- `prototipo/scripts/nucleo/sorteio.gd`
- `prototipo/scripts/nucleo/prioridades.gd`
- `prototipo/scripts/nucleo/camadas.gd`
- `prototipo/project.godot` (física, renderer e nomes das camadas)
- `prototipo/tests/unit/nucleo/sorteio_determinismo_test.gd`
- `prototipo/tests/unit/nucleo/prioridades_ordem_test.gd`
- `prototipo/tests/unit/nucleo/configuracao_projeto_test.gd`
- `prototipo/tests/integration/fisica/tunelamento_jolt_test.gd`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: testes em `prototipo/tests/unit/nucleo/` e `prototipo/tests/integration/fisica/`, que existem e passam

**Status**: [x] Criados e passando (18+ casos). Chave do motor 3D: `physics/3d/physics_engine="Jolt Physics"`. Tunelamento: parede de 0,3 m e ZonaQueda de 4 m a 33 m/s passaram sem sub-divisão do movimento (flag em AjustesCombate não é necessário).

---

## Dependencies

- Depends on: None
- Unlocks: todas as outras stories do Marco A (`dados-de-cartas/story-001`, `jogo-e-fluxo/story-001`, ...)
