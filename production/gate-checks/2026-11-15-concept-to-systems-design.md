## Gate Check: Concept → Systems Design

**Date**: 2026-11-15
**Checked by**: gate-check skill (workflow `standard`, review_mode `lean`, team.size `individual`)

### Required Artifacts: 1/1 present (+ 3/3 recomendados)
- [x] `design/gdd/game-concept.md`: existe, com conteúdo completo
- [x] Pilares e anti-pilares no conceito (recomendado no `standard`)
- [x] Visual Identity Anchor "Anime legível": regra em uma linha e 3 princípios com teste (recomendado)
- [x] Protótipo de conceito com PROCEED: `prototypes/scan-observacao-concept/REPORT.md` (recomendado)

Observação: o `artifact-check.sh` da fase Concept lista `design/art/art-bible.md` como ausente. O checklist deste gate não pede art bible, então não entra no veredito.

### Quality Checks: 3/4 passing
- [x] Core loop descrito (4 escalas)
- [x] Público-alvo identificado
- [x] Visual Identity Anchor com regra e ≥ 2 princípios
- [ ] O conceito não passou por `/design-review` (`Status: Draft`)

### Director Panel
- **Technical Director: CONCERNS.** O conceito é viável no Godot 4.7, e a versão instalada (4.7.2) confere com a fixada. Ressalva: o protótipo foi validado em Web/celular com toque, e o alvo era só PC.
- **Producer: CONCERNS.**
  - O MVP de ~6 semanas é otimista para um dev solo hobby: 10 sistemas novos e 3 criaturas com rig. A estimativa dele é de 10 a 14 semanas, com confiança baixa.
  - "Profissional" no conceito × `goal: hobby`.
  - As decisões da revisão cruzada foram tomadas pelo Claude, a pedido do usuário.
  - Há uma pasta solta, `design/gdd/production/`.
- **Painel: 2 de 4** (`workflow: standard`, vindo de `modes.rigor`). As perspectivas criativa e de arte não foram consultadas; o painel completo exige `modes.rigor: full`.

### Blockers
Nenhum.

### Verdict: CONCERNS
Chain-of-Verification: 5 perguntas checadas, 2 delas com ferramenta (o `Status: Draft` e o "profissional" no conceito). Veredito sem alteração.

### Accepted Risks
Aceitos pelo usuário em 2026-11-15 ("Pode continuar"):
1. O conceito não passou por `/design-review`.
2. A plataforma do protótipo diverge da plataforma do jogo. O usuário esclareceu que **o jogo terá suporte a mobile**. Por isso o `project.yaml` passou a ter `targets: [PC, Mobile]` (Mobile depois do MVP) e `touch_support: Partial`. O MVP continua sendo para PC.
3. O prazo de 6 semanas do MVP é otimista para ritmo hobby.
4. Há divergência entre "profissional" e "hobby" no conceito.
5. As resoluções R/A da revisão cruzada foram decididas pelo Claude, por delegação do usuário.

Etapa atualizada para **Systems Design** (`project.yaml` e `production/stage.txt`).
