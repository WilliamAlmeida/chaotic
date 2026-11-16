# ADR-0008: Orçamentos de desempenho para PC e Mobile no GL Compatibility

## Status
Accepted

## Date
2026-11-16

## Last Verified
2026-11-16

## Decision Makers
Decidido pelo Claude (2026-11-16), como technical-director, com autorização prévia do usuário para decidir e
registrar sem perguntar. Base: decisões D11 e D12 de `docs/architecture/architecture.md`.

## Summary
O MVP precisa de metas de desempenho verificáveis para o PC (60 fps) que não impeçam o porte para o celular depois
do MVP, mas a referência da engine não dá números para o renderer GL Compatibility. Esta ADR fixa os orçamentos
provisórios da D11 por subsistema, o método de medição, o renderer GL Compatibility nos dois alvos (D12) e o plano
para medir draw calls e memória, que ficam **NOT ASSESSED** até a primeira build do Marco A.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Rendering |
| **Layer** | Foundation |
| **Knowledge Risk** | HIGH (glow antes do tonemapping no 4.6; linhas de `CanvasItem` sem feather no 4.7; suporte de recursos 4.5–4.7 por renderer sem fonte) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `breaking-changes.md`, `current-best-practices.md`, `modules/rendering.md`, `modules/navigation.md`; `docs/architecture/architecture.md` (Engine Knowledge Gap Summary, Architecture Principles, Orçamentos provisórios); `project.yaml` (`performance`, `platform`) |
| **Post-Cutoff APIs Used** | Nenhuma. A ADR **proíbe** no MVP os recursos pós-corte cujo suporte no Compatibility não tem fonte (ver Decision) |
| **Verification Required** | (1) Medir na primeira build do Marco A: tempo de quadro, render, física, script, draw calls e memória (procedimento abaixo). (2) Antes de qualquer pós-processamento: confirmar na documentação oficial se `Compositor`/`CompositorEffect`, SMAA 1x, Shader Baker, glow, `AreaLight3D` e saída HDR funcionam no GL Compatibility — **NOT SOURCEABLE** em `modules/rendering.md` e `current-best-practices.md`, que não dizem o renderer de cada recurso. (3) Confirmar os nomes dos monitores de `Performance` e a API de tempo usada no harness — **NOT SOURCEABLE** (a referência não cobre o profiler nem `Performance`) |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | None |
| **Enables** | ADR-0010 (orçamento da IA de criatura), ADR-0013 (orçamento de raycasts de percepção), ADR-0012 (câmera), o futuro ADR do shader de cel shading |
| **Blocks** | Qualquer story de iluminação, céu por período (TR-tempo-005), pós-processamento ou efeito visual; o `/perf-profile` do Marco A |
| **Ordering Note** | Os números de draw calls e memória entram nesta ADR por emenda (seção Validation Criteria) depois da 1ª medição; a emenda atualiza `Last Verified` e não muda o Status |

## Context

### Problem Statement
O GDD e `project.yaml` exigem 60 fps no PC (TR-plataforma-001) e que nada no MVP impeça o porte para o celular
(TR-plataforma-002). Sistemas como a IA de criatura (12 ativas), a percepção (linha de visão) e o céu por período
precisam de um teto de custo **antes** de serem codados, senão cada um ocupa o quadro inteiro. A referência da
engine não traz números de custo para o GL Compatibility, e `project.yaml` registra de propósito que draw calls e
memória não têm valor com fonte.

### Constraints
- Godot 4.7.2, renderer GL Compatibility (também em `rendering_method.mobile`); física Jolt (ADR-0007).
- Projeto hobby de uma pessoa: medição tem de ser barata e repetível, sem ferramenta paga.
- Hardware de referência ainda não foi definido pelo usuário (Open Question da arquitetura).
- Sem número com fonte para draw calls, memória ou custo de cel shading no Compatibility.
- Testes automatizados devem ser determinísticos (coding-standards): uma asserção de tempo não pode ser teste
  bloqueante.

### Requirements
- 16,67 ms por quadro no PC de referência; piso de 33,3 ms no celular-alvo.
- Teto por subsistema para que cada ADR de sistema saiba quanto pode gastar.
- Um procedimento de medição que outra pessoa (ou outra sessão) repita e compare.
- Nenhum recurso que só exista fora do Compatibility no MVP (D12).

## Decision

**1. Renderer.** O projeto fica em **GL Compatibility** no PC e no mobile (D12). Trocar de renderer exige uma ADR
nova, com medição.

**2. Orçamentos provisórios (D11).** São metas de projeto, não fatos da engine. Valem para o **build exportado em
release** no hardware de referência, medidos como **p95** do tempo de quadro numa janela de 60 s.

| Item | PC (MVP) | Mobile (depois do MVP) | Quem consome |
|---|---|---|---|
| Quadro total | 16,67 ms (60 fps) | 33,3 ms (30 fps) como piso; 60 fps desejável | todos |
| Lógica GDScript (`_process` + `_physics_process`) | ≤ 4 ms | ≤ 6 ms | todos os scripts |
| IA de criatura (12 ativas, 10 Hz escalonado) | ≤ 1,5 ms por quadro (dentro da lógica) | ≤ 2,5 ms | ADR-0010 |
| Física (Jolt) | ≤ 2,5 ms | ≤ 4 ms | ADR-0007 |
| Raycasts de percepção | ≤ 24 por quadro (2 por criatura) | ≤ 12 | ADR-0013 |
| Renderização | ≤ 8 ms | ≤ 20 ms | cena, HUDs, céu |
| Troca de cena (fade + carga) | ≤ 2 s | ≤ 4 s | ADR-0004 |
| Draw calls | **NOT ASSESSED** | **NOT ASSESSED** | medir no Marco A |
| Memória (pico do processo) | **NOT ASSESSED** | **NOT ASSESSED** | medir no Marco A |

A soma das partes (4 + 2,5 + 8 = 14,5 ms) deixa ~2 ms de folga no PC para áudio, UI e variação.

**3. Hardware de referência (provisório).** PC: a máquina de desenvolvimento atual do usuário (Windows 10). O
modelo de CPU, GPU e a RAM entram no primeiro relatório de medição. Mobile: **a definir antes do porte**; até lá os
números da coluna Mobile são só um guia de projeto.

**4. Recursos proibidos no MVP** (suporte no Compatibility NOT SOURCEABLE): `Compositor`/`CompositorEffect`, SMAA
1x, Shader Baker, `AreaLight3D`, saída HDR, SSR, SSAO/SSIL, SDFGI/VoxelGI, névoa volumétrica e glow. Cada um só
entra depois de confirmado na documentação oficial **e** medido, por emenda desta ADR. O visual do ciclo de dia
(TR-tempo-005) usa só luz direcional, cor de ambiente e céu, a partir de tabela de dados.

**5. Regras de projeto para manter o porte possível.**
- Iluminação: 1 `DirectionalLight3D` com sombra (sol/lua). Luzes omni/spot sem sombra, com um limite numérico
  fixado após a 1ª medição.
- Legibilidade antes de efeito: aviso de golpe e marca dourada nunca dependem de pós-processamento.
- A IA, a percepção e as criaturas distantes seguem os tetos da tabela (LOD a 60 m na ADR-0010).
- Nenhum sistema de jogo usa threads no MVP; só o carregamento de cena (D10).

**6. Método de medição.**
- **Onde**: build exportado em release (não o editor), janela em resolução fixa de 1920×1080 no PC, v-sync
  **desligado** durante a medição (para ver o custo real) e ligado no jogo.
- **Cenários fixos** (reproduzíveis com semente, ADR-0005):
  1. `regiao_pico`: bosque do MVP com 12 criaturas ativas, explorador num percurso gravado de 60 s, período com
     transição de luz no meio.
  2. `luta_pico`: luta IA×IA (`--simular`) na arena mais pesada, 60 s, com efeitos de terreno.
  3. `troca_cena`: Região → Salão → Pré-luta → Luta, cronometrando do início do fade ao primeiro quadro jogável.
- **Como**: um harness de medição (`prototipo/tests/performance/`) que registra por quadro o tempo total e os
  monitores da engine (tempo de processo, tempo de física, objetos/primitivas/draw calls renderizados, memória
  estática e de vídeo) num CSV em `user://`. Os nomes exatos das constantes de `Performance` e a função de relógio
  de alta resolução são **NOT SOURCEABLE** na referência: a story do harness confere na documentação oficial do 4.7
  antes de codar. A IA mede o próprio custo por quadro no `AgendadorIA` (ADR-0010) com o mesmo relógio.
- **Disparo**: argumento de linha de comando `--medir=<cenario>`, tratado pelo `Fluxo` do mesmo jeito que
  `--simular` (ADR-0004), que roda o cenário, grava o CSV e fecha.
- **Leitura**: p50, p95, p99 e máximo de cada coluna; o p95 é o que se compara com o orçamento.
- **Profiler do editor**: serve para achar a causa de um estouro, não para validar o orçamento (o editor pesa).

**7. Plano para os itens NOT ASSESSED (draw calls e memória).**
- Na primeira build do Marco A, rodar `regiao_pico` e `luta_pico` 3 vezes cada no PC de referência.
- Teto de draw calls = maior p95 medido + 30% de folga, arredondado para cima na centena. Teto de memória = maior
  pico medido + 30%.
- Se o tempo de render já passar de 8 ms nessa medição, o teto **não** é fixado: abre-se um `/perf-profile` antes.
- Os números entram nesta ADR (emenda), em `project.yaml` (`performance.draw_call_limit`,
  `performance.memory_ceiling_mb`) e no `/perf-profile`.
- No porte para o mobile, repetir no celular-alvo e fixar a coluna Mobile.

### Architecture Diagram
```
                 quadro de 16,67 ms (PC, p95)
 ┌───────────────┬──────────┬───────────────────────────┬──────┐
 │ lógica ≤ 4 ms │ física   │ renderização ≤ 8 ms        │ folga│
 │  └ IA ≤ 1,5   │ ≤ 2,5 ms │  (Compatibility, 1 sombra) │ ~2 ms│
 └───────────────┴──────────┴───────────────────────────┴──────┘
 --medir=<cenario> ─► Fluxo ─► cena do cenário (semente fixa) ─► harness ─► user://medicao_<cenario>.csv
                                                                      └─► p50/p95/p99/máx vs. orçamento
```

### Key Interfaces
```gdscript
# Linha de comando (tratada pelo Fluxo, ADR-0004)
#   --medir=regiao_pico | luta_pico | troca_cena
# Harness (prototipo/tests/performance/medidor_desempenho.gd)
class_name MedidorDesempenho extends Node
func iniciar(cenario: StringName, duracao_s: float) -> void
signal medicao_concluida(caminho_csv: String)
# AgendadorIA (ADR-0010) expõe o próprio custo
func custo_ultimo_quadro_ms() -> float
```

### Implementation Guidelines
- O renderer **must** continuar GL Compatibility em `project.godot` (desktop e `rendering_method.mobile`).
- Nenhuma story **must** adicionar os recursos da lista proibida (Decision §4) sem uma emenda desta ADR.
- Toda ADR de sistema que roda por quadro **must** declarar quanto do orçamento consome.
- A validação de orçamento **must** usar o build exportado em release e o p95; **must never** usar o editor.
- O harness de medição **must never** ser um teste bloqueante de CI (tempo não é determinístico); ele produz
  relatório, e o `/perf-profile` decide.
- Linhas de `CanvasItem` nas HUDs **must** ser desenhadas mais grossas que no 4.6 (perderam o feather no 4.7).

## Alternatives Considered

### Alternative 1: Renderer Mobile (ou Forward+ no PC e Compatibility no celular)
- **Description**: usar o renderer Mobile nos dois alvos, ou Forward+ no PC.
- **Pros**: mais recursos de pós-processamento (SMAA, Compositor) com fonte na referência.
- **Cons**: dois caminhos visuais para manter; risco de o PC usar algo que o celular não tem; o protótipo já roda
  em Compatibility.
- **Rejection Reason**: o pilar de legibilidade não depende de efeito, e um renderer só elimina a classe de bug
  "funciona no PC, some no celular". Reavaliar com medição depois do MVP (Open Question da arquitetura).

### Alternative 2: Sem orçamento até o primeiro profiling
- **Description**: codar o MVP e medir no fim.
- **Pros**: nenhum número inventado.
- **Cons**: IA e percepção seriam desenhadas sem teto; a correção depois costuma ser reescrita.
- **Rejection Reason**: um teto provisório e revisável custa pouco e orienta as ADRs 0010 e 0013 agora.

### Alternative 3: Inventar números de draw calls e memória
- **Description**: preencher com valores "típicos".
- **Rejection Reason**: não há fonte; um teto inventado vira um teto em que ninguém confia. Fica NOT ASSESSED com
  plano de medição.

## Consequences

### Positive
- Cada sistema tem um teto claro; os tetos viram critério do `/perf-profile`.
- O MVP já nasce portável para o celular, sem dois renderers.
- O procedimento de medição é reproduzível (semente + percurso gravado).

### Negative
- Visual mais simples no MVP: sem glow, SSR, SSAO, AA moderno e luzes de área.
- Os orçamentos podem estar errados para mais ou para menos até a primeira medição.
- Um argumento `--medir` e um harness entram no código sem serem jogo.

## Risks
- **O hardware de referência não é representativo** (máquina de dev potente esconde estouros). Mitigação: registrar
  o hardware no relatório e, se possível, repetir numa máquina mais fraca antes do fim do MVP.
- **O cel shading com contorno pode estourar o render no celular** (sem número no repositório). Mitigação: fica
  numa ADR própria, depois da medição.
- **Os nomes dos monitores de `Performance` diferem do esperado** (NOT SOURCEABLE). Mitigação: a story do harness
  confere na documentação oficial do 4.7 e registra a fonte.
- **O glow mudou de posição no 4.6** e pode ter suporte diferente no Compatibility. Mitigação: proibido no MVP.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| game-concept.md / `project.yaml` | 60 fps no PC; mobile depois do MVP (TR-plataforma-001, -002) | Orçamento de 16,67 ms e coluna Mobile; um renderer só |
| `project.yaml` | Single-player, sem rede (TR-plataforma-003) | Network fora do orçamento |
| ia-de-criatura.md | Até 12 criaturas ativas; > 60 m em rotina simplificada (TR-iacriatura-005) | Teto de 1,5 ms / 2,5 ms para a IA; LOD detalhado na ADR-0010 |
| percepcao-e-furtividade.md | Linha de visão com custo controlado para 12 criaturas (TR-percepcao-004) | Teto de 24 / 12 raycasts por quadro |
| tempo-e-clima.md | Luz e céu por período, transição de 30 s (TR-tempo-005) | Só luz direcional, ambiente e céu, sem pós-processamento sem fonte |

## Performance Implications
- **CPU**: define os tetos (lógica ≤ 4 ms, IA ≤ 1,5 ms, física ≤ 2,5 ms no PC).
- **Memory**: NOT ASSESSED; fixado na 1ª medição (+30%).
- **Load Time**: troca de cena ≤ 2 s no PC e ≤ 4 s no mobile.
- **Network**: não se aplica (single-player).

## Migration Plan
O protótipo já usa GL Compatibility. Ao entrar o harness, conferir se há algum recurso da lista proibida ligado no
`WorldEnvironment` das cenas existentes (`arena`, região); se houver, desligar numa story de refatoração (D1).

## Validation Criteria
- `regiao_pico` e `luta_pico` no PC de referência com p95 do quadro ≤ 16,67 ms e cada subsistema dentro do teto.
- `troca_cena` ≤ 2 s.
- Draw calls e memória com número registrado aqui, em `project.yaml` e no relatório do `/perf-profile` depois da 1ª
  build do Marco A. Enquanto não houver, o item continua **NOT ASSESSED**, e um gate de desempenho não pode
  dar pass nele.
- Nenhum recurso da lista proibida em `project.godot` ou nas cenas.

## Related
- `docs/architecture/architecture.md` (D11, D12, Orçamentos provisórios, Open Questions)
- ADR-0004 (Fluxo, `--medir`), ADR-0007 (física), ADR-0010 (IA de criatura), ADR-0012 (câmera), ADR-0013
  (percepção)
- `design/gdd/ia-de-criatura.md`, `design/gdd/percepcao-e-furtividade.md`, `design/gdd/tempo-e-clima.md`
