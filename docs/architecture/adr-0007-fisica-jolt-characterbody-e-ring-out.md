# ADR-0007: Física — Jolt, atores CharacterBody3D, empurrão até 33 m/s e ring-out por zona de queda

## Status
Accepted

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), com autorização do usuário para decidir sem perguntar. Base: D9 de
`docs/architecture/architecture.md` (Engine Knowledge Gap Summary, HIGH RISK Física).

## Summary
O combate empurra lutadores a até 33 m/s (0,55 m por tick a 60 Hz) e decide rounds por queda da arena, e o Movimento,
a IA de criatura e a Câmera dependem da mesma física. Decidiu-se: Jolt como motor 3D, fixado explicitamente no
projeto; lutador, explorador e criatura como `CharacterBody3D` movidos por `move_and_slide()` (sem `RigidBody3D`);
60 ticks/s com interpolação; ring-out por um `Area3D` "zona de queda" com limite de altura como reserva (sem
`WorldBoundaryShape3D`); e um teste obrigatório de tunelamento antes da refatoração do Combate.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Physics |
| **Layer** | Core |
| **Knowledge Risk** | HIGH — Jolt é o padrão desde o 4.6; sinal de `plane.d` do `WorldBoundaryShape3D` invertido no 4.7; interpolação 3D refeita no 4.5 |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md`, `deprecated-apis.md`, `current-best-practices.md`, `modules/physics.md` |
| **Post-Cutoff APIs Used** | Jolt Physics como motor 3D (opção do 4.4, padrão do 4.6); nenhuma API nova de script |
| **Verification Required** | (1) **Tunelamento**: `move_and_slide()` com Jolt a 33 m/s não atravessa colisores de 0,3 m de espessura nem pula a zona de queda — NOT SOURCEABLE: `modules/physics.md` não diz se o `CharacterBody3D` com Jolt varre a trajetória inteira do tick. Teste obrigatório. (2) Qual motor o projeto usa hoje: `prototipo/project.godot` não tem linha de motor 3D e a referência diz que "projetos existentes mantêm a configuração" sem dizer qual é o valor quando a chave falta — NOT SOURCEABLE; a migração fixa Jolt e confere no editor. (3) O nome da chave de `project.godot` para o motor 3D não está na referência (só o caminho "Project Settings → Physics → 3D → Physics Engine"); NOT SOURCEABLE, usar o editor. (4) Reposicionar um ator (início de round, renascimento) com interpolação ligada não mostra um "risco" visual entre as posições; a função para zerar a interpolação não está na referência (NOT SOURCEABLE), verificar na documentação do 4.7 antes de usar |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0005 (lógica da luta no `_physics_process` de passo fixo; resolução determinística do fim de round) |
| **Enables** | ADR-0009 (poderes e efeitos de terreno), ADR-0010 (criatura com `NavigationAgent3D`), ADR-0011 (atores por composição), ADR-0012 (colisão da câmera), ADR-0013 (linha de visão), ADR-0015 (arenas) |
| **Blocks** | Refatoração do Combate (empurrão e ring-out), Movimento do explorador, Arenas, Câmera |
| **Ordering Note** | O teste de tunelamento (Validation Criteria 1) roda **antes** da primeira story que mexe no empurrão ou no ring-out; se falhar, a sub-divisão do movimento (seção 3) vira obrigatória e entra na mesma story |

## Context

### Problem Statement
O protótipo já usa `CharacterBody3D` no lutador (`lutador.gd`: `velocity` + `move_and_slide()`, empurrão somado em
`_empurrao`, gravidade manual, ring-out por `global_position.y < -5.0` na linha 550) e projéteis que somem com
`global_position.y < 0.0`. O GDD de Combate eleva o empurrão para 0,9–33 m/s e pede que KO e ring-out no mesmo quadro
deem empate; Arenas pedem penhascos e zonas de ring-out; Movimento pede escalar bordas ≤ 1,8 m, água funda e queda;
Câmera pede colisão só com terreno. O motor 3D no `project.godot` não está fixado, e o 4.7 mudou o `WorldBoundaryShape3D`
do Jolt. Sem uma decisão, cada sistema escolheria corpo, camadas e forma de detectar queda por conta própria.

### Constraints
- Jolt é o padrão do 4.6+ e tem melhor determinismo (`modules/physics.md`); o projeto não usa `HingeJoint3D` nem
  `SoftBody3D`.
- `physics/common/physics_interpolation=true` já está no `project.godot`.
- Orçamento de física: ≤ 2,5 ms no PC, ≤ 4 ms no mobile (D11).
- Até 12 criaturas ativas mais o explorador numa região; 2 lutadores, projéteis e perigos na arena.

### Requirements
- Empurrão de 0,9 a 33 m/s sem atravessar paredes nem a zona de queda (`TR-combate-004`).
- Ring-out decide o round; KO e ring-out no mesmo tick = empate (`TR-combate-004`).
- Penhascos e zonas de ring-out por arena (`TR-arenas-003`).
- Explorador com andar, correr, agachar, escalar, água funda e queda (`TR-movimento-001`).
- Câmera colide só com terreno (`TR-camera-003`); arco do arremesso com ponto de queda (`TR-provocacao-002`).

## Decision

### 1. Motor e passo
- Motor 3D: **Jolt**, fixado em Project Settings → Physics → 3D → Physics Engine (não depender do padrão).
- **60 ticks/s** (padrão do Godot; mantido explícito no projeto) com interpolação de física **ligada**. Lógica e
  movimento no `_physics_process`; visuais no `_process` lêem a posição interpolada.
- Gravidade aplicada pelo próprio ator (`velocity.y -= gravidade * delta`, valor em `Ajustes*`), como o protótipo já
  faz; queda limitada a `velocidade_queda_max` (30 m/s, ajuste).

### 2. Corpos
| Ator | Corpo | Movimento |
|---|---|---|
| Lutador | `CharacterBody3D` + `CollisionShape3D` cápsula | `move_and_slide()`; empurrão = vetor somado à velocidade horizontal, com decaimento (já existe) |
| Explorador | `CharacterBody3D` cápsula (altura menor ao agachar) | `move_and_slide()`; escalada e água são estados da máquina do Movimento |
| Criatura | `CharacterBody3D` + `NavigationAgent3D` (ADR-0010) | `move_and_slide()`; voadores sem gravidade |
| Cenário | `StaticBody3D`; obstáculos destrutíveis/animados `AnimatableBody3D` | — |
| Projétil de luta e pedra da Provocação | `Node3D` cinemático (sem corpo) | a cada tick, `intersect_ray` do ponto anterior ao novo (contínuo, não tunela) |
| Zonas (queda, esconderijo, perigo, água) | `Area3D` | só detecção |

**Não** se usa `RigidBody3D` para atores nem para projéteis: o resultado da luta tem de ser controlado pela lógica
(ADR-0005), não pela resolução de contatos. Lutadores não se empurram por colisão; o empurrão é sempre um efeito de
regra.

### 3. Empurrão e tunelamento
- Deslocamento máximo por tick: 33 m/s ÷ 60 = 0,55 m. Regras de conteúdo: espessura mínima de colisor de parede e de
  obstáculo = **0,3 m**; raio mínimo da cápsula de lutador = **0,35 m**.
- Se o teste de tunelamento (Validation Criteria 1) falhar, o lutador sub-divide o movimento: quando
  `velocity.length() * delta > raio_capsula`, chama `move_and_slide()` em N passos com
  `N = ceil(velocity.length() * delta / raio_capsula)`, ajustando `velocity` por passo. Isso fica atrás de um flag em
  `AjustesCombate` e só é ligado se o teste pedir.

### 4. Ring-out
- Cada arena tem um nó `ZonaQueda` (`Area3D` com `BoxShape3D`) cobrindo todo o espaço abaixo e ao redor das bordas,
  com **altura mínima de 4 m** (bem acima dos 0,55 m/tick e dos 0,5 m/tick da queda máxima), na camada `zonas`.
- **Reserva**: `Arena.altura_limite` (padrão −5 m, como hoje). Um lutador abaixo dela também é ring-out. Assim, se o
  `body_entered` falhar, o round ainda termina.
- O lutador marca `caiu = true` uma vez só (o primeiro dos dois que disparar); a `Batalha` registra o evento numa lista
  do tick.
- **Resolução**: a `Batalha` acumula os eventos de fim de round (KO, ring-out) de um tick e os resolve no começo do
  seu próximo `_physics_process`, todos como simultâneos: KO e ring-out de lados diferentes, ou dois ring-outs, no
  mesmo tick = empate (`TR-combate-004`). A troca de cena nunca sai de dentro do callback de física (invariante 3 de
  API Boundaries).
- **Proibido** `WorldBoundaryShape3D` (sinal de `plane.d` mudou entre 4.6 e 4.7 no Jolt).

### 5. Camadas de colisão (nomeadas em Project Settings → Layer Names → 3D Physics)
| Camada | Nome | Quem está nela |
|---|---|---|
| 1 | `terreno` | chão, paredes, penhascos, rochas |
| 2 | `atores` | lutador e explorador |
| 3 | `criaturas` | criaturas selvagens |
| 4 | `obstaculos` | obstáculos destrutíveis, pilares, bloqueios de Travessia |
| 5 | `zonas` | `ZonaQueda`, esconderijo, água, perigos (`Area3D`) |
| 6 | `fino` | obstáculos finos que a câmera torna transparentes (não bloqueiam a câmera) |

A câmera testa só `terreno` (`TR-camera-003`). A linha de visão da Percepção testa `terreno` e `obstaculos`
(ADR-0013). Máscaras são definidas por cena-modelo de cada ator, nunca por número solto no código; o código usa
constantes de `scripts/nucleo/camadas.gd`.

### Architecture Diagram

```
_physics_process (60 Hz, passo fixo, Jolt)
 ControleLutador ─► intenções ─► Lutador (CharacterBody3D)
                                   velocity = andar + _empurrao (≤ 33 m/s) ; gravidade
                                   move_and_slide()  [sub-passos só se o teste exigir]
                                   │
               ┌───────────────────┴─────────────────┐
     ZonaQueda.body_entered            global_position.y < Arena.altura_limite
               └──────────► Lutador.caiu (uma vez) ◄─┘
                                   │ registra evento
                                   ▼
          Batalha: eventos do tick N ──► resolve no início do tick N+1 (KO+ring-out = empate)
                                   └─► round_terminou ─► (call_deferred) Fluxo
```

### Key Interfaces

```gdscript
# Arena (raiz da cena da arena)
@export var altura_limite: float = -5.0
@onready var zona_queda: Area3D = %ZonaQueda

# Lutador
signal caiu_da_arena(lutador: Lutador)          # emitido uma vez por round
func aplicar_empurrao(impulso: Vector3) -> void  # módulo ≤ AjustesCombate.empurrao_max (33 m/s)

# Batalha
func _registrar_fim(evento: StringName, lado: int) -> void   # &"ko" | &"ring_out"; resolvido no tick seguinte

# scripts/nucleo/camadas.gd
class_name Camadas
const TERRENO := 1 << 0
const ATORES := 1 << 1
const CRIATURAS := 1 << 2
const OBSTACULOS := 1 << 3
const ZONAS := 1 << 4
const FINO := 1 << 5
```

### Implementation Guidelines
- O projeto **must** ter Jolt fixado como motor 3D em Project Settings; a story de migração confere a linha no
  `project.godot`.
- Atores (lutador, explorador, criatura) **must** ser `CharacterBody3D` movidos por `move_and_slide()`; **must never**
  ser `RigidBody3D`.
- Projéteis e objetos arremessados **must** detectar colisão por raio do ponto anterior ao atual a cada tick.
- Código **must never** usar `WorldBoundaryShape3D`, `SoftBody3D` nem `HingeJoint3D.damp`.
- Ring-out **must** usar a `ZonaQueda` **e** o `altura_limite`; nenhum dos dois sozinho.
- A `Batalha` **must** resolver fim de round no tick seguinte ao evento, tratando todos os eventos do tick como
  simultâneos; **must never** trocar de cena dentro de um callback de física.
- Valores físicos (gravidade, empurrão máximo, decaimento, queda máxima, raio da cápsula) **must** vir de `Ajustes*`.
- Colisores de parede e obstáculo **must** ter ≥ 0,3 m de espessura; `ZonaQueda` **must** ter ≥ 4 m de altura.
- Máscaras e camadas **must** usar `Camadas.*`, nunca números soltos.
- Movimento e física **must** rodar no `_physics_process`; nada de mover corpo no `_process`.

## Alternatives Considered

### Alternative 1: `RigidBody3D` para os lutadores
- **Description**: empurrão por `apply_central_impulse`, queda e colisão pelo motor.
- **Pros**: colisões e quedas "naturais".
- **Cons**: o resultado depende da resolução de contatos, mais difícil de reproduzir (ADR-0005); controle de
  personagem com rigid body exige muito ajuste; o protótipo já funciona com `CharacterBody3D`.
- **Rejection Reason**: controle e determinismo valem mais que física emergente num duelo.

### Alternative 2: Ring-out por `WorldBoundaryShape3D` ou só por altura
- **Description**: um plano infinito abaixo da arena, ou só `y < limite`.
- **Pros**: uma linha.
- **Cons**: o plano teve o sinal de `plane.d` invertido no 4.7 com Jolt; só a altura não permite zonas de queda
  laterais (penhascos com fundo alto) e atrasa o ring-out até o corpo descer tudo.
- **Rejection Reason**: `Area3D` dá forma livre por arena; a altura fica como reserva.

### Alternative 3: Manter GodotPhysics3D
- **Description**: fixar o motor antigo.
- **Pros**: comportamento conhecido do modelo.
- **Cons**: menos determinismo e estabilidade (`modules/physics.md`); fora do padrão do 4.6+.
- **Rejection Reason**: o determinismo da ADR-0005 favorece o Jolt.

## Consequences

### Positive
- Um só modelo de ator para luta, exploração e criatura (ADR-0011 compõe em cima).
- Ring-out com rede de segurança e resolução simultânea determinística.
- Projéteis sem tunelamento por construção.

### Negative
- Cada arena precisa de uma `ZonaQueda` autorada.
- Sem física emergente (objetos rolando, empilhando): efeitos assim são animação ou `AnimatableBody3D`.
- Um tick de atraso (16,7 ms) entre o evento e a resolução do round, invisível com a câmera lenta de 0,5 s.

## Risks
- **Tunelamento a 33 m/s com Jolt** — mitigação: teste obrigatório; sub-passos atrás de flag.
- **Projeto hoje em GodotPhysics3D sem saber** — mitigação: fixar Jolt na primeira story e rodar a luta IA×IA antes e
  depois para comparar.
- **Interpolação mostrar "risco" ao reposicionar no começo do round** — mitigação: verificar a API de reset na
  documentação do 4.7 (não está na referência local) ou esconder o reposicionamento no fade.
- **12 criaturas `CharacterBody3D` passarem do orçamento** — mitigação: LOD a 60 m (ADR-0010) só desloca, e o
  `/perf-profile` mede (ADR-0008).

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| combate-na-rede.md | Empurrão de 0,9 a 33 m/s; ring-out decide o round; KO e ring-out no mesmo quadro = empate (TR-combate-004) | `CharacterBody3D`, teste de tunelamento, `ZonaQueda` + altura, resolução no tick seguinte |
| arenas-e-locais-vivos.md | Penhascos e zonas de ring-out (TR-arenas-003) | `ZonaQueda` com forma livre por arena |
| movimento-do-explorador.md | Explorador `CharacterBody3D`: andar, correr, agachar, escalar ≤ 1,8 m, água, queda (TR-movimento-001) | tabela de corpos; água como `Area3D` na camada `zonas` |
| camera-terceira-pessoa.md | Só o terreno empurra a câmera; `fino` transparente (TR-camera-003) | camadas `terreno` e `fino` |
| provocacao-e-estimulos.md | Arremesso com arco e ponto de queda (TR-provocacao-002) | objeto cinemático com raio por tick |

## Performance Implications
- **CPU**: dentro de ≤ 2,5 ms de física no PC com até 13 `CharacterBody3D` e alguns raios por tick; medir no
  `/perf-profile`. Sub-passos (se ligados) só nos ticks de empurrão forte.
- **Memory**: desprezível.
- **Load Time**: nenhum.
- **Network**: não se aplica.

## Migration Plan
1. Fixar Jolt em Project Settings e nomear as 6 camadas; criar `scripts/nucleo/camadas.gd`.
2. Escrever o teste de tunelamento (Validation Criteria 1) e rodar no 4.7.2.
3. `lutador.gd`: limitar o empurrão a `empurrao_max` vindo de `AjustesCombate`; trocar o `y < -5.0` (linha 550) por
   `Arena.altura_limite` + sinal `caiu_da_arena`; ligar à `ZonaQueda` da arena.
4. `batalha.gd`: lista de eventos do tick e resolução no tick seguinte.
5. `projetil.gd`: trocar o `y < 0.0` (linha 65) por raio contínuo; fim do projétil ao bater no `terreno`.
6. Cenas de arena: adicionar `ZonaQueda` e conferir espessura dos colisores.

## Validation Criteria
1. **Teste de tunelamento (obrigatório, gdUnit4, cena de teste)**: um lutador lançado a 33 m/s contra (a) uma parede
   `StaticBody3D` de 0,3 m e (b) na direção de uma `ZonaQueda` de 4 m de altura além da borda, em 20 ângulos e 3
   alturas; passa se nunca atravessar a parede e sempre disparar ring-out. Rodar também a 40 m/s como margem.
2. Teste de integração: KO e ring-out forçados no mesmo tick produzem empate; ring-out sozinho dá o round ao outro lado.
3. Teste: com a `ZonaQueda` desligada, um lutador que cai abaixo de `altura_limite` ainda termina o round.
4. Lint: grep por `RigidBody3D`, `WorldBoundaryShape3D` e `collision_mask = [0-9]` em `prototipo/scripts/` retorna zero.
5. `/perf-profile` na região do MVP: física ≤ 2,5 ms com 12 criaturas.

## Related
- ADR-0005 (passo fixo e determinismo), ADR-0009, ADR-0010, ADR-0011, ADR-0012, ADR-0013, ADR-0015, ADR-0008 (orçamentos)
- `docs/architecture/architecture.md` (D9, Engine Knowledge Gap Summary — HIGH RISK Física, Open Questions)
- `design/gdd/combate-na-rede.md`, `design/gdd/arenas-e-locais-vivos.md`, `design/gdd/movimento-do-explorador.md`,
  `design/gdd/camera-terceira-pessoa.md`, `design/gdd/provocacao-e-estimulos.md`
