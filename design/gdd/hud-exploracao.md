# HUD de exploração e scanner

> **Status**: Designed (aguardando `/design-review`)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`, sem perguntas a pedido do usuário: decisões tiradas dos GDDs ligados e do protótipo do scan; o resto marcado como PROPOSTA)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (ler o momento e o scan); Leitura no Grande, Fluidez no Pequeno
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

A HUD da exploração mostra o que o explorador precisa para escanear sem lutar: o **visor [ ]** e o painel do **scan**,
o **momento** (período, clima, tempo até a virada), o **Fôlego**, o **ruído/postura**, a **chave ativa** e o **alerta das
criaturas** — o mínimo na tela, aparecendo quando importa.

> **Quick reference** — Layer: `Presentation` · Priority: `MVP` · Key deps: `Percepção e furtividade, Scan por observação`

## Overview

A exploração é furtiva e de observação; a tela não pode ficar poluída. Esta HUD junta, num lugar só, os elementos de
interface que os GDDs de Tempo e clima, Movimento, Percepção, Habilidades, Provocação, Scan e Travessia pediram, e define
onde cada um fica e quando aparece. O protótipo do scan validou a parte mais importante (visor, painel do scan,
textos de registro, ajuda e controles de toque) e mostrou que **feedback é metade da mecânica**.

## Detailed Design

### Core Rules

**Layout** (base 1920×1080, margem 32 px). **Revisado em 2026-12-12** para a direção F + H escolhida pelo William
(`design/ux/hud-regiao-conceitos.md`; conceitos em `docs/gui-conceito/hud-regiao/FH*.jpg`): design limpo com três
níveis de foco. **Nítido**: só o que está em uso agora. **Contexto** (~55%, sem caixa, linhas que somem): navegação e
momento. **Fantasma** (~20%): o que não está em uso. A informação fica perto do que descreve sempre que possível.

1. | Área | Elemento | Quando aparece / foco |
   |---|---|---|
   | Centro horizontal, a 40% da altura (A2) | **Visor**: quatro cantos finos e um ponto; a marcação enche um **arco em volta do visor** | sempre; verde com criatura enquadrada |
   | Na criatura marcada (mundo) | **Anel do scan** em volta dela, com o arco do progresso; **etiqueta em forma de carta** presa por uma linha: nome, um losango por habilidade (cheio = registrada), os favoritos de período/clima (pontos verdes) ou "NO AUGE"; a contagem "longe: some em X s" | com uma criatura marcada; nítido. Substitui o painel do scan no canto (desligado: `BarraScan.mostrar_painel`) |
   | Topo, esquerda | **Objetivo**: losango dourado + título numa linha + dica; linha fina que some para a direita; sem caixa | abre por 8 s quando o objetivo muda (com a dica), depois recolhe para só o título a 55% |
   | Topo, centro | **Bússola**: linha fina que some nas pontas, marcas, letras, Nós (losango ciano), passagens para outras regiões (arco dourado) e, no mais ao centro, a distância e a região a que leva ("???" até a primeira visita; 2026-12-23) | sempre; contexto |
   | Topo, direita | **Momento**: ícone do período com o anel até a virada + ícone do clima; linha que some para a esquerda | sempre; contexto |
   | Sobre o Portal (mundo) | **Marcador do Portal**: losango ciano com a distância, sobre o Nó mais perto que está na tela | a mais de 25 m |
   | Chão em volta do Explorador (mundo) | **Ondas de ruído**: anéis que se abrem, maiores quanto mais ruído; verdes escondido no capim | só com ruído (andando, agachado, correndo) |
   | Ao lado do Explorador (mundo) | **Fôlego**: arco fino, verde → amarelo → vermelho | só abaixo de 100 |
   | Inferior, esquerda | **Furtividade**: folha + "escondido" (ou a postura) e três barrinhas de ruído; linha que some | só agachado, escondido ou correndo |
   | Inferior, direita | **Chave ativa** (direção B, 2026-12-20): um círculo com o ícone do elemento e o verbo ao lado ("Queimar"); embaixo, "Q usar" e "rodinha trocar" (glifos do dispositivo); a recarga escurece o círculo. Sem cartas, sem nome de habilidade, sem as outras chaves | fantasma (~20%) até trocar, usar ou mirar um bloqueio (4 s); aí sobe a 100% |
   | Sobre as criaturas (mundo) | **"?"** dourado com o anel do medidor (Desconfiada); **"!"** vermelho com traços (Alerta) | até 30 m |
   | Bordas da tela | **Pulso na borda** do lado da criatura Desconfiada/Alerta fora da tela (vermelho no Alerta); seta dourada para a marcada | quando fora da tela (até 4) |
   | Sobre bloqueios (mundo) | **Ícone do efeito** que abre, verde/branco (`travessia-e-bloqueios.md`) | ao mirar a até 15 m |
   | Chão (mundo) | **Anel de alvo** da pedra e da chave | pedra: enquanto segura F / Y (arco + anel; soltar arremessa), com o aviso "Interagir (E / X): cancelar" (A2); chave: sempre que pode usá-la |
   | Contextual | Aviso de botão ("Escalar", "Interagir", "Descansar") com o ícone do dispositivo | perto do alvo da ação |

2. **Textos de evento** (flutuam no mundo, 1,6 s; a 60% do tamanho original, `HudExploracao.escala_textos`): "MARCADA!", "REGISTRADO: [habilidade]", "[habilidade] fora da tela: não
   contou", reações da criatura ("notou algo", "investigando...", "vai reagir!", "acostumou...", "acordou!"),
   "toc!"/"ACERTOU!", "ECO DE ÁGUA", "o capim pegou fogo!", recargas ("pedra recarregando"). Todos validados no
   protótipo.
3. **Carta nova** (ao concluir um scan): painel central com a carta (estado em destaque, atributos, traços) e a
   **comparação** com a melhor carta da espécie que o jogador já tem (`scan-por-observacao.md`). Se o scan concluir no
   mesmo quadro da derrota, a conclusão tem prioridade e a carta fica com o jogador; o painel adiado aparece **ao
   chegar ao Salão**, e a carta ganha o selo **NOVA** no Acervo (R12).
4. ~~**Roda de ecos**~~ **Removida em 2026-12-20**: com no máximo 4 chaves, trocar é um toque (RB / rodinha). Ao aprender uma chave, anúncio curto "Nova chave: Queimar" com o ícone.
5. **Ícones por dispositivo**: todo aviso de botão usa o ícone do último dispositivo usado (`entrada-e-controle.md`).
6. **Recolher** (PROPOSTA): sem ameaça, sem marca e parado por 8 s, a HUD esconde a chave, postura e momento (só o visor
   fica); qualquer ação a traz de volta.
7. **Controles de toque** (só se houver versão móvel, fora do MVP, que é PC; R5; validado no protótipo): analógico
   fixo, câmera em qualquer área livre, botões com legenda, CORRER alternável, botão "?" de ajuda.
8. **Avisos de botão da exploração** (A2, `entrada-e-controle.md`): a dica, a ajuda e os avisos seguem o mapa de
   botões: **escanear** = botão esquerdo / RT, **só enquanto mira** (botão direito / LT); depois de marcada, **acompanhar
   não exige mirar**; **provocar** = segurar F / Y para mirar o arco e soltar para arremessar; **cancelar** = Interagir
   (E / X); **travar câmera** = Tab / R3 (R3); **Bestiário** = I / Back (VS; R3). O **Acervo não abre no campo** (R3): a HUD
   nunca sugere abrir o Acervo fora do Salão.

### States and Transitions

| Estado da HUD | Entra quando | Sai quando |
|---|---|---|
| Normal | padrão | — |
| Recolhida | 8 s sem ação, sem ameaça e sem marca | qualquer ação ou ameaça |
| Carta nova | scan concluído sem ameaça; ameaça passou com o painel adiado; ou chegada ao Salão com o painel adiado (R12) | jogador fecha |
| Carta nova adiada (aviso no topo) | scan concluído durante uma ameaça ou no mesmo quadro da derrota (R12) | a ameaça passa (abre o painel) ou o explorador chega ao Salão |
| Pausa / ajuda | Esc / Start / ? | fechar |

### Interactions with Other Systems

| Sistema | Fornece à HUD |
|---|---|
| Scan por observação | progresso de marcação, marcada, habilidades registradas, status, carta nova e comparação |
| Percepção e furtividade | estado de alerta por criatura, escondido |
| Tempo e clima | período, clima, tempo até a virada |
| Movimento do explorador | Fôlego, ritmo |
| Travessia e bloqueios | chaves aprendidas, ativa, recarga, verbo do bloqueio mirado |
| Provocação | ponto de queda, recarga do arremesso |
| Travessia | bloqueio mirado e efeitos que o abrem |
| Entrada e controle | último dispositivo usado; mapa de botões da exploração (A2, R3) |
| Câmera em 3ª pessoa | posição do visor: centro horizontal, a 40% da altura (A2) |
| Fluxo de cenas | chegada ao Salão, que mostra o painel de carta nova adiado (R12) |
| Acervo | selo NOVA na carta recém-escaneada (R12) |

## Formulas

A HUD não define regras numéricas próprias: mostra valores definidos nos GDDs ligados (tempos de marcação, recargas,
alcances). O único valor próprio é o tempo para recolher (8 s, PROPOSTA), um ajuste de apresentação.

## Edge Cases

- **If duas criaturas estiverem em Alerta fora da tela**: uma seta para cada (máximo 4 setas; as mais próximas).
- **If a criatura marcada sair da tela**: seta verde na borda + status "fora da tela".
- **If o jogador usar Q sem nenhuma chave aprendida**: o canto fica vazio e um som curto de "sem chave" toca.
- **If um scan terminar durante uma perseguição**: a carta nova **não** pausa o jogo; aparece como aviso no topo
  ("CARTA NOVA: Brasaurio — AUGE") e o painel completo fica para quando a ameaça passar (o Acervo não abre no campo,
  R3). Se o explorador for derrotado antes, o painel aparece ao chegar ao Salão (R12).
- **If o scan terminar no mesmo quadro da derrota**: a conclusão do scan tem prioridade e a carta fica com o jogador;
  o painel de carta nova aparece ao chegar ao Salão, e a carta tem o selo NOVA no Acervo (R12).
- **If o jogador soltar a mira no meio da marcação**: a barra embaixo do visor esvazia devagar e não zera de uma vez;
  com a criatura já marcada, soltar a mira não muda nada, porque acompanhar não exige mirar (A2).
- **If o jogador cancelar a pedra com Interagir (E / X) enquanto segura F / Y**: o arco e o anel somem e nada é
  arremessado (A2).
- **If muitos textos de evento coincidirem**: empilham até 3; os mais antigos somem primeiro.

## Dependencies

- **Depende de**: Percepção e furtividade, Scan por observação (duras; A1: a HUD depende só dos seus sistemas
  centrais).
- **Usa**: Tempo e clima, Movimento, Habilidades, Provocação, Travessia, Entrada, Câmera (posição do visor, A2), Fluxo de
  cenas (chegada ao Salão, R12), Acervo (selo NOVA, R12).
- **Bidirecionalidade** (A1): os sistemas de jogo acima listam a HUD de exploração como dependente "usa".
- **Dependem deste**: Onboarding (VS), Acessibilidade (Alpha: tamanho de texto, contraste).

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- Paleta e fontes do `docs/gui-conceito.md` (Cinzel nos títulos, Rajdhani nos números, Exo 2 nos textos); verde para
  "conta/registrado", amarelo para "atenção", vermelho para "perigo", dourado para "acionável".
- Todo texto com contorno escuro (legível sobre céu, capim e névoa).
- Sons curtos e distintos: marcar, registrar, fora da tela, alerta, carta nova.

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:hud-exploracao` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- A HUD fala **antes** de o jogador precisar perguntar: a dica de contexto diz o próximo passo; o visor verde confirma
  o enquadramento.
- Nada pisca sem motivo; só o que mudou se anima.

## UI Requirements

Este GDD **é** o requisito de UI da exploração; a especificação de tela vem no `/ux-design` de `design/ux/hud-exploracao.md`.

> **📌 UX Flag — HUD de exploração e scanner**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/scan-por-observacao.md` | Visor, segmentos, textos, carta nova; marcar só mirando (A2); scan × derrota (R12) |
| `design/gdd/camera-terceira-pessoa.md` | Visor no centro horizontal, a 40% da altura (A2) |
| `design/gdd/entrada-e-controle.md` | Botões de mirar, escanear, provocar e cancelar (A2); Tab / R3 e Bestiário em I / Back (R3) |
| `design/gdd/fluxo-de-cenas.md` | Painel de carta nova adiado até o Salão (R12) |
| `design/gdd/pasta.md` | Selo NOVA (R12) |
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções R3, R5, R12, A1, A2 |
| `design/gdd/percepcao-e-furtividade.md` | Ícone ?/!, setas, escondido |
| `design/gdd/tempo-e-clima.md` | Ícones de período/clima, previsão |
| `design/gdd/movimento-do-explorador.md` | Fôlego, ruído |
| `design/gdd/travessia-e-bloqueios.md` | Chaves, verbo do bloqueio |
| `design/gdd/provocacao-e-estimulos.md` | Trajetória, recarga |
| `design/gdd/travessia-e-bloqueios.md` | Ícone do efeito no bloqueio |
| `prototypes/scan-observacao-concept/REPORT.md` | O que foi validado no playtest |
| `docs/gui-conceito.md` | Paleta, fontes, medidas |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. 1–6 e 9–12 automatizáveis (estado de UI); 7–8 playtest/captura.

1. **GIVEN** Fôlego 100, **WHEN** a HUD é desenhada, **THEN** a barra de Fôlego não aparece; com 70, aparece.
2. **GIVEN** uma criatura marcada fora da tela, **WHEN** a HUD é desenhada, **THEN** há uma seta verde na borda apontando para ela.
3. **GIVEN** 8 s parado, sem marca e sem ameaça, **WHEN** o tempo passa, **THEN** a HUD recolhe e o visor continua visível.
4. **GIVEN** um scan concluído com uma criatura em Alerta perseguindo, **WHEN** a carta sai, **THEN** aparece só o aviso no topo, sem pausar.
5. **GIVEN** o jogador usando controle, **WHEN** chega perto de uma borda escalável, **THEN** o aviso mostra o ícone do botão A.
6. **GIVEN** 5 eventos de texto no mesmo segundo, **WHEN** aparecem, **THEN** no máximo 3 ficam visíveis.
7. **GIVEN** um playtest, **WHEN** o jogador escaneia pela primeira vez, **THEN** entende o que fazer só pela dica e pelo painel (como no protótipo).
8. **GIVEN** capturas à noite, na névoa e de dia, **WHEN** comparadas, **THEN** todos os textos e ícones estão legíveis.
9. **(R12) GIVEN** um scan que conclui no mesmo quadro da derrota, **WHEN** o explorador chega ao Salão, **THEN** o painel de carta nova aparece e a carta tem o selo NOVA no Acervo.
10. **(A2) GIVEN** a marcação a 60%, **WHEN** o jogador solta a mira, **THEN** a barra começa a esvaziar devagar e não volta a 0 de uma vez.
11. **(A2) GIVEN** o jogador segurando Y no controle, **WHEN** a HUD é desenhada, **THEN** aparecem o arco e o anel da pedra e o aviso de cancelar com o ícone do botão X.
12. **(A2) GIVEN** a tela em 1920×1080, **WHEN** a HUD é desenhada, **THEN** o centro do visor está em x = 960, y = 432.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| Recolher a HUD após 8 s ajuda ou atrapalha? | Playtest | MVP |
| Previsão do próximo período no visor ou só no Salão? | `/ux-design` | MVP |
| ~~Ícone ?/! e setas no protótipo?~~ **Decidido pelo Claude, 2026-12-12**: o "?" amarelo enche como anel com o medidor; o "!" é vermelho; setas na borda para Desconfiadas/Alerta fora da tela (até 4, as mais perto); Fôlego no centro de baixo só abaixo de 100; postura e ruído (3 barrinhas) no canto inferior esquerdo, verde com "escondido". O "z" de dormindo espera o sono da IA | — | — |
| ~~Ecos e ícone do bloqueio no protótipo~~ **Decidido pelo Claude, 2026-12-12** (versão simples, a interface toda será revista): eco ativo grande no canto inferior direito (ícone do uso de terreno, selo do movimento, anel da recarga de 3 s, nome e usos) e os outros menores com a tecla; sobre o bloqueio mirado a até 15 m, um círculo com borda dourada por efeito que o abre (o alternativo com "ou" e "×2"), verde se um eco equipado serve e branco se não; depois de um eco que não serve, "precisa de:" com o efeito certo por 2 s; textos "ECO DE FOGO" e "CAMINHO ABERTO!" | — | — |
