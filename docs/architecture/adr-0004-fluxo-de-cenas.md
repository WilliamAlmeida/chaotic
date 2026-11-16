# ADR-0004: Fluxo de cenas (`CenaAtual`, carregamento em thread durante o fade, camadas e Pausa)

## Status
Accepted

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), com autorização prévia do usuário para decidir sem perguntar (decisão D10 de
`docs/architecture/architecture.md`; Pausa no Esc/Start pelo padrão provisório D16). Revisão do Technical Director:
TD gate skipped (review mode lean).

## Summary
O jogo precisa trocar entre Região, Salão e Luta com fade, sem travar o quadro, e mostrar Pré-luta, Resultado e Pausa
por cima da cena jogável. Decidiu-se que a autoload `Fluxo` troca o filho de um nó `CenaAtual` em `main.tscn` (em vez
de `change_scene_to_file`), carrega a cena seguinte com `ResourceLoader.load_threaded_request` durante o fade de
saída e a instancia no thread principal, e que Pré-luta, Resultado, Pausa e Transição são camadas (`CanvasLayer`)
fixas acima da cena, com a Pausa feita por `SceneTree.paused` e `process_mode`.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | LOW (`ResourceLoader.load_threaded_*`, `SceneTree.paused`, `process_mode` e `CanvasLayer` existem desde o 4.0, antes do corte de conhecimento). MEDIUM na UI da Pausa (foco duplo do 4.6, coberto pela ADR-0006/0016) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md`, `current-best-practices.md`, `modules/ui.md` (foco do mouse/toque separado do foco de teclado/controle, 4.6), `modules/input.md` (`DEVICE_ID_*`, 4.7) |
| **Post-Cutoff APIs Used** | None. **NOT SOURCEABLE**: o comportamento de `load_threaded_request`/`load_threaded_get_status` no 4.7 não está coberto por `docs/engine-reference/godot/`; a decisão se apoia na API pré-corte e exige a verificação abaixo |
| **Verification Required** | (1) No 4.7.2, `load_threaded_request` de uma arena e de uma Região chega a `THREAD_LOAD_LOADED` e `load_threaded_get` devolve um `PackedScene` instanciável, em janela e em `--headless`. (2) O quadro não passa de 16,67 ms durante o carregamento (medir no profiler com a maior arena). (3) Com `get_tree().paused = true`, a camada da Pausa (`PROCESS_MODE_ALWAYS`) recebe entrada de controle e de teclado, e a cena por baixo para (física, IA, `RelogioMundo`) |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001, ADR-0002 (o `Fluxo` é uma das 4 autoloads; lê `Jogo` e chama `Entrada`), ADR-0003 (`LocalDados.cena_arena` como caminho; `AjustesFluxo`) |
| **Enables** | ADR-0005 (o `Fluxo` sorteia o Local com o RNG semeado), ADR-0006 (troca de contexto de entrada), ADR-0016 (camadas de UI) |
| **Blocks** | Story "Fluxo mínimo: Região cinza → Salão → Pré-luta → Luta → Resultado" do Marco A; Pausa |
| **Ordering Note** | O sorteio do Local na transição (R7) usa o RNG decidido na ADR-0005; até ela ser aceita, a story usa um `RandomNumberGenerator` com semente da `ConfigPartida` já no formato final |

## Context

### Problem Statement
Hoje `main.gd` alterna loadout e batalha com `preload` das duas cenas e `add_child`/`queue_free` em `_trocar_tela`,
sem fade, sem Pausa (o Esc só solta o mouse) e sem exploração. O GDD de Fluxo de cenas pede: uma cena de jogo por vez
(Região, Salão, Luta), Pré-luta e Resultado como camadas, Pausa por cima de qualquer cena jogável, transição
fade → carregamento → fade (com a variação "entrar na Rede"), menos de 3 s por troca, troca de contexto de entrada a
cada cena, e `--autoteste`/`--simular=N` indo direto a lutas IA×IA. Regiões são cenas grandes: carregá-las no thread
principal congelaria o fade.

### Constraints
- Uma cena de jogo por vez (TR-fluxo-001); estado persistente fica no `EstadoJogo` (ADR-0002).
- Orçamento de troca de cena: ≤ 2 s no PC, ≤ 4 s no mobile (D11); o GDD aceita até 3 s.
- Instanciar nós e mexer na árvore só no thread principal.
- Um sinal emitido durante o `_physics_process` não pode trocar a cena na hora (invariante 3 da arquitetura).
- `--simular` roda em `--headless --fixed-fps 60`, sem janela e sem esperar fades.
- Pausa navegável só com controle (foco duplo do 4.6).

### Requirements
- Trocar Região ↔ Salão ↔ Luta com fade, sem travar o quadro durante o carregamento.
- Pré-luta, Resultado e Pausa como camadas, sem descarregar a cena de baixo.
- Pausar relógio, física e IA na Pausa, no Salão e na Luta (relógio), retomando ao sair.
- Pedido de Pausa durante a transição só abre depois que a nova cena terminar de entrar (Edge Case do GDD).
- Contexto de entrada correto em cada cena e camada.

## Decision

### 1. `main.tscn` é a moldura fixa
```
Main (Node, main.gd)                         process_mode = ALWAYS
├── CenaAtual (Node)                         process_mode = PAUSABLE   ← único filho = Regiao | Salao | Batalha
├── CamadaInterface (CanvasLayer, layer 10)  process_mode = PAUSABLE   ← Pré-luta, Resultado, estações do Salão
├── CamadaPausa (CanvasLayer, layer 50)      process_mode = WHEN_PAUSED ← menu da Pausa
└── CamadaTransicao (CanvasLayer, layer 100) process_mode = ALWAYS      ← fade e efeito "entrar na Rede"
```
`main.gd` só registra esses nós no `Fluxo` (`Fluxo.registrar_moldura(...)`) no `_ready()`. Toda a lógica de troca vai
para o `Fluxo` (autoload, `process_mode = ALWAYS`). O jogo **não** usa `SceneTree.change_scene_to_file()` nem
`change_scene_to_packed()`.

### 2. Troca de cena: máquina de estados do `Fluxo`
`OCIOSO → SAINDO (fade de saída ‖ carregamento em thread) → TROCANDO → ENTRANDO (fade de entrada) → OCIOSO`

1. `ir_para_regiao(id)`, `ir_para_salao()` ou `iniciar_luta(config)` chegam ao `Fluxo` (sempre adiados com
   `call_deferred` se vierem de um sinal de física). Pedido durante uma transição em curso é **recusado** com aviso
   no log; pedido de Pausa durante a transição fica **guardado** e abre ao chegar em `OCIOSO`.
2. **SAINDO**: o `Fluxo` chama `ResourceLoader.load_threaded_request(caminho, "PackedScene")` e, ao mesmo tempo,
   começa o fade de saída na `CamadaTransicao`. A cena atual recebe `ao_sair()` para gravar o próprio estado (a Região
   chama `Jogo.salvar_estado_regiao`). A entrada do jogador é desligada.
3. A cada quadro o `Fluxo` consulta `load_threaded_get_status`. Quando o fade terminou **e** o status é `LOADED`,
   passa a **TROCANDO**: remove e libera o filho antigo de `CenaAtual`, chama `load_threaded_get`, instancia e
   adiciona a cena nova, chama `cena.configurar(contexto)` (a raiz de composição recebe `ConfigPartida`, `id` da
   região ou `EstadoRegiao`), define o contexto de entrada e o estado do relógio. Falha no carregamento
   (`THREAD_LOAD_FAILED`) volta ao Salão com erro no log.
4. **ENTRANDO**: fade de entrada; ao fim, `cena_trocada` é emitido e a entrada é religada.
5. A entrada na Luta troca o fade simples pelo efeito "entrar na Rede", com duração
   `max(duracao_efeito_rede, fade_saida + tempo_carregamento) + fade_entrada` (fórmula do GDD).

Durações e caminhos de cena (Salão, regiões) vêm de `AjustesFluxo` (ADR-0003); o caminho da arena vem de
`LocalDados.cena_arena`. Com `--autoteste`/`--simular`, o `Fluxo` usa fades de 0 s e vai direto à `Batalha` IA×IA.

### 3. Camadas
- **Pré-luta** (Salão) e **Resultado** (Luta) são instanciadas pelo `Fluxo` na `CamadaInterface`, por cima da cena,
  sem descarregá-la. São removidas quando a cena troca ou quando a camada fecha. Contexto de entrada: `INTERFACE`.
- **Estações do Salão** (Pasta, Descansar) também abrem na `CamadaInterface`.
- O `Fluxo` mantém uma **pilha de contextos**: abrir uma camada empilha `INTERFACE`; fechar restaura o anterior.

### 4. Pausa
- Esc/Start (ação `pausar`) abre a Pausa em qualquer cena jogável (Região, Salão, Luta), substituindo o
  comportamento antigo do Esc (D16). O `Fluxo` faz `get_tree().paused = true`, mostra a `CamadaPausa`, solta o mouse
  e empilha o contexto `INTERFACE`.
- Com `paused = true`, tudo sob `CenaAtual` e `CamadaInterface` para (física, IA, timers, `_process`). O
  `RelogioMundo` é `PAUSABLE` e para junto; além disso, o `Fluxo` chama `Jogo.relogio.pausar()` no Salão e na Luta
  (TR-tempo-001).
- A Pausa **não** abre durante transição (fica guardada), nem sobre o Resultado (a luta já acabou), nem em
  `--simular`.

### Architecture Diagram
```
 Fluxo (autoload, ALWAYS)
   │ ir_para_*() / iniciar_luta(config)       [call_deferred se vier da física]
   ▼
 OCIOSO ──► SAINDO ─────────────────────────────► TROCANDO ─────────────► ENTRANDO ──► OCIOSO
            │ load_threaded_request(caminho)       │ load_threaded_get()     │ fade in
            │ fade out (CamadaTransicao)           │ instantiate() (main)    │ cena_trocada
            │ cena.ao_sair() → Jogo.salvar_…       │ CenaAtual: troca filho  │ entrada religada
            └ poll status a cada quadro            │ cena.configurar(ctx)
                                                   │ Entrada.definir_contexto, relógio pausa/retoma

 Main ─┬─ CenaAtual ──► Regiao | Salao | Batalha            (PAUSABLE)
       ├─ CamadaInterface ──► Pré-luta | Resultado | estações (PAUSABLE)
       ├─ CamadaPausa ──► MenuPausa                          (WHEN_PAUSED)
       └─ CamadaTransicao ──► Fade | EfeitoRede              (ALWAYS)
```

### Key Interfaces
```gdscript
# scripts/fluxo.gd (autoload "Fluxo")
enum Etapa { OCIOSO, SAINDO, TROCANDO, ENTRANDO }
signal cena_trocada(tipo: StringName)                   # &"regiao" | &"salao" | &"luta"
signal luta_terminou(resultado: ResultadoLuta)
signal pausa_mudou(pausado: bool)
func registrar_moldura(cena_atual: Node, interface: CanvasLayer, pausa: CanvasLayer, transicao: CanvasLayer) -> void
func ir_para_regiao(id: StringName, no: StringName) -> void
func ir_para_salao() -> void
func iniciar_luta(config: ConfigPartida) -> void        # invariante: config validada pela Pasta; Local já sorteado (R7)
func revanche() -> void                                  # sorteia o Local de novo (R7)
func abrir_camada(cena: PackedScene) -> Node             # empilha contexto INTERFACE
func fechar_camada(no: Node) -> void                     # restaura o contexto anterior
func pausar() -> void                                    # guardado se Etapa != OCIOSO
func retomar() -> void
var etapa: Etapa                                         # leitura

# Contrato de toda cena de jogo (raiz de Regiao, Salao, Batalha)
func configurar(contexto: Dictionary) -> void            # chamado pelo Fluxo depois de add_child, antes do fade in
func ao_sair() -> void                                   # grava o próprio estado persistente via Jogo
```

### Implementation Guidelines
- A troca de cena **must** passar pelo `Fluxo`; código **must never** chamar `change_scene_to_file()`,
  `change_scene_to_packed()` ou trocar o filho de `CenaAtual` diretamente.
- Cenas de Região, Salão e arena **must** ser carregadas com `ResourceLoader.load_threaded_request` e instanciadas no
  thread principal; código de jogo **must never** instanciar nós ou mexer na árvore fora do thread principal.
- Cenas de topo **must never** ser `preload`adas em `main.gd` ou no `Fluxo` (o `preload` atual de `batalha.tscn` e
  `loadout.tscn` sai).
- Um pedido de troca vindo de um sinal emitido no `_physics_process` **must** ser adiado com `call_deferred`.
- Toda raiz de cena de jogo **must** implementar `configurar(contexto)` e `ao_sair()`.
- Pré-luta, Resultado e estações **must** abrir pelo `Fluxo.abrir_camada()` na `CamadaInterface`, nunca como filhos
  soltos da cena.
- Só o `Fluxo` **must** chamar `Entrada.definir_contexto()`; abrir e fechar camadas **must** empilhar e restaurar o
  contexto.
- A Pausa **must** usar `get_tree().paused`; nós que precisam rodar pausados **must** declarar `process_mode`
  explicitamente (`ALWAYS` ou `WHEN_PAUSED`); nenhum nó de jogo dentro de `CenaAtual` **must** ser `ALWAYS`.
- Durações de fade e caminhos de cena **must** vir de `AjustesFluxo`, não de constantes no código.
- O menu da Pausa **must** ser navegável só com controle e dar foco ao primeiro botão ao abrir (foco duplo do 4.6,
  ADR-0006/0016).

## Alternatives Considered

### Alternative 1: `SceneTree.change_scene_to_file()` / `change_scene_to_packed()`
- **Description**: usar a troca de cena nativa do Godot, com as camadas como autoloads.
- **Pros**: menos código; padrão conhecido.
- **Cons**: substitui a cena raiz inteira, então fade, Pausa e Transição teriam de virar autoloads extras (contra o
  limite de 4 da ADR-0002); carregamento síncrono no thread principal trava o fade; menos controle sobre o momento em
  que a cena antiga sai e a nova é configurada.
- **Rejection Reason**: a moldura fixa com `CenaAtual` mantém as camadas sem novas autoloads e permite o carregamento
  em thread controlado pelo `Fluxo`.

### Alternative 2: Carregamento síncrono (`load()`) atrás de uma tela preta
- **Description**: fade out, `load()` no thread principal, fade in.
- **Pros**: simples e determinístico; sem estados de polling.
- **Cons**: o quadro congela durante o `load()` (a Região é a cena maior); no mobile isso pode passar de segundos com
  a tela parada e o sistema considerar o app travado.
- **Rejection Reason**: contraria o orçamento de quadro e a meta de porte mobile. O ganho de simplicidade é pequeno
  diante da API threaded já existente.

### Alternative 3: Manter todas as cenas carregadas e alternar visibilidade
- **Description**: Região, Salão e Luta vivem juntos; só um fica visível e processando.
- **Pros**: troca instantânea.
- **Cons**: memória somada de todas as cenas; contraria TR-fluxo-001; estado espalhado em nós em vez de no
  `EstadoJogo`.
- **Rejection Reason**: conflita com a ADR-0002 e com o orçamento de memória mobile.

## Consequences

### Positive
- O fade continua animado enquanto a Região carrega; a troca cabe no orçamento sem congelar.
- Pausa, Transição e camadas existem sem novas autoloads.
- Um único ponto (`Fluxo`) decide contexto de entrada e estado do relógio a cada troca, o que torna a regra
  testável.
- `--autoteste`/`--simular` usam o mesmo caminho do jogo, só com fades de 0 s.

### Negative
- O `Fluxo` tem uma máquina de estados própria e polling de carregamento a testar.
- Toda cena de topo precisa cumprir o contrato `configurar`/`ao_sair`.
- A falha de carregamento precisa de um caminho de erro (volta ao Salão).

## Risks
- **`load_threaded_*` com comportamento diferente no 4.7.2** (não coberto pela referência). *Mitigação*: Verification
  Required (1) é a primeira tarefa da story do Fluxo; se falhar, cair para `load()` síncrono atrás do fade como
  reserva temporária, registrada como dívida.
- **Nó de jogo com `process_mode = ALWAYS` dentro da cena** continua rodando na Pausa. *Mitigação*: teste de
  integração que pausa e confere que nenhum `_physics_process` da cena roda; regra no Implementation Guidelines.
- **Troca de cena disparada dentro da física** (ring-out, derrota do explorador). *Mitigação*: `call_deferred`
  obrigatório e a etapa `OCIOSO` como pré-condição.
- **Carregamento de arena ainda pesado** por causa das cenas de monstro. *Mitigação*: medir no `/perf-profile`; se
  passar do orçamento, carregar o modelo do monstro também em thread.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| fluxo-de-cenas.md | TR-fluxo-001: uma cena de jogo por vez; Pré-luta, Resultado e Pausa como camadas | `CenaAtual` com um único filho; `CamadaInterface` e `CamadaPausa` |
| fluxo-de-cenas.md | TR-fluxo-002: `ConfigPartida` com o Local sorteado na transição; a Revanche sorteia de novo (R7) | `iniciar_luta(config)` recebe o Local já sorteado; `revanche()` sorteia de novo (RNG da ADR-0005) |
| fluxo-de-cenas.md | TR-fluxo-005: fade → carregamento → fade; transição estilizada ao entrar na Rede | Etapas `SAINDO`/`TROCANDO`/`ENTRANDO`; efeito "entrar na Rede" na `CamadaTransicao` com a fórmula do GDD |
| fluxo-de-cenas.md | TR-fluxo-006: `--autoteste` e `--simular=N` vão direto a lutas IA×IA | O `Fluxo` lê a linha de comando e usa o mesmo caminho com fades de 0 s |
| fluxo-de-cenas.md | TR-fluxo-007: Pausa por cima de qualquer cena jogável | `get_tree().paused` + `CamadaPausa` `WHEN_PAUSED`; Esc/Start; guardada durante transição |
| pasta.md | TR-pasta-003: a Pasta abre só no Salão e na Pré-luta | Estações e Pré-luta só existem como camadas sobre o Salão; não há caminho para a Pasta na Região ou na Luta |
| entrada-e-controle.md | TR-entrada-001: contextos Exploração / Rede / Interface trocados pelo Fluxo | Só o `Fluxo` chama `Entrada.definir_contexto`; pilha de contextos para camadas |

## Performance Implications
- **CPU**: polling de `load_threaded_get_status` uma vez por quadro durante a transição (desprezível). O
  carregamento roda em thread de trabalho; a instanciação no thread principal pode custar alguns ms num único quadro,
  coberto pelo fade.
- **Memory**: só uma cena de jogo residente (mais a camada aberta). Pico durante `TROCANDO`, quando a cena antiga é
  liberada e a nova instanciada; liberar antes de instanciar reduz o pico.
- **Load Time**: meta ≤ 2 s por troca no PC e ≤ 4 s no mobile (D11), medida do início do fade de saída ao fim do fade
  de entrada.
- **Network**: não se aplica.

## Migration Plan
1. Criar `scripts/fluxo.gd` e registrar como 4ª autoload (ADR-0002).
2. Reestruturar `main.tscn` na moldura (`CenaAtual` + 3 camadas); `main.gd` passa a só registrar a moldura.
3. Mover de `main.gd` para o `Fluxo` a leitura de `--autoteste`/`--simular`, o laço de simulação e o resumo
   impresso; remover os `preload` de `loadout.tscn` e `batalha.tscn`.
4. Dar a `batalha.tscn` o contrato `configurar`/`ao_sair`; o `loadout.tscn` atual vira provisoriamente a Pré-luta
   até a Tela da pasta existir.
5. Adicionar a ação `pausar` (Esc/Start) ao InputMap e o menu da Pausa; remover o "Esc solta o mouse" antigo.
6. Acrescentar Região cinza e Salão mínimos (Marco A) usando o mesmo caminho.

## Validation Criteria
- `--simular=20` em `--headless` termina sem erro passando pelo `Fluxo`.
- Teste de integração: Região → Salão → Pré-luta → Luta → Resultado → Salão sem vazamento de nós (contagem de nós de
  `CenaAtual` volta ao mesmo valor).
- Profiler: nenhum quadro acima de 16,67 ms durante o fade de entrada na maior arena; troca total ≤ 2 s no PC.
- Teste manual com evidência em `production/qa/evidence/`: Pausa aberta por Esc e por Start na Região, no Salão e na
  Luta; a cena de baixo para; navegação só com controle funciona.
- Grep: nenhum `change_scene_to_` no código.

## Related
- ADR-0001, ADR-0002, ADR-0003 (depende).
- ADR-0005 (sorteio do Local), ADR-0006 (contextos e Pausa na entrada), ADR-0016 (camadas de UI) — previstas.
- `docs/architecture/architecture.md` — D10, D16; Data Flow §4–§5; Fronteiras de thread.
- `design/gdd/fluxo-de-cenas.md`, `design/gdd/entrada-e-controle.md`, `design/gdd/pasta.md`.
