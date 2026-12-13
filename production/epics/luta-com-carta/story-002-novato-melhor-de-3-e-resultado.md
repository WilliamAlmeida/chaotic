# Story 002: Luta contra o Novato — melhor de 3, desempate e Resultado

> **Epic**: Luta com a carta escaneada
> **Status**: Complete
> **Layer**: Core
> **Type**: Integration
> **Estimate**: L
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/combate-na-rede.md` (AC 1, 2, 5, 15), `design/gdd/ia-de-duelista.md` (AC 11, 12, 13, 14),
`design/gdd/fluxo-de-cenas.md` (AC 4, 5, 6, 12, 15)
**Requirement**: `TR-combate-003`, `TR-iaduelista-001`, `TR-iaduelista-002` (o Novato erra de propósito),
`TR-dados-004`, `TR-fluxo-002` (Revanche), `TR-mao-002`
*(provisórios; sem ADR de IA de duelista: ADR-0015 ainda não escrita, valem o GDD e a ADR-0005)*

**ADR Governing Implementation**: ADR-0005 (desempate semeado, ordem A/B, física no `_physics_process`); também ADR-0007
(fim de round resolvido no tick seguinte), ADR-0004 (Resultado como camada), ADR-0002 (`Jogo.registrar_vitoria`)
**ADR Decision Summary**: KO e ring-out de um tick são acumulados e resolvidos juntos no tick seguinte pela `Batalha`; o
desempate usa o gerador `&"combate"` semeado; o Resultado é uma camada aberta pelo `Fluxo`.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: HIGH (Jolt; interpolação; ring-out por `Area3D`)
**Engine Notes**: a troca de cena nunca sai de dentro de um callback de física (`call_deferred`); a `ZonaQueda` e o
`altura_limite` valem juntos.

**Control Manifest Rules (this layer)**:
- Required: `ConfigPartida` montada pela Pasta (Local sorteado); `Batalha` resolve o fim de round no tick seguinte e trata
  os eventos do tick como simultâneos; desempate por `Combate.desempatar(a, b, rng)`; Resultado por `Fluxo.abrir_camada`;
  vitória registrada por `Jogo.registrar_vitoria`; IA com as mesmas ações do jogador e o gerador `&"ia_a"`/`&"ia_b"`
- Forbidden: trocar de cena dentro do callback de física; `randf()` na IA; ação de Cântico no MVP (A4); polling na HUD
- Guardrail: lógica ≤ 4 ms/quadro; física ≤ 2,5 ms; entrada na Rede ≤ 3,0 s (GDD)

---

## Acceptance Criteria

*De `combate-na-rede.md`, `ia-de-duelista.md` e `fluxo-de-cenas.md`:*

- [x] **Melhor de 3** (R6): um lutador que vence 2 rounds encerra a luta sem 3º round e abre o Resultado; o round 2
  começa com Energia cheia, recargas prontas e monte, descarte e mão reembaralhados (R1) (combate AC 1, 2)
- [x] **Empate**: dois lutadores zerados no mesmo tick no round 2 refazem o round **uma** vez, com o mesmo estado do Local e
  o placar inalterado (R15); em fim por tempo com tudo igual, o sorteio com a mesma semente dá sempre o mesmo vencedor
  (AC 5, 15; IA AC 14); KO e ring-out no mesmo tick são empate (ADR-0007)
- [x] **O Novato**: o `NpcDados` do Novato fornece `ScanDados` normal, deck de 3–8 cartas e 1 Local (IA AC 11, 12); o
  `ControleIA` usa as mesmas ações do jogador e **erra de propósito** na medida configurada em dados (o nível e o estilo
  vêm de `NpcDados`); em 100 lutas `--simular` com a mesma semente nenhuma ação é um Cântico (AC 13)
- [x] **Resultado** (camada pelo `Fluxo`): mostra vitória ou derrota, **Revanche** (mesma pasta, mesmo oponente, Local
  sorteado de novo, fluxo AC 6) e **Voltar ao Salão** (a pasta fica igual à de antes da luta, AC 5)
- [x] **Primeira vitória sobre o Novato** chama `Jogo.registrar_vitoria`: a carta de Local do Novato entra na
  coleção e o Resultado a mostra; a 2ª vitória não muda a coleção (fluxo AC 15, R9); derrota não perde nenhuma carta
- [x] A entrada na Luta carrega a `ConfigPartida` (monstro escaneado, equipamento, deck, NPC e Local já sorteado, sem
  Cântico) e o contexto de entrada passa a Rede (fluxo AC 4); `--autoteste` e `--simular` seguem funcionando

---

## Implementation Notes

*Derivadas das ADR-0005, ADR-0007 e ADR-0004:*

- `batalha.gd` ganha a máquina de rounds (`_registrar_fim(evento, lado)`, lista de eventos do tick, resolução no começo
  do tick seguinte); o placar e o desempate usam `PlacarLutador` (Resource ou classe pura).
- A tela de Resultado usa a camada do `Fluxo`; os botões dão `grab_focus()` e funcionam só com o controle.
- A configuração do Novato (taxa de erro, tempo de pensar) vem de dados de `NpcDados`/`AjustesCombate`; se o GDD não
  der o número, usar o do protótipo e anotar a origem.
- A arena do Local sorteado é carregada pelo caminho `cena_arena` (ADR-0003/0004); a arena de partida é `patio_primeiro_eco`
  ou o Local do jogador conforme o sorteio.
- Toda mudança de luta termina com `--autoteste` limpo.

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/luta-com-carta/story-003-laco-jogavel-marco-a.md`: o laço completo com a carta realmente escaneada
- Duelista e Mestre, estilos de IA, escada de 3 NPCs (IA AC 1–10, 6–9): Marco C
- Arenas vivas (estados por round, armadilhas, escondidos, ring-out de penhasco por arena): Marco C; no Marco A a arena
  só precisa ter chão e a `ZonaQueda`

---

## Files

- `prototipo/scripts/batalha.gd`, `controle_ia.gd`, `lutador.gd` (alterados), `prototipo/scripts/nucleo/placar_lutador.gd`
- `prototipo/scripts/ui/resultado.gd`, `prototipo/cenas/ui/resultado.tscn`
- `prototipo/dados/npcs/novato.tres` (parâmetros de erro, se necessário)
- `prototipo/tests/unit/combate/desempate_test.gd`
- `prototipo/tests/integration/combate/melhor_de_3_test.gd`
- `prototipo/tests/integration/combate/luta_novato_resultado_test.gd`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Integration
**Required evidence**:
- Integration: `prototipo/tests/integration/combate/` existe e passa

**Status**: [x] Criado e passando (tests/unit/combate/desempate_test.gd, tests/integration/combate/melhor_de_3_test.gd, luta_novato_resultado_test.gd; 195/195). Captura: production/qa/evidence/luta-placar-rounds.webp

---

## Dependencies

- Depends on: `production/epics/luta-com-carta/story-001-atributos-e-lutador-le-scandados.md`,
  `production/epics/pasta-e-salao/story-001-pasta-logica.md`,
  `production/epics/jogo-e-fluxo/story-003-fluxo-moldura-e-troca-de-cena.md`
- Unlocks: `production/epics/luta-com-carta/story-003-laco-jogavel-marco-a.md`
