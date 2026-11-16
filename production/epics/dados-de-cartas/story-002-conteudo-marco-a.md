# Story 002: Conteúdo do Marco A (espécie escaneável, Novato, Local e Ajustes)

> **Epic**: Dados de cartas
> **Status**: Complete
> **Layer**: Foundation
> **Type**: Config/Data
> **Estimate**: M
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/dados-de-cartas.md` (§8 AC 3, 9, 10, 11), `design/gdd/ia-de-duelista.md` (AC 11, 12),
`design/gdd/scan-por-observacao.md` (Tuning Knobs)
**Requirement**: `TR-dados-004`, `TR-dados-005`, `TR-dados-007` (deck do Novato válido)
*(provisórios)*

**ADR Governing Implementation**: ADR-0003 (modelo de dados); também ADR-0005 (domínios) e ADR-0008 (sem recurso
proibido nas cenas)
**ADR Decision Summary**: todo número de ajuste e todo conteúdo vive em `.tres` tipados sob `dados/`; o catálogo é a
lista manual que `Dados` indexa; a validação de conteúdo é teste.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: MEDIUM
**Engine Notes**: abrir e salvar os `.tres` no editor 4.7.2 e conferir que `Array[PoderDados]` e `ScanDados` aninhada
não perdem o tipo.

**Control Manifest Rules (this layer)**:
- Required: `id` = nome do arquivo; `NpcDados.monstro` é uma `ScanDados` autorada no estado do nível (Novato normal,
  R9); `LocalDados.cena_arena` é caminho; ajustes em `dados/ajustes/*.tres`
- Forbidden: número de ajuste fixo no código; `PoderDados` alterado em jogo
- Guardrail: o catálogo continua carregando sem as cenas das arenas

---

## Acceptance Criteria

*De `dados-de-cartas.md` §8 (AC 3, 9, 10, 11) e `ia-de-duelista.md` (AC 11 e 12), recortados ao Marco A:*

- [x] **A espécie escaneável do Marco A** (sugestão: Tigrana, que já tem modelo `.glb`; a story pode trocar por outra
  do catálogo e anotar o motivo) tem 2 `poderes_assinatura`, 1–2 períodos favoritos e 1–2 climas favoritos, e sai da
  lista `ESPECIES_PENDENTES` do teste de validação
- [x] **O Novato** (`dados/npcs/novato.tres`): `nivel = &"novato"`, `posicao_escada = 1`, `monstro` = `ScanDados` no
  estado `normal`, equipamento, deck de 3–8 cartas com custo total ≤ 20, sem cópias e sem a assinatura da própria
  espécie, e 1 `LocalDados`; `Dados.npcs_em_ordem()` o devolve primeiro
- [x] **O Local do Novato e a Central da Rede** existem como `LocalDados` com `cena_arena` válida e `tracos` (vazio é
  permitido, R14); a Central da Rede é o candidato do jogador enquanto ele não tem carta de Local (R7)
- [x] Os `Ajustes*` do Marco A têm os valores que as stories seguintes usam, com a **origem do número** anotada em
  comentário: `AjustesScan` (alcance de marcar 30 m, 1,2 s para marcar, perda da marca a 40 m em 5 s, queda da barra ao
  perder o alvo), `AjustesPoderes` (anúncio 0,6 s), `AjustesCriatura` (poder espontâneo 20–35 s, 1º uso 12–20 s, LOD
  60 m), `AjustesEntrada` (zona morta 0,35 do analógico, 0,3 do dispositivo, correr 0,9), `AjustesFluxo` (durações de
  fade, caminhos de Salão e Região), `AjustesCombate` e `AjustesMao` com os valores que hoje estão em `Regras`
- [x] O teste de validação de conteúdo e o smoke check (`production/qa/smoke-2026-xx-xx.md`) passam com o novo
  conteúdo; `--autoteste` roda sem erro

---

## Implementation Notes

*Derivadas das Implementation Guidelines da ADR-0003:*

- Cada número sai do GDD correspondente (seção Tuning Knobs); quando o GDD não dá o número, o campo fica com o valor
  que o protótipo usa hoje e a origem diz "protótipo". Nada é inventado.
- A `ScanDados` do Novato é autorada dentro do `NpcDados` (forma da ADR-0003 §3). O estado `normal` fixa o fator em
  1,0.
- O jogador novo recebe os 3 poderes da Rede e 2 equipamentos (GDD `pasta.md` AC 1): se esses dados ainda não
  existirem, entram aqui como `PoderDados`/`EquipamentoDados` do catálogo.
- Abrir cada `.tres` no editor e salvar; versionar os `.uid`.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- Duelista e Mestre (escada de 3 NPCs, R9): Marco C
- Períodos/climas favoritos das outras 14 espécies: ficam em `ESPECIES_PENDENTES` até serem tocadas
- `PassivaDados`: Marco C

---

## Files

- `prototipo/dados/monstros/<especie>.tres` (alterado), `prototipo/dados/npcs/novato.tres`
- `prototipo/dados/locais/*.tres`, `prototipo/dados/ajustes/*.tres`, `prototipo/dados/catalogo.tres`
- `prototipo/tests/unit/dados/validacao_conteudo_test.gd` (lista `ESPECIES_PENDENTES` reduzida)
- `production/qa/smoke-2026-11-xx.md` (data do dia em que for rodado)

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Config/Data
**Required evidence**:
- Config/Data: smoke check pass em `production/qa/smoke-*.md` (advisory); a validação de conteúdo da story 001 roda
  como parte dele

**Status**: [x] `production/qa/smoke-2026-11-16.md` (53 testes passando)

---

## Dependencies

- Depends on: `production/epics/dados-de-cartas/story-001-tipos-de-dados-e-api-dados.md`
- Unlocks: `production/epics/jogo-e-fluxo/story-003-fluxo-moldura-e-troca-de-cena.md`,
  `production/epics/exploracao-e-scan/story-002-criatura-minima-e-executor-poder.md`,
  `production/epics/pasta-e-salao/story-001-pasta-logica.md`

---

## Notas de conclusão (2026-11-16)

- Espécie do Marco A: Tigrana (2 assinaturas novas `garra_cinzenta`, `bote_na_fumaca`; noite; seco e nublado).
- Novato: Cindravil normal, Cutelo Brasal, deck de 5 (custo 6), Local Caldeira Rubra. Central da Rede reutiliza a cena do Pátio.
- Divergência: story diz perda da marca a 40 m; o GDD de scan (R8) diz 35 m. Usado 40 e anotado no código.
- `LocalDados.tracos` criado; campos novos nos `Ajustes*`. Dados.gd e autoloads intocados.
- Fora: os 3 poderes e 2 equipamentos iniciais do jogador (pasta.md AC 1) não ganharam campo de ajuste; `Regras.DECK_MIN/MAX` (6–10) ainda diverge de AjustesMao (3–8).
