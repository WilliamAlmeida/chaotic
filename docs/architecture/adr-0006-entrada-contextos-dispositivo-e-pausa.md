# ADR-0006: Entrada — contextos Rede/Exploração/Interface, último dispositivo e Pausa

## Status
Accepted

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), com autorização do usuário para decidir sem perguntar. Base: D2 e D16 de
`docs/architecture/architecture.md` e `design/gdd/entrada-e-controle.md` (Core Rules e Mapas).

## Summary
O jogo tem dois contextos de jogo (Rede e Exploração) e o contexto Interface, com teclas que mudam de função entre eles
(E é assinatura na Rede e Interagir na Exploração; F é 2º poder na Rede e Provocar na Exploração), e as HUDs precisam
dos ícones do último dispositivo usado. Decidiu-se: o autoload `Entrada` guarda o contexto ativo (trocado só pelo
`Fluxo`) e o último dispositivo (detectado pelo **tipo** do evento, regra do 4.7); cada contexto tem ações próprias no
Input Map com prefixo `rede_`/`expl_`, as compartilhadas ficam sem prefixo, e Esc/Start viram a ação `pausa`.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Input |
| **Layer** | Foundation |
| **Knowledge Risk** | HIGH — device IDs de mouse/teclado mudaram no 4.7; backend de controle SDL3 no 4.5; foco duplo no 4.6 |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md`, `deprecated-apis.md`, `current-best-practices.md`, `modules/input.md` |
| **Post-Cutoff APIs Used** | `InputEvent.DEVICE_ID_MOUSE` / `InputEvent.DEVICE_ID_KEYBOARD` (4.7; só como referência, a decisão usa o tipo do evento); comportamento do foco duplo (4.6) |
| **Verification Required** | (1) Os eventos de controle no Input Map funcionam com o controle Xbox real no 4.7.2/SDL3 quando o evento está em "All Devices". (2) O significado dos valores `"device":16` (teclas) e `"device":32` (mouse) gravados hoje em `prototipo/project.godot`: NOT SOURCEABLE — a referência não dá o valor numérico das constantes nem diz como o Input Map grava "All Devices" no 4.7; verificar no editor que cada evento de teclado/mouse está em "All Devices". (3) O sinal `Input.joy_connection_changed` continua emitido com o backend SDL3: NOT SOURCEABLE — a API é anterior ao cutoff e `modules/input.md` não a menciona; testar desconectando o controle. (4) Com o foco duplo do 4.6, `grab_focus()` dá foco de teclado/controle e a navegação `ui_*` funciona só com o controle |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 (autoload `Entrada` é uma das 4 permitidas); ADR-0004 (o `Fluxo` troca o contexto e é dono da camada de Pausa) |
| **Enables** | ADR-0012 (câmera: analógico direito, trava, mirar), ADR-0016 (HUDs e telas: ícones por dispositivo, foco duplo) |
| **Blocks** | Movimento do explorador, Scan (mirar/escanear), Provocação, Tela da pasta, Pausa |
| **Ordering Note** | A renomeação das ações existentes (`pular` → `rede_pular` etc.) entra na mesma story que cria o autoload `Entrada`, para não haver um período com os dois nomes |

## Context

### Problem Statement
Hoje existe só o contexto da luta: `controle_jogador.gd` lê `Input.get_vector("mover_esq", ...)` e trata ações em
`_unhandled_input`. O Input Map (`prototipo/project.godot`) tem `mover_*`, `pular`, `esquivar`, `ataque_basico`,
`carta_1..3`, `cantico`, `travar_camera`, `ajuda` (F1), `revanche` (R) e `menu` (M); Esc só solta o mouse. O GDD pede
um mapa de Exploração inteiro, um contexto Interface, ícones pelo último dispositivo, Pausa no Esc/Start, pausa
automática quando o controle desconecta, e ações de segurar e soltar (mirar, escanear só mirando, provocar com
cancelamento por Interagir). O Godot não tem contextos de entrada nativos no Input Map, então a forma precisa ser
decidida antes do Movimento e do Scan.

### Constraints
- Toda tecla ou botão vem do Input Map; nada escrito no código (Core Rule 1).
- No 4.7, mouse e teclado não reportam mais `device == 0` (`deprecated-apis.md`); identificar pelo tipo do evento.
- Foco duplo (4.6): o foco do mouse e o do teclado/controle são separados.
- Sem remapeamento no MVP (Core Rule 12), mas nada pode impedi-lo no Alpha.
- Mobile depois do MVP (`TR-plataforma-002`): toque e `VirtualJoystick` (4.7) não podem exigir reescrever os
  consumidores.

### Requirements
- Só um contexto ativo; o `Fluxo` é o único que troca (`TR-entrada-001`).
- Teclado/mouse e controle Xbox, com "último dispositivo" para os ícones (`TR-entrada-002`).
- Pausa no Esc/Start sobre qualquer cena jogável (`TR-entrada-003`, `TR-fluxo-007`).
- Ações de segurar e soltar com estados consultáveis (`TR-entrada-004`).
- Tela da pasta navegável só com o controle (`TR-telapasta-001`).

## Decision

### 1. Autoload `Entrada` (Foundation)

```gdscript
## Entrada: contexto de entrada ativo e último dispositivo usado (autoload).
extends Node

enum Contexto { EXPLORACAO, REDE, INTERFACE }

## Emitido quando o Fluxo troca o contexto.
signal contexto_mudou(novo: Contexto)
## Emitido quando o tipo de dispositivo do último evento relevante muda.
signal dispositivo_mudou(tipo: StringName)        # &"teclado_mouse" | &"controle"
## Emitido quando o controle em uso desconecta.
signal controle_desconectado()

var contexto: Contexto = Contexto.INTERFACE       # leitura livre
var dispositivo: StringName = &"teclado_mouse"     # leitura livre

## Só o Fluxo chama (invariante de API Boundaries).
func definir_contexto(c: Contexto) -> void
## true se o contexto ativo é c (atalho para os consumidores).
func em(c: Contexto) -> bool
```

- **Detecção do dispositivo** em `_input(event)` (antes da GUI, para que um clique consumido pela interface também
  conte), **sem** marcar o evento como tratado:
  - `InputEventKey`, `InputEventMouseButton`, `InputEventMouseMotion` → `&"teclado_mouse"`;
  - `InputEventJoypadButton` → `&"controle"`; `InputEventJoypadMotion` só conta se `absf(axis_value)` ≥
    `ZONA_MORTA_DISPOSITIVO` (0,3, constante de ajuste em `AjustesEntrada`, ADR-0003), para drift do analógico não
    trocar os ícones;
  - **nunca** comparar `event.device == 0`. Guarda `_id_controle_ativo = event.device` do último evento de controle.
  - Emite `dispositivo_mudou` só quando o tipo muda.
- **Controle desconectado**: `Entrada` liga `Input.joy_connection_changed` no `_ready()`; se o id desconectado é o
  `_id_controle_ativo` e o contexto é `REDE` ou `EXPLORACAO`, emite `controle_desconectado`. O `Fluxo` escuta e abre
  a Pausa com aviso (Core Rule 11).
- `Entrada` **não** lê movimento nem ações de jogo: os consumidores leem o `Input` direto, filtrando pelo contexto.

### 2. Ações no Input Map por contexto

| Grupo | Ações | Observação |
|---|---|---|
| Compartilhadas (Rede e Exploração) | `mover_frente`, `mover_tras`, `mover_esq`, `mover_dir` (já existem), `camera_esq`, `camera_dir`, `camera_cima`, `camera_baixo` (analógico direito, novas), `travar_camera` (Tab / R3, já existe), `pausa` (Esc / Start, nova) | |
| Rede | `rede_pular` (Espaço / A), `rede_esquivar` (Shift / B), `rede_basico` (J, clique esq. / X), `rede_carta_1..3` (1, 2, 3 / LB, Y, RB), `rede_assinatura_1` (E / LT), `rede_assinatura_2` (F / L3), `rede_cantico` (Q / RT, sem efeito no MVP, A4) | renomeia as atuais `pular`, `esquivar`, `ataque_basico`, `carta_1..3`, `cantico` |
| Exploração | `expl_correr` (Shift), `expl_pular` (Espaço / A), `expl_agachar` (C / B), `expl_interagir` (E / X), `expl_provocar` (F / Y), `expl_mirar` (botão dir. / LT), `expl_escanear` (botão esq. / RT), `expl_eco` (Q / LB), `expl_ecodex` (I / Back) | correr no controle é o analógico esquerdo ≥ 0,9 (regra no consumidor, valor em `AjustesEntrada`) |
| Interface | `ui_*` nativas (navegar, `ui_accept`, `ui_cancel`), `interface_montagem_ant` (Q / LB), `interface_montagem_prox` (E / RB) | |
| Removidas | `ajuda`, `revanche`, `menu` | ajuda e revanche vão para o menu de Pausa |

- Eventos de controle no Input Map usam **"All Devices"**. Os eventos atuais gravados com `"device":0` são corrigidos
  na migração (com `device` 0 a ação só atende o controle de id 0, e o id que o SDL3 atribui ao controle não está na
  referência).
- **Consumidores por contexto**: `ControleJogador` (luta) só processa com `Entrada.em(REDE)`; `ControleExplorador`
  só com `Entrada.em(EXPLORACAO)`. Cada um liga e desliga `set_process_unhandled_input()` e
  `set_physics_process()` em `contexto_mudou`. Ações de um contexto **nunca** são lidas por consumidor de outro, por
  isso a mesma tecla pode existir em `rede_*` e `expl_*` sem conflito.
- Ações pontuais chegam por `_unhandled_input` (Core Rule 4); movimento, câmera e ações de segurar (`expl_mirar`,
  `expl_escanear`, `expl_provocar`, `expl_correr`) são lidas no `_physics_process` com `Input.is_action_pressed()` e
  `Input.get_vector()`, usando `StringName` (`&"expl_mirar"`), como pede `modules/input.md`.
- Regras de combinação ficam no consumidor: `expl_escanear` só vale com `expl_mirar` pressionada (A2); apertar
  `expl_interagir` com `expl_provocar` segurada cancela o arremesso (A2); B / botão direito não cancelam.

### 3. Pausa e Esc

- `pausa` (Esc / Start) é tratada por um nó da camada fixa de Pausa do `Fluxo` (ADR-0004), com `process_mode` que roda
  com a árvore pausada. Nos contextos `REDE` e `EXPLORACAO`, `pausa` abre a Pausa, solta o mouse
  (`Input.mouse_mode = Input.MOUSE_MODE_VISIBLE`) e o `Fluxo` muda o contexto para `INTERFACE`; ao fechar, o `Fluxo`
  devolve o contexto anterior. O comportamento antigo "Esc só solta o mouse" deixa de existir (D16).
- No contexto `INTERFACE` (estações do Salão, Pré-luta, Ecodex, menus), Esc / B são `ui_cancel` = voltar. **Start**
  continua abrindo a Pausa em qualquer contexto; Esc só abre a Pausa quando não há tela de Interface para fechar.
- Mouse solto: com o mouse fora do modo capturado, um clique esquerdo recaptura e **não** dá golpe nem escaneia
  (Core Rule 7; já implementado em `controle_jogador.gd`).

### 4. Foco (4.6)

- Toda tela que entra no contexto `INTERFACE` chama `grab_focus()` num controle inicial (foco de teclado/controle) e,
  em `dispositivo_mudou(&"controle")`, garante que algum controle tem foco. O estilo de foco é testado nas duas vias
  (mouse e controle), conforme `modules/input.md`.

### Architecture Diagram

```
                eventos do SO (teclado, mouse, SDL3)
                              │
                 Entrada._input  ──► dispositivo_mudou ──► HUDs (ícones)
                              │   └─ joy_connection_changed ─► controle_desconectado ─► Fluxo ─► Pausa
                              ▼
              GUI (Control)  ── consome cliques/ui_* no contexto INTERFACE
                              ▼
          _unhandled_input / leitura no _physics_process
       ┌──────────────────────┼───────────────────────────┐
  ControleJogador       ControleExplorador            Pausa (camada do Fluxo)
  (só se REDE)          (só se EXPLORACAO)            ação `pausa`, roda pausada
  rede_* + compartilh.  expl_* + compartilhadas
                              ▲
                 Fluxo ── Entrada.definir_contexto(c) ── contexto_mudou
```

### Key Interfaces

```gdscript
# Entrada (autoload)
enum Contexto { EXPLORACAO, REDE, INTERFACE }
signal contexto_mudou(novo: Contexto)
signal dispositivo_mudou(tipo: StringName)
signal controle_desconectado()
var contexto: Contexto
var dispositivo: StringName
func definir_contexto(c: Contexto) -> void   # invariante: só o Fluxo chama
func em(c: Contexto) -> bool

# Ações (StringName) — lista completa na seção 2
```

### Implementation Guidelines
- Código **must never** testar tecla ou botão físico (`KEY_*`, `JOY_BUTTON_*`, `MOUSE_BUTTON_*`) para ação de jogo;
  só ações do Input Map. Exceção: `Entrada` classifica eventos por tipo.
- Código **must never** usar `event.device == 0` para distinguir dispositivo (`deprecated-apis.md`).
- Só o `Fluxo` **must** chamar `Entrada.definir_contexto()`.
- Um consumidor de ações `rede_*` **must never** ler ações `expl_*` e vice-versa.
- Ações novas **must** seguir os prefixos (`rede_`, `expl_`, `interface_`, `camera_`, `mover_`) e ser criadas no
  Input Map com evento de teclado/mouse **e** de controle, este em "All Devices".
- Nomes de ação em código de quadro **must** usar `StringName` (`&"..."`).
- `Entrada._input` **must never** chamar `set_input_as_handled()`.
- Telas de Interface **must** dar `grab_focus()` a um controle ao abrir e ser testadas só com o controle.
- Valores numéricos de entrada (zona morta do dispositivo, limite de correr 0,9) **must** vir de `AjustesEntrada`.

## Alternatives Considered

### Alternative 1: Um só conjunto de ações, sem prefixo, com o significado decidido pelo contexto
- **Description**: uma ação `acao_e` que vale assinatura na Rede e interagir na Exploração.
- **Pros**: menos ações no Input Map.
- **Cons**: o nome da ação não diz o que ela faz; o remapeamento do Alpha ficaria preso (não dá para remapear
  "Interagir" sem mexer na assinatura); ícones da HUD não sabem que texto mostrar.
- **Rejection Reason**: o remapeamento por função (Alpha) exige ações por função.

### Alternative 2: Trocar o Input Map em tempo de execução (`InputMap.action_erase_events` ao mudar de contexto)
- **Description**: carregar só as ações do contexto ativo.
- **Pros**: impossível ler ação de outro contexto.
- **Cons**: mutar o Input Map em jogo complica o remapeamento salvo e os testes; um erro deixa o jogo sem controle.
- **Rejection Reason**: o filtro por consumidor dá o mesmo isolamento sem mutar estado global.

### Alternative 3: Último dispositivo por `event.device`
- **Description**: `device == 0` = teclado/mouse.
- **Pros**: código já visto em exemplos antigos.
- **Cons**: errado no 4.7 (`breaking-changes.md`); controles também podem ter id 0.
- **Rejection Reason**: deprecated.

## Consequences

### Positive
- E e F podem ter funções diferentes por contexto sem `if` espalhado.
- Ícones da HUD vêm de um só sinal.
- O remapeamento do Alpha tem ações por função para remapear.
- O mobile pode emitir as mesmas ações (`VirtualJoystick`, botões de toque) sem mudar consumidores.

### Negative
- Renomear 9 ações existentes e atualizar `controle_jogador.gd` e `hud.gd`.
- Ações duplicadas por contexto (Espaço em `rede_pular` e `expl_pular`) aumentam o Input Map.
- Perde-se o atalho F1/R/M do protótipo (vai para a Pausa).

## Risks
- **Controle não reconhecido com evento em "All Devices" no SDL3** — mitigação: teste com o controle Xbox real
  (Validation Criteria) antes de fechar a story.
- **`joy_connection_changed` não disparar no SDL3** — mitigação: teste manual; se falhar, `Entrada` checa
  `Input.get_connected_joypads()` a cada 1 s nos contextos de jogo (custo desprezível). API anterior ao cutoff, não
  coberta pela referência.
- **Drift do analógico trocar os ícones** — mitigação: zona morta de dispositivo.
- **Esc no contexto Interface ambíguo (voltar × pausar)** — mitigação: regra fixa da seção 3; o playtest confirma.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| entrada-e-controle.md | Core Rule 1: tudo no Input Map (TR-entrada-003) | ações por contexto; proibido testar tecla física |
| entrada-e-controle.md | Core Rule 2: contextos Rede/Exploração/Interface trocados pelo Fluxo (TR-entrada-001) | `Entrada.Contexto`, `definir_contexto` só pelo Fluxo |
| entrada-e-controle.md | Core Rule 9: ícones do último dispositivo (TR-entrada-002) | `dispositivo_mudou` pelo tipo do evento |
| entrada-e-controle.md | Core Rule 10: Esc/Start pausam e soltam o mouse (TR-entrada-003) | ação `pausa`, camada de Pausa do Fluxo |
| entrada-e-controle.md | Core Rule 11: controle desconectado pausa | `controle_desconectado` → Fluxo |
| entrada-e-controle.md | Core Rules 13–14: escanear só mirando; provocar segurando, cancelar com Interagir (TR-entrada-004) | ações de segurar lidas no `_physics_process`; combinação no consumidor |
| entrada-e-controle.md | Mapas Rede, Exploração e Interface | tabela da seção 2 |
| tela-da-pasta.md | Navegação completa por controle; LB/RB trocam montagens (TR-telapasta-001) | `ui_*`, `interface_montagem_*`, `grab_focus()` |

## Performance Implications
- **CPU**: desprezível (classificação de evento em `_input`).
- **Memory**: desprezível.
- **Load Time**: nenhum.
- **Network**: não se aplica.

## Migration Plan
1. No editor, renomear `pular`, `esquivar`, `ataque_basico`, `carta_1..3`, `cantico` para os nomes `rede_*`; remover
   `ajuda`, `revanche`, `menu`; criar `pausa`, `camera_*`, `rede_assinatura_1/2`, as `expl_*` e as
   `interface_montagem_*`. Trocar todos os eventos de controle para "All Devices".
2. Criar o autoload `Entrada` (`scripts/nucleo/entrada.gd`), registrado depois de `Dados` (ordem do D2).
3. Atualizar `controle_jogador.gd` para os novos nomes e para o filtro de contexto.
4. A ação `pausa` entra junto com a camada de Pausa da ADR-0004; até lá, o `Fluxo` mínimo trata `pausa`.
5. `ControleExplorador` nasce já com as ações `expl_*`.

## Validation Criteria
- Teste unitário: `Entrada` recebe um `InputEventKey` → `dispositivo == &"teclado_mouse"`; um `InputEventJoypadButton`
  → `&"controle"`; um `InputEventJoypadMotion` com `axis_value` 0,1 não troca; o sinal só sai na troca.
- Teste unitário: com contexto `EXPLORACAO`, o `ControleJogador` não reage a `rede_basico`.
- Teste manual com controle Xbox: todas as ações dos três mapas respondem; desconectar o controle na Exploração abre
  a Pausa com aviso; a Tela da pasta é navegável só com o controle.
- Lint: grep por `device == 0` e por `KEY_`/`JOY_BUTTON_` fora de `entrada.gd` em `prototipo/scripts/` retorna zero.

## Related
- ADR-0002 (autoloads), ADR-0004 (Fluxo e Pausa), ADR-0012 (câmera), ADR-0016 (HUD e foco)
- `docs/architecture/architecture.md` (D2, D16, API Boundaries `Entrada`)
- `design/gdd/entrada-e-controle.md`, `design/gdd/tela-da-pasta.md`, `design/gdd/scan-por-observacao.md`,
  `design/gdd/provocacao-e-estimulos.md`
