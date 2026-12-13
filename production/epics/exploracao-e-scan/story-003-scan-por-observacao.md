# Story 003: Scan por observação — marcar, acompanhar e criar a ScanDados

> **Epic**: Exploração e Scan
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/scan-por-observacao.md` (AC 1–5, 7, 8, 13, 15, 18, 19), `design/gdd/hud-exploracao.md` (barra do scan)
**Requirement**: `TR-scan-001`, `TR-scan-002`, `TR-scan-003`, `TR-scan-004`
*(provisórios; sem ADR aceita específica do Scan: a ADR-0014 ainda não foi escrita, valem o GDD, a ADR-0005 e a
ADR-0002)*

**ADR Governing Implementation**: ADR-0005 (ordem no quadro: `Scan` em `Prioridades.SCAN`); também ADR-0002 (sinal sobe
à raiz, a raiz chama `Jogo.registrar_scan`), ADR-0003 (`ScanDados`), ADR-0006 (ações)
**ADR Decision Summary**: o Scan roda por último no quadro de exploração (+100), lê estado e traços do mesmo instante
e conclui com um sinal que a raiz transforma em `Jogo.registrar_scan`; a regra é função pura.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: MEDIUM (a semântica de `process_priority` entre ramos é **NOT SOURCEABLE**; está
coberta pelo teste da story `fundacao-nucleo/story-001`)
**Engine Notes**: raycast pelo visor via `PhysicsDirectSpaceState3D` (API de consulta de física fora da referência: conferir
na documentação do 4.7 e testar com Jolt).

**Control Manifest Rules (this layer)**:
- Required: `Scan` com `process_priority = Prioridades.SCAN`; regras em `RegrasScan` (puro, `AjustesScan` por parâmetro);
  cria a `ScanDados` no fim do quadro; sinal `carta_concluida(scan)` e a raiz chama `Jogo.registrar_scan`; leitura de
  `expl_mirar` e `expl_escanear` por `Input.is_action_pressed(&"...")` no `_physics_process`
- Forbidden: o Scan escrever em `Jogo.estado`; importar `scripts/luta/`; `randf()` global; número de ajuste fixo no
  código; polling por `$NodePath` na barra do scan
- Guardrail: 1 raycast por quadro enquanto marca; lógica ≤ 4 ms/quadro

---

## Acceptance Criteria

*De `scan-por-observacao.md`, recortados ao Marco A (estado fixo `normal`, sem relógio, sem Percepção):*

- [x] **Marcar**: a criatura a 20 m no visor, com linha de visão, fica marcada depois de 1,2 s mirando e segurando
  Escanear (AC 1); a 35 m a barra não enche (AC 3); segurando Escanear **sem** mirar a barra não enche (AC 13, A2)
- [x] **Barra**: com a barra em 0,67 e a criatura fora do visor (ou mira solta) por 0,4 s, a barra cai para 0,47
  (±0,02) e volta a encher ao reenquadrar mirando (AC 2); a marca se perde a 35 m depois de 5 s e os poderes já
  registrados continuam (AC 7)
- [x] **Acompanhar**: com a criatura marcada e visível na tela, um `poder_anunciado` é registrado mesmo sem mirar
  (AC 4); fora do campo da câmera **não** é registrado e a HUD mostra "fora da tela" (AC 5); o poder interrompido conta
  (A3); cada poder só conta uma vez
- [x] **Concluir**: ao registrar todos os poderes de assinatura da espécie, no `Scan` (+100) é criada **uma**
  `ScanDados` com `estado = &"normal"` (fixo no Marco A), os atributos capturados (`RegrasScan.atributos_capturados`,
  fator 1,0 no `normal`, 1,1 no `auge` e 0,7 na `ferida`, testado nos 3 casos puros: Agilidade 70 no auge → 77, AC 8) e
  os traços do instante; `carta_concluida` é emitido e a raiz chama `Jogo.registrar_scan` (a carta entra com o selo
  NOVA)
- [x] Sair de cena da criatura ou recarregar a região zera o progresso (`TR-scan-002`); o mesmo scan não gera 2 cartas
- [x] **Evidência visual**: captura da barra do scan em 3 momentos (vazia, ~0,67, concluída) e do aviso "fora da tela",
  retida em `production/qa/evidence/scan-barra.webp`

---

## Implementation Notes

*Derivadas das ADR-0005, ADR-0002 e ADR-0003:*

- `scripts/mundo/scan.gd` (componente do Explorador), `scripts/nucleo/regras_scan.gd` (funções estáticas puras),
  `scripts/ui/barra_scan.gd` + `cenas/ui/barra_scan.tscn` (reage a `marcacao_mudou`, `poder_registrado`).
- A raiz `Regiao` injeta Câmera (`raio_visor()`), a criatura e `AjustesScan` em `scan.configurar(...)` e liga
  `carta_concluida` → `Jogo.registrar_scan`.
- `estado_momento()` da criatura devolve `&"normal"` no Marco A; o Scan já chama o método para que o Marco B só troque
  a implementação (ordem R11 e prioridade já corretas). Traços (período, clima, Local) saem vazios.
- A conclusão tem prioridade sobre a derrota (R12): sem derrota no Marco A, deixar um teste/TODO com referência ao AC
  15 de `scan-por-observacao.md` para o Marco B.
- Os números (30 m, 1,2 s, 35 m, 5 s) vêm de `AjustesScan`.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- Estado `auge`/`ferida` real, traços de período/clima, `RelogioMundo` e ordem R11 com o relógio (AC 14, 17–19 do GDD
  na parte de mundo): Marco B
- Assistência de mira por criatura andando e trava (AC 11), carta nova em duplicata e comparação (AC 9): Marco B/C
- O painel de carta nova no Salão: `production/epics/pasta-e-salao/story-002-salao-pre-luta-e-carta-nova.md`

---

## Files

- `prototipo/scripts/mundo/scan.gd`
- `prototipo/scripts/nucleo/regras_scan.gd`
- `prototipo/scripts/ui/barra_scan.gd`, `prototipo/cenas/ui/barra_scan.tscn`
- `prototipo/scripts/mundo/regiao.gd` (alterado: injeção e ligação do sinal)
- `prototipo/tests/unit/scan/regras_scan_test.gd`
- `prototipo/tests/integration/scan/scan_conclusao_test.gd`
- `production/qa/evidence/scan-barra.webp`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `prototipo/tests/unit/scan/regras_scan_test.gd` e o teste de integração, que existem e passam; mais a captura
  retida da barra

**Status**: [x] Criada e passando (2026-11-16): `tests/unit/scan/regras_scan_test.gd` (12),
`tests/integration/scan/scan_conclusao_test.gd` (13), suíte completa 220/220; captura retida em
`production/qa/evidence/scan-barra.webp` (vazia, 67%, "fora da tela", carta nova), gerada por
`prototipo/ferramentas/capturar_scan.tscn`.

**Notas de implementação**: novos ajustes em `AjustesScan` (`taxa_esvaziar` 0,5, `angulo_visor` 12°,
`alcance_acompanhar` 35 m, `altura_mira` 0,8 m); o fator do estado vem de `AjustesCombate` via `Atributos.fator_estado`
(dono: atributos-e-estado.md). Desvio da HUD: o painel fica sempre visível no Marco A (com a dica "Mire e segure...");
o recolher após 5 s, a barra sob o visor, o visor verde e os textos flutuantes no mundo ficaram para a story da HUD.
AC 15 (R12, derrota no mesmo quadro) está como TODO em `Scan.concluir_pendente()` para o Marco B.

---

## Dependencies

- Depends on: `production/epics/exploracao-e-scan/story-002-criatura-minima-e-executor-poder.md`,
  `production/epics/jogo-e-fluxo/story-001-estado-jogo-e-autoload-jogo.md`
- Unlocks: `production/epics/pasta-e-salao/story-001-pasta-logica.md`,
  `production/epics/luta-com-carta/story-003-laco-jogavel-marco-a.md`
