# Story 001: Tipos de dados (ScanDados, PoderDados, NpcDados, Ajustes*) e API do Dados

> **Epic**: Dados de cartas
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/dados-de-cartas.md`
**Requirement**: `TR-dados-001`, `TR-dados-002`, `TR-dados-003`, `TR-dados-004`, `TR-dados-005`
*(provisórios; ver `architecture.md` Technical Requirements Baseline)*

**ADR Governing Implementation**: ADR-0003 (modelo de dados das cartas); também ADR-0001, ADR-0002
**ADR Decision Summary**: catálogo imutável indexado por `id`; a carta escaneada (`ScanDados`) referencia a espécie por
`especie_id`; `PoderDados` substitui `AtaqueDados`; valores de ajuste saem de `Regras` para Resources `Ajustes*`.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: MEDIUM (`duplicate_deep()` do 4.5; override com retorno tipado do 4.7)
**Engine Notes**: `Resource.duplicate_deep()` (4.5) para cópias independentes; um `.tres` com `Array[...]` e
`Dictionary[StringName, ...]` tipados precisa abrir e salvar no editor 4.7.2 sem perder tipos; todo override tipado de
`EfeitoPassiva` e afins tem `return` explícito.

**Control Manifest Rules (this layer)**:
- Required: todo dado de carta é Resource tipado `.tres` com `id` = nome do arquivo; `ScanDados` usa `especie_id`;
  números de ajuste vêm de `Ajustes*`; `LocalDados.cena_arena` é caminho (`String`); campo novo com faixa entra no teste
  de validação de conteúdo
- Forbidden: alterar Resource devolvido por `Dados`; `ScanDados` estender `MonstroDados`; ajustes em JSON/CSV
- Guardrail: catálogo residente de poucas centenas de KB; `duplicate_deep()` fora do caminho do quadro

---

## Acceptance Criteria

*De `dados-de-cartas.md` §8 (AC 1, 2, 7, 8, 10) e da ADR-0003:*

- [x] Toda carta listada em `dados/catalogo.tres` é encontrada por `id` em `Dados` (`monstro`, `poder`, `npc`, `local`,
  `ajustes`, `npcs_em_ordem`); uma carta criada em `dados/<tipo>/` e fora do catálogo não aparece
- [x] `ScanDados` (`especie_id`, `estado`, `agilidade`, `forca`, `mente`, `animo`, `energia`, `tracos`, `data_scan`,
  `nova`) guarda atributos de 0 a 100; `Dados.monstro(especie_id) == null` é tratado como "carta indisponível" sem
  quebrar; duas `ScanDados` da mesma espécie e estados diferentes convivem; `duplicate_deep()` de uma `ScanDados` e de
  uma `NpcDados` com `ScanDados` aninhada dá cópia independente (alterar a cópia não altera o original)
- [x] `PoderDados` substitui `AtaqueDados`: os `.tres` de `dados/ataques/` migram para `dados/poderes/`, as referências
  (loadout, luta, catálogo) apontam para `PoderDados` e `AtaqueDados` deixa de existir; `--autoteste` roda sem erro
- [x] `AjustesCombate`, `AjustesMao`, `AjustesScan`, `AjustesFluxo`, `AjustesEntrada`, `AjustesPoderes` e
  `AjustesCriatura` existem como Resources com valores padrão (os valores de cada um entram na story de conteúdo);
  `Dados.ajustes(&"combate")` etc. os devolve
- [x] Um teste de **validação de conteúdo** percorre o catálogo e falha para: `id` duplicado ou diferente do nome do
  arquivo; espécie sem 1–2 assinaturas, sem 1–2 períodos favoritos ou sem 1–2 climas favoritos (R8); `NpcDados` sem
  monstro; `LocalDados.cena_arena` apontando para arquivo inexistente. Espécies ainda sem os campos preenchidos entram
  numa lista nomeada `ESPECIES_PENDENTES` dentro do teste, que só pode encolher

---

## Implementation Notes

*Derivadas das Implementation Guidelines da ADR-0003:*

- Resources novos em `scripts/recursos/`: `scan_dados.gd`, `poder_dados.gd`, `npc_dados.gd`, `ajustes_*.gd`.
  `ScanDados.atributo(chave)` mantém a assinatura de `MonstroDados.atributo()`.
- `MonstroDados` ganha `poderes_assinatura: Array[PoderDados]`, `periodos_favoritos`, `climas_favoritos`,
  `temperamento`. O campo `passiva` continua como está no Marco A: `PassivaDados` fica para o Marco C.
- `LocalDados.cena_arena` vira `@export_file("*.tscn") var cena_arena: String` (D18); quem carrega a arena passa a usar
  `ResourceLoader`.
- Migração de `AtaqueDados` → `PoderDados`: converter os `.tres` e atualizar `catalogo.tres`; mover arquivo junto com o
  `.uid` (ADR-0001). `efeito_terreno` fica `null` e `efeito_movimento = &"nenhum"` até o Marco B.
- `Regras` mantém só invariantes; os números que as stories seguintes usam saem para os `Ajustes*` quando a story
  que os consome os tocar (não migrar tudo agora).
- Tipos novos de cenário de regra (`ContextoDano`, `ResultadoLuta`, `ConfigPartida`) **não** entram aqui.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/dados-de-cartas/story-002-conteudo-marco-a.md`: valores dos `Ajustes*` e o conteúdo da espécie, do
  Novato e do Local
- `PassivaDados` e `EfeitoPassiva` (as 15 passivas como dados, `TR-dados-006`): Marco C
- Validação do deck e `Dados.deck_sugerido`: `production/epics/pasta-e-salao/story-001-pasta-logica.md`

---

## Files

- `prototipo/scripts/recursos/scan_dados.gd`, `poder_dados.gd`, `npc_dados.gd`, `ajustes_*.gd`
- `prototipo/scripts/recursos/monstro_dados.gd`, `local_dados.gd`, `catalogo.gd` (alterados)
- `prototipo/scripts/dados.gd` (alterado)
- `prototipo/dados/poderes/*.tres` (migrados de `dados/ataques/`), `prototipo/dados/catalogo.tres`
- `prototipo/tests/unit/dados/catalogo_busca_test.gd`
- `prototipo/tests/unit/dados/scan_dados_test.gd`
- `prototipo/tests/unit/dados/validacao_conteudo_test.gd`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: testes em `prototipo/tests/unit/dados/` que existem e passam

**Status**: [x] Criados: prototipo/tests/unit/dados/ (catalogo_busca, scan_dados, validacao_conteudo); 39/39 testes passam

---

## Dependencies

- Depends on: `production/epics/fundacao-nucleo/story-001-nucleo-sorteio-prioridades-camadas-fisica.md`
- Unlocks: `production/epics/dados-de-cartas/story-002-conteudo-marco-a.md`,
  `production/epics/jogo-e-fluxo/story-001-estado-jogo-e-autoload-jogo.md`
