# ADR-0003: Modelo de dados das cartas (espécie × `ScanDados`, `PoderDados`, `NpcDados`, `PassivaDados`, `Ajustes*`)

## Status
Accepted (emendado em 2026-12-20 — ver "Emenda de 2026-12-20: chaves por elemento")

## Emenda de 2026-12-20: chaves por elemento

`travessia-e-bloqueios.md` foi reescrito (4 chaves por elemento, sem efeitos de movimento). No modelo de dados:

- `PoderDados.efeito_movimento` **sai**; `efeito_terreno` deixa de ser escolhido por habilidade: é derivado do
  elemento principal da espécie de origem (`origem`); `alcance_terreno` e `raio_terreno` continuam por habilidade
  (usados quando a criatura aplica o efeito no mundo ou na arena).
- A coleção troca `ecos_equipados` (até 3 habilidades) por **`chaves: Array[StringName]`** (elementos aprendidos,
  0–4), escrita ao concluir um scan. Save antigo: os ecos são descartados e as chaves são recalculadas a partir dos
  elementos das espécies das cartas da coleção.
- Habilidades da Rede (`origem = &"rede"`) não ensinam chave.

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), com autorização prévia do usuário para decidir sem perguntar (decisões D5 e D6 de
`docs/architecture/architecture.md`; padrão provisório dos nomes de gatilho em Open Questions, D16). Revisão do
Technical Director: TD gate skipped (review mode lean).

## Summary
O GDD de Dados de cartas separa a espécie (valores de base) da carta escaneada (o momento capturado), troca
`AtaqueDados` por `PoderDados`, cria `NpcDados` e exige que as 15 passivas e os valores de ajuste sejam dados, não
código. Decidiu-se um modelo de Resources tipados em que o catálogo `.tres` é imutável e indexado por `id` (nome do
arquivo), a `ScanDados` é criada em jogo e referencia a espécie só pelo `id`, as passivas viram `PassivaDados`
(gatilho + lista de `EfeitoPassiva`) interpretadas pelo componente `Passivas`, e os números de ajuste saem de `Regras`
para Resources `Ajustes*`.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | MEDIUM (`duplicate_deep()` do 4.5; override com retorno tipado do 4.7) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md` (4.5 `duplicate_deep()`, 4.7 override tipado), `deprecated-apis.md` (`duplicate()` → `duplicate_deep()` em Resources aninhados), `current-best-practices.md` (Resources) |
| **Post-Cutoff APIs Used** | `Resource.duplicate_deep()` (4.5). Dicionários tipados (`Dictionary[String, int]`, 4.4) já usados pelo protótipo |
| **Verification Required** | (1) `duplicate_deep()` de uma `NpcDados` com `ScanDados` e Arrays aninhados produz cópia independente (teste gdUnit4). (2) Um `.tres` com `Dictionary[StringName, EstadoRegiao]` e `Array[EfeitoPassiva]` abre e salva no editor 4.7.2 sem perder tipos. (3) Overrides de `EfeitoPassiva` com retorno tipado têm `return` explícito (o parser do 4.7 recusa o contrário) |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001 |
| **Enables** | ADR-0002 (tipos do `EstadoJogo`), ADR-0005 (ajustes de RNG), ADR-0009 (`PoderDados`), ADR-0010 (temperamentos em dados), ADR-0011 (Atributos lê `ScanDados` e `AjustesCombate`), ADR-0014 (Scan cria `ScanDados`), ADR-0018 (save) |
| **Blocks** | Stories `ScanDados`, `PoderDados`, `NpcDados` do Marco A; passivas como dados (Marco C) |
| **Ordering Note** | `PoderDados` e `ScanDados` entram no Marco A; `PassivaDados` pode esperar o Marco C, mas o formato fica fixado aqui |

## Context

### Problem Statement
O protótipo usa `MonstroDados` direto na luta, `AtaqueDados` para cartas de golpe, um enum de string para a passiva
(com a lógica das 15 passivas codificada em `passivas.gd`), e constantes de ajuste em `Regras` (`DECK_MIN = 6`,
`DECK_MAX = 10`, `ORCAMENTO_DECK = 20`). O GDD (`dados-de-cartas.md`, revisado por R4, R7, R8, R9, A3) exige: a carta
que o jogador possui é uma `ScanDados` com atributos capturados, estado e traços; o golpe é um `PoderDados` com usos
de combate, terreno e movimento; o oponente é um `NpcDados` com pasta fixa; as passivas existem como dados; o deck é
de 3–8. Como quase todo sistema lê esses tipos, o formato precisa ser fixado antes do código.

### Constraints
- Catálogo em `.tres` editado no Inspector; `id` = nome do arquivo (já é assim em `MonstroDados.id`).
- Nada do catálogo é alterado em tempo de jogo; `ScanDados` é a única exceção prevista (criada em jogo).
- O save do VS (ADR-0018) não pode carregar `.tres` com script vindo de `user://`: o que é salvo precisa ser
  representável como dados simples + `id`s.
- Gameplay values data-driven (coding standards); nenhum número de ajuste fixo no código.
- O `id` do arquivo é a identidade: renomear um `.tres` muda o `id`.

### Requirements
- Separação espécie × carta escaneada, com várias `ScanDados` da mesma espécie na coleção.
- Espécie com 1–2 assinaturas e 1–2 períodos/climas favoritos, verificável por teste.
- Passivas e seus gatilhos como dados; o componente `Passivas` vira intérprete.
- Validação de deck (3–8, orçamento 20, sem cópia, sem assinatura da própria espécie, R4) a partir de dados.
- `LocalDados` não pode forçar o carregamento de todas as arenas ao abrir o catálogo (a ADR-0004 carrega a arena em
  thread).

## Decision

### 1. Catálogo imutável, indexado por `id`
`Dados` lê `dados/catalogo.tres` (`Catalogo`, lista manual ordenada por tipo) e monta índices `id → Resource`. Os
Resources do catálogo são **somente leitura por contrato**: nenhum sistema altera um campo deles; quem precisa de um
valor derivado cria uma cópia (`duplicate_deep()`) ou um Resource novo. Pastas: `dados/monstros/`, `dados/poderes/`
(substitui `dados/ataques/`), `dados/npcs/`, `dados/passivas/`, `dados/locais/`, `dados/equipamentos/`,
`dados/faccoes/`, `dados/ajustes/`.

### 2. Tipos
| Tipo | Papel | Campos principais (resumo; o GDD tem a lista completa) |
|---|---|---|
| `MonstroDados` (espécie) | valores de base, imutável | o que já existe + `poderes_assinatura: Array[PoderDados]` (1–2), `periodos_favoritos: Array[StringName]` (1–2), `climas_favoritos: Array[StringName]` (1–2), `passiva: PassivaDados` (substitui o enum de string), `temperamento: StringName` (IA de criatura) |
| `ScanDados` (carta possuída) | o momento capturado; criada em jogo | `especie_id: StringName`, `estado: StringName` (`&"ferida"`, `&"normal"`, `&"auge"`), `agilidade`, `forca`, `mente`, `animo`, `energia` (int, capturados), `tracos: Array[StringName]` (período, clima, local; `&"calejada"` se ferida), `data_scan: int`, `nova: bool` |
| `PoderDados` (substitui `AtaqueDados`) | golpe/poder, imutável | `nome`, `origem` (`id` da espécie ou `&"rede"`), `custo` (0–5), `arquetipo`, `dano_base`, `bonus_elemento`, `velocidade`, `tamanho`, `condicao: CondicaoDados`, `recarga_base` (s), `efeito_terreno: EfeitoTerreno` (ou null), `alcance_terreno`, `raio_terreno`, `efeito_movimento: StringName` (`&"nenhum"` por padrão) |
| `NpcDados` | oponente da Rede, imutável | `nome`, `aparencia`, `nivel` (`&"novato"`, `&"duelista"`, `&"mestre"`), `estilo`, `posicao_escada`, `monstro: ScanDados` (autorada em `.tres`, no estado do nível, R9), `equipamento: EquipamentoDados`, `deck: Array[PoderDados]`, `local: LocalDados` (null → Central da Rede, R7) |
| `PassivaDados` | uma das 15 passivas | `nome`, `descricao`, `gatilho: Gatilho` (enum), `efeitos: Array[EfeitoPassiva]`, `parametros` específicos dentro de cada efeito |
| `EfeitoPassiva` | um efeito atômico | `tipo: StringName` (`&"dano_extra"`, `&"escudo"`, `&"recarga"`, `&"empurrao"`, `&"mao"`...), `valor: float`, `duracao: float`, `condicao: StringName`; o intérprete despacha por `tipo` |
| `LocalDados` | o que já existe + traços | `cena_arena` passa a ser **caminho** (`@export_file("*.tscn") var cena_arena: String`), não `PackedScene`; `tracos: Array[StringName]` (pode ser vazio, R14) |
| `Ajustes*` | valores de ajuste, um `.tres` por domínio | `AjustesCombate`, `AjustesMao` (deck 3/8, orçamento 20), `AjustesScan`, `AjustesTempo`, `AjustesCriatura` (inclui os números da IA, ADR-0010), `AjustesFluxo` (fades, caminhos de cena), `AjustesEntrada` (ADR-0006), `AjustesPoderes` (ADR-0009) |

`PassivaDados.Gatilho` usa os nomes atuais de `passivas.gd` (D16): `AO_ESQUIVAR`, `AO_USAR_CARTA`, `AO_SALTAR`,
`AO_ACERTAR`, `AO_RECEBER_DANO`, `AO_SER_EMPURRADO`, `AO_CURAR`, demais existentes, e `AO_CONCLUIR_CANTICO` declarado
e sem efeito até o VS.

### 3. Por que a `ScanDados` guarda `especie_id` e não `MonstroDados`
A `ScanDados` referencia a espécie pelo `id`, resolvida por `Dados.monstro(especie_id)`. Assim ela é serializável
como dados puros no save do VS (sem embutir o Resource do catálogo), e a regra "espécie removida do catálogo → carta
indisponível, sem quebrar" (Edge Case do GDD) é só um `null` checado pela Pasta. A exceção é a `ScanDados` autorada
dentro de um `NpcDados` (catálogo), que segue a mesma forma.

### 4. `Regras` fica só com invariantes
`Regras` mantém nomes de atributos, nomes e cores de elementos e enums. Todo número que um designer possa querer
ajustar (limites de deck, fatores 0,7/1,0/1,1, tetos, recargas) sai para um `Ajustes*`, acessado por
`Dados.ajustes(&"combate")` etc. Funções puras recebem o `Ajustes*` por parâmetro.

### 5. Validação de conteúdo é teste
Um teste gdUnit4 percorre o catálogo e falha se: espécie sem 1–2 assinaturas ou sem 1–2 períodos/climas favoritos;
`NpcDados` sem monstro ou com deck inválido; `PassivaDados` sem efeito (exceto `AO_CONCLUIR_CANTICO`); `id`
duplicado; `LocalDados.cena_arena` apontando para arquivo inexistente.

### Architecture Diagram
```
 dados/catalogo.tres (Catalogo) ──► Dados (autoload): índices id → Resource   [somente leitura]
   ├── monstros/*.tres  MonstroDados ──► poderes_assinatura: PoderDados[1..2]
   │                                  └► passiva: PassivaDados ──► efeitos: EfeitoPassiva[]
   ├── poderes/*.tres   PoderDados ──► condicao: CondicaoDados, efeito_terreno: EfeitoTerreno
   ├── npcs/*.tres      NpcDados ──► monstro: ScanDados (autorada), deck: PoderDados[], local: LocalDados
   ├── locais/*.tres    LocalDados ──► cena_arena: "res://cenas/arenas/x.tscn" (caminho, carregado pelo Fluxo)
   └── ajustes/*.tres   AjustesCombate | AjustesMao | AjustesScan | AjustesTempo | AjustesCriatura | AjustesFluxo | AjustesEntrada | AjustesPoderes

 em jogo:
 Scan ──cria──► ScanDados{especie_id, estado, atributos capturados, tracos} ──► Jogo.estado.colecao
 Pasta ──► ConfigLutador{monstro: ScanDados, equipamento, deck: PoderDados[]} ──► ConfigPartida ──► Batalha
 Lutador ──► Atributos.derivados(scan, ajustes) ;  Passivas (intérprete) ──► PassivaDados.efeitos
```

### Key Interfaces
```gdscript
# Dados (autoload) — somente leitura
func monstro(id: StringName) -> MonstroDados          # null se não existir
func poder(id: StringName) -> PoderDados
func npc(id: StringName) -> NpcDados
func passiva(id: StringName) -> PassivaDados
func local(id: StringName) -> LocalDados
func ajustes(tipo: StringName) -> Resource             # &"combate" -> AjustesCombate, &"mao" -> AjustesMao...
func npcs_em_ordem() -> Array[NpcDados]                # escada de 3 (R9)

# scripts/recursos/scan_dados.gd
class_name ScanDados
extends Resource
@export var especie_id: StringName
@export var estado: StringName = &"normal"             # &"ferida" | &"normal" | &"auge"
@export var agilidade := 0
@export var forca := 0
@export var mente := 0
@export var animo := 0
@export var energia := 0
@export var tracos: Array[StringName] = []
@export var data_scan := 0
@export var nova := true
func atributo(chave: String) -> float                  # mesma assinatura de MonstroDados.atributo()

# scripts/recursos/passiva_dados.gd
class_name PassivaDados
extends Resource
enum Gatilho { AO_ESQUIVAR, AO_USAR_CARTA, AO_SALTAR, AO_ACERTAR, AO_RECEBER_DANO, AO_SER_EMPURRADO, AO_CURAR,
	AO_CONCLUIR_CANTICO }   # + os demais gatilhos já usados em passivas.gd, com os mesmos nomes
@export var nome := ""
@export_multiline var descricao := ""
@export var gatilho: Gatilho
@export var efeitos: Array[EfeitoPassiva] = []

# Componente Passivas (intérprete)
func disparar(gatilho: PassivaDados.Gatilho, contexto: ContextoPassiva) -> void
```

### Implementation Guidelines
- Todo dado de carta **must** ser um Resource tipado em `.tres`, com `id` igual ao nome do arquivo.
- Código **must never** alterar um Resource devolvido por `Dados`; valores derivados **must** ser cópias
  (`duplicate_deep()`) ou Resources novos.
- `ScanDados` **must** referenciar a espécie por `especie_id`; código que a usa **must** tratar
  `Dados.monstro(especie_id) == null` como "carta indisponível".
- O lutador **must** ler atributos da `ScanDados`, nunca da `MonstroDados` (`ConfigLutador.monstro: ScanDados`).
- Cartas de golpe **must** ser `PoderDados`; `AtaqueDados` **must** deixar de existir ao fim da migração.
- Passivas **must** ser `PassivaDados`; o componente `Passivas` **must never** ter um `match` por nome de passiva.
- Números de ajuste **must** vir de um `Ajustes*`; `Regras` **must** conter só invariantes (nomes, enums, cores).
- `LocalDados.cena_arena` **must** ser caminho (`String`), não `PackedScene`, para não carregar todas as arenas junto
  com o catálogo.
- Todo novo campo de catálogo com regra de faixa **must** entrar no teste de validação de conteúdo.
- Overrides de método com retorno tipado em `EfeitoPassiva` e afins **must** ter `return` explícito (4.7).

## Alternatives Considered

### Alternative 1: `ScanDados` estende `MonstroDados` (herança)
- **Description**: a carta escaneada é uma subclasse da espécie, com os atributos sobrescritos.
- **Pros**: o código de luta atual funciona sem mudar o tipo.
- **Cons**: cada scan carregaria cópia de cena, cores, poderes e passiva; o save teria de serializar a espécie
  inteira; mudança no catálogo não chegaria às cartas já escaneadas.
- **Rejection Reason**: mistura identidade (espécie) com instância (momento); composição por `id` é mais simples e
  serializável.

### Alternative 2: Passivas continuam em código (`passivas.gd` com `match`)
- **Description**: manter as 15 passivas como ramos de código e só mover os números para dados.
- **Pros**: nenhum intérprete a escrever; comportamento atual preservado.
- **Cons**: TR-dados-006 exige as passivas como dados; cada passiva nova exige código; o designer não ajusta pelo
  Inspector.
- **Rejection Reason**: contraria o gate do GDD e o princípio "a regra é separada do nó".

### Alternative 3: Valores de ajuste em JSON/CSV
- **Description**: tabelas externas lidas na inicialização.
- **Pros**: fácil de editar em planilha; diffs legíveis.
- **Cons**: perde a tipagem e o Inspector; precisa de parser e validação próprios.
- **Rejection Reason**: Resources `.tres` já dão tipagem, edição no editor e diff legível em texto.

## Consequences

### Positive
- Um formato só para todo o conteúdo, editável no Inspector e validado por teste.
- `ScanDados` pequena e serializável; o save do VS fica simples.
- Passivas e ajustes balanceáveis sem tocar em código; `--simular` mede o efeito.

### Negative
- Migração grande: 24 `AtaqueDados` viram `PoderDados`, 15 espécies ganham assinaturas e afinidades, 15 passivas
  viram `.tres`.
- O intérprete de passivas precisa cobrir todos os tipos de efeito atuais; uma passiva que não caiba no modelo exige
  um `tipo` novo de `EfeitoPassiva`.
- Renomear um `.tres` muda o `id` e quebra `ScanDados` já existentes (pesa a partir do save do VS).

## Risks
- **Uma passiva não cabe em gatilho + efeitos** (ex.: lógica com estado). *Mitigação*: `EfeitoPassiva` pode ter
  subclasse com lógica pontual, desde que o despacho continue por dados; registrar a exceção.
- **Mutação acidental do catálogo**. *Mitigação*: teste que serializa o catálogo antes e depois de uma luta
  simulada e compara.
- **`id` renomeado** depois do save existir. *Mitigação*: a ADR-0018 prevê uma tabela de aliases de `id`; até lá,
  não renomear `.tres` de espécie.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| dados-de-cartas.md | TR-dados-001: toda carta é Resource tipado `.tres`; `id` = nome do arquivo; catálogo manual ordenado | Decisão §1; `Dados` indexa por `id` |
| dados-de-cartas.md | TR-dados-002: separação espécie (`MonstroDados`) × carta escaneada (`ScanDados`), serializável | `ScanDados` com `especie_id` e campos simples (§2, §3) |
| dados-de-cartas.md | TR-dados-003: `PoderDados` substitui `AtaqueDados` (usos de combate, terreno, movimento, `recarga_base`) | Tipo `PoderDados` com os campos novos; `dados/poderes/` |
| dados-de-cartas.md | TR-dados-004: `NpcDados` com pasta fixa, 1 Local e nível; escada de 3 | Tipo `NpcDados`; `Dados.npcs_em_ordem()`; Local null → Central da Rede |
| dados-de-cartas.md | TR-dados-005: espécie com 1–2 períodos e 1–2 climas favoritos, verificável em teste | Campos de afinidade e teste de validação de conteúdo (§5) |
| dados-de-cartas.md | TR-dados-006: as 15 passivas existem como dados | `PassivaDados` + `EfeitoPassiva`; `Passivas` vira intérprete |
| dados-de-cartas.md / pasta.md | TR-dados-007: deck 3–8, orçamento 20, sem cópia, sem assinatura da própria espécie (R4) | Limites em `AjustesMao`; `PoderDados.origem` permite detectar a assinatura da própria espécie |
| cartas-e-mao.md | TR-mao-004: passivas alteram recarga e mão via `PassivaDados` | Efeitos `&"recarga"` e `&"mao"` de `EfeitoPassiva` |
| poderes-assinatura.md | TR-poderes-001: 1–2 assinaturas por espécie, recarga 6–12 s | `MonstroDados.poderes_assinatura` e `PoderDados.recarga_base` (faixa no teste de conteúdo) |
| ia-de-criatura.md | TR-iacriatura-002: temperamentos em dados | `MonstroDados.temperamento` + parâmetros em `AjustesCriatura` |

## Performance Implications
- **CPU**: o intérprete de passivas despacha alguns efeitos por evento de luta; desprezível perto da física.
- **Memory**: o catálogo inteiro (15 espécies, ~30 poderes, 3 NPCs, 7 locais, 15 passivas) fica residente, poucas
  centenas de KB. Trocar `cena_arena` por caminho **evita** manter as 7 arenas na memória.
- **Load Time**: o catálogo carrega no `_ready()` de `Dados` sem as arenas; as cenas de modelo dos monstros
  (`MonstroDados.cena`) continuam carregadas junto, aceitável no MVP; medir no `/perf-profile`.
- **Network**: não se aplica.

## Migration Plan
1. **Marco A**: criar `ScanDados`; mudar `ConfigLutador.monstro` para `ScanDados` (o loadout atual gera uma
   `ScanDados` "normal" a partir da espécie até o Scan existir); criar `PoderDados` e converter os 24 `AtaqueDados`
   (script de ferramenta em `ferramentas/`, uma vez); criar `NpcDados` para o Novato; `AjustesMao` com deck 3/8/20.
2. **Marco A**: `LocalDados.cena_arena` → caminho; ajustar quem instancia a arena.
3. **Marco B**: afinidades e `temperamento` nas 15 espécies; teste de validação de conteúdo.
4. **Marco C**: `PassivaDados` para as 15 passivas; `Passivas` vira intérprete; remover o enum de string de
   `MonstroDados`; NPCs Duelista e Mestre.
5. Mover números de `Regras` para `Ajustes*` à medida que cada sistema é refatorado.

## Validation Criteria
- Teste de validação de conteúdo passa sobre o catálogo inteiro.
- Grep: nenhuma referência a `AtaqueDados` ao fim do Marco A; nenhum `match` por nome de passiva ao fim do Marco C.
- Teste: duas `ScanDados` da mesma espécie com estados diferentes convivem e levam atributos próprios para a luta
  (critério 8 do GDD).
- `--simular=20` com passivas como dados dá taxa de vitória por monstro dentro de ±5 pontos da versão em código
  (regressão de balanceamento).

## Related
- ADR-0001 (depende), ADR-0002 (par: `EstadoJogo` guarda estes tipos).
- ADR-0004 (usa `LocalDados.cena_arena` como caminho e `AjustesFluxo`).
- ADR-0009, ADR-0010, ADR-0011, ADR-0014, ADR-0018 (previstas).
- `docs/architecture/architecture.md` — D5, D6, D16; Module Ownership (Foundation).
- `design/gdd/dados-de-cartas.md`, `design/gdd/cartas-e-mao.md`, `design/gdd/poderes-assinatura.md`,
  `design/gdd/ia-de-criatura.md`, `design/gdd/pasta.md`.
