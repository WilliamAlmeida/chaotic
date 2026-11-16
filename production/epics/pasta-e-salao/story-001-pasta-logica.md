# Story 001: Pasta — validar, sugerir e montar a ConfigPartida

> **Epic**: Pasta e Salão
> **Status**: Complete
> **Layer**: Feature
> **Type**: Logic
> **Estimate**: M
> **Manifest Version**: 2026-11-16
> **Last Updated**: —

## Context

**GDD**: `design/gdd/pasta.md` (AC 1–5, 7, 10, 11), `design/gdd/fluxo-de-cenas.md` (AC 13, 14), `design/gdd/dados-de-cartas.md` (AC 3)
**Requirement**: `TR-pasta-001`, `TR-pasta-002` (parte lógica), `TR-dados-007`, `TR-fluxo-002`
*(provisórios)*

**ADR Governing Implementation**: ADR-0003 (dados e `ConfigLutador`); também ADR-0002 (regra pura não acessa autoload),
ADR-0005 (sorteio do Local com `&"partidas"`)
**ADR Decision Summary**: a Pasta é lógica pura (`scripts/nucleo/pasta.gd`) que opera sobre a coleção e as montagens e
recebe dados e `rng` por parâmetro; o Local é sorteado entre os dois candidatos ao montar a `ConfigPartida`.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: LOW
**Engine Notes**: sem API pós-corte. `duplicate_deep()` ao copiar a `ScanDados` para a `ConfigLutador`.

**Control Manifest Rules (this layer)**:
- Required: funções estáticas puras com `rng` e dados por parâmetro; sorteio por `Sorteio` com o gerador `&"partidas"`;
  limites (3/8 cartas, orçamento 20, 3 poderes da Rede) vêm de `AjustesMao`
- Forbidden: acessar `Jogo`/`Dados` dentro da função pura; `randf()`/`Array.shuffle()`/`pick_random()`; limite fixo no
  código
- Guardrail: sem custo por quadro

---

## Acceptance Criteria

*De `pasta.md`, `fluxo-de-cenas.md` e `dados-de-cartas.md`:*

- [x] **Estado inicial**: para um jogador novo, a coleção tem 3 poderes da Rede e 2 equipamentos, nenhuma carta de
  monstro, e a Central da Rede como Local; a Pasta só lista cartas que o jogador tem (AC 1, 2)
- [x] **Validar**: `Pasta.validar(montagem, colecao)` devolve `ok`, ou os **motivos** para deck de 2 cartas, de 9
  cartas, de 21 pontos, com a assinatura da própria espécie, ou com duas cartas da mesma espécie (só uma pode ser
  escolhida); a montagem sem carta de monstro é diferente da `Incompleta` (a carta foi descartada) (AC 3, 4, 7, 10)
- [x] **Sugerir**: `Pasta.sugerir(colecao, scan)` devolve um deck de 3–8 cartas, ≤ 20 pontos, sem cópia e só com
  poderes que o jogador tem; com só os poderes da Rede devolve os 3 (dados AC 3, pasta AC 5)
- [x] **Montar**: `Pasta.montar_config(montagem, npc, rng)` devolve uma `ConfigPartida` com monstro (`ScanDados`
  copiada), equipamento, deck, NPC, **Local sorteado** entre o do jogador e o do NPC e a `semente` da luta; em 200
  chamadas com semente fixa só os dois Locais saem, cada um entre 40% e 60% (fluxo AC 13); NPC sem Local → candidato
  é a Central da Rede (AC 14); `Cântico` é `null` (A4)
- [x] **Desafiar sem montagem válida** (A6): montagem inválida com ao menos uma carta de monstro permite abrir a
  Pré-luta e bloqueia só o Lutar; sem nenhuma carta de monstro o resultado é "Escaneie uma criatura primeiro" (AC 11
  e fluxo AC 18)

---

## Implementation Notes

*Derivadas das Implementation Guidelines das ADR-0002, ADR-0003 e ADR-0005:*

- `scripts/nucleo/pasta.gd` (`class_name Pasta`, estático), `ResultadoValidacao`, `ConfigPartida`/`ConfigLutador`
  (já existem em `scripts/recursos/`; adaptar `ConfigLutador.monstro` para `ScanDados` **nesta** story só no lado da
  Pasta; a leitura pelo `Lutador` é da story de luta).
- `Dados.deck_sugerido()` passa a delegar para `Pasta.sugerir`; os GDDs mandam em `dados-de-cartas.md` AC 3.
- Descartar carta com confirmação e as 3 montagens salvas (AC 6, 12) são lógica de `Montagem` e entram aqui só se
  couberem; senão registrar como pendência para a story de UI.
- Ecos equipados (AC 8) não existem no Marco A.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/pasta-e-salao/story-002-salao-pre-luta-e-carta-nova.md`: telas
- `production/epics/luta-com-carta/story-001-atributos-e-lutador-le-scandados.md`: o Lutador consumir a `ConfigLutador`
- Ecos, comparação de duplicatas, múltiplas montagens na Tela da pasta: Marco C

---

## Files

- `prototipo/scripts/nucleo/pasta.gd`, `resultado_validacao.gd`
- `prototipo/scripts/recursos/config_partida.gd`, `config_lutador.gd` (alterados)
- `prototipo/tests/unit/pasta/pasta_validacao_test.gd`
- `prototipo/tests/unit/pasta/pasta_montagem_test.gd`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: `prototipo/tests/unit/pasta/` existe e passa

**Status**: [x] prototipo/tests/unit/pasta/ (2 suites, 18 testes passando)

---

## Dependencies

- Depends on: `production/epics/dados-de-cartas/story-002-conteudo-marco-a.md`,
  `production/epics/jogo-e-fluxo/story-001-estado-jogo-e-autoload-jogo.md`,
  `production/epics/exploracao-e-scan/story-003-scan-por-observacao.md`
- Unlocks: `production/epics/pasta-e-salao/story-002-salao-pre-luta-e-carta-nova.md`,
  `production/epics/luta-com-carta/story-002-novato-melhor-de-3-e-resultado.md`
