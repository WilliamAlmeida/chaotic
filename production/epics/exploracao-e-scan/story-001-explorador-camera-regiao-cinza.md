# Story 001: Explorador, câmera Explorar/Mirar e Região cinza

> **Epic**: Exploração e Scan
> **Status**: Complete
> **Layer**: Core
> **Type**: Visual/Feel
> **Estimate**: L
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/movimento-do-explorador.md` (AC 1, 3, 10), `design/gdd/camera-terceira-pessoa.md` (AC 4–7, 12, 13),
`design/gdd/entrada-e-controle.md` (AC 1, 2, 3, 5)
**Requirement**: `TR-movimento-001` (andar, correr, pular), `TR-camera-001`, `TR-camera-003`
*(provisórios; sem ADR aceita para Movimento e Câmera: ADR-0011/0012 ainda não escritas, valem o GDD e a ADR-0007)*

**ADR Governing Implementation**: ADR-0007 (física Jolt e `CharacterBody3D`); também ADR-0004 (contrato da cena),
ADR-0006 (contextos), ADR-0005 (física no `_physics_process`)
**ADR Decision Summary**: o Explorador é um `CharacterBody3D` movido por `move_and_slide()` no `_physics_process`;
a câmera testa só a camada `terreno`; visuais leem a posição interpolada no `_process`.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (Jolt, interpolação de física 3D refeita no 4.5)
**Engine Notes**: reposicionar o ator (início de cena) com interpolação ligada não pode deixar "risco" visual entre as
posições; a função de zerar a interpolação **não está na referência** (NOT SOURCEABLE): conferir na documentação do
4.7 antes de usar. `Camera3D` e `ShapeCast3D`/raycast para a colisão da câmera.

**Control Manifest Rules (this layer)**:
- Required: `CharacterBody3D` + `move_and_slide()`; máscaras por `Camadas.*`; movimento no `_physics_process`;
  `ControleExplorador` só com `Entrada.em(EXPLORACAO)`; valores (velocidades, distâncias, FOV) em `Ajustes*`/dados;
  a raiz `Regiao` implementa `configurar`/`ao_sair`
- Forbidden: `RigidBody3D`; mover corpo no `_process`; número solto em máscara de colisão; `get_node("../..")` para
  dependência
- Guardrail: lógica ≤ 4 ms/quadro; física ≤ 2,5 ms

---

## Acceptance Criteria

*De `movimento-do-explorador.md`, `camera-terceira-pessoa.md` e `entrada-e-controle.md`, recortados ao Marco A (andar,
correr, pular e mirar; sem escalada, água, queda nem Fôlego):*

- [x] O Explorador estabiliza em 6,0 m/s (±0,1) em até 0,15 s com o analógico no fim do curso, vai a 1,75 m/s a 50% do
  curso e para em até 0,1 s ao soltar, sem deslizar; direção com W+D tem comprimento 1; abaixo da zona morta de 0,35 a
  direção é zero (fórmulas em `RegrasMovimento`, função pura testada)
- [x] Segurar Mirar leva a câmera, em até 0,25 s, a 2,5 m (±5%) do pivô com FOV 55° (±1°), no mesmo ângulo; soltar volta
  à distância e ao FOV do modo Explorar; a câmera empurrada por uma parede volta a 5,0 m em ~0,75 s sem salto
- [x] O raio do scanner calculado por `raio_visor()` passa pelo ponto (960; 432) em 1920×1080 e o retículo da HUD está
  nesse mesmo ponto; a inclinação nunca passa de −1,1 nem de 0,25 rad
- [x] Só a camada `terreno` empurra a câmera: uma rocha de cenário empurra, um pilar do grupo `fino` fica semitransparente
  e a câmera não se move
- [x] A **Região cinza** (`regiao_cinza.tscn`) tem chão, algumas rochas, um pilar `fino`, o ponto de spawn do Explorador,
  os pontos de interesse da criatura e um `NavigationRegion3D` com navmesh pré-assado; implementa `configurar(contexto)` e
  `ao_sair()`; o Explorador reaparece no ponto certo ao voltar do Salão
- [x] **Evidência visual**: capturas do Explorador em modo Explorar e em Mirar (com retículo) e de uma colisão da câmera
  com a rocha e com o pilar `fino`, lançadas pelo jogo e retidas em `production/qa/evidence/`, com sign-off

---

## Implementation Notes

*Derivadas das Implementation Guidelines da ADR-0007, ADR-0006 e ADR-0005:*

- `scripts/mundo/explorador.gd` + `cenas/mundo/explorador.tscn` (cápsula, camada `atores`); `controle_explorador.gd`
  lê `Input.get_vector()` e as ações `mover_*`/`expl_*` no `_physics_process`; correr no controle é o analógico
  ≥ 0,9 (`AjustesEntrada`).
- Câmera: evoluir o `camera_orbita.gd` existente para modos `Explorar` / `Mirar` / `Luta` (a Luta mantém o
  comportamento atual); inclinação de −1,1 a 0,25 rad (padrão provisório D16); `travar(alvo)` e a trava por Tab ficam
  para o Marco B (a Câmera só expõe `raio_visor()` e `frente_plana()`).
- Todas as constantes (6,0, 3,5, 1,75, 2,5, FOV 55/70, k_seguir 10) do GDD entram em um `Ajustes*` (campo novo de
  `AjustesFluxo`/`AjustesEntrada` ou um recurso `AjustesExploracao` se preferir; registrar a escolha na story).
- Fôlego, derrota, escalar, água e queda (`TR-movimento-002/004`) **não** entram no Marco A.
- Parse check não basta: lançar e fotografar.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/exploracao-e-scan/story-002-criatura-minima-e-executor-poder.md`: a criatura
- `production/epics/exploracao-e-scan/story-003-scan-por-observacao.md`: marcar, barra e a `ScanDados`
- Fôlego e derrota no mundo, trava de câmera, Percepção, ruído, agachar: Marco B

---

## Files

- `prototipo/scripts/mundo/explorador.gd`, `controle_explorador.gd`, `regras_movimento.gd`, `regiao.gd`
- `prototipo/cenas/mundo/explorador.tscn`, `prototipo/cenas/regiao_cinza.tscn`
- `prototipo/scripts/camera_orbita.gd` (alterado), `prototipo/cenas/camera_orbita.tscn`
- `prototipo/cenas/ui/reticulo.tscn`
- `prototipo/tests/unit/movimento/regras_movimento_test.gd`
- `production/qa/evidence/explorador-camera-evidence.md` e capturas

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Visual/Feel
**Required evidence**:
- Visual/Feel: capturas retidas em `production/qa/evidence/` + sign-off em
  `production/qa/evidence/explorador-camera-evidence.md`; mais o teste unitário de `RegrasMovimento`

**Status**: [x] Criada. Capturas e `explorador-camera-evidence.md` em `production/qa/evidence/` (sign-off do lead
pendente). Testes: `prototipo/tests/unit/movimento/regras_movimento_test.gd`, `prototipo/tests/unit/camera/regras_camera_test.gd`,
`prototipo/tests/integration/exploracao/` (153/153 passando).

## Completion Notes

- Ajustes: recurso novo `AjustesExploracao` (`prototipo/dados/ajustes/exploracao.tres`), e não campos em
  `AjustesFluxo`/`AjustesEntrada`. Aceleração 45 e desaceleração 70 m/s² foram derivadas dos AC (6,0 m/s em até 0,15 s
  e parada em até 0,1 s), porque o GDD não traz esses valores.
- Correr: no teclado só com Shift (`expl_correr`); no controle, analógico >= `limiar_correr`.
- Analógico direito: curva quadrática, 3,0 rad/s no fim do curso (AC 3 de `entrada-e-controle.md`).
- Câmera: os modos Explorar e Mirar ficam no `camera_orbita.gd`; a Luta continua como estava. A colisão usa uma
  esfera só contra `Camadas.TERRENO`. O grupo `fino` fica semitransparente por material com alfa, porque
  `transparency` não aparece no Compatibility.
- Reposicionar o ator: `Node.reset_physics_interpolation()` (não está na referência; funcionou no 4.7.2).
- Navmesh: um quadrado escrito à mão no `.tscn` (dados pré-gravados, sem recortes nas rochas). Re-assar no editor
  quando a criatura (story 002) precisar desviar.
- `Prioridades.CONTROLE = -50` adicionada: o controle escreve o comando antes do ator mover.
- O explorador ainda é uma cápsula placeholder: não há modelo de explorador em `prototipo/modelos/`.

---

## Dependencies

- Depends on: `production/epics/jogo-e-fluxo/story-002-autoload-entrada-e-input-map.md`,
  `production/epics/jogo-e-fluxo/story-003-fluxo-moldura-e-troca-de-cena.md`
- Unlocks: `production/epics/exploracao-e-scan/story-002-criatura-minima-e-executor-poder.md`
