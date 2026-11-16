# Story 002: Autoload Entrada, contextos e migração do Input Map

> **Epic**: Estado de jogo, entrada e fluxo de cenas
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/entrada-e-controle.md` (AC 1, 2, 6, 7, 8, 9, 12, 14)
**Requirement**: `TR-entrada-001`, `TR-entrada-002`, `TR-entrada-003`, `TR-entrada-004`
*(provisórios)*

**ADR Governing Implementation**: ADR-0006 (contextos, dispositivo e Pausa); também ADR-0002 (quem pode chamar o quê)
**ADR Decision Summary**: a autoload `Entrada` guarda o contexto (`EXPLORACAO`, `REDE`, `INTERFACE`) e o último
dispositivo (classificado pelo **tipo do evento**); as ações do Input Map têm prefixo por função e cada consumidor só
lê as do seu contexto.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (device IDs do 4.7, backend SDL3 do 4.5, foco duplo do 4.6)
**Engine Notes**: **NOT SOURCEABLE** e a verificar com o controle Xbox real: (1) eventos de controle em "All Devices"
funcionam no 4.7.2/SDL3; (2) o significado dos `"device":16` e `"device":32` hoje em `prototipo/project.godot`
(conferir no editor que cada evento de teclado/mouse está em "All Devices"); (3) `Input.joy_connection_changed` continua
emitido com SDL3. Nunca comparar `event.device == 0`.

**Control Manifest Rules (this layer)**:
- Required: ações com prefixo (`rede_`, `expl_`, `interface_`, `camera_`, `mover_`), `StringName` no código de quadro,
  evento de teclado/mouse **e** de controle em "All Devices"; `ControleJogador` só com `Entrada.em(REDE)`; zona morta e
  limite de correr vêm de `AjustesEntrada`
- Forbidden: testar `KEY_*`/`JOY_BUTTON_*`/`MOUSE_BUTTON_*` para ação de jogo; `event.device == 0`; chamar
  `definir_contexto` fora do `Fluxo`; `set_input_as_handled()` em `Entrada._input`; mutar o Input Map em jogo
- Guardrail: custo desprezível (classificação de evento em `_input`)

---

## Acceptance Criteria

*De `entrada-e-controle.md` e da ADR-0006:*

- [x] `Entrada` é a 2ª autoload (`Dados`, `Entrada`, `Jogo`); `definir_contexto(c)` emite `contexto_mudou`; `em(c)`
  responde ao contexto ativo; o contexto inicial é `INTERFACE`
- [x] Classificação do dispositivo por **tipo de evento**, com eventos sintéticos: tecla/clique/movimento do mouse →
  `&"teclado_mouse"`; botão de joypad → `&"controle"`; eixo de joypad a 0,2 **não** troca e a 0,5 troca (zona morta 0,3
  de `AjustesEntrada`); `dispositivo_mudou` só é emitido quando o tipo muda (AC 9)
- [x] O Input Map migra para as ações `rede_*`, `expl_*`, `camera_*`, `mover_*`, `pausa` e `interface_montagem_*`,
  removendo `ajuda`, `revanche` e `menu`; todo evento de controle está em "All Devices"; um teste confere que cada ação
  da tabela da ADR-0006 existe e que `rede_cantico` não dispara nada no MVP (AC 6)
- [x] `ControleJogador` (luta) usa as ações `rede_*` e só processa com `Entrada.em(REDE)`; com outro contexto ele fica
  inerte; o golpe básico não dispara no mesmo quadro em que o contexto muda para `REDE` com o botão ainda apertado
  (AC 10 de `entrada-e-controle.md`)
- [x] Com mouse solto, o clique esquerdo recaptura e não golpeia (AC 8)
- [ ] Verificação com controle Xbox real: os botões do mapa Rede disparam as ações, LT+RT dispara `expl_escanear` só com
  `expl_mirar` segurada, desconectar o controle emite `controle_desconectado` com o contexto `REDE`/`EXPLORACAO`; o
  resultado é anotado em `production/qa/evidence/entrada-controle-evidence.md`

---

## Implementation Notes

*Derivadas das Implementation Guidelines da ADR-0006:*

- `scripts/entrada.gd` (autoload `extends Node`) com `_input(event)` que **não** marca o evento como tratado e guarda
  `_id_controle_ativo = event.device` do último evento de controle.
- Ações pontuais por `_unhandled_input`; movimento, câmera e ações de segurar por `Input.is_action_pressed()` e
  `Input.get_vector()` no `_physics_process`.
- A regra "`expl_escanear` só vale com `expl_mirar`" e "Interagir cancela o arremesso" ficam nos consumidores (Scan e
  Provocação); aqui só as ações existem.
- Renomear as ações atuais (`pular`, `esquivar`, `ataque_basico`, `carta_1..3`, `cantico`) em `project.godot`,
  `controle_jogador.gd` e na HUD (`hud.gd` / ícones) na mesma story.
- Antes de editar `project.godot` à mão, abrir o projeto no editor 4.7.2 e conferir os eventos gravados; versionar o
  arquivo salvo pelo editor.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/jogo-e-fluxo/story-003-fluxo-moldura-e-troca-de-cena.md`: quem **chama** `definir_contexto`, o menu
  da Pausa e a reação a `controle_desconectado`
- `production/epics/exploracao-e-scan/story-001-explorador-camera-regiao-cinza.md`: o `ControleExplorador`
- Remapeamento de teclas (Alpha) e ícones por dispositivo na HUD final: depois do MVP

---

## Files

- `prototipo/scripts/entrada.gd`
- `prototipo/project.godot` (autoload `Entrada` antes de `Jogo`; ações do Input Map)
- `prototipo/scripts/controle_jogador.gd` (alterado)
- `prototipo/tests/integration/entrada/entrada_contextos_test.gd`
- `prototipo/tests/unit/entrada/entrada_dispositivo_test.gd`
- `production/qa/evidence/entrada-controle-evidence.md`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `prototipo/tests/integration/entrada/entrada_contextos_test.gd` e o documento de playtest com controle
  `production/qa/evidence/entrada-controle-evidence.md`

**Status**: [x] Testes automáticos criados e passando (`tests/unit/entrada/entrada_dispositivo_test.gd`,
`tests/integration/entrada/entrada_contextos_test.gd`); [ ] playtest com controle Xbox real PENDENTE em
`production/qa/evidence/entrada-controle-evidence.md` (item manual; o último critério de aceite fica aberto).

---

## Dependencies

- Depends on: `production/epics/jogo-e-fluxo/story-001-estado-jogo-e-autoload-jogo.md`
- Unlocks: `production/epics/jogo-e-fluxo/story-003-fluxo-moldura-e-troca-de-cena.md`,
  `production/epics/exploracao-e-scan/story-001-explorador-camera-regiao-cinza.md`

---

## Completion Notes

- Input Map regravado com todos os eventos em `device:-1` (All Devices); `Entrada` é a 2ª autoload.
- `ControleJogador` só age com `Entrada.em(REDE)` e ignora a entrada no quadro em que o contexto vira `REDE`.
- Provisório: `batalha.gd` chama `Entrada.definir_contexto` (REDE ao criar o controle, INTERFACE ao fim da luta) até o
  `Fluxo` existir (story 003); remover lá.
- `rede_cantico` segue acionando o Cântico no protótipo atual; a ADR a marca "sem efeito no MVP" (A4): desligar quando o
  combate do MVP substituir o protótipo.
- A `hud.gd` perdeu os atalhos de teclado F1 (ajuda), R (revanche) e M (menu) por causa da remoção das ações (os botões
  de revanche/menu continuam por clique); a ajuda deve ir para a Pausa (story 003).
- Critério com controle Xbox real: manual, ver o documento de evidência.
