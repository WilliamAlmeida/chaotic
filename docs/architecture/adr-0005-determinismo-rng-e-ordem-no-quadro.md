# ADR-0005: Determinismo — RNG semeado e injetado por domínio e ordem fixa no quadro

## Status
Accepted

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), com autorização do usuário para decidir sem perguntar. Base: D7 e D8 de
`docs/architecture/architecture.md` e R11/R15 de `design/gdd/gdd-cross-review-2026-11-15.md`.

## Summary
Lutas IA×IA precisam ser reproduzíveis (`--simular`), e o scan precisa ler estado e traços do mesmo instante em que o
período vira (R11); hoje o protótipo usa `randf()`/`randi()`/`pick_random()`/`shuffle()` globais e não tem ordem de
quadro explícita. Decidiu-se: todo sorteio de lógica usa um `RandomNumberGenerator` por domínio, criado a partir de
uma semente (`ConfigPartida.semente` na luta, `EstadoJogo.semente_mundo` no mundo) e injetado pela raiz de composição;
e a ordem no quadro é fixada por `process_priority` (RelogioMundo −100, IA 0 reagindo no próprio sinal, Scan +100),
com toda a lógica da luta no `_physics_process` de passo fixo.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM — as APIs usadas (`RandomNumberGenerator`, `process_priority`, sinais síncronos) são anteriores ao cutoff, mas a interpolação de física 3D foi refeita no 4.5 (`breaking-changes.md`) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md`, `deprecated-apis.md`, `current-best-practices.md`, `modules/physics.md` |
| **Post-Cutoff APIs Used** | Nenhuma |
| **Verification Required** | (1) `process_priority` ordena o `_process` de nós em ramos diferentes da árvore, inclusive um filho de autoload (`RelogioMundo`) contra nós da cena: NOT SOURCEABLE — a semântica de `process_priority` não está em `docs/engine-reference/godot/`; vem do conhecimento anterior ao cutoff e precisa de teste. (2) Duas execuções de `--simular=N` com a mesma semente dão o mesmo resultado no 4.7.2 com Jolt (a referência diz só "better determinism", sem garantia formal). (3) `String.hash()` dá o mesmo valor entre execuções (usado para derivar sementes). |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 (autoload `Jogo`, `EstadoJogo.semente_mundo`, `RelogioMundo`); ADR-0004 (`ConfigPartida` passada pelo `Fluxo`, `--simular`/`--autoteste`) |
| **Enables** | ADR-0010 (IA de criatura), ADR-0011 (regras puras com `rng`), ADR-0014 (Scan no fim do quadro), ADR-0015 (arenas e IA de duelista), ADR-0017 (simulação IA×IA como teste) |
| **Blocks** | Refatoração do Combate (`lutador.gd`, `controle_ia.gd`, `batalha.gd`, `mao_cartas.gd`), Tempo e clima, IA de criatura, Scan |
| **Ordering Note** | Precisa estar Accepted antes da primeira story que toca sorteio ou ordem de quadro (Marco A). ADR-0007 depende do passo fixo definido aqui |

## Context

### Problem Statement
Vários GDDs pressupõem determinismo: o desempate do R15 termina num "sorteio com semente (também vale na IA contra
IA)"; o Local é sorteado entre dois candidatos e a Revanche sorteia de novo (R7); o clima e o renascimento de
criaturas são sorteados; e `TR-combate-006` exige que lutas IA×IA com a mesma semente deem o mesmo resultado. O
protótipo usa o gerador global em `batalha.gd` (vento), `lutador.gd` (crítico), `controle_ia.gd` (decisões),
`mao_cartas.gd` (`shuffle`), `dados.gd` e `main.gd` (`pick_random`), `cantico.gd`. Só `perigo.gd` já usa um gerador
próprio com semente. Com o gerador global, qualquer sorteio novo em qualquer lugar muda todas as lutas, e o
`--simular` não serve para balanceamento.

O R11 pede uma ordem no quadro da virada de período: o Tempo e clima emite o sinal, a IA recalcula o estado no próprio
sinal, e o Scan lê estado e traços no fim do quadro. Sem ordem explícita, a ordem de `_process` depende da posição na
árvore e muda quando alguém reorganiza a cena.

### Constraints
- GDScript, sem threads de jogo no MVP (só carregamento de cena cruza threads, D10).
- Single-player, sem rede (`TR-plataforma-003`): determinismo é para reprodução local e testes, não para lockstep.
- Não exigir determinismo entre máquinas ou entre builds diferentes: só na mesma build e na mesma máquina.
- Projeto de uma pessoa: a solução tem de ser pequena e fácil de seguir em toda story.

### Requirements
- Toda regra que sorteia recebe o `RandomNumberGenerator` por parâmetro ou por injeção (invariante 1 de API Boundaries).
- Sorteios de domínios diferentes não podem se afetar (uma carta nova no deck não pode mudar o vento da arena).
- Mesma semente → mesma luta IA×IA, inclusive placar e desempate.
- Ordem fixa: relógio → IA → Scan no mesmo quadro (R11).
- Custo desprezível no orçamento de lógica (≤ 4 ms no PC).

## Decision

### 1. Sementes e domínios

- **Semente do mundo**: `EstadoJogo.semente_mundo: int`, definida ao criar um jogo novo (ADR-0002). Em jogo normal vem
  do relógio do sistema uma única vez; em teste, é fixada.
- **Semente da luta**: `ConfigPartida.semente: int`. No jogo, é sorteada do domínio `&"partidas"` do mundo ao montar a
  `ConfigPartida`; em `--simular=N`, a luta `i` usa `semente_base + i` (semente base pela linha de comando, padrão 1).
- **Um gerador por domínio**, derivado da semente-mãe e do nome do domínio:

```gdscript
## Sorteio: utilitário estático de aleatoriedade determinística (scripts/nucleo/sorteio.gd).
class_name Sorteio
extends RefCounted

## Cria um gerador independente para um domínio, a partir da semente-mãe.
static func gerador(semente: int, dominio: StringName) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d:%s" % [semente, dominio]).hash()
	return rng

## Embaralha no lugar (Fisher–Yates) usando o gerador dado. Substitui Array.shuffle().
static func embaralhar(lista: Array, rng: RandomNumberGenerator) -> void

## Escolhe um elemento usando o gerador dado. Substitui Array.pick_random().
static func escolher(lista: Array, rng: RandomNumberGenerator) -> Variant

## true com probabilidade p (0..1).
static func chance(p: float, rng: RandomNumberGenerator) -> bool
```

- **Domínios fixos** (a lista é fechada; um domínio novo é uma linha nesta tabela numa revisão da ADR):

| Semente-mãe | Domínio | Quem usa |
|---|---|---|
| luta | `&"combate"` | `Combate.calcular_dano` (crítico), `desempatar` (R15), empate de iniciativa (D16) |
| luta | `&"mao_a"`, `&"mao_b"` | `MaoCartas` de cada lado (embaralhar monte e descarte, R1) |
| luta | `&"ia_a"`, `&"ia_b"` | `ControleIA` de cada lado (tempo de pensar, erros do Novato) |
| luta | `&"arena"` | vento, perigos, estados por round, armadilhas |
| mundo | `&"partidas"` | semente de cada `ConfigPartida`, sorteio do Local (R7) e da Revanche |
| mundo | `&"clima"` | clima por região na virada (TR-tempo-002) |
| mundo | `&"regiao:<id>"` | renascimento (18–22% feridas), posição de spawn, decisões das criaturas daquela região |

Um gerador de domínio do mundo vive enquanto o dono vive: `&"partidas"` e `&"clima"` ficam no `Jogo`; `&"regiao:<id>"`
é criado pela raiz da Região ao carregar. O estado do gerador (`rng.state`) **não** é salvo no MVP (não há save, D4);
a ADR-0018 decide se salva.

- **Aleatoriedade cosmética** (jitter do texto flutuante, partículas) não afeta estado de jogo e **pode** usar o
  gerador global, mas só em código da camada Presentation (`scripts/efeitos/`, `scripts/ui/`, `Efeitos`). Código que
  muda estado nunca chama a fachada `Efeitos` esperando um valor sorteado de volta.

### 2. Ordem no quadro

**Exploração (`_process`, delta variável):**

| `process_priority` | Nó | Papel |
|---|---|---|
| −100 | `RelogioMundo` (filho do autoload `Jogo`) | avança o tempo; emite `periodo_mudou` / `clima_mudou` |
| 0 | `AgendadorIA`, `CerebroCriatura` | tick de 10 Hz escalonado; **e** recálculo síncrono dentro do handler de `periodo_mudou` |
| +100 | `Scan` | lê `estado_momento()` e traços; conclui e emite `carta_concluida` |

Valores menores rodam antes (NOT SOURCEABLE na referência; confirmado pelo teste de Validation Criteria). O handler da
IA para `periodo_mudou` e `clima_mudou` é ligado **sem** `CONNECT_DEFERRED`, para que o recálculo aconteça dentro do
`emit` do relógio, antes de qualquer nó de prioridade maior rodar.

**Luta (`_physics_process`, passo fixo de 1/60 s, ADR-0007):** tudo que afeta o resultado (intenções do controle,
máquina de estados do lutador, recargas, mão, timers de IA, perigos da arena, cronômetro do round) roda no
`_physics_process` e usa o `delta` fixo. O `_process` da luta é só apresentação (HUD, câmera, efeitos). A ordem entre
os nós de mesma prioridade é a ordem da árvore, e a `Batalha` instancia sempre o lado A antes do lado B. Eventos de fim
de round que acontecem no mesmo tick (KO e ring-out) são acumulados e resolvidos juntos no tick seguinte pela
`Batalha` (detalhe na ADR-0007), o que torna o "mesmo quadro = empate" independente da ordem de callbacks.

### Architecture Diagram

```
EstadoJogo.semente_mundo ──► Sorteio.gerador(s, &"partidas") ──► ConfigPartida.semente ──┐
                         ├─► Sorteio.gerador(s, &"clima")      ──► RelogioMundo           │
                         └─► Sorteio.gerador(s, &"regiao:id")  ──► Regiao ─► criaturas    │
                                                                                           ▼
 Batalha (raiz de composição) ── Sorteio.gerador(sl, &"combate" | &"mao_a" | &"ia_a" | &"arena" ...)
          └─ injeta: lutador.configurar(..., rng_combate) · mao.configurar(rng_mao_a) · ia.configurar(rng_ia_b)

Quadro de exploração:  [−100 RelogioMundo] ─emit periodo_mudou─► [0 IA recalcula no handler]
                       [0 AgendadorIA ticks] ─► [+100 Scan lê estado do mesmo instante] ─► carta_concluida
```

### Key Interfaces

```gdscript
# scripts/nucleo/sorteio.gd — ver acima: gerador(), embaralhar(), escolher(), chance()

# ConfigPartida (Resource, ADR-0003/0004)
@export var semente: int

# EstadoJogo (Resource, ADR-0002)
@export var semente_mundo: int

# Injeção (padrão de todas as raízes de composição)
func configurar(..., rng: RandomNumberGenerator) -> void

# Regras puras (já previstas em API Boundaries)
static func calcular_dano(ctx: ContextoDano, rng: RandomNumberGenerator) -> ResultadoDano
static func desempatar(a: PlacarLutador, b: PlacarLutador, rng: RandomNumberGenerator) -> int
static func montar_config(m: Montagem, npc: NpcDados, rng: RandomNumberGenerator) -> ConfigPartida

# Constantes de prioridade (scripts/nucleo/prioridades.gd), para ninguém escrever número solto
class_name Prioridades
const RELOGIO := -100
const IA := 0
const SCAN := 100
```

### Implementation Guidelines
- Código de lógica (Foundation, Core, Feature) **must never** chamar `randf()`, `randi()`, `randf_range()`,
  `randi_range()`, `randomize()`, `seed()`, `Array.shuffle()` nem `Array.pick_random()`. Usar `Sorteio` e um gerador
  injetado.
- Um nó **must never** criar o próprio gerador com `RandomNumberGenerator.new()` sem semente; só a raiz de composição
  (`Regiao`, `Salao`, `Batalha`) ou o `Jogo` criam geradores, via `Sorteio.gerador`.
- Cada consumidor recebe **o seu** domínio; dois consumidores **must never** compartilhar um gerador (exceção: as
  criaturas de uma região compartilham `&"regiao:<id>"`, chamado sempre pelo `AgendadorIA` em ordem fixa de lista).
- Funções puras de regra **must** receber o `rng` como parâmetro; testes passam um gerador com semente fixa.
- Nós com papel no R11 **must** definir `process_priority` com as constantes de `Prioridades` no `_ready()` (ou na
  cena); valor solto no código é proibido.
- O handler de `periodo_mudou`/`clima_mudou` na IA **must** ser síncrono (sem `CONNECT_DEFERRED`, sem `await`).
- Na luta, lógica que afeta o resultado **must** rodar no `_physics_process`; o `_process` da luta é só apresentação.
- Lógica **must never** usar `Time.get_ticks_msec()`/`Time.get_unix_time_from_system()` para decidir algo; tempo de
  jogo vem do `delta` acumulado (exceção: a semente inicial do mundo num jogo novo).
- A `Batalha` **must** instanciar e adicionar os lutadores e controles sempre na mesma ordem (A, depois B).

## Alternatives Considered

### Alternative 1: Uma semente global com `seed()` no início da luta
- **Description**: chamar `seed(config.semente)` ao começar a luta e continuar usando `randf()` global.
- **Pros**: mudança mínima no protótipo.
- **Cons**: qualquer sorteio novo (inclusive cosmético) desloca a sequência de todos os outros; o mundo e a luta se
  misturam; testes de função pura dependem do estado global.
- **Rejection Reason**: frágil demais para o `--simular` servir de ferramenta de balanceamento e viola o invariante 1.

### Alternative 2: Um único gerador da luta injetado em todos
- **Description**: um `RandomNumberGenerator` por luta, passado a todos os consumidores.
- **Pros**: simples; reproduzível com a mesma build.
- **Cons**: mudar o deck (número de embaralhamentos) muda as decisões da IA e o crítico; comparações A/B de
  balanceamento ficam ruidosas.
- **Rejection Reason**: domínios separados custam uma linha a mais por consumidor e isolam as mudanças.

### Alternative 3: Ordem do R11 por `call_deferred` ou por um "fim de quadro" manual
- **Description**: o Scan adia a conclusão com `call_deferred`, e a IA recalcula no próximo tick.
- **Pros**: não depende de `process_priority`.
- **Cons**: `call_deferred` roda depois de todo o quadro, misturando com outras chamadas adiadas sem ordem garantida
  entre elas; a IA atrasaria até 100 ms, o que o R11 proíbe.
- **Rejection Reason**: o R11 pede recálculo no próprio sinal; prioridade explícita é mais legível.

## Consequences

### Positive
- `--simular=N` reproduzível: um bug de luta vira uma semente para reproduzir.
- Funções puras testáveis com gerador de semente fixa (gdUnit4, ADR-0017).
- A ordem R11 fica declarada num só lugar (`Prioridades`).

### Negative
- Todo consumidor de sorteio ganha um parâmetro ou uma injeção a mais.
- Seis arquivos do protótipo precisam de refatoração (lista em Migration Plan).
- A lógica da luta fica presa ao `_physics_process`; nada de lógica de luta no `_process`.

## Risks
- **`process_priority` não ordenar entre ramos diferentes da árvore (autoload × cena)** — mitigação: teste de
  integração da Validation Criteria; se falhar, o `RelogioMundo` passa a ser chamado pela raiz da Região no início do
  seu `_process` (prioridade −100 da raiz) em vez de rodar sozinho.
- **Jolt não ser reproduzível entre duas execuções** — mitigação: teste das duas execuções; se divergir, registrar
  bug no projeto e restringir a reprodução às decisões (sorteios e IA), comparando a sequência de intenções em vez do
  placar final.
- **`String.hash()` mudar entre versões** — afeta só a reprodução de sementes antigas entre upgrades da engine, o que é
  aceitável (não há save no MVP).
- **Alguém usar `randf()` por hábito** — mitigação: o teste de Validation Criteria faz um grep em `scripts/` fora de
  `efeitos/` e `ui/` e falha se encontrar uso global.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| tempo-e-clima.md | Clima sorteado com pesos e não repetição, com gerador semeado (TR-tempo-002) | domínio `&"clima"` da semente do mundo |
| tempo-e-clima.md / gdd-cross-review R11 | Ordem fixa relógio → IA → Scan (TR-tempo-003) | `process_priority` −100 / 0 / +100 e handler síncrono |
| ia-de-criatura.md | Recálculo no sinal; renascimento semeado (TR-iacriatura-006) | handler síncrono; domínio `&"regiao:<id>"` |
| scan-por-observacao.md | Criar a `ScanDados` no fim do quadro (TR-scan-003) | Scan em +100 |
| combate-na-rede.md | Desempate em 4 critérios com sorteio semeado (R15, TR-combate-003); IA×IA reproduzível (TR-combate-006) | `desempatar(..., rng)` no domínio `&"combate"`; lógica de luta no passo fixo |
| ia-de-duelista.md | Decisões com RNG semeado (TR-iaduelista-003) | domínios `&"ia_a"`/`&"ia_b"` |
| fluxo-de-cenas.md | Local sorteado na transição; Revanche sorteia de novo (R7, TR-fluxo-002) | `montar_config(..., rng)` no domínio `&"partidas"` |
| atributos-e-estado.md | Empate de iniciativa (D16: sorteio com a semente da luta) | domínio `&"combate"` |

## Performance Implications
- **CPU**: desprezível; um `RandomNumberGenerator` por domínio e chamadas que já existiam.
- **Memory**: alguns objetos por cena.
- **Load Time**: nenhum.
- **Network**: não se aplica (single-player).

## Migration Plan
1. Criar `scripts/nucleo/sorteio.gd` e `scripts/nucleo/prioridades.gd` com testes unitários (mesma semente → mesma
   sequência; domínios diferentes → sequências diferentes; `embaralhar` determinístico).
2. `combate.gd`/`lutador.gd`: o crítico (`lutador.gd:221`) passa a receber o gerador `&"combate"`.
3. `mao_cartas.gd`: `shuffle()` (linhas 20 e 84) vira `Sorteio.embaralhar(compra, rng)`.
4. `controle_ia.gd`: todas as chamadas `randf`/`randf_range`/`pick_random` usam o gerador injetado.
5. `batalha.gd`: vento (linhas 78–79) usa `&"arena"`; cria os geradores a partir da `ConfigPartida.semente`.
6. `dados.gd`/`main.gd`: `gerar_loadout_ia` some com a escada de NPCs (ADR-0001); o sorteio do Local vai para
   `Pasta.montar_config` com `&"partidas"`.
7. `cantico.gd`: fora do MVP (A4); quando voltar no VS, usa o domínio `&"combate"`.
8. `perigo.gd` já usa gerador com semente: passa a recebê-lo de `&"arena"`.
9. `lutador.gd:496` (texto flutuante) é cosmético e pode ficar, mas deve ir para dentro da fachada `Efeitos`.

## Validation Criteria
- Teste unitário: `Sorteio.gerador(42, &"combate")` produz a mesma sequência em duas criações; `&"combate"` e
  `&"arena"` com a mesma semente produzem sequências diferentes.
- Teste de integração: `--simular=20` com semente base fixa, executado duas vezes, produz o mesmo relatório (vencedor,
  placar, round e motivo de cada luta).
- Teste de integração (R11): uma cena com `RelogioMundo` (−100), um nó de IA (0) e um Scan (+100) registra a ordem de
  chamada num quadro de virada; a ordem esperada é relógio, IA (no handler), Scan.
- Teste de lint: grep por `randf\(|randi\(|randf_range\(|randi_range\(|\.shuffle\(|\.pick_random\(` em
  `prototipo/scripts/` excluindo `efeitos/` e `ui/` retorna zero linhas sem prefixo de gerador.

## Related
- ADR-0002 (Jogo, EstadoJogo, RelogioMundo), ADR-0004 (Fluxo, `--simular`), ADR-0007 (passo fixo e resolução de
  ring-out), ADR-0010, ADR-0011, ADR-0014, ADR-0015, ADR-0017
- `docs/architecture/architecture.md` (D7, D8, Data Flow §1–2, API Boundaries invariante 1)
- `design/gdd/gdd-cross-review-2026-11-15.md` (R7, R11, R15), `design/gdd/tempo-e-clima.md`,
  `design/gdd/ia-de-criatura.md`, `design/gdd/scan-por-observacao.md`, `design/gdd/combate-na-rede.md`
