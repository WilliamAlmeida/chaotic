# ADR-0010: IA de criatura: tick de 10 Hz escalonado, NavigationAgent3D, LOD a 60 m e temperamentos em dados

## Status
Accepted

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), como technical-director, com autorização prévia do usuário para decidir e
registrar sem perguntar. Base: D3, D7, D8, D11 e o módulo IA de criatura de `docs/architecture/architecture.md`.

## Summary
As criaturas selvagens precisam decidir por camadas de prioridade, navegar em bosque, caverna e penhasco e reagir a
estímulos e à virada do período, com até 12 ativas dentro de 1,5 ms por quadro no PC. Decidimos um `CerebroCriatura`
por criatura com decisões contínuas num tick de 10 Hz distribuído entre os quadros por um `AgendadorIA` da Região,
eventos (estímulo, virada, alerta) tratados na hora, movimento por `NavigationAgent3D`, rotina simplificada além de
60 m ou acima do limite de 12 ativas, e temperamentos e números como dados.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Navigation |
| **Layer** | Feature |
| **Knowledge Risk** | MEDIUM (navegação sem mudança no 4.7 e servidor 2D separado no 4.5, sem efeito aqui; o risco é de escala. Override tipado do 4.7 e `@abstract` do 4.5 na hierarquia de comportamentos) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md`, `current-best-practices.md`, `modules/navigation.md`, `modules/rendering.md`; `design/gdd/ia-de-criatura.md` (Core Rules, States and Transitions, Formulas, Edge Cases); `docs/architecture/architecture.md` (Data Flow, Module Ownership, Orçamentos) |
| **Post-Cutoff APIs Used** | `@abstract` (4.5) na base `ComportamentoAlerta`; override com retorno tipado e `return` explícito (4.7). APIs de navegação usadas: `NavigationAgent3D.target_position`, `get_next_path_position()`, `is_navigation_finished()`, `velocity`, `velocity_computed`, `avoidance_enabled`, `navigation_layers`, `NavigationServer3D.query_path` com `NavigationPathQueryParameters3D`/`NavigationPathQueryResult3D` (todas em `modules/navigation.md`) |
| **Verification Required** | (1) Custo de 12 `NavigationAgent3D` + `query_path` no bosque do MVP contra o teto de 1,5 ms (ADR-0008). (2) Como ligar um trecho de navmesh quando um bloqueio abre (habilitar uma `NavigationRegion3D` em tempo de jogo ou rebake): **NOT SOURCEABLE** em `modules/navigation.md`, que só cita "bake after modifying geometry". (3) Navmesh para voadores (camada 2 cobrindo água e lava) com o bake do 4.7: parâmetros de bake **NOT SOURCEABLE**. (4) O relógio de alta resolução usado para medir o custo do agendador: **NOT SOURCEABLE** (ver ADR-0008) |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 (sinais diretos, `CanalEstimulos`), ADR-0003 (`MonstroDados` com temperamento, locomoção, tabela de reações; `Ajustes*`), ADR-0005 (RNG por domínio e ordem do quadro D8), ADR-0007 (criatura `CharacterBody3D` + Jolt), ADR-0008 (orçamento), ADR-0009 (`ExecutorPoder` perfil CRIATURA) |
| **Enables** | ADR-0013 (a Percepção alimenta a camada Alerta/Investigar), ADR-0014 (Scan lê `poder_anunciado`, `saiu_de_cena`, `estado_momento`), ADR-0012 (candidatas à trava) |
| **Blocks** | Marco A: "uma criatura com Rotina e poder espontâneo com anúncio"; Marco B: IA completa com 3 temperamentos |
| **Ordering Note** | No Marco A só entram Rotina, poder espontâneo e estado fixo; as camadas Dormindo/Alerta/Investigar entram com a Percepção (ADR-0013) no Marco B, sem mudar esta estrutura |

## Context

### Problem Statement
O GDD de IA de criatura pede 5 camadas de comportamento por prioridade com decisões a 10 Hz, 3 temperamentos e 2
locomoções sem código por espécie, recálculo do estado no próprio sinal de virada (R11), reação a estímulo em até
0,5 s (0,25 s enfurecida), saída de cena da Arisca, e até 12 criaturas ativas com rotina simplificada além de 60 m.
Sem estrutura, 12 criaturas decidindo no mesmo quadro geram um pico a cada 100 ms, e cada espécie tende a virar um
script.

### Constraints
- Teto de 1,5 ms por quadro no PC e 2,5 ms no mobile para toda a IA de criatura (ADR-0008).
- Determinismo: renascimento semeado (18–22% feridas em 1000), ordem de quadro D8 (relógio −100, IA 0, Scan +100).
- Sem barramento global; estímulos chegam pelo `CanalEstimulos` da Região (D3).
- Composição Godot: `Criatura.tscn` = corpo + `Percepcao` + `CerebroCriatura` + `NavigationAgent3D` +
  `ExecutorPoder`.
- Dados por espécie, comportamento por arquétipo (TR-iacriatura-002).

### Requirements
- Camadas Dormindo > Alerta > Reagir > Investigar > Rotina; tick de 10 Hz (TR-iacriatura-001).
- Temperamentos Arisca / Territorial / Curiosa em dados; ferida age como Arisca (TR-iacriatura-002).
- Poder espontâneo `aleatorio(min, max) × f_ritmo` (20–35 s; ×0,7 auge; ×0,5 fúria); 1º uso em 12–20 s; anúncio
  para o Scan (TR-iacriatura-003).
- Navegação 3D em bosque, caverna e penhasco; voadores a 1,6 m ignoram água e lava (TR-iacriatura-004).
- Até 12 ativas; > 60 m em rotina simplificada (TR-iacriatura-005).
- Recálculo no sinal (R11); renascimento semeado (TR-iacriatura-006).
- Arisca sai de cena além de 30 m e volta em 60 s (TR-iacriatura-007).
- Lista de candidatas à trava para a Câmera (TR-camera-002).

## Decision

**1. Composição.** `Criatura.tscn` (raiz `CharacterBody3D`, script `Criatura`):
`Modelo` + `Percepcao` (ADR-0013) + `CerebroCriatura` + `NavigationAgent3D` + `ExecutorPoder` (perfil CRIATURA,
ADR-0009). A raiz `Regiao` configura cada criatura no `_ready()`:
`criatura.configurar(especie, ponto_origem, pontos_interesse, relogio, canal, rng, ajustes_ia, agendador)`.

**2. Separação evento × tick.**
- **Eventos, tratados na hora** (síncronos, baratos): `RelogioMundo.periodo_mudou` / `clima_mudou` →
  `recalcular_estado()` (R11, antes do Scan, que roda em +100); estímulo recebido → classifica a faixa
  (< 0,3 notar; 0,3–0,6 investigar; ≥ 0,6 reagir) e agenda a reação; `Percepcao.alerta_mudou` → marca a camada
  para reavaliar; anúncio e execução de poder → `ExecutorPoder`.
- **Tick de 10 Hz** (`CerebroCriatura.tick(dt)`): reavalia as camadas de cima para baixo e fica na primeira que se
  aplica; escolhe ponto de interesse, ponto de fuga, distância de seguir; checa a condição contínua de sono (A5);
  conta o poder espontâneo, a janela e a duração da fúria e a volta da Arisca.
- **Reação dentro do prazo**: a reação dispara no primeiro tick em que `tempo_desde_estimulo ≥ atraso − periodo_tick`
  (atraso = 0,5 s, ou 0,25 s enfurecida). Assim a latência fica em [atraso − 0,1 s, atraso], dentro do "em até" do
  GDD. Estímulo recebido em "Reagindo" é descartado, mas é repassado à habituação (A5).

**3. Camadas como máquina de estados por prioridade.** Estados: `Dormindo`, `Alerta`, `Reagindo`, `Investigando`,
`Rotina`, mais `ForaDeCena`. `Reagindo` é travado até o fim do poder (anúncio + execução). O estado ferida / normal
/ auge é **separado** do comportamento: `estado = ferida se ferida; senão auge se indice_momento = 2; senão
normal` (função pura `RegrasCriatura.estado_mundo`), e a fúria é um modificador à parte que nunca entra no estado
(R8).

**4. Temperamentos: 3 comportamentos em código, todo o resto em dados.**
- `ComportamentoAlerta` (`@abstract`) com 3 implementações: `AlertaArisca` (foge; usa poder de movimento se
  tiver), `AlertaTerritorial` (ataca até 30 m ou 4 s fora de vista), `AlertaCuriosa` (segue a 8–10 m; ataca a < 3 m
  ou com impacto_direto). Ferida → `AlertaArisca`, qualquer que seja a espécie.
- `TemperamentoDados` (`.tres`, um por temperamento): distâncias (30 m de saída, 8–10 m de seguir, 3 m de
  encurralada, 5 m de rota mínima de fuga), tempos (60 s de volta, 4 s fora de vista, 1,5 s entre golpes, 10 s de
  procura).
- `MonstroDados` (ADR-0003) aponta para o temperamento, a locomoção (`CHAO` / `VOO`), a tabela de reações e os
  pontos de interesse por tipo.
- `AjustesCriatura` (`.tres`, D6): `chance_ferida_nascer` 0,2, `f_ritmo_auge` 0,7, `f_ritmo_furia` 0,5,
  `reacoes_para_furia` 2, `janela_furia` 30 s, `duracao_furia` 60 s, `atraso_reacao` 0,5 / 0,25 s, faixas de
  estímulo 0,3 / 0,6, intervalo espontâneo padrão 20–35 s e 1º uso 12–20 s, classes de golpe 15/30/50, `fator_auge`
  1,1, `fator_ataque_auge` 1,2, `fator_recarga_auge` 0,8, raio de LOD 60 m e limite de ativas 12.

**5. Agendador escalonado.** `AgendadorIA` é um nó da `Regiao` com `process_priority = 0` (D8). Cada criatura tem
um acumulador que começa defasado (`fase = indice / N × 0,1 s`); a cada quadro o agendador soma `delta` e chama
`tick(0,1)` nas criaturas cujo acumulador passou de 0,1 s, **no máximo um tick por criatura por quadro** (sem
recuperar ticks perdidos). Com 60 fps e 12 criaturas, ~2 criaturas por quadro; com 30 fps, ~4. A ordem dentro do
quadro é fixa (índice da criatura), para o determinismo. O agendador mede o próprio custo por quadro
(`custo_ultimo_quadro_ms()`, ADR-0008).

**6. Navegação.**
- Cada Região tem `NavigationRegion3D` com navmesh **pré-assado no editor**; nada de bake em tempo de jogo no MVP.
- Camadas de navegação: **1 = chão** (bosque, caverna, bordas escaláveis), **2 = voo** (cobre água e lava). Toda
  criatura define `navigation_layers` explicitamente (padrão = todas é erro comum, `modules/navigation.md`).
- O tick define `target_position`; o `_physics_process` da criatura segue `get_next_path_position()` só se
  `is_navigation_finished()` for falso e chama `move_and_slide()` (D9). Voadores mantêm altura de 1,6 m sobre o
  ponto do caminho.
- **Avoidance desligado no MVP** (criaturas esparsas; economiza CPU). Se ligado depois, a velocidade **tem** de ser
  passada por `velocity` a cada quadro e o movimento feito em `velocity_computed`.
- Fuga da Arisca: até 3 candidatos de ponto de fuga por tick, avaliados com `NavigationServer3D.query_path`; se
  nenhum dá rota de mais de 5 m, a criatura está **encurralada** e ataca com golpe leve (Edge Case do GDD). No
  máximo 1 consulta de fuga por quadro em toda a Região (fila no agendador).
- Bloqueio aberto: o trecho de navmesh atrás de cada bloqueio fica numa `NavigationRegion3D` própria, ligada quando
  o bloqueio emite `aberto` (ADR-0009). O jeito de ligar é **NOT SOURCEABLE**; até a verificação, o caminho aberto
  vale só para o explorador.

**7. LOD e limite de ativas.**
- **Ativa** = a até 60 m do explorador **e** entre as 12 mais próximas. Histerese de 5 m (entra a 60 m, sai a
  65 m) para não oscilar. O agendador recalcula o conjunto ativo 2 vezes por segundo.
- **Rotina simplificada** (as demais): sem tick de decisão, sem Percepção (sem raycasts), sem poder espontâneo; só
  segue o caminho atual entre pontos de interesse e escolhe o próximo ponto ao chegar. O estado ferida / normal /
  auge continua sendo recalculado no sinal (é barato e mantém R11).
- Ao voltar a ser ativa, a criatura reavalia as camadas no próximo tick; contadores de fúria e de poder espontâneo
  continuam de onde pararam.

**8. Ciclo de vida.**
- **Renascimento**: ao carregar a Região, cada criatura nasce no ponto de origem com estado novo (20% ferida via o
  RNG do mundo, derivado de `EstadoJogo.semente_mundo` e do índice da criatura, ADR-0005), medidor 0, habituação
  zerada e sem fúria.
- **Fora de cena (Arisca)**: passa de 30 m em fuga → emite `saiu_de_cena`, esconde o corpo, desliga colisão e
  processamento (`process_mode` desabilitado) e é **mantida na árvore** (preserva estado e RNG). O agendador conta os
  60 s e a reativa no ponto de origem, em Rotina, com o mesmo estado.
- **Criaturas não são derrotadas**; perigos naturais só as deixam feridas (atributos ×0,7, velocidade ×0,8).

**9. Ataques e dano.** A criatura liga `ExecutorPoder.acertou` e aplica `dano = classe × (1,2 se auge)` ao
Fôlego do explorador (função pura `RegrasCriatura.dano_ataque`); os 1,0 s sem novo golpe são regra do Movimento.

**10. Candidatas à trava.** O agendador expõe `criaturas_ativas()`; a Câmera (ADR-0012) filtra por visibilidade.

### Architecture Diagram
```
 RelogioMundo (prio −100) ── periodo_mudou / clima_mudou ──► Criatura.recalcular_estado()   (síncrono, R11)
 CanalEstimulos ── estimulo ──► Percepcao ──► CerebroCriatura.receber_estimulo()  (faixa + reação agendada)
                                    └─ alerta_mudou ─► CerebroCriatura (reavaliar camada)
 AgendadorIA (prio 0) ── por quadro: ~N/6 criaturas ──► CerebroCriatura.tick(0,1)
     │   conjunto ativo (≤ 12, ≤ 60 m, histerese)          ├─ Dormindo > Alerta(temperamento) > Reagindo
     │   fila de consultas de fuga (≤ 1/quadro)            │   > Investigando > Rotina
     └─ criaturas_ativas() ─► Câmera                       ├─ NavigationAgent3D.target_position
                                                           └─ ExecutorPoder.usar() ─► poder_anunciado ─► Scan (+100)
 _physics_process: NavigationAgent3D.get_next_path_position() ─► move_and_slide()
```

### Key Interfaces
```gdscript
class_name Criatura extends CharacterBody3D
func configurar(especie: MonstroDados, origem: Vector3, pontos: PackedVector3Array, relogio: RelogioMundo,
		canal: CanalEstimulos, rng: RandomNumberGenerator, ajustes: AjustesCriatura, agendador: AgendadorIA) -> void
func estado_momento() -> StringName          # &"ferida" | &"normal" | &"auge"; válido no fim do quadro
func esta_enfurecida() -> bool
signal poder_anunciado(poder: PoderDados, criatura: Criatura)
signal saiu_de_cena(criatura: Criatura)

class_name CerebroCriatura extends Node
func tick(dt: float) -> void                 # só o AgendadorIA chama
func receber_estimulo(e: Estimulo, intensidade_percebida: float) -> void
func recalcular_estado() -> void             # chamado no sinal de virada (R11)
func comportamento_atual() -> StringName

@abstract class_name ComportamentoAlerta extends RefCounted
@abstract func decidir(cerebro: CerebroCriatura, alvo: Node3D, dt: float) -> StringName

class_name AgendadorIA extends Node
func registrar(c: Criatura) -> void
func criaturas_ativas() -> Array[Criatura]
func pedir_consulta_fuga(c: Criatura) -> void
func custo_ultimo_quadro_ms() -> float

# Regras puras (testáveis sem cena)
class_name RegrasCriatura
static func estado_mundo(ferida: bool, indice_momento: int) -> StringName
static func intervalo_espontaneo(dados: MonstroDados, enfurecida: bool, auge: bool, ajustes: AjustesCriatura,
		rng: RandomNumberGenerator) -> float
static func recarga_poder(recarga_base: float, mente: float, auge: bool, ajustes: AjustesCriatura) -> float
static func dano_ataque(classe: int, auge: bool, ajustes: AjustesCriatura) -> int
static func nasce_ferida(rng: RandomNumberGenerator, ajustes: AjustesCriatura) -> bool
```

### Implementation Guidelines
- Só o `AgendadorIA` **must** chamar `CerebroCriatura.tick()`; a criatura **must never** decidir no próprio
  `_process`.
- O recálculo de estado **must** acontecer dentro do handler do sinal de virada, nunca esperando o tick (R11).
- Toda regra numérica (estado, intervalo, recarga, dano, renascimento) **must** ser função pura de
  `RegrasCriatura`, com `AjustesCriatura` e `rng` como parâmetros; **must never** usar `randf()`/`randi()` globais (D7).
- Comportamento por espécie **must** vir de dados; **must never** existir um script por espécie. Código novo de
  comportamento só por temperamento ou locomoção.
- `navigation_layers` **must** ser definido em toda criatura; `get_next_path_position()` **must** ser precedido de
  `is_navigation_finished()`.
- O agendador **must** fazer no máximo 1 tick por criatura por quadro e no máximo 1 consulta de fuga por quadro.
- Criatura fora de cena **must** ficar na árvore com processamento e colisão desligados; **must never** ser liberada
  e recriada.
- Poderes de criatura **must never** gerar estímulo (A5; garantido pelo perfil CRIATURA da ADR-0009).
- Overrides de `decidir()` **must** ter `return` explícito (4.7).

## Alternatives Considered

### Alternative 1: Cada criatura com `Timer` próprio de 0,1 s
- **Description**: um `Timer` por criatura dispara o tick.
- **Pros**: simples, sem agendador.
- **Cons**: timers iniciados juntos disparam no mesmo quadro (pico a cada 100 ms); a ordem entre criaturas não é
  controlada; o LOD e o limite de 12 ficariam espalhados.
- **Rejection Reason**: o agendador central resolve pico, ordem determinística, LOD e medição num lugar só.

### Alternative 2: Behavior tree genérica (addon) ou uma IA por espécie
- **Description**: adotar um addon de BT, ou escrever o comportamento de cada espécie.
- **Pros**: BT é expressiva; IA por espécie dá variedade.
- **Cons**: addon é dependência nova sem fonte na referência do 4.7; IA por espécie não escala para o elenco.
- **Rejection Reason**: 5 camadas fixas e 3 temperamentos cabem numa máquina de estados por prioridade; o GDD pede
  comportamento por arquétipo e dados por espécie.

### Alternative 3: Decidir tudo por quadro (sem tick)
- **Description**: o cérebro roda no `_process` de cada criatura.
- **Pros**: latência mínima.
- **Cons**: 6× mais decisões; estoura o teto de 1,5 ms à toa.
- **Rejection Reason**: os eventos que precisam de latência (estímulo, virada) já são tratados na hora.

## Consequences

### Positive
- Custo previsível e plano por quadro; medido pelo próprio agendador.
- R11 garantido pela ordem D8 + recálculo no sinal.
- Espécies novas são só dados (`.tres`).
- Regras puras testáveis sem cena (estado, intervalo, dano, 18–22% feridas).

### Negative
- Latência de decisão contínua de até 100 ms (aceita pelo GDD).
- O agendador vira ponto central da Região: um bug ali para todas as criaturas.
- Caminho aberto por bloqueio não é usado pelas criaturas até a verificação do navmesh.

## Risks
- **12 agentes de navegação estouram o teto no celular.** Mitigação: avoidance desligado, consultas de fuga
  limitadas, medição no `regiao_pico` (ADR-0008); reduzir o limite de ativas no mobile por `AjustesCriatura`.
- **Ligar o navmesh do bloqueio em tempo de jogo** pode não ser possível do jeito previsto (NOT SOURCEABLE).
  Mitigação: plano B é manter o trecho sempre ligado e bloquear a passagem com obstáculo físico até abrir.
- **LOD perceptível** (criatura "congelada" ao longe; Open Question do GDD). Mitigação: a simplificada continua se
  deslocando; avaliar no playtest do VS.
- **Histerese mal ajustada** faz criaturas entrarem e saírem do conjunto ativo. Mitigação: valores em `AjustesCriatura`.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| ia-de-criatura.md | Camadas Dormindo > Alerta > Reagir > Investigar > Rotina, decisões a 10 Hz (Core Rules; States and Transitions) | Máquina de estados por prioridade reavaliada no tick do `AgendadorIA` |
| ia-de-criatura.md | Temperamentos Arisca / Territorial / Curiosa; ferida age como Arisca; arquétipos 3 × 2 em dados (regras 10, 11, 19) | 3 `ComportamentoAlerta` + `TemperamentoDados`; locomoção em `MonstroDados` |
| ia-de-criatura.md | `intervalo_poder_espontaneo` com `f_ritmo` 0,5 / 0,7 / 1; 1º uso 12–20 s (Formulas) | `RegrasCriatura.intervalo_espontaneo` com `AjustesCriatura` e rng injetado |
| ia-de-criatura.md | `recarga_poder_criatura` e `dano_ataque_criatura` (Formulas) | Funções puras; ×0,8 e ×1,2 do auge em `AjustesCriatura` |
| ia-de-criatura.md | `estado_mundo`; fúria à parte, não muda o estado (Formulas, R8) | `estado_mundo` puro; fúria como modificador separado |
| ia-de-criatura.md | Reação em até 0,5 s (0,25 s enfurecida); estímulo em Reagindo descartado mas conta para habituação (regra 7, A5) | Faixa classificada na hora; disparo no tick com `atraso − periodo_tick`; repasse à habituação |
| ia-de-criatura.md | Recálculo no sinal de virada antes do Scan (regra 14, R11; Edge Case do mesmo quadro) | Handler síncrono do sinal; ordem D8 (−100 / 0 / +100) |
| ia-de-criatura.md | Sono por condição contínua (regra 4, A5) | Checado em todo tick na camada Rotina |
| ia-de-criatura.md | Arisca sai de cena além de 30 m e volta em 60 s; encurralada sem rota > 5 m ataca (Edge Cases, A5) | `ForaDeCena` mantendo o nó; fuga por `query_path` com rota mínima de 5 m |
| ia-de-criatura.md | Mais de 12 ativas: as > 60 m em rotina simplificada (Edge Cases) | Conjunto ativo ≤ 12 e ≤ 60 m com histerese; simplificada só se desloca |
| ia-de-criatura.md | Renascimento: 20% ferida, 18–22% em 1000 com semente fixa (regra 17; AC 9) | `nasce_ferida` com RNG do mundo derivado da semente e do índice |
| ia-de-criatura.md | Poderes de criaturas não são estímulos; aplicam terreno no mundo (regra 7, R13, A5) | Perfil CRIATURA da ADR-0009 |
| ia-de-criatura.md | Voadores a 1,6 m ignoram água e lava (regra 19) | Camada de navegação 2 (voo) cobrindo água e lava; altura mantida no movimento |
| camera-terceira-pessoa.md | Candidatas à trava vêm da IA (TR-camera-002) | `AgendadorIA.criaturas_ativas()` |

## Performance Implications
- **CPU**: ≤ 1,5 ms por quadro no PC e ≤ 2,5 ms no mobile para toda a IA (ADR-0008), com ~2 ticks por quadro a
  60 fps, avoidance desligado e ≤ 1 consulta de fuga por quadro. Raycasts de percepção contam no teto da ADR-0013.
- **Memory**: 12 criaturas ativas mais as simplificadas; navmesh pré-assado por Região (medido junto da memória na
  1ª build, ADR-0008).
- **Load Time**: navmesh pré-assado evita bake no carregamento.
- **Network**: não se aplica.

## Migration Plan
O protótipo de scan (`prototypes/scan-observacao-concept/`) tem uma criatura com poder espontâneo de 45–90 s. No
Marco A entra uma criatura com `Rotina` + poder espontâneo (20–35 s) + anúncio pelo `ExecutorPoder`, já sob o
`AgendadorIA` (mesmo com 1 criatura), para que o Marco B só acrescente camadas e temperamentos.

## Validation Criteria
- Testes unitários das regras puras: intervalo 20–35 / 14–24,5 / 10–17,5 s; recarga 9 s, Mente 63, auge → 5,4 s;
  dano 50 no auge → 60; 1000 renascimentos com semente fixa → 18–22% feridas, nenhuma ferida no auge.
- Teste de integração: estímulo 0,7 → poder da tabela de reações em até 0,5 s (+ anúncio); enfurecida, em até
  0,25 s.
- Teste de integração (R11): virada para noite no mesmo quadro em que o scan termina → carta no auge.
- Teste de integração: Arisca passa de 30 m → `saiu_de_cena`, reaparece no ponto de origem 60 s depois.
- `regiao_pico` (ADR-0008) com 12 ativas: `custo_ultimo_quadro_ms()` p95 ≤ 1,5 ms no PC de referência, e nenhum
  quadro com mais de ceil(12/6)+1 ticks a 60 fps.

## Related
- ADR-0002, ADR-0003, ADR-0005, ADR-0007, ADR-0008, ADR-0009 (dependências); ADR-0012, ADR-0013, ADR-0014
  (consumidores)
- `design/gdd/ia-de-criatura.md`, `design/gdd/percepcao-e-furtividade.md`, `design/gdd/provocacao-e-estimulos.md`,
  `design/gdd/tempo-e-clima.md`, `design/gdd/camera-terceira-pessoa.md`, `design/gdd/travessia-e-bloqueios.md`
- `docs/architecture/architecture.md` (D8, Data Flow §1, Module Ownership)
