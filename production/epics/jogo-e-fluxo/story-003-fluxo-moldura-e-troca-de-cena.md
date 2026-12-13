# Story 003: Fluxo — moldura do `main.tscn`, troca de cena, camadas e Pausa

> **Epic**: Estado de jogo, entrada e fluxo de cenas
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/fluxo-de-cenas.md` (AC 1, 2, 4, 5, 6, 7, 8, 12, 16, 18), `design/gdd/entrada-e-controle.md` (AC 14)
**Requirement**: `TR-fluxo-001`, `TR-fluxo-002`, `TR-fluxo-005`, `TR-fluxo-006`, `TR-fluxo-007`, `TR-pasta-003`,
`TR-entrada-001`
*(provisórios)*

**ADR Governing Implementation**: ADR-0004 (fluxo de cenas); também ADR-0002, ADR-0005, ADR-0006
**ADR Decision Summary**: `main.tscn` é uma moldura fixa (`CenaAtual`, `CamadaInterface`, `CamadaPausa`,
`CamadaTransicao`); o autoload `Fluxo` troca o filho de `CenaAtual` com carregamento em thread, sem
`change_scene_to_file`; Pré-luta, Resultado e Pausa são camadas.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: LOW (API pré-corte), com pontos **NOT SOURCEABLE** a verificar
**Engine Notes**: verificar no 4.7.2, em janela e em `--headless`, que `ResourceLoader.load_threaded_request` chega a
`THREAD_LOAD_LOADED` e que `load_threaded_get` devolve um `PackedScene` instanciável; que com
`get_tree().paused = true` a camada da Pausa (`PROCESS_MODE_ALWAYS`/`WHEN_PAUSED`) recebe entrada de teclado e controle
e a cena por baixo para; que o quadro não passa de 16,67 ms durante o carregamento da maior arena.

**Control Manifest Rules (this layer)**:
- Required: troca só pelo `Fluxo` (`OCIOSO → SAINDO → TROCANDO → ENTRANDO`); `load_threaded_request` com instanciação
  no thread principal; toda raiz de cena de jogo implementa `configurar(contexto)` e `ao_sair()`; camadas por
  `abrir_camada`; só o `Fluxo` chama `Entrada.definir_contexto`; pedido vindo da física usa `call_deferred`
- Forbidden: `change_scene_to_file()`/`change_scene_to_packed()`; `preload` de cena de topo em `main.gd`/`Fluxo`; nó de
  jogo `ALWAYS` dentro de `CenaAtual`; fades e caminhos de cena fixos no código
- Guardrail: troca de cena ≤ 2 s no PC (o GDD aceita até 3,0 s); polling de status 1×/quadro

---

## Acceptance Criteria

*De `fluxo-de-cenas.md` e `entrada-e-controle.md`, recortados ao Marco A (cenas ainda são esqueletos):*

- [x] `main.tscn` tem a moldura da ADR-0004 (`CenaAtual` PAUSABLE, `CamadaInterface` 10, `CamadaPausa` 50 WHEN_PAUSED,
  `CamadaTransicao` 100 ALWAYS); `Fluxo` é a 4ª autoload (ordem `Dados`, `Entrada`, `Jogo`, `Fluxo`, conferida por
  teste); `main.gd` só registra a moldura e o `preload` de `batalha.tscn`/`loadout.tscn` sai
- [x] Teste de integração com fades de 0 s percorre **Região → Salão → Pré-luta → Luta → Resultado → Salão** com cenas
  esqueleto (`regiao_cinza`, `salao`, Pré-luta e Resultado mínimas), conferindo `cena_trocada`, o contexto de entrada de
  cada etapa (Exploração na Região e no Salão, Interface nas camadas, Rede na Luta) e que só um filho existe em
  `CenaAtual` (AC 1, 4)
- [x] Um segundo pedido de transição durante uma transição em curso é recusado com aviso no log e só uma cena nova
  carrega (AC 7); a Revanche sorteia o Local de novo (chama a Pasta; aqui, um callable injetado) (AC 6)
- [x] A Pausa (`pausa`) abre em Região, Salão e Luta, solta o mouse e congela `CenaAtual` (física, `_process`, timers);
  não abre durante transição (fica guardada e abre ao voltar a `OCIOSO`), nem sobre o Resultado; `controle_desconectado`
  abre a Pausa com aviso; o primeiro botão do menu recebe foco
- [x] `--autoteste` e `--simular=N` continuam indo direto a lutas IA×IA sem Região nem Salão, com fades de 0 s (AC 8);
  ao fim o resultado é o mesmo de antes da story para a mesma semente
- [x] `ResourceLoader.load_threaded_*` verificado no 4.7.2 conforme as Engine Notes; a captura de tela do menu da Pausa
  em `production/qa/evidence/fluxo-pausa.webp`

---

## Implementation Notes

*Derivadas das Implementation Guidelines da ADR-0004:*

- `scripts/fluxo.gd` (autoload, `process_mode = ALWAYS`) com `Etapa`, `registrar_moldura`, `ir_para_regiao`,
  `ir_para_salao`, `iniciar_luta`, `revanche`, `abrir_camada`, `fechar_camada`, `pausar`, `retomar`; sinais `cena_trocada`,
  `luta_terminou`, `pausa_mudou`. `ResultadoLuta` é um Resource novo.
- Cada raiz de cena de jogo implementa `configurar(contexto: Dictionary)` (chamado depois do `add_child`, antes do fade
  in) e `ao_sair()` (a Região grava `Jogo.salvar_estado_regiao`).
- Na entrada da Luta usar o efeito simples de fade; o efeito "entrar na Rede" estilizado é VS (o AC 10 do GDD vale na
  duração, não no efeito).
- As cenas esqueleto são placeholders substituídos pelas stories de exploração e Salão; manter os caminhos em
  `AjustesFluxo`.
- Liberar a cena antiga **antes** de instanciar a nova (pico de memória).
- Parse check não basta: lançar o jogo e fotografar a Pausa.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/exploracao-e-scan/story-001-explorador-camera-regiao-cinza.md`: conteúdo real da Região
- `production/epics/pasta-e-salao/story-002-salao-pre-luta-e-carta-nova.md`: conteúdo real do Salão e da Pré-luta
- `production/epics/luta-com-carta/story-002-novato-melhor-de-3-e-resultado.md`: tela de Resultado de verdade
- Medição por `--medir=<cenario>` e o harness de desempenho: depois do Marco A (ver índice dos epics)
- Descanso que avança o período e relógio parado: Marco B

---

## Files

- `prototipo/scripts/fluxo.gd`, `prototipo/scripts/main.gd` (alterado), `prototipo/main.tscn` (alterado)
- `prototipo/scripts/nucleo/resultado_luta.gd`
- `prototipo/cenas/regiao_cinza.tscn`, `prototipo/cenas/salao.tscn`, `prototipo/cenas/ui/pre_luta.tscn`,
  `prototipo/cenas/ui/resultado.tscn`, `prototipo/cenas/ui/menu_pausa.tscn` (esqueletos)
- `prototipo/tests/integration/fluxo/fluxo_troca_cena_test.gd`
- `prototipo/tests/integration/fluxo/fluxo_pausa_test.gd`
- `production/qa/evidence/fluxo-pausa.webp`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `prototipo/tests/integration/fluxo/` que existe e passa, e a captura retida do menu da Pausa

**Status**: [x] Criado e passando: `prototipo/tests/integration/fluxo/`; captura em `production/qa/evidence/fluxo-pausa.webp`

---

## Dependencies

- Depends on: `production/epics/jogo-e-fluxo/story-002-autoload-entrada-e-input-map.md`,
  `production/epics/dados-de-cartas/story-002-conteudo-marco-a.md` (`AjustesFluxo` com valores)
- Unlocks: `production/epics/exploracao-e-scan/story-001-explorador-camera-regiao-cinza.md`,
  `production/epics/pasta-e-salao/story-002-salao-pre-luta-e-carta-nova.md`
