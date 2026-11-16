# Story 001: Atributos puros, Lutador lê a ScanDados e RNG injetado na luta

> **Epic**: Luta com a carta escaneada
> **Status**: Complete
> **Layer**: Core
> **Type**: Logic
> **Estimate**: L
> **Manifest Version**: 2026-11-16
> **Last Updated**: 2026-11-16

## Context

**GDD**: `design/gdd/atributos-e-estado.md` (AC 1–3, 6), `design/gdd/combate-na-rede.md` (AC 6, 7, 9, 13, 15),
`design/gdd/dados-de-cartas.md` (AC 7, 9)
**Requirement**: `TR-atributos-001`, `TR-atributos-002` (fator do estado), `TR-combate-002`, `TR-combate-006`,
`TR-iaduelista-003`, `TR-mao-002` (reinício por round)
*(provisórios; ADR-0011 de atores por composição ainda não escrita: valem os GDDs, a ADR-0003 e a ADR-0005)*

**ADR Governing Implementation**: ADR-0003 (o lutador lê a `ScanDados`, `Ajustes*`); também ADR-0005 (RNG injetado),
ADR-0001 (refatorar por story, GDD manda)
**ADR Decision Summary**: o lutador lê atributos da `ScanDados` e nunca da espécie; as fórmulas são funções puras com
`Ajustes*` e `rng` por parâmetro; `randf()`/`randi()` globais saem da lógica da luta.
**ADR Version**: 2026-11-16

**Engine**: Godot 4.7.2 | **Risk**: MEDIUM (override tipado do 4.7 ao refatorar `lutador.gd` e `controle_ia.gd`)
**Engine Notes**: todo override de método com retorno tipado tem `return` explícito em todos os caminhos; `@abstract`
só se for criada a base `ControleLutador` (ver Out of Scope).

**Control Manifest Rules (this layer)**:
- Required: `ConfigLutador.monstro: ScanDados`; `Atributos.derivados(scan, ajustes)` e `Combate.calcular_dano(ctx, rng)`
  estáticos e puros; um gerador por domínio (`&"combate"`, `&"mao_a"`, `&"mao_b"`, `&"ia_a"`, `&"ia_b"`, `&"arena"`)
  injetado pela `Batalha`; lógica que afeta o resultado no `_physics_process`; `Batalha` instancia o lado A antes do B
- Forbidden: `randf()`/`randi()`/`shuffle()`/`pick_random()` na lógica da luta; ler atributo de `MonstroDados` na luta;
  número de balanceamento fixo no código
- Guardrail: lógica ≤ 4 ms; física ≤ 2,5 ms (13 `CharacterBody3D`)

---

## Acceptance Criteria

*De `atributos-e-estado.md`, `combate-na-rede.md` e `dados-de-cartas.md`, recortados ao que o Marco A exige (Teste de Ânimo,
bônus de traço e Cântico ficam como estão ou desligados):*

- [x] `Atributos.derivados(scan, ajustes)` devolve cada derivado da tabela de Formulas para Agilidade, Força, Mente e
  Ânimo em 0, 50 e 100, com os limites `clamp`/`max` valendo nos extremos (AC 2); com equipamento de +10 Força o lutador
  começa com `Força_carta + 10` (AC 1); o fator do estado da carta é 0,7 / 1,0 / 1,1 (A3), sem teto no atributo (D16)
- [x] `Combate.calcular_dano(ctx, rng)` reproduz os casos numéricos do GDD: 17 de dano sem escudo (AC 6), 15,5 com escudo
  10 e crítico (AC 7), 19,25 com `f_clima` 1,25 (AC 14), e o mínimo de 1 **antes** do escudo, absorvido por ele (AC 13,
  R2); o impulso de empurrar 6 contra Força 40 é 16,8 m/s (±0,1) (AC 9)
- [x] O `Lutador` e a `ConfigLutador` leem os atributos da `ScanDados`: duas `ScanDados` da mesma espécie com Força 30 e
  Força 90 produzem derivados diferentes e dano diferente contra o mesmo alvo (prova de que o atributo capturado muda o
  resultado)
- [x] `batalha`, `lutador`, `controle_ia`, `perigo` e `dados` deixam de chamar `randf`/`randi`/`randomize`/`shuffle`/
  `pick_random`; os geradores vêm de `Sorteio.gerador(config.semente, dominio)` e são injetados por `configurar(...)`;
  uma varredura nesses arquivos falha se um chamado global reaparecer
- [x] **Determinismo**: duas execuções de `--simular=N` com a mesma semente dão o mesmo resultado em todas as lutas (e
  o desempate do R15 dá o mesmo vencedor), no 4.7.2 com Jolt; `--autoteste` roda sem erro
- [x] A mão e o monte reiniciam a cada round e no round refeito, com o gerador `&"mao_x"` (R1, `TR-mao-002`)

---

## Implementation Notes

*Derivadas das Implementation Guidelines da ADR-0003, ADR-0005 e ADR-0001:*

- `scripts/nucleo/atributos.gd` (estático), `scripts/nucleo/combate.gd`/`contexto_dano.gd`/`resultado_dano.gd`:
  extrair do `combate.gd` atual as funções puras; mover o arquivo junto com o `.uid` (a story já o altera).
- Cada divergência com o GDD vira a correção do código, não o contrário (ADR-0001): conferir o mínimo de 1 antes do
  escudo e o `f_clima` contra a tabela "Divergências conhecidas" de `architecture.md`.
- `Batalha` cria os geradores e os entrega por `configurar`; o `Lutador` não cria `RandomNumberGenerator` próprio.
- Antes de refatorar o `Combate` rodar o teste de tunelamento da story `fundacao-nucleo/story-001` (já aprovado).
- Toda mudança de luta termina com `--autoteste` limpo (ADR-0001).

---

## Out of Scope

*Tratado por outras stories — não implementar aqui:*

- `production/epics/luta-com-carta/story-002-novato-melhor-de-3-e-resultado.md`: ConfigPartida do Novato, melhor de 3,
  Resultado
- `ControleLutador` (base `@abstract` com `ControleJogador`/`ControleIA`, ADR-0011) e migração do `Lutador` para o
  `ExecutorPoder`: Marco C (registrado como dívida técnica)
- Teste de Ânimo, bônus de traço (R8/R14), passivas como dados, Cântico, arenas vivas: Marco C

---

## Files

- `prototipo/scripts/nucleo/atributos.gd`, `combate.gd` (movido de `scripts/combate.gd`), `contexto_dano.gd`,
  `resultado_dano.gd`
- `prototipo/scripts/lutador.gd`, `batalha.gd`, `controle_ia.gd`, `controle_jogador.gd`, `cenario/perigo.gd`,
  `dados.gd`, `recursos/config_lutador.gd` (alterados)
- `prototipo/tests/unit/atributos/atributos_derivados_test.gd`
- `prototipo/tests/unit/combate/dano_formula_test.gd`
- `prototipo/tests/integration/combate/simulacao_deterministica_test.gd`
- `prototipo/tests/unit/combate/sem_rng_global_test.gd`

---

## QA Test Cases

*N/A — sem especificação do qa-lead neste nível (revisão em modo lean); implemente contra os Acceptance Criteria
acima.*

---

## Test Evidence

**Story Type**: Logic
**Required evidence**:
- Logic: testes em `prototipo/tests/unit/atributos/`, `prototipo/tests/unit/combate/` e
  `prototipo/tests/integration/combate/`, que existem e passam

**Status**: [x] Criados e passando (143 testes, 0 falhas; `--simular=3 --semente=99` com `--fixed-fps 60` deu as mesmas 3 lutas em duas execuções)

---

## Dependencies

- Depends on: `production/epics/fundacao-nucleo/story-001-nucleo-sorteio-prioridades-camadas-fisica.md`,
  `production/epics/dados-de-cartas/story-001-tipos-de-dados-e-api-dados.md`,
  `production/epics/pasta-e-salao/story-001-pasta-logica.md`
- Unlocks: `production/epics/luta-com-carta/story-002-novato-melhor-de-3-e-resultado.md`

---

## Completion Notes

**Concluída em**: 2026-11-16

- Novo: `scripts/nucleo/atributos.gd`, `contexto_dano.gd`, `resultado_dano.gd`; `scripts/combate.gd` movido (com o `.uid`)
  para `scripts/nucleo/combate.gd`, com `calcular_dano(ctx, rng)`, `impulso_empurrao(...)` e `vence_a_por_tempo(...)`
  (desempate do R15) puros. Coeficientes das fórmulas em `AjustesCombate` (defaults = valores do GDD).
- `Batalha` cria os geradores `&"combate"`, `&"mao_a"`, `&"mao_b"`, `&"ia_a"`, `&"ia_b"`, `&"arena"` (e `&"desempate"`)
  de `config.semente` e injeta por `Lutador.configurar(...)` e `ControleIA.rng`; timers da intro no passo de física.
- `Fluxo` aceita `--semente=N` (sem ela, semente do relógio, impressa no modo simulação).
- **Desvio do manifest**: `ConfigLutador.monstro` continua `MonstroDados` (espécie: modelo, passiva, elementos); os
  atributos e a Energia vêm de `ConfigLutador.scan`. Loadouts sem carta (protótipo/simulação) recebem uma `ScanDados`
  "normal" por `ConfigLutador.scan_da_especie` na montagem, não na luta. Renomear o campo fica para a ADR-0011.
- **Mudança de comportamento**: o empurrão base e o do efeito "empurrar" agora saem num impulso só (mesma soma).
- Fora: números da IA de duelista (chances, tempos) ainda fixos em `controle_ia.gd` (vão para `AjustesCriatura`);
  `f_clima` fica 1,0 até as arenas vivas (Marco C); melhor de 3 / round refeito chamam `Lutador.iniciar_round` na story-002.
