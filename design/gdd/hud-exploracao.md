# HUD de exploração e scanner

> **Status**: Designed (aguardando `/design-review`)
> **Author**: William + Claude (`/design-system`, sem perguntas a pedido do usuário: decisões tiradas dos GDDs ligados e do protótipo do scan; o resto marcado como PROPOSTA)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Momento Capturado (ler o momento e o scan); Leitura no Grande, Fluidez no Pequeno
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

A HUD da exploração mostra o que o explorador precisa para escanear sem lutar: o **visor [ ]** e o painel do **scan**,
o **momento** (período, clima, tempo até a virada), o **Fôlego**, o **ruído/postura**, os **ecos** e o **alerta das
criaturas** — o mínimo na tela, aparecendo quando importa.

> **Quick reference** — Layer: `Presentation` · Priority: `MVP` · Key deps: `Percepção e furtividade, Scan por observação`

## Overview

A exploração é furtiva e de observação; a tela não pode ficar poluída. Esta HUD junta, num lugar só, os elementos de
interface que os GDDs de Tempo e clima, Movimento, Percepção, Poderes, Provocação, Scan e Travessia pediram, e define
onde cada um fica e quando aparece. O protótipo do scan validou a parte mais importante (visor, painel do scan,
textos de registro, ajuda e controles de toque) e mostrou que **feedback é metade da mecânica**.

## Detailed Design

### Core Rules

**Layout** (base 1920×1080, margem 32 px; `docs/gui-conceito.md`)

1. | Área | Elemento | Quando aparece |
   |---|---|---|
   | Centro, a 40% da altura | **Visor [ ]** (`camera-terceira-pessoa.md`) | sempre; verde com criatura enquadrada ou marcada; barra de marcação embaixo |
   | Topo, centro | **Painel do scan**: segmentos `[Marca] [Poder 1] [Poder 2]`, barra e linha de status | com uma criatura marcada ou marcando; recolhe para só os segmentos sem atividade por 5 s |
   | Topo, esquerda | **Momento**: ícone de período + ícone de clima + anel de tempo até a virada | sempre (discreto) |
   | Abaixo do painel do scan | **Dica de contexto** (uma frase) | quando há algo a fazer ("Ela te viu! ...", "Marque a criatura...") |
   | Inferior, centro | **Fôlego** (barra) | só abaixo de 100 |
   | Inferior, esquerda | **Postura/ruído**: ícone agachado/andar/correr + "escondido" | sempre (discreto) |
   | Inferior, direita | **Ecos**: eco ativo grande + 2 equipados menores, com recarga de 3 s | sempre |
   | Sobre as criaturas (mundo) | **Ícone de alerta** ?/! (`percepcao-e-furtividade.md`) | Desconfiada / Alerta / dormindo (z) |
   | Bordas da tela | **Setas** para criaturas Desconfiadas/Alerta fora da tela; seta verde para a criatura marcada | quando fora da tela |
   | Sobre bloqueios (mundo) | **Ícone do efeito** que abre, verde/branco (`travessia-e-bloqueios.md`) | ao mirar a até 15 m |
   | Chão (mundo) | **Anel de alvo** da pedra e do eco | sempre que pode arremessar |
   | Contextual | Aviso de botão ("Escalar", "Interagir", "Descansar") com o ícone do dispositivo | perto do alvo da ação |

2. **Textos de evento** (flutuam no mundo, 1,6 s): "MARCADA!", "REGISTRADO: [poder]", "[poder] fora da tela: não
   contou", reações da criatura ("notou algo", "investigando...", "vai reagir!", "acostumou...", "acordou!"),
   "toc!"/"ACERTOU!", "ECO DE ÁGUA", "o capim pegou fogo!", recargas ("pedra recarregando"). Todos validados no
   protótipo.
3. **Carta nova** (ao concluir um scan): painel central com a carta (estado em destaque, atributos, traços) e a
   **comparação** com a melhor carta da espécie que o jogador já tem (`scan-por-observacao.md`).
4. **Seletor radial de ecos** (segurar LB / Q): 3 fatias com ícone e nome; tempo a 30% (`poderes-assinatura.md`).
5. **Ícones por dispositivo**: todo aviso de botão usa o ícone do último dispositivo usado (`entrada-e-controle.md`).
6. **Recolher** (PROPOSTA): sem ameaça, sem marca e parado por 8 s, a HUD esconde ecos, postura e momento (só o visor
   fica); qualquer ação a traz de volta.
7. **Controles de toque** (só se houver versão móvel; validado no protótipo): analógico fixo, câmera em qualquer área
   livre, botões com legenda, CORRER alternável, botão "?" de ajuda.

### States and Transitions

| Estado da HUD | Entra quando | Sai quando |
|---|---|---|
| Normal | padrão | — |
| Recolhida | 8 s sem ação, sem ameaça e sem marca | qualquer ação ou ameaça |
| Carta nova | scan concluído | jogador fecha |
| Seletor de ecos | segurar LB / Q | soltar |
| Pausa / ajuda | Esc / Start / ? | fechar |

### Interactions with Other Systems

| Sistema | Fornece à HUD |
|---|---|
| Scan por observação | progresso de marcação, marcada, poderes registrados, status, carta nova e comparação |
| Percepção e furtividade | estado de alerta por criatura, escondido |
| Tempo e clima | período, clima, tempo até a virada |
| Movimento do explorador | Fôlego, ritmo |
| Poderes-assinatura | ecos equipados, ativo, recargas |
| Provocação | ponto de queda, recarga do arremesso |
| Travessia | bloqueio mirado e efeitos que o abrem |
| Entrada e controle | último dispositivo usado |

## Formulas

A HUD não define regras numéricas próprias: mostra valores definidos nos GDDs ligados (tempos de marcação, recargas,
alcances). O único valor próprio é o tempo para recolher (8 s, PROPOSTA), um ajuste de apresentação.

## Edge Cases

- **If duas criaturas estiverem em Alerta fora da tela**: uma seta para cada (máximo 4 setas; as mais próximas).
- **If a criatura marcada sair da tela**: seta verde na borda + status "fora da tela".
- **If o jogador abrir o seletor de ecos sem ecos equipados**: o seletor mostra "Equipe ecos na Pasta (Salão)".
- **If um scan terminar durante uma perseguição**: a carta nova **não** pausa o jogo; aparece como aviso no topo
  ("CARTA NOVA: Brasaurio — AUGE") e o painel completo fica para quando a ameaça passar ou o jogador abrir a Pasta.
- **If muitos textos de evento coincidirem**: empilham até 3; os mais antigos somem primeiro.

## Dependencies

- **Depende de**: Percepção e furtividade, Scan por observação (duras); usa Tempo e clima, Movimento, Poderes,
  Provocação, Travessia, Entrada.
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
| `design/gdd/scan-por-observacao.md` | Visor, segmentos, textos, carta nova |
| `design/gdd/percepcao-e-furtividade.md` | Ícone ?/!, setas, escondido |
| `design/gdd/tempo-e-clima.md` | Ícones de período/clima, previsão |
| `design/gdd/movimento-do-explorador.md` | Fôlego, ruído |
| `design/gdd/poderes-assinatura.md` | Ecos, seletor radial |
| `design/gdd/provocacao-e-estimulos.md` | Trajetória, recarga |
| `design/gdd/travessia-e-bloqueios.md` | Ícone do efeito no bloqueio |
| `prototypes/scan-observacao-concept/REPORT.md` | O que foi validado no playtest |
| `docs/gui-conceito.md` | Paleta, fontes, medidas |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. 1–6 automatizáveis (estado de UI); 7–8 playtest/captura.

1. **GIVEN** Fôlego 100, **WHEN** a HUD é desenhada, **THEN** a barra de Fôlego não aparece; com 70, aparece.
2. **GIVEN** uma criatura marcada fora da tela, **WHEN** a HUD é desenhada, **THEN** há uma seta verde na borda apontando para ela.
3. **GIVEN** 8 s parado, sem marca e sem ameaça, **WHEN** o tempo passa, **THEN** a HUD recolhe e o visor continua visível.
4. **GIVEN** um scan concluído com uma criatura em Alerta perseguindo, **WHEN** a carta sai, **THEN** aparece só o aviso no topo, sem pausar.
5. **GIVEN** o jogador usando controle, **WHEN** chega perto de uma borda escalável, **THEN** o aviso mostra o ícone do botão A.
6. **GIVEN** 5 eventos de texto no mesmo segundo, **WHEN** aparecem, **THEN** no máximo 3 ficam visíveis.
7. **GIVEN** um playtest, **WHEN** o jogador escaneia pela primeira vez, **THEN** entende o que fazer só pela dica e pelo painel (como no protótipo).
8. **GIVEN** capturas à noite, na névoa e de dia, **WHEN** comparadas, **THEN** todos os textos e ícones estão legíveis.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| Recolher a HUD após 8 s ajuda ou atrapalha? | Playtest | MVP |
| Previsão do próximo período no visor ou só no Salão? | `/ux-design` | MVP |
