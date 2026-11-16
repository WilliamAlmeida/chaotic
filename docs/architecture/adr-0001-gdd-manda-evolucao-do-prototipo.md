# ADR-0001: O GDD manda; o protótipo evolui aos poucos em `prototipo/`

## Status
Accepted

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), com autorização prévia do usuário para decidir sem perguntar (decisão D1 e D13 de
`docs/architecture/architecture.md`). Revisão do Technical Director: TD gate skipped (review mode lean).

## Summary
O protótipo jogável em `prototipo/` foi escrito antes dos 21 GDDs do MVP e diverge deles em vários pontos (tipo da
carta de golpe, tamanho do deck, Local, oponente, passivas, aleatoriedade). Decidiu-se que o GDD é a fonte da
verdade, que o código de produção continua dentro de `prototipo/` e evolui por refatoração incremental, um sistema por
vez e sem reescrita, com código novo em `scripts/nucleo/`, `scripts/mundo/` e `scripts/luta/`.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Core |
| **Layer** | Foundation |
| **Knowledge Risk** | LOW (decisão de organização; não depende de API nova) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md` (override com retorno tipado no 4.7, que afeta o código antigo ao ser refatorado) |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | Ao mover um script de pasta, abrir o projeto no editor 4.7.2 e conferir que as cenas que o referenciam por UID continuam carregando (sem "dependência quebrada"). Rodar `--autoteste` depois de cada refatoração de luta |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None |
| **Enables** | ADR-0002, ADR-0003, ADR-0004 e todas as ADRs seguintes (definem *como* o protótipo muda; esta define *que* ele muda e onde) |
| **Blocks** | Toda story de código do Marco A (laço mínimo) |
| **Ordering Note** | É a primeira ADR: as demais assumem `prototipo/` como code root e o GDD como referência quando o código diverge |

## Context

### Problem Statement
Existe um protótipo com luta jogável (Godot 4.7, GDScript, GL Compatibility) em `prototipo/`, e existem 21 GDDs do
MVP, revisados em conjunto (R1–R15, A1–A8), que redefinem parte do que o protótipo faz. Sem uma regra explícita, cada
story teria de decidir de novo se segue o código ou o documento, e o projeto correria dois riscos opostos: remendar o
protótipo até ele contradizer o design, ou jogá-lo fora e perder a luta que já funciona. A decisão precisa existir
antes de qualquer código de produção.

### Constraints
- Projeto hobby de uma pessoa só: não há orçamento para uma reescrita paralela.
- O `project.godot` já está em `prototipo/`; o Godot só enxerga o que está sob `res://`, então código e testes
  precisam ficar dentro dessa pasta.
- Os arquivos `*.uid` e `*.import` são versionados (regra do projeto); mover um script sem o `.uid` quebra
  referências.
- Código, nós, arquivos e comentários em português.
- Godot 4.7: um override com retorno tipado herda o tipo e exige `return` explícito; código antigo pode quebrar
  ao ser tocado.

### Requirements
- O código final precisa cumprir os GDDs (as divergências conhecidas viram trabalho rastreável, não exceções).
- A luta precisa continuar jogável e o `--autoteste`/`--simular` precisam continuar rodando durante toda a
  transição.
- A organização de pastas precisa separar as famílias Exploração e Rede (System Layer Map).

## Decision

1. **O GDD manda.** Quando o código do protótipo e um GDD divergem, vale o GDD. O código existente é ponto de partida
   e referência de implementação, não especificação. Se o GDD estiver errado, corrige-se o GDD primeiro (pelo fluxo de
   design) e só depois o código.
2. **Evolução, não reescrita.** O código de produção continua em `prototipo/` (code root). Cada divergência vira uma
   **story de refatoração** com critério de aceite tirado do GDD. Refatora-se um sistema por vez, mantendo o jogo
   rodando entre uma story e outra.
3. **Pastas (D13).** Código novo entra em:
   - `scripts/nucleo/` — regras puras e tipos compartilhados (Atributos, Pasta, Combate puro, `EstadoJogo`);
   - `scripts/mundo/` — família Exploração (Explorador, Criatura, Percepção, Scan, Travessia, Região);
   - `scripts/luta/` — família Rede (Lutador, Batalha, Mão, Arena, IA de duelista).
   Os Resources de dados continuam em `scripts/recursos/` e os `.tres` em `dados/<tipo>/`. As autoloads ficam em
   `scripts/` (onde `dados.gd` já está). Um arquivo **existente** só muda de pasta quando uma story já mexe nele, e o
   `.uid` vai junto no mesmo commit.
4. **Testes** ficam em `prototipo/tests/unit/<sistema>/` e `prototipo/tests/integration/<sistema>/` (gdUnit4,
   ADR-0017), porque o Godot só carrega o que está sob `res://`.
5. **Recursos do protótipo fora do MVP** (Cântico, adiado para o VS pela A4) não são apagados: ficam no código,
   inalcançáveis no MVP (`ConfigLutador.cantico = null`), até a story do VS.

### Architecture Diagram
```
 GDD (design/gdd/*.md) ──manda──► story de refatoração ──► código em prototipo/
        ▲                                                     │
        └──── divergência encontrada? corrige-se o GDD ◄──────┘ (só se o GDD estiver errado)

 prototipo/
 ├── project.godot, main.tscn
 ├── scripts/
 │   ├── dados.gd (autoload)  entrada.gd  jogo.gd  fluxo.gd   (ADR-0002)
 │   ├── recursos/            Resources de dados (ADR-0003)
 │   ├── nucleo/              regras puras, EstadoJogo, Pasta
 │   ├── mundo/               família Exploração
 │   ├── luta/                família Rede
 │   └── (legado: batalha.gd, lutador.gd, componentes/, estados/, ui/...) → migram quando tocados
 ├── dados/<tipo>/*.tres
 └── tests/unit/<sistema>/ · tests/integration/<sistema>/
```

### Key Interfaces
Esta ADR não cria API. Cria um contrato de processo:
- Toda story de refatoração cita o GDD e a seção que a motivam (ex.: `dados-de-cartas.md §3.1`).
- A tabela "Divergências conhecidas entre protótipo e GDD" em `architecture.md` é a lista de partida dessas stories.

### Implementation Guidelines
- O código **must** seguir o GDD quando houver divergência; uma story **must never** "preservar o comportamento
  antigo" contra o GDD sem uma mudança aprovada no GDD.
- Código novo **must** ir para `scripts/nucleo/`, `scripts/mundo/` ou `scripts/luta/` conforme a família.
- Um arquivo existente **must** ser movido só dentro de uma story que já o altera, e **must** levar o `.uid` junto
  (de preferência pelo FileSystem do editor; por `git mv` do `.gd` e do `.gd.uid` quando fora dele).
- A família Exploração (`scripts/mundo/`) **must never** importar nada de `scripts/luta/`, e o contrário também. A
  ponte entre as duas é só por dados (`ScanDados`, `ConfigPartida`).
- Toda story que mexe na luta **must** terminar com `--autoteste` rodando sem erro.
- Ao tocar um override com retorno tipado, o código **must** ter `return` explícito em todos os caminhos (4.7).
- Testes **must** ficar em `prototipo/tests/`, nunca na raiz do repositório.

## Alternatives Considered

### Alternative 1: Reescrever do zero num projeto novo, usando o protótipo só como referência
- **Description**: criar um `src/` ou um novo `project.godot` limpo e reimplementar sistema por sistema.
- **Pros**: arquitetura limpa desde o primeiro arquivo; nenhuma dívida herdada.
- **Cons**: semanas sem nada jogável; duplica trabalho que já funciona (luta, câmera, máquina de estados,
  modelos); alto risco de abandono num projeto de uma pessoa.
- **Rejection Reason**: o custo e o risco não cabem num projeto hobby; a luta já jogável é o maior ativo do projeto.

### Alternative 2: O código manda; os GDDs se ajustam ao protótipo
- **Description**: tratar o protótipo como verdade e reescrever os GDDs para descrevê-lo.
- **Pros**: nenhuma refatoração imediata.
- **Cons**: desfaz a revisão cruzada (R1–R15, A1–A8), que corrigiu justamente o que o protótipo faz diferente
  (deck 3–8, Local sorteado, `ScanDados`, passivas como dados); o pilar "Momento Capturado" não existe no protótipo.
- **Rejection Reason**: o protótipo não tem a metade de exploração; segui-lo seria abrir mão do conceito.

### Alternative 3: Reorganizar todas as pastas de uma vez
- **Description**: um commit único movendo todo o código legado para `nucleo/`, `mundo/` e `luta/`.
- **Pros**: estrutura uniforme imediatamente.
- **Cons**: um diff gigante sem ganho funcional, risco de quebrar UIDs e cenas em massa.
- **Rejection Reason**: mover junto com a mudança real mantém cada commit verificável.

## Consequences

### Positive
- O jogo continua rodando durante toda a produção; cada passo é pequeno e testável.
- Cada divergência tem dono (uma story) e critério de aceite (o GDD).
- As famílias Exploração e Rede ficam separadas fisicamente, o que torna a regra de dependência visível.

### Negative
- Por um tempo convivem código legado (na raiz de `scripts/`) e código novo (nas subpastas).
- Código antigo carrega decisões que outras ADRs proíbem (ex.: `randf()` global, `AtaqueDados`) até ser
  refatorado; isso é dívida aceita e listada.

## Risks
- **Refatoração que nunca termina** (legado eterno). *Mitigação*: a tabela de divergências vira stories
  explícitas nos Marcos A–C; o `/architecture-review` confere quantas sobram.
- **Quebra de UID ao mover arquivos**. *Mitigação*: mover só pelo editor ou com o `.uid` junto; abrir o projeto e
  rodar `--autoteste` antes de fechar a story.
- **GDD errado obedecido cegamente** (os GDDs não passaram por `/design-review` individual). *Mitigação*: a regra 1
  manda corrigir o GDD primeiro quando o erro for de design, não contorná-lo no código.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| dados-de-cartas.md | TR-dados-003: `PoderDados` substitui `AtaqueDados` | Torna a conversão obrigatória (vale o GDD) e a coloca como story de refatoração; o formato fica na ADR-0003 |
| dados-de-cartas.md / pasta.md | TR-dados-007: deck de 3–8 cartas, orçamento 20 (o protótipo usa 6–10) | Classifica a regra do protótipo como divergência a corrigir; os limites vão para dados (ADR-0003) |
| cartas-e-mao.md | TR-mao-002: monte, descarte e mão reiniciados a cada round e no round refeito (R1) | O comportamento do GDD prevalece sobre o do `mao_cartas.gd` atual; a correção vira story |

## Performance Implications
- **CPU**: nenhum impacto direto.
- **Memory**: nenhum impacto direto.
- **Load Time**: nenhum impacto direto.
- **Network**: não se aplica (single-player).

## Migration Plan
1. Criar as pastas `scripts/nucleo/`, `scripts/mundo/`, `scripts/luta/` e `tests/` na primeira story que precisar
   delas (não criar pastas vazias antes).
2. Converter a tabela "Divergências conhecidas" de `architecture.md` em stories, na ordem dos Marcos (D17):
   `PoderDados` e `ScanDados` (Marco A), deck 3–8 e `NpcDados` (Marco A), RNG injetado (Marco A/B), passivas como
   dados (Marco C), Pausa no Esc (Marco A, com a ADR-0004).
3. Cada arquivo legado migra de pasta quando a sua story o tocar.

## Validation Criteria
- Ao fim do Marco C, a tabela de divergências está vazia (ou cada linha restante tem story aberta e justificativa).
- Nenhum arquivo de `scripts/mundo/` referencia uma classe de `scripts/luta/` e vice-versa (checável por Grep).
- `--autoteste` roda sem erro ao fim de cada story de luta.
- Nenhuma reescrita paralela foi aberta (`prototipo/` continua sendo o único `project.godot`).

## Related
- `docs/architecture/architecture.md` — D1, D13, D17; tabela "Divergências conhecidas entre protótipo e GDD".
- ADR-0002, ADR-0003, ADR-0004 — dependem desta.
- ADR-0017 (prevista) — testes em `prototipo/tests/`.
- `design/gdd/dados-de-cartas.md`, `design/gdd/cartas-e-mao.md`, `design/gdd/pasta.md`.
