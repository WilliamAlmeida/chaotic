# ADR-0002: Autoloads mínimas (Dados, Entrada, Jogo, Fluxo), `EstadoJogo` e comunicação por sinais, sem EventBus

## Status
Accepted

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), com autorização prévia do usuário para decidir sem perguntar (decisões D2, D3 e D4
de `docs/architecture/architecture.md`). Revisão do Technical Director: TD gate skipped (review mode lean).

## Summary
O jogo troca de cena (Região, Salão, Luta) e a coleção, o progresso, o relógio do mundo e o estado das regiões
precisam sobreviver a essas trocas sem virar estado global espalhado. Decidiu-se ter exatamente quatro autoloads
(`Dados`, `Entrada`, `Jogo`, `Fluxo`, nesta ordem), guardar o estado persistente num Resource só de dados
(`EstadoJogo`) mantido pela autoload `Jogo`, e comunicar por sinais diretos com injeção de referências pela raiz de
cada cena, sem barramento global de eventos.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | LOW (autoload, sinais e Resource não mudaram de assinatura no 4.7); MEDIUM só no `duplicate_deep()` (4.5) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md` (4.5 `duplicate_deep()`, 4.7 override com retorno tipado), `deprecated-apis.md` (`duplicate()` em Resources aninhados → `duplicate_deep()`), `current-best-practices.md` (Resources), `modules/input.md` (`DEVICE_ID_*`, para a autoload `Entrada`) |
| **Post-Cutoff APIs Used** | `Resource.duplicate_deep()` (4.5) para copiar dados derivados do catálogo antes de guardá-los no `EstadoJogo` |
| **Verification Required** | (1) Teste gdUnit4: alterar a cópia devolvida por `duplicate_deep()` de uma `ScanDados` com Arrays/Dictionaries aninhados não altera o original. (2) A ordem das autoloads em `project.godot` é `Dados`, `Entrada`, `Jogo`, `Fluxo`, e o `_ready()` de `Jogo` consegue chamar `Dados` |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 |
| **Enables** | ADR-0004 (o `Fluxo` é uma destas autoloads), ADR-0005 (`semente_mundo` no `EstadoJogo`), ADR-0006 (detalhe da `Entrada`), ADR-0013 (`CanalEstimulos`), ADR-0018 (save do `EstadoJogo`, VS) |
| **Blocks** | Stories de `Jogo`/`EstadoJogo`, `Fluxo` mínimo e Scan → coleção do Marco A |
| **Ordering Note** | Deve ser aceita junto com a ADR-0003 (os tipos guardados no `EstadoJogo` são definidos lá) |

## Context

### Problem Statement
Hoje o protótipo tem uma autoload (`Dados`) e um `main.gd` que alterna telas e guarda o último loadout em variáveis
próprias. O MVP acrescenta exploração, coleção de cartas escaneadas, relógio do mundo, estado das regiões, NPCs
vencidos e o último Nó usado. Tudo isso precisa atravessar a troca de cena (TR-fluxo-001 descarrega a cena anterior).
Sem uma regra, a tendência em Godot é criar uma autoload por necessidade e um EventBus "para desacoplar", o que espalha
estado mutável global e torna as regras impossíveis de testar sem a árvore de cena.

### Constraints
- Padrão do projeto: cenas compostas por nós, Resources tipados para dados, sinais para comunicação.
- Coding standards: métodos públicos testáveis por injeção de dependência, não por singletons.
- No MVP não há gravação em disco; no VS, o `EstadoJogo` será serializado (ADR-0018) e não pode carregar `.tres` com
  script vindo de `user://`.
- O relógio do mundo é global, para no Salão, na Luta e na Pausa, e avança no descanso (TR-tempo-001).

### Requirements
- Estado entre cenas: coleção (`ScanDados`, poderes registrados, ecos, Locais), montagens, estado por região
  (caminhos, objetos destruídos, itens), NPCs vencidos, último Nó, semente do mundo.
- A Provocação precisa emitir estímulos sem conhecer a IA (TR-provocacao-001).
- Serializável no futuro: só tipos simples, `id`s de catálogo e Resources de dados, nenhum `Node`.

## Decision

### 1. Exatamente quatro autoloads, nesta ordem
| Ordem | Autoload | Script | Papel |
|---|---|---|---|
| 1 | `Dados` | `scripts/dados.gd` (já existe) | Catálogo somente leitura (ADR-0003) |
| 2 | `Entrada` | `scripts/entrada.gd` | Contexto de entrada ativo e último dispositivo (detalhe na ADR-0006) |
| 3 | `Jogo` | `scripts/jogo.gd` | Dono do `EstadoJogo`; nó filho `RelogioMundo` (Tempo e clima) |
| 4 | `Fluxo` | `scripts/fluxo.gd` | Troca de cena, camadas, Pausa, `ConfigPartida` (ADR-0004) |

Qualquer autoload nova **exige uma ADR** que mostre por que o estado precisa atravessar cenas e não cabe numa das
quatro.

### 2. `EstadoJogo`: um Resource só de dados
`EstadoJogo` (`scripts/nucleo/estado_jogo.gd`, `extends Resource`) contém apenas tipos simples, `StringName`/`id` de
catálogo e Resources de dados (`ScanDados`, `Montagem`, `EstadoRegiao`). **Nunca** guarda `Node`, `Callable`,
`Signal` nem referência a cena. A autoload `Jogo` cria um `EstadoJogo` novo no `_ready()` (jogo novo: `semente_mundo`
gerada e o Nó inicial já registrado, R10) e o mantém na memória enquanto o jogo roda.

Leitura é livre (`Jogo.estado`); **escrita só pelos métodos de `Jogo`** (`registrar_scan`, `registrar_vitoria`,
`salvar_estado_regiao`, `registrar_no`...), que mantêm os invariantes (selo NOVA e painel adiado, R12; Local do NPC
na coleção na 1ª vitória, R9). Tudo o que entra no `EstadoJogo` vindo do catálogo é cópia (`duplicate_deep()`);
nenhum Resource de catálogo é guardado e alterado.

### 3. Sinais sobem, chamadas descem, a raiz da cena injeta
- A raiz de cada cena (`Regiao`, `Salao`, `Batalha`) é a **raiz de composição**: no `_ready()` ela entrega aos filhos
  as referências de que precisam (`criatura.configurar(relogio, canal_estimulos, rng)`) e liga os sinais.
- Um nó chama métodos dos filhos e emite sinais para quem está acima. Um filho **não** busca o pai nem irmãos por
  `get_node("../..")` ou caminho absoluto.
- **Não há EventBus global.** Quando há muitos emissores para muitos ouvintes dentro de uma cena, usa-se um **canal
  local** que é nó da própria cena e some com ela. O único previsto no MVP é o `CanalEstimulos` da Região (pedra,
  eco, armadilha e ruído → criaturas próximas), detalhado na ADR-0013.
- Regras puras (`scripts/nucleo/`, funções estáticas de Combate e Pasta) **não** acessam autoloads: recebem dados e
  `rng` por parâmetro.

### 4. Quem pode acessar cada autoload
| Autoload | Quem pode ler | Quem pode chamar métodos que mudam estado |
|---|---|---|
| `Dados` | qualquer nó (é imutável) | ninguém (não há métodos de escrita) |
| `Entrada` | qualquer nó (sinais `contexto_mudou`, `dispositivo_mudou`) | só o `Fluxo` (`definir_contexto`) |
| `Jogo` | raízes de composição, Presentation (HUDs, Tela da pasta), `Fluxo` | raízes de composição e `Fluxo`; a Pasta só por intenção do jogador vinda da Tela da pasta |
| `Fluxo` | raízes de composição e Presentation | raízes de composição e camadas de UI (Pausa, Resultado, Pré-luta) |

Componentes internos (Scan, Criatura, Lutador...) recebem `RelogioMundo`, `EstadoJogo` ou callbacks **injetados** pela
raiz, em vez de ler `Jogo` diretamente; assim são testáveis com um `RelogioMundo` falso.

### Architecture Diagram
```
 project.godot [autoload]:  Dados → Entrada → Jogo(+RelogioMundo) → Fluxo
                               ▲         ▲          ▲                  │ troca CenaAtual (ADR-0004)
                               │ leitura │ sinais   │ métodos          ▼
 ┌──────────── cena atual (Regiao | Salao | Batalha) = raiz de composição ────────────┐
 │  _ready(): injeta referências e liga sinais                                        │
 │                                                                                    │
 │   Explorador ──ruido_emitido──► (raiz) ──► CanalEstimulos ──► Criaturas próximas   │
 │   Scan ──carta_concluida(scan)──► (raiz) ──► Jogo.registrar_scan(scan)             │
 │   RelogioMundo ──periodo_mudou──► Criaturas (ligado pela raiz)                     │
 │   HUD ◄── sinais dos componentes (nunca polling por $NodePath)                     │
 └────────────────────────────────────────────────────────────────────────────────────┘
 Jogo.estado : EstadoJogo (Resource)  ── só dados; sobrevive à troca de cena; save no VS (ADR-0018)
```

### Key Interfaces
```gdscript
# scripts/nucleo/estado_jogo.gd
class_name EstadoJogo
extends Resource
## Estado persistente entre cenas. Só dados: nunca Node, Callable ou Signal.
@export var semente_mundo: int
@export var colecao: Colecao                          # scans: Array[ScanDados], poderes_registrados: Array[StringName],
                                                       # ecos: Array[StringName], locais: Array[StringName]
@export var montagens: Array[Montagem] = []
@export var regioes: Dictionary[StringName, EstadoRegiao] = {}   # caminhos_abertos, destruidos, itens
@export var npcs_vencidos: Array[StringName] = []
@export var ultimo_no: StringName                      # o jogo novo já registra o Nó inicial (R10)
@export var cartas_novas_pendentes: Array[ScanDados] = []   # painel adiado para o Salão (R12)

# scripts/jogo.gd (autoload "Jogo")
var estado: EstadoJogo                                  # leitura livre; escrita só pelos métodos abaixo
@onready var relogio: RelogioMundo = $RelogioMundo
signal scan_registrado(scan: ScanDados)
signal vitoria_registrada(npc: NpcDados, primeira: bool)
func novo_jogo(semente: int) -> void
func registrar_scan(scan: ScanDados) -> void            # selo NOVA; entra em cartas_novas_pendentes (R12)
func registrar_vitoria(npc: NpcDados) -> bool           # true na 1ª vitória; Local do NPC entra na coleção (R9)
func estado_regiao(id: StringName) -> EstadoRegiao      # cria vazio se não existir
func salvar_estado_regiao(id: StringName, e: EstadoRegiao) -> void
func registrar_no(id: StringName) -> void

# RelogioMundo (filho de Jogo) — contrato completo na ADR de Tempo e clima / ADR-0005
signal periodo_mudou(periodo: StringName)
signal clima_mudou(regiao: StringName, clima: StringName)
func pausar() -> void                                   # chamado pelo Fluxo (Salão, Luta, Pausa)
func retomar() -> void
func indice_momento(especie: MonstroDados) -> int       # 0..2
```

### Implementation Guidelines
- O projeto **must** ter exatamente as autoloads `Dados`, `Entrada`, `Jogo` e `Fluxo`, nesta ordem; uma autoload
  nova **must never** ser adicionada sem ADR.
- O `EstadoJogo` **must** conter só tipos simples, `id`s de catálogo e Resources de dados; **must never** guardar
  `Node`, `Callable`, `Signal`, `PackedScene` ou referência a cena.
- Escrita no `EstadoJogo` **must** passar pelos métodos de `Jogo`; outros sistemas **must never** alterar
  `Jogo.estado.*` diretamente.
- Dado vindo do catálogo e guardado no `EstadoJogo` **must** ser uma cópia (`duplicate_deep()`), nunca o Resource do
  catálogo.
- O projeto **must never** ter um EventBus/SignalBus global. Difusão muitos-para-muitos **must** usar um canal que é
  nó da cena (ex.: `CanalEstimulos`).
- Referências entre nós **must** ser injetadas pela raiz de composição (`configurar(...)`) ou ligadas por ela; um nó
  **must never** procurar pai ou irmão por caminho (`get_node("../..")`, `/root/...`) nem por `get_tree().get_first_node_in_group()`
  para obter dependências (grupos continuam permitidos para *consultas* como `alvo_terreno` e `fino`).
- Funções de regra em `scripts/nucleo/` **must never** acessar autoloads; recebem dados e `rng` por parâmetro.
- HUDs **must** reagir a sinais; **must never** fazer polling de outros nós por `$NodePath` a cada quadro.
- Conexões feitas pela raiz **must** usar `Callable` tipado (`sinal.connect(_metodo)`), não strings.

## Alternatives Considered

### Alternative 1: EventBus global (autoload com todos os sinais do jogo)
- **Description**: uma autoload `Eventos` com sinais como `scan_concluido`, `estimulo_emitido`, `periodo_mudou`, e
  qualquer nó emite e escuta por ela.
- **Pros**: desacoplamento imediato; fácil de ligar qualquer coisa a qualquer coisa.
- **Cons**: o fluxo de dados fica invisível (quem escuta quem?); ouvintes sobrevivem à cena e recebem eventos de
  outra; ordem de entrega imprevisível entre ouvintes, o que fere a ordem fixa do quadro (R11, D8); testes precisam do
  singleton.
- **Rejection Reason**: o jogo tem poucas relações muitos-para-muitos, e a única relevante (estímulos) é local à
  Região; um canal com escopo de cena resolve sem estado global.

### Alternative 2: Estado persistente em nós (uma cena "Mundo" que nunca é descarregada)
- **Description**: manter a Região carregada e esconder/mostrar cenas por cima, guardando o estado nos próprios nós.
- **Pros**: nenhum código de "salvar estado da região".
- **Cons**: memória e processamento da região ocupados durante a luta (pesa no mobile); o estado fica preso a nós e
  não é serializável para o save do VS.
- **Rejection Reason**: conflita com TR-fluxo-001 (uma cena por vez) e com o save futuro.

### Alternative 3: Uma autoload por sistema (Colecao, Relogio, Progresso, Regioes...)
- **Description**: cada fatia do estado persistente vira a sua própria autoload.
- **Pros**: arquivos menores.
- **Cons**: muitos singletons acessados de qualquer lugar; save precisa juntar várias fontes; viola "DI em vez de
  singletons".
- **Rejection Reason**: um único `EstadoJogo` serializável atrás de uma autoload cobre o mesmo com um ponto de acesso.

## Consequences

### Positive
- O estado que atravessa cenas está num único Resource serializável, pronto para o save do VS.
- Componentes recebem dependências injetadas e podem ser testados com dublês (`RelogioMundo` falso, `rng` semeado).
- O fluxo de dados é legível na raiz de cada cena: toda conexão está num `_ready()`.
- Ouvintes de sinais morrem com a cena; não há evento "fantasma" vindo de uma cena descarregada.

### Negative
- A raiz de composição de cada cena fica com bastante código de ligação.
- Encaminhar um sinal por dois ou três níveis exige reemissão explícita.
- O `main.gd` atual precisa ser desmontado (parte vai para `Fluxo`, parte para `Jogo`).

## Risks
- **"Autoload creep"**: a tentação de criar uma quinta autoload "só para isso". *Mitigação*: a regra exige ADR, e o
  `/architecture-review` confere o `[autoload]` do `project.godot`.
- **Mutação acidental do catálogo** (guardar o Resource de `Dados` e alterá-lo). *Mitigação*: `duplicate_deep()`
  obrigatório e teste que compara o catálogo antes e depois de um scan.
- **Raiz de composição gigante**. *Mitigação*: quando passar de ~150 linhas, separar a ligação em um nó
  `Composicao` filho, sem mudar a regra.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| tempo-e-clima.md | TR-tempo-001: relógio de 4 períodos, parado no Salão, na Luta e na Pausa; o descanso avança o período | `RelogioMundo` é filho da autoload `Jogo`, sobrevive às trocas de cena e expõe `pausar()`/`retomar()` chamados pelo `Fluxo` |
| fluxo-de-cenas.md | TR-fluxo-003: estado persistente da região ao descarregar (caminhos, destruídos, itens); criaturas renascem | `EstadoJogo.regioes[id]` guarda só o estado declarado; criaturas não entram nele |
| fluxo-de-cenas.md | TR-fluxo-004: último Nó usado, NPCs vencidos, carta nova adiada para o Salão (R10, R12) | Campos `ultimo_no`, `npcs_vencidos`, `cartas_novas_pendentes`; `registrar_scan()` garante o adiamento |
| dados-de-cartas.md | TR-dados-002: `ScanDados` criada em jogo e serializável | O `EstadoJogo` guarda `ScanDados` como Resource de dados, sem Node, pronto para a ADR-0018 |
| pasta.md | TR-pasta-001: coleção (ScanDados, poderes registrados, ecos, Locais) e montagens salvas | `EstadoJogo.colecao` e `EstadoJogo.montagens` |
| provocacao-e-estimulos.md | TR-provocacao-001: `Estimulo` emitido sem conhecer a IA | Canal local `CanalEstimulos` (nó da Região) no lugar de um EventBus; contrato detalhado na ADR-0013 |

## Performance Implications
- **CPU**: desprezível. Sinais diretos custam menos que um barramento com despacho por nome.
- **Memory**: o `EstadoJogo` do MVP cabe em poucos KB (dezenas de `ScanDados`); a cena anterior é liberada a cada
  troca.
- **Load Time**: `duplicate_deep()` de uma `ScanDados` é pontual (no fim do scan), fora do caminho do quadro.
- **Network**: não se aplica.

## Migration Plan
1. Criar `scripts/nucleo/estado_jogo.gd` e os tipos `Colecao`, `Montagem`, `EstadoRegiao`.
2. Criar `scripts/jogo.gd` (com `RelogioMundo` como filho, instanciado pela cena `jogo.tscn` registrada como
   autoload) e `scripts/entrada.gd` (mínima; a ADR-0006 completa).
3. Registrar as autoloads em `project.godot` na ordem `Dados`, `Entrada`, `Jogo`, `Fluxo`.
4. Mover de `main.gd` o "último loadout" para `EstadoJogo.montagens` e a troca de tela para o `Fluxo` (ADR-0004).
5. Ao refatorar Batalha, Lutador e HUD, trocar buscas por caminho por injeção na raiz da cena.

## Validation Criteria
- `project.godot` tem exatamente 4 entradas em `[autoload]`, na ordem decidida.
- Grep: nenhum `class_name` ou autoload chamado `Eventos`, `EventBus`, `SignalBus` ou similar.
- Teste gdUnit4: `EstadoJogo` não contém nenhuma propriedade do tipo `Node` (inspeção por `get_property_list()`).
- Teste gdUnit4: depois de `Jogo.registrar_scan(scan)`, o `MonstroDados` do catálogo não mudou.
- Ida e volta Região → Luta → Região preserva caminhos abertos e coleção (teste de integração, Marco A/B).

## Related
- ADR-0001 (depende): `prototipo/` como code root e pastas.
- ADR-0003 (par): tipos guardados no `EstadoJogo`.
- ADR-0004: o `Fluxo` e a troca de cena.
- ADR-0005, ADR-0006, ADR-0013, ADR-0018 (previstas).
- `docs/architecture/architecture.md` — D2, D3, D4; Data Flow §3–§5; API Boundaries.
- `design/gdd/fluxo-de-cenas.md`, `design/gdd/tempo-e-clima.md`, `design/gdd/pasta.md`.
