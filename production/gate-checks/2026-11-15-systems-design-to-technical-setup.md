## Gate Check: Systems Design → Technical Setup

**Date**: 2026-11-15
**Checked by**: gate-check skill (workflow `standard`, review_mode `lean`, team.size `individual`)

### Required Artifacts: 2/3
- [x] `design/gdd/systems-index.md` com os sistemas do MVP enumerados (21)
- [ ] **Todos os GDDs do MVP passam no `/design-review` individual.** Os 21 existem, mas **nenhum foi revisado**
  (Progress Tracker: "Design docs reviewed: 0", nenhum Approved).
- [x] Relatório da revisão cruzada (`design/gdd/gdd-cross-review-2026-11-15.md`; recomendado no `standard`)

### Quality Checks
- [x] Os 21 GDDs têm as 5 seções do `standard` e mais Formulas (`gdd-structure-check.sh`). Player Fantasy e
  Tuning Knobs são opcionais nesse nível.
- [ ] O `/design-review` individual dos GDDs do MVP não foi feito.
- [~] Veredito do `/review-all-gdds`: o último formal é **FAIL**. Os achados foram todos resolvidos e conferidos por
  uma leitura independente, mas a revisão não foi rodada de novo (CONCERNS).
- [x] Os problemas de consistência apontados foram resolvidos (R1–R15, A1–A8).
- [x] As dependências estão mapeadas e batem nos dois sentidos (conferido depois das correções).
- [x] O tier MVP está definido.
- [~] Sobram referências desatualizadas nas "Next Steps" do `systems-index.md` (o protótipo do scan e a revisão
  da enumeração aparecem como pendentes, mas já foram feitos).

### Director Panel (2 de 4, `workflow: standard`; as perspectivas criativa e de arte não foram consultadas)
- **Technical Director: CONCERNS.** Os GDDs bastam para arquitetar: as fórmulas e as máquinas de estado são
  implementáveis, os contratos estão explícitos e o determinismo está previsto. Pendências:
  - o item de `/design-review` não foi cumprido;
  - a revisão cruzada não foi rodada de novo;
  - há 4 `INTENT UNKNOWN` que afetam a arquitetura (empate de iniciativa e teto de 100, Pausa × Esc, nomes de
    gatilhos de passivas, inclinação da câmera no voo);
  - falta declarar na arquitetura que o GDD manda sobre o código do protótipo;
  - as 15 passivas só existem no código e precisam virar uma tabela de dados;
  - faltam orçamentos de desempenho, que passam a ser obrigatórios com o alvo Mobile;
  - riscos de engine: Jolt no ring-out e no empurrão, GL Compatibility no mobile, navegação para 12+ criaturas.
- **Producer: CONCERNS.**
  - Mesmo item de `/design-review`.
  - Revisar os 21 GDDs custa de 10 a 20 h. A recomendação dele é revisar só os 6 de base: `dados-de-cartas`,
    `atributos-e-estado`, `combate-na-rede`, `poderes-assinatura`, `ia-de-criatura` e `scan-por-observacao`.
  - Rodar de novo o `/review-all-gdds`.
  - Recalibrar o prazo do MVP para 10 a 14 semanas.
  - O peso da documentação (470 KB) é alto.

### Blockers
1. **Os GDDs do MVP não passaram pelo `/design-review` individual.** É item obrigatório do gate, e o nível
   `standard` não o relaxa. Para resolver, rode `/design-review design/gdd/[sistema].md` (o ideal é numa sessão
   nova) em cada GDD do MVP, até o veredito ser APPROVED ou NEEDS MINOR REVISION com as correções feitas.

### Recommendations
- Comece pelos 6 GDDs de base indicados pelos dois diretores e siga a ordem de design do índice.
- Depois das revisões, rode de novo o `/review-all-gdds` para ter um veredito formal que não seja FAIL.
- Atualize as "Next Steps" do `systems-index.md`.
- Ao fim de cada revisão, decida os `INTENT UNKNOWN` apontados pelo diretor técnico.
- Leve para o Technical Setup: a declaração de que o GDD manda sobre o protótipo, as passivas como dados, os
  orçamentos de desempenho (PC e depois Mobile) e uma ADR de física com Jolt.
- Recalibre o prazo do MVP no `game-concept.md`.

### Verdict: FAIL
Um artefato obrigatório não foi cumprido. Os dois diretores deram CONCERNS, nenhum deu NOT READY.
Chain-of-Verification: 5 perguntas checadas, 2 delas com ferramenta (o Progress Tracker mostra "reviewed 0", e uma
busca por "Approved" nos GDDs não achou nenhum). Veredito sem alteração.

A etapa continua em **Systems Design**. Um FAIL não pode ser contornado para avançar a etapa.

### Dispensa do usuário (2026-11-16)
O usuário decidiu **pular o `/design-review` individual** ("pode pular a revisão") e pediu para seguir até o
código. Isso é uma decisão dele, tomada fora do gate, que continua com veredito FAIL. A etapa foi mudada para
**Technical Setup** por essa decisão. Riscos aceitos:
- erros de design individuais dos GDDs vão aparecer nas ADRs ou na implementação;
- o `/review-all-gdds` não foi rodado de novo.
