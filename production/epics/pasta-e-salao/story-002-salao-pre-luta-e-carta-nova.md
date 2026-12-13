# Story 002: Salão mínimo, Tela da pasta, Pré-luta e painel de carta nova

> **Epic**: Pasta e Salão
> **Status**: Complete
> **Layer**: Presentation
> **Type**: UI
> **Estimate**: L
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/tela-da-pasta.md`, `design/gdd/pasta.md` (AC 3, 9, 11, 13), `design/gdd/fluxo-de-cenas.md` (AC 2, 4, 17, 18),
`design/gdd/hud-exploracao.md` (painel de carta nova adiado), `design/gdd/entrada-e-controle.md` (AC 14)
**Requirement**: `TR-pasta-003`, `TR-hudexp-002`, `TR-telapasta-001` (navegação só com controle, versão mínima),
`TR-telapasta-002` (os dois candidatos a Local), `TR-fluxo-004`
*(provisórios; ADR-0016 de HUD e telas ainda não escrita: valem os GDDs e as ADR-0004/0006)*

**ADR Governing Implementation**: ADR-0004 (camadas pelo `Fluxo`); também ADR-0006 (foco e contexto Interface),
ADR-0002 (Presentation só lê e reage a sinais)
**ADR Decision Summary**: Pré-luta, Resultado e estações abrem como camadas da `CamadaInterface` por
`Fluxo.abrir_camada()`; toda tela de Interface dá `grab_focus()` e é navegável só com o controle.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (foco duplo do 4.6; `RichTextLabel` e linhas de `CanvasItem` do 4.7)
**Engine Notes**: com o foco duplo do 4.6, `grab_focus()` dá foco de teclado/controle e a navegação `ui_*` precisa
funcionar só com o controle; linhas de `CanvasItem` ficam mais grossas porque perderam o feather no 4.7.

**Control Manifest Rules (this layer)**:
- Required: camadas por `Fluxo.abrir_camada()`; `grab_focus()` ao abrir e em `dispositivo_mudou(&"controle")`; HUD reage
  a sinais (`scan_registrado`, `contexto_mudou`); mudanças de estado só pelas intenções da Pasta; ícones seguem
  `Entrada.dispositivo_mudou`
- Forbidden: polling por `$NodePath` a cada quadro; tela como filho solto da cena; recurso proibido pelo ADR-0008
- Guardrail: render ≤ 8 ms; troca Região → Salão dentro do orçamento de cena (≤ 2 s; o GDD aceita 3,0 s)

---

## Acceptance Criteria

*De `fluxo-de-cenas.md`, `pasta.md` e `tela-da-pasta.md`, recortados ao Marco A (uma montagem, sem ecos):*

- [x] O **Salão** (`salao.tscn`) tem o Explorador andando (contexto Exploração) e duas estações: **Pasta** e
  **Desafiar**; abrir uma estação passa o contexto para Interface e fechar volta a Exploração (entrada AC 14); sair do
  Salão leva à Região cinza pelo último Nó (fluxo AC 2)
- [x] A **Tela da pasta** mínima lista as cartas de monstro com o selo NOVA, escolhe monstro, equipamento, deck e Local,
  tem **Sugerir** e mostra os motivos de uma montagem inválida; é operável só com o controle (foco inicial, LB/RB
  reservados à Marco C)
- [x] A **Pré-luta** mostra os dois candidatos a Local (o do jogador e o do Novato), o oponente e o estado da montagem;
  **Lutar** fica bloqueado com o motivo quando a montagem é inválida; **Desafiar** sem nenhuma carta de monstro não abre
  a Pré-luta e mostra "Escaneie uma criatura primeiro" (fluxo AC 18)
- [x] O **painel de carta nova** aparece ao chegar ao Salão depois de um scan (R12), mostra a carta (espécie, estado,
  atributos) e some ao fechar; a carta continua com o selo NOVA na Pasta até ser vista
- [x] Teste de integração: `Jogo.registrar_scan` → Salão carrega → o painel abre → Pasta lista a carta → Desafiar abre a
  Pré-luta → Lutar chama `Fluxo.iniciar_luta` com uma `ConfigPartida` válida
- [x] **Evidência de UI**: uma captura retida de cada tela tocada (Salão com estações, Tela da pasta, Pré-luta, painel de
  carta nova, Pré-luta bloqueada) em `production/qa/evidence/`, lançadas pelo jogo

---

## Implementation Notes

*Derivadas das ADR-0004 e ADR-0006:*

- `scripts/ui/tela_pasta.gd`, `pre_luta.gd`, `painel_carta_nova.gd` e as cenas em `cenas/ui/`; `salao.gd` implementa
  `configurar`/`ao_sair` e liga os sinais às camadas.
- Os esqueletos criados em `jogo-e-fluxo/story-003` são substituídos; manter os caminhos de `AjustesFluxo`.
- Aproveitar a `coluna_loadout` e a `carta.tscn` do protótipo para listar cartas; o `loadout.tscn` atual deixa de ser
  carregado por `main.gd` (já removido na story do Fluxo).
- Parse check não basta: lançar e fotografar, também com o controle.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- Descansar, Ecodex, comparação de duplicatas, 3 montagens, ecos, coluna Cântico (bloqueada com "em breve"): Marco C
- Tela de Resultado: `production/epics/luta-com-carta/story-002-novato-melhor-de-3-e-resultado.md`
- Arte final e tema: depois do MVP

---

## Files

- `prototipo/scripts/salao.gd`, `prototipo/cenas/salao.tscn`
- `prototipo/scripts/ui/tela_pasta.gd`, `pre_luta.gd`, `painel_carta_nova.gd`
- `prototipo/cenas/ui/tela_pasta.tscn`, `pre_luta.tscn`, `painel_carta_nova.tscn`
- `prototipo/tests/integration/salao/salao_pasta_pre_luta_test.gd`
- `production/qa/evidence/salao-*.webp`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: UI
**Required evidence**:
- UI: captura retida de cada tela tocada em `production/qa/evidence/`; mais o teste de integração

**Status**: [x] Criada — `prototipo/tests/unit/pasta/estado_tela_pasta_test.gd` (11), `prototipo/tests/integration/salao/salao_pasta_pre_luta_test.gd` (4); capturas `production/qa/evidence/salao-carta-nova.webp`, `salao-estacoes.webp`, `salao-tela-pasta.webp`, `salao-pre-luta.webp`, `salao-pre-luta-bloqueada.webp`, `salao-desafiar-sem-monstro.webp` (geradas por `prototipo/ferramentas/capturar_salao.tscn`, lançando `main.tscn`)

---

## Dependencies

- Depends on: `production/epics/pasta-e-salao/story-001-pasta-logica.md`,
  `production/epics/jogo-e-fluxo/story-003-fluxo-moldura-e-troca-de-cena.md`
- Unlocks: `production/epics/luta-com-carta/story-003-laco-jogavel-marco-a.md`
