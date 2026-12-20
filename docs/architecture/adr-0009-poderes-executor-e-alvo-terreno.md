# ADR-0009: Poderes: executor compartilhado entre luta e mundo e contrato `alvo_terreno`

## Status
Accepted (emendado em 2026-12-20 — ver "Emenda de 2026-12-20: chaves por elemento")

## Emenda de 2026-12-20: chaves por elemento

Pedido do William; GDDs `travessia-e-bloqueios.md` (reescrito) e `poderes-assinatura.md` (regras 5–7, 14–17).
O que muda nesta decisão, mantendo o resto (executor único, contrato `alvo_terreno`, estímulo único, sem dano):

- **O perfil `ECO` passa a ser `CHAVE`.** O explorador não executa um `PoderDados`: executa a **chave** de um elemento
  (`&"brasa"`, `&"pedra"`, `&"tempestade"`, `&"mare"`), que vira um `EfeitoTerreno` (Queimar, Quebrar, Soprar,
  Molhar) com alcance 12 m e recarga 3 s de `AjustesPoderes`. Sem uso de combate (invariante mantido) e sem anúncio.
- **Sem uso de movimento.** Saem `aplicar_movimento()` e os efeitos `investir`, `saltar_alto`, `planar`, `ponte`, e o
  `erguer` (pilar). O passo 7 do pipeline e a cena temporária de pilar e ponte deixam de existir. Os arquétipos
  `investida` e `salto` continuam deslocando o **lutador** pela física da luta (ADR-0007), sem passar por aqui.
- **O efeito de terreno do `PoderDados` vem do elemento.** Nos perfis `LUTA` e `CRIATURA`, o efeito é o da chave do
  elemento principal da espécie dona (não mais um campo escolhido por habilidade). Poder neutro não tem efeito.
- **Peças de puzzle** (pilastra, tronco com corda, poço, cata-vento, braseiro, trepadeira) são alvos `alvo_terreno`
  comuns: `receber_efeito_terreno` devolve `true` e mudam o cenário; o explorador alcança andando.
- **Requisitos afetados**: TR-poderes-004 passa a ser "4 chaves por elemento aprendidas no scan; 1 estímulo de elemento
  no ponto da chave". Nenhum TR é renumerado.

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), como technical-director, com autorização prévia do usuário para decidir e
registrar sem perguntar. Base: D15 e o módulo Poderes de `docs/architecture/architecture.md`.

## Summary
O mesmo poder precisa ser executado pelo lutador na Rede, pelo explorador como eco e pela criatura selvagem no
mundo, e os três precisam mudar o cenário do mesmo jeito. Decidimos um componente único `ExecutorPoder` com três
perfis (LUTA, ECO, CRIATURA) que ligam ou desligam cada uso, e um contrato de terreno em que todo objeto reativo
entra no grupo `alvo_terreno` e implementa `receber_efeito_terreno(efeito, origem) -> bool`; no perfil ECO o uso de
combate não existe, então os ecos nunca causam dano.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Core |
| **Layer** | Core |
| **Knowledge Risk** | MEDIUM (física Jolt como padrão desde 4.6; `Area3D` reporta `SoftBody3D` no 4.7; override com retorno tipado exige `return` no 4.7) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md`, `current-best-practices.md`, `modules/rendering.md`, `modules/navigation.md`; `docs/architecture/architecture.md` (D7, D9, D15, Module Ownership, API Boundaries) |
| **Post-Cutoff APIs Used** | Override tipado do 4.7 (todo `receber_efeito_terreno` sobrescrito precisa de `return` explícito). Nenhuma outra |
| **Verification Required** | (1) A consulta de forma esférica no espaço físico para achar os alvos no raio do efeito: a API (`PhysicsDirectSpaceState3D` e parâmetros de consulta de forma) é **NOT SOURCEABLE** na referência, que não cobre consultas de física; conferir na documentação do 4.7 e testar com Jolt. (2) As APIs de grupo (`add_to_group`, `is_in_group`, `get_nodes_in_group`) são **NOT SOURCEABLE** na referência; conferir. (3) Com Jolt, a camada de colisão dedicada não pega `SoftBody3D` (o projeto não usa, mas o 4.7 passou a reportar) |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 (sinais diretos, `CanalEstimulos`, sem barramento global), ADR-0003 (`PoderDados` e o formato dos usos de terreno e movimento), ADR-0005 (RNG injetado e ordem do quadro), ADR-0007 (atores `CharacterBody3D` e Jolt) |
| **Enables** | ADR-0010 (a criatura usa o executor), ADR-0011 (Lutador e Explorador por composição), ADR-0014 (o Scan conta `poder_anunciado`), ADR-0015 (arenas reagem a terreno) |
| **Blocks** | Stories de assinatura na luta (LT/L3), ecos e seletor radial, Travessia e bloqueios, capim em chamas, poder espontâneo da criatura |
| **Ordering Note** | O formato de dados do poder é da ADR-0003; se ela renomear um campo, esta ADR acompanha sem mudar o contrato do executor |

## Context

### Problem Statement
O GDD de poderes define que cada poder tem três usos (combate, terreno, movimento) e que o **mesmo** poder roda em
três atores: o lutador na arena (combate + terreno), o explorador como eco (só terreno + movimento, sem dano) e a
criatura selvagem (combate contra o explorador + terreno, com anúncio de 0,6 s). A Travessia e as Arenas precisam
reagir aos efeitos de terreno sem saber quem os lançou (R13d: o espinheiro queima igual se foi o eco ou a criatura).
Sem uma decisão, cada ator ganharia sua própria versão do poder, e o cenário teria três jeitos de ser afetado.

### Constraints
- Composição Godot: componente de nó, Resources para dados, sinais para subir eventos (CLAUDE.md, Principles §2).
- Sem barramento global (D3); RNG injetado (D7); valores de ajuste em `Ajustes*` (D6).
- Ecos não podem causar dano a criaturas (regra 16; evita scan barato de criatura enfraquecida).
- O eco emite **um** estímulo; o bloqueio aberto não emite outro; poderes de criaturas não são estímulos (A3, A5).
- Lutas IA×IA reproduzíveis (TR-combate-006): o terreno na arena também tem de ser determinístico.

### Requirements
- 1–2 assinaturas; recarga `recarga_base × mult_slot × max(0,4; 1 − mente × 0,004)`, com ×0,8 no auge para a
  criatura; eco com recarga fixa de 3 s (TR-poderes-001).
- O mesmo poder executado pelos três atores (TR-poderes-002).
- Efeitos de terreno (incendiar, quebrar, encharcar, erguer, soprar) na arena e na região (TR-poderes-003).
- Até 3 ecos; 1 estímulo de elemento no ponto do eco (TR-poderes-004).
- Capim em chamas: 10 Fôlego/s, alastramento, chuva apaga em 5 s (TR-poderes-005).
- Bloqueios abertos por efeito, estado permanente por região, criaturas também abrem (TR-travessia-001, -002).
- A arena expõe obstáculos e perigos que reagem a terreno (TR-arenas-001).

## Decision

**1. Um componente, três perfis.** `ExecutorPoder` (nó filho do ator, `scripts/nucleo/poderes/executor_poder.gd`)
executa qualquer `PoderDados`. O perfil, definido na cena do ator, decide o que cada uso faz:

| Perfil | Ator | Combate | Terreno | Movimento | Anúncio antes do efeito | Recarga | Estímulo |
|---|---|---|---|---|---|---|---|
| `LUTA` | Lutador | sim (contra o oponente) | sim | só arquétipos que deslocam (investir, saltar_alto) | aviso do arquétipo (ADR-0015) | fórmula com Mente e `mult_slot` | não |
| `ECO` | Explorador | **não existe** | sim | sim (no explorador) | nenhum (resposta na hora) | fixa, 3 s | **1**, tipo elemento, no ponto do eco |
| `CRIATURA` | Criatura selvagem | sim (contra o explorador) | sim | sim (fuga, investida) | 0,6 s | fórmula com Mente e ×0,8 no auge | não (A5) |

**2. Pipeline de uso.** `usar(poder, mira)`:
1. `pode_usar()` falso → não faz nada (o chamador decide o som de "sem eco").
2. Emite `poder_anunciado(poder, ator)` **no início** do anúncio (o Scan conta a partir daqui; interrompido conta,
   A3). No perfil ECO o sinal também sai, para HUD e áudio.
3. Espera o anúncio do perfil; uma interrupção (`interromper()`) no meio cancela o efeito e **inicia a recarga
   cheia** (o poder foi gasto).
4. Resolve o ponto do efeito: a mira limitada ao alcance (eco: 12 m de `AjustesPoderes`; fora do alcance, o ponto
   fica no limite, regra da Travessia).
5. Uso de combate (perfis LUTA e CRIATURA): instancia o arquétipo (`projetil`, `area`, `investida`, `salto`). O
   executor **não calcula dano**: ao acertar, emite `acertou(alvo, poder)` e o dono aplica a regra dele (Combate,
   `calcular_dano`; criatura, classe de golpe da ADR-0010).
6. Uso de terreno (todos os perfis): monta um `EfeitoTerreno` e o entrega a cada alvo no raio (ver §3).
7. Uso de movimento: chama `ator.aplicar_movimento(efeito, direcao)`; o ator move o próprio `CharacterBody3D`.
   `erguer` e `ponte` instanciam a cena temporária (`pilar_erguido.tscn`, `ponte_temporaria.tscn`) como filha do nó
   `Efeitos` que a raiz de composição injeta.
8. Perfil ECO: emite **um** `Estimulo` no `CanalEstimulos` injetado (tipo `elemento`, `posicao` = ponto do eco,
   elemento do poder). Nenhum outro perfil emite.
9. Começa a recarga; emite `recarga_mudou`.

**3. Contrato de terreno (D15).** Todo objeto do cenário que reage a efeito:
- entra no grupo `&"alvo_terreno"`;
- tem um corpo de colisão na camada física dedicada **`terreno_reativo`** (só para a consulta, sem colidir com
  atores);
- implementa `receber_efeito_terreno(efeito: EfeitoTerreno, origem: Node3D) -> bool`.

O executor acha os alvos com **uma consulta de forma esférica** na camada `terreno_reativo` (centro = ponto do
efeito, raio = raio do efeito), sobe do colisor até o nó do grupo e chama o método uma vez por alvo, na ordem da
distância ao ponto (desempate por `instance_id` para ser determinístico). API da consulta: NOT SOURCEABLE (ver
Verification Required).

**Semântica do retorno**: `true` = o objeto **aceitou** esse tipo de efeito e mudou de estado (inclui progresso
parcial, como o 1º de 2 usos de quebrar no espinheiro); `false` = ignorou. Se nenhum alvo devolver `true` e o ponto
estiver sobre um `Bloqueio`, a HUD mostra o ícone do efeito certo por 2 s (regra da Travessia).

**Regras do implementador**:
- Nunca emite estímulo (só o eco emite, A3); nunca aplica dano direto a atores (o perigo criado, como o capim em
  chamas, aplica o próprio dano por contato: 10 Fôlego/s no explorador, perigo de arena no lutador).
- Nunca escreve no `Jogo`: sobe um sinal (`aberto`, `estado_mudou`) e a raiz da Região grava em
  `Jogo.estado_regiao` (persistência dos caminhos; vegetação queimada **não** persiste, R13c).
- Resolve conflitos no próprio estado: o último efeito vale (encharcar apaga fogo; incendiar não pega em chão
  encharcado por 10 s).
- Alastramento: o capim em chamas repassa `incendiar` aos vizinhos com `fonte = PROPAGACAO`, num cronômetro próprio,
  usando o RNG injetado da cena (D7).
- Chuva apaga o fogo em 5 s: o capim escuta `RelogioMundo.clima_mudou` (região) ou `Arena.estado_round_mudou`
  (clima lógico da luta), injetados pela raiz.

**4. `EfeitoTerreno` é um objeto de execução** (`RefCounted`), criado a cada uso a partir dos dados do poder; o
Resource de catálogo nunca é passado nem alterado (invariante 2 da arquitetura). Campos: `tipo` (enum
`INCENDIAR`, `QUEBRAR`, `ENCHARCAR`, `ERGUER`, `SOPRAR`), `ponto`, `raio`, `elemento`, `fonte` (enum `ECO`,
`CRIATURA`, `LUTADOR`, `PROPAGACAO`), `poder` (referência de leitura).

**5. Ecos sem dano por construção.** No perfil `ECO` o executor não tem caminho de código para o uso de combate:
não instancia hitbox nem emite `acertou`. Isso é um invariante testado, não um `if` espalhado.

**6. Recarga como função pura.** `RegrasPoder.recarga(poder, slot, mente, auge, ajustes) -> float` (estática), com
`mult_slot` 1/1,5 e o ×0,8 do auge da criatura vindos de `AjustesPoderes`. O eco usa `ajustes.recarga_eco` (3 s).
A assinatura fica pronta no início de cada round, inclusive o refeito (`reiniciar_round()`).

### Architecture Diagram
```
 Lutador ─┐                       ┌─► arquétipo de combate ─► acertou(alvo, poder) ─► dono aplica a regra de dano
 Explorador ─► ExecutorPoder ─────┤      (perfis LUTA e CRIATURA)
 Criatura ┘   perfil LUTA|ECO|    ├─► EfeitoTerreno ─► consulta esférica (camada terreno_reativo)
              CRIATURA            │                      └─► alvo_terreno.receber_efeito_terreno() -> bool
              │                   │                            Bloqueio ─► sinal aberto ─► Região ─► Jogo.estado_regiao
              │                   │                            Capim ─► em chamas ─► propaga / chuva apaga
              │                   ├─► ator.aplicar_movimento() | cena temporária (pilar, ponte) no nó Efeitos
              │                   └─► (só ECO) CanalEstimulos.emitir(Estimulo elemento no ponto do eco)
              └─► sinal poder_anunciado ─► Scan, HUD, IA de duelista
```

### Key Interfaces
```gdscript
class_name ExecutorPoder extends Node
enum Perfil { LUTA, ECO, CRIATURA }
@export var perfil: Perfil
func configurar(ator: Node3D, ajustes: AjustesPoderes, rng: RandomNumberGenerator,
		canal: CanalEstimulos, no_efeitos: Node3D) -> void   # chamado pela raiz de composição; canal só no ECO
func pode_usar(poder: PoderDados) -> bool
func usar(poder: PoderDados, mira: Vector3) -> void
func interromper() -> void                     # recarga cheia; o anúncio já emitido continua contando (A3)
func reiniciar_round() -> void                 # assinaturas prontas (R15)
func recarga_restante(poder: PoderDados) -> float
signal poder_anunciado(poder: PoderDados, ator: Node3D)
signal acertou(alvo: Node3D, poder: PoderDados)
signal recarga_mudou(poder: PoderDados, restante: float)

# Contrato de terreno (D15): todo nó no grupo &"alvo_terreno", com colisor na camada terreno_reativo
func receber_efeito_terreno(efeito: EfeitoTerreno, origem: Node3D) -> bool   # true = aceitou e mudou

class_name EfeitoTerreno extends RefCounted
enum Tipo { INCENDIAR, QUEBRAR, ENCHARCAR, ERGUER, SOPRAR }
enum Fonte { ECO, CRIATURA, LUTADOR, PROPAGACAO }
var tipo: Tipo; var ponto: Vector3; var raio: float; var elemento: StringName
var fonte: Fonte; var poder: PoderDados

# Ator que aceita movimento de poder (Lutador, Explorador, Criatura)
func aplicar_movimento(efeito: StringName, direcao: Vector3) -> void   # &"investir" | &"saltar_alto" | &"planar"

# Regra pura
static func recarga(poder: PoderDados, slot: int, mente: float, auge: bool, ajustes: AjustesPoderes) -> float
```

### Implementation Guidelines
- Todo uso de poder, em qualquer ator, **must** passar pelo `ExecutorPoder`; **must never** existir uma segunda
  implementação de poder por ator.
- O perfil `ECO` **must never** instanciar hitbox, emitir `acertou` ou chamar regra de dano.
- Só o perfil `ECO` **must** emitir estímulo, exatamente 1 por uso; implementadores de `alvo_terreno` **must
  never** emitir estímulo.
- Implementadores **must** devolver `bool` com `return` explícito em todos os caminhos (override tipado, 4.7).
- Implementadores **must never** gravar em autoload; sobem sinal e a raiz da cena persiste.
- `EfeitoTerreno` **must** ser criado por uso; o `PoderDados` **must never** ser alterado em jogo.
- A ordem de entrega aos alvos **must** ser determinística (distância, depois `instance_id`); todo sorteio usa o RNG
  injetado (D7).
- Valores (alcance 12 m, recarga do eco 3 s, anúncio 0,6 s, duração de pilar e ponte 8 s, névoa aberta 30 s,
  fogo 10 Fôlego/s, chuva 5 s) **must** vir de `AjustesPoderes` (D6), nunca fixos no código.

## Alternatives Considered

### Alternative 1: Uma classe de poder por ator (PoderLuta, Eco, PoderCriatura)
- **Description**: cada ator tem seu script de execução.
- **Pros**: cada um simples e isolado.
- **Cons**: três cópias do uso de terreno; o R13d (criatura e eco abrem o mesmo bloqueio igual) vira disciplina,
  não estrutura.
- **Rejection Reason**: o pilar *Kit Multiuso* depende de o mesmo poder fazer a mesma coisa em todo lugar.

### Alternative 2: Efeito de terreno por sinal global ou por `Area3D` persistente nos objetos
- **Description**: o executor anuncia "incendiar em P, raio R" num barramento e cada objeto decide; ou cada objeto
  tem uma `Area3D` que detecta a área do efeito.
- **Pros**: desacoplado; sem consulta de física explícita.
- **Cons**: barramento global é proibido (D3); `Area3D` em todo capim custa física a cada quadro e entrega o
  efeito um quadro depois, sem ordem determinística.
- **Rejection Reason**: uma consulta pontual por uso (usos são raros, segundos entre eles) é mais barata,
  síncrona e ordenável.

### Alternative 3: Varredura do grupo `alvo_terreno` por distância, sem física
- **Description**: `get_nodes_in_group` e distância ao `global_position`.
- **Pros**: nenhuma API de consulta de física.
- **Cons**: objetos grandes (área de capim) não são um ponto; teria de ampliar o contrato com um raio por alvo.
- **Rejection Reason**: mantida como **plano B** se a consulta esférica com Jolt falhar na verificação.

## Consequences

### Positive
- O R13d sai de graça: quem abre o espinheiro não importa.
- Ecos sem dano é garantido pela estrutura e testável.
- A Travessia, as Arenas e o capim compartilham um contrato de um método.
- A recarga é uma função pura, testada sem cena.

### Negative
- Uma camada física a mais (`terreno_reativo`) para manter nas cenas.
- O executor depende de quatro injeções (ator, ajustes, rng, nó de efeitos; canal no eco).
- O dano fica fora do executor: cada dono precisa ligar `acertou`.

## Risks
- **Consulta esférica com Jolt não se comporta como esperado** (API NOT SOURCEABLE). Mitigação: teste de
  integração na 1ª story; plano B da Alternativa 3.
- **Alastramento do fogo sem limite** derruba o quadro. Mitigação: o capim propaga num cronômetro (não por quadro)
  e com teto de células em chamas em `AjustesPoderes`, medido contra o orçamento de lógica da ADR-0008.
- **O navmesh não acompanha o bloqueio aberto** (a criatura não passa pelo caminho novo). Mitigação: tratado na
  ADR-0010 (trecho de navegação ligado ao abrir).
- **Duplo estímulo** se uma story fizer o bloqueio emitir. Mitigação: teste de aceitação "exatamente 1 estímulo"
  (Travessia AC 11, Poderes AC 13).

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| poderes-assinatura.md | 1–2 assinaturas, recarga 6–12 s, 2ª ×1,5, eco 3 s (regras 2, 9, 18; Formulas) | `RegrasPoder.recarga` pura com `mult_slot` e recarga de eco em `AjustesPoderes` |
| poderes-assinatura.md | O mesmo poder no lutador, no eco e na criatura (regras 10, 16, 19) | `ExecutorPoder` único com perfis LUTA / ECO / CRIATURA |
| poderes-assinatura.md | Ecos só terreno e movimento, sem dano a criaturas (regra 16) | Perfil ECO sem caminho de combate (invariante testado) |
| poderes-assinatura.md | Eco emite 1 estímulo elemento no ponto do eco; bloqueio não emite (regra 17, A3) | Só o perfil ECO emite, 1 por uso; implementadores proibidos de emitir |
| poderes-assinatura.md | Capim em chamas 10 Fôlego/s, não esconde, volta ao recarregar; chuva apaga em 5 s (regra 5, R13) | Capim é `alvo_terreno` com estado próprio, dano por contato, escuta o clima; vegetação não persiste |
| poderes-assinatura.md | Poder interrompido depois do anúncio conta; recarga cheia (A3; Edge Cases) | `poder_anunciado` no início do anúncio; `interromper()` inicia recarga cheia |
| travessia-e-bloqueios.md | Bloqueios abertos por efeito, alternativa de 2 usos, persistência (regras 1, 2, 5) | `Bloqueio` implementa o contrato; `true` conta progresso; sinal `aberto` → Região → `Jogo` |
| travessia-e-bloqueios.md | Eco errado: nada abre e mostra o ícone certo (regra 3; Edge Cases) | Retorno `false` de todos os alvos → HUD mostra o ícone por 2 s |
| travessia-e-bloqueios.md | Criaturas abrem bloqueios sem estímulo (regra 12, R13, A5) | Perfil CRIATURA aplica terreno e não emite |
| arenas-e-locais-vivos.md | Arena com obstáculos e perigos acionáveis (TR-arenas-001) | Obstáculos e perigos da arena entram no mesmo grupo e contrato |

## Performance Implications
- **CPU**: uma consulta de forma por uso de poder (usos a cada segundos); custo desprezível frente ao teto de
  lógica de 4 ms (ADR-0008). O alastramento do fogo é o ponto a vigiar.
- **Memory**: um `EfeitoTerreno` curto por uso; cenas temporárias (pilar, ponte) por 8 s.
- **Load Time**: nenhum impacto.
- **Network**: não se aplica.

## Migration Plan
O protótipo tem `AtaqueDados` e execução de ataque no `Lutador`. Na story de `PoderDados` (ADR-0003), o código de
execução sai do `Lutador` para o `ExecutorPoder` com perfil `LUTA`, mantendo as lutas jogáveis; depois entram os
perfis `ECO` (Explorador) e `CRIATURA` (Marco A: uma criatura com poder espontâneo). Os `Perigo`/`Obstaculo` da
arena passam a implementar o contrato quando uma story mexer neles (D13).

## Validation Criteria
- Teste unitário de `RegrasPoder.recarga`: Mente 63, base 9 s → 6,7 s; 2ª assinatura → 10,1 s; Mente 0 → 9,0 s.
- Teste de integração: eco de incendiar a 3 m de uma criatura → 0 de dano e exatamente 1 estímulo no ponto do eco.
- Teste de integração: espinheiro com quebrar → 1º uso `true` e fechado; 2º uso abre e emite `aberto` uma vez.
- Teste de integração: criatura de Brasa queima o espinheiro, que abre e persiste após recarregar a região; nenhum
  estímulo é emitido.
- Mesma luta IA×IA com a mesma semente, com terreno na arena, produz o mesmo resultado (TR-combate-006).

## Related
- ADR-0002, ADR-0003, ADR-0005, ADR-0007 (dependências); ADR-0010, ADR-0013, ADR-0014, ADR-0015 (consumidores)
- `design/gdd/poderes-assinatura.md`, `design/gdd/travessia-e-bloqueios.md`, `design/gdd/arenas-e-locais-vivos.md`,
  `design/gdd/provocacao-e-estimulos.md`
- `docs/architecture/architecture.md` (D15, API Boundaries)
