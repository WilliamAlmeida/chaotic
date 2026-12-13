# HUD da Região: referências e direções de conceito

*Criado: 2026-12-12. Status: briefing para gerar conceitos por IA (Runware) antes de implementar. O HUD atual do
protótipo **não** é a base: é só o que existe hoje. Este documento junta o que o HUD precisa comunicar, como jogos de
referência resolvem o mesmo problema e cinco direções de design bem diferentes, cada uma com o prompt pronto.*

## O que o HUD precisa comunicar (o problema, não a solução atual)

O jogador anda por uma região aberta em 3ª pessoa, se aproxima de criaturas sem ser notado, provoca (pedra, eco) para
elas usarem as habilidades e cada habilidade vista avança o scan. Ele também usa "ecos" (habilidades registradas)
para abrir caminhos bloqueados. O que precisa estar disponível, por ordem de importância no momento:

| Informação | Quando importa | Frequência |
|---|---|---|
| Visor de mira / scanner e o progresso de marcar | mirando uma criatura | o tempo todo durante o scan |
| Progresso do scan (marca + 1–2 habilidades vistas) e o que falta | com criatura marcada | durante o scan |
| Criatura vai usar uma habilidade (aviso de 0,6 s) | criatura marcada prestes a agir | picos curtos |
| Fui notado? (Calma / Desconfiada / Alerta) e de onde | criatura por perto | stealth |
| Meu ruído / postura (agachado, correndo, escondido no capim) | perto de criaturas | stealth |
| Fôlego | correndo, sendo atacado | só abaixo do máximo |
| Eco ativo, os outros 2 e a recarga; como usar/trocar | ao abrir caminho | ocasional |
| O que abre um bloqueio (e se meu eco serve) | mirando um bloqueio | ocasional |
| Direção dos Portais / pontos de interesse | navegando | ocasional |
| Período do dia e clima (afetam o "auge" das criaturas) | escolhendo quando escanear | ocasional |
| Objetivo atual (onboarding) | primeiras horas | ao mudar |
| Carta nova (recompensa do scan) | ao concluir | momento de festa |

Restrições: jogado no controle do Xbox (glifos A/B/X/Y, LB/RB, LT/RT); 1920×1080; estilo 3D toon com contorno
escuro; o visor fica no centro horizontal a 40% da altura; nada de texto longo fixo na tela.

## Referências

| Jogo | O que resolve bem | O que levar |
|---|---|---|
| *Horizon Zero Dawn / Forbidden West* | O **Focus**: scanner como sobreposição holográfica no próprio mundo; partes e fraquezas da máquina marcadas nela. O Forbidden West começa em modo mínimo e tem HUD "dinâmico" que esconde tudo até ser preciso. | Scan diegético (no mundo, não num painel de canto); HUD dinâmico por padrão. |
| *Pokémon Legends: Arceus* | Furtividade no capim alto e iscas para distrair; pontos de pesquisa por capturar sem ser visto; o alvo de arremesso que abre e fecha conforme você se aproxima. | Pesquisa como "caderno de campo"; o indicador de alvo que reage à distância. |
| *Ghost of Tsushima* | Quase sem HUD: o **vento-guia** aponta o destino no próprio cenário; marcos ("weenies") orientam. Objetivo: o jogador olhar o mundo, não a interface. | Navegação diegética; HUD que some quando não há nada a fazer. |
| *Zelda: Breath of the Wild* | Medidor de **ruído** e temperatura pequenos num canto; anel de fôlego **ao lado do personagem**, só quando gasta; modo "Pro" apaga quase tudo. Só mostra a informação quando é necessária. | Fôlego junto do boneco; ruído como medidor simples; modo mínimo. |
| *Monster Hunter World / Wilds* | Insetos-guia que seguem rastros (diegético); estado do jogador agrupado num só canto; ícones de alvo que mudam de cor. | Agrupar o estado do jogador num lugar só. |
| *Persona 5* / *Hades* | Interface com personalidade forte: diagonais, tipografia agressiva, cada elemento com ar de ilustração. | Identidade: o HUD pode ser a cara do jogo, não um painel neutro. |
| *Slay the Spire* / *Hearthstone* | Cartas como objetos físicos em leque, com peso e brilho. | Os ecos são cartas: mostrar como cartas, não bolhas. |

Fontes: [Horizon: dinâmico e mínimo](https://www.gamepressure.com/horizon-forbidden-west/hud/z6f628),
[Horizon: Focus diegético](https://medium.com/@mrgnarchr/horizon-zero-dawns-use-of-diegetic-and-non-diegetic-uis-73f627c21988),
[Arceus: furtividade e iscas](https://www.stuff.tv/?p=839285),
[Ghost of Tsushima: sem waypoints](https://www.androidcentral.com/ghost-tsushima-creative-director-interview),
[Ghost of Tsushima: marcos](https://gamedeveloper.com/design/a-taxonomy-of-weenies-the-landmarks-that-define-i-ghost-of-tsushima-i-),
[BotW: análise de UI](https://gamedeveloper.com/art/a-ui-ux-analysis-of-zelda-breath-of-the-wilds),
[BotW: modo Pro](https://shacknews.com/article/98914/zelda-breath-of-the-wild-hud-pro-mode-gives-you-a-sparse-ui).

## Cinco direções (cada uma é um design diferente, não só outra arrumação)

### A. Lente do Scanner (diegético holográfico)
O HUD **é** o visor do scanner do Explorador. Quase nada fixo na tela: ao mirar, a lente desce (vinheta ciano curva
nas bordas, linhas de varredura), a criatura ganha um contorno holográfico com etiquetas flutuando ao lado dela
(habilidades vistas como slots que acendem, favoritos de período/clima). O progresso de marcar é um anel em volta do
visor. Fora da mira, só uma bússola fina curva no topo. Ecos ficam como três runas no pulso/mochila do boneco.

### B. Caderno de Campo (ilustrado, tinta e pergaminho)
O Explorador é um pesquisador: tudo parece anotado à mão. Objetivo como uma nota presa com fita no canto; o scan como
uma página de caderno que se abre ao lado da criatura, com o esboço dela sendo desenhado traço a traço conforme as
habilidades são vistas; ruído como ondas de tinta saindo dos pés; ícones em pincel. Cores quentes de pergaminho e
tinta sépia, com o ouro do jogo nos destaques.

### C. Mundo Primeiro (mínimo, quase sem HUD)
Tela limpa como *Ghost of Tsushima*: nenhum painel fixo. Direção do Portal mostrada por partículas de luz no vento;
fôlego como um anel fino ao lado do personagem; postura/ruído como ondulações no chão em volta dos pés; aviso de
habilidade como um brilho na própria criatura; ecos como três pontinhos de luz orbitando a mochila. Informação aparece
no mundo, perto de onde importa, e some.

### D. Mesa de Cartas (a identidade do jogo de cartas)
O jogo é sobre cartas; o HUD também. Os três ecos são **cartas** em leque no canto inferior direito (a ativa
levantada, com arte e custo de recarga); escanear é "revelar" uma carta: uma carta virada para baixo aparece ao lado
da criatura e vai se revelando a cada habilidade vista, até virar e voar para a coleção. Molduras de carta douradas,
cantos chanfrados, tipografia de fantasia (Cinzel).

### E. Visor Tático Angular (estilizado, à la *Persona 5* / *Hades*)
Personalidade forte: formas diagonais, recortes em ângulo, contraste alto preto/ouro/ciano, números grandes. Estado do
jogador num único bloco inclinado no canto inferior esquerdo (fôlego, ruído, postura), ecos num bloco espelhado no
direito, alertas que "rasgam" a tela em faixas diagonais quando uma criatura te vê.

## Prompts (para gerar com a captura do jogo como referência)

Imagem de referência: `production/qa/evidence/hud-regiao-base-sem-hud.webp` (o jogo sem HUD). Modelo sugerido:
edição por referência (Nano Banana Pro ou FLUX Kontext) para manter o cenário e só desenhar a interface. Texto do
HUD em inglês ou sem texto; o texto em português entra na engine.

**Base comum (vai no começo de todos):**
> Game UI concept mockup over this exact 3D screenshot of a stylized toon-shaded open-world creature-scanning
> adventure game (third-person, a young explorer with a backpack in a forest). Keep the 3D scene, character and
> camera exactly as in the reference; only design and paint the HUD overlay. 1920x1080, Xbox controller game. The
> HUD must show: a central aiming reticle for a creature scanner; a nearby small cream-colored creature that is
> "marked" with scan progress (2 abilities to observe, 1 done); a detection state for that creature (suspicious);
> the player's stamina; the player's noise/stealth posture (crouched, hidden in tall grass); three equipped "echo"
> abilities with cooldown, one active; a compass/direction toward a portal; time of day and weather; a short
> objective. Professional AAA game UI, clean, readable, not cluttered.

**A. Lente do Scanner:**
> Design direction: diegetic holographic scanner lens like Horizon Zero Dawn's Focus. Curved cyan (#00d2ff)
> holographic vignette at the screen edges, faint scanlines, the creature outlined with a holographic wireframe and
> floating tags beside it (ability slots lighting up, a radial progress ring around the central reticle). A thin
> curved compass arc at the top. Almost nothing fixed on screen; echoes are three small glowing runes on the
> explorer's wrist/backpack. Dark charcoal (#0f1620) and gold (#e8b75a) accents.

**B. Caderno de Campo:**
> Design direction: hand-drawn naturalist field journal. UI elements look inked and painted on parchment: the
> objective is a small note taped in the top-left corner, the scan is a journal page opening beside the creature with
> its sketch being drawn stroke by stroke, noise shown as ink ripples from the explorer's feet, brush-style icons,
> warm sepia ink with gold (#e8b75a) highlights. Charming, illustrated, like Pokémon Legends Arceus meets Okami.

**C. Mundo Primeiro:**
> Design direction: ultra-minimal diegetic HUD like Ghost of Tsushima and Breath of the Wild Pro mode. No fixed
> panels at all. Direction to the portal shown as glowing light particles drifting in the wind; stamina as a thin
> ring next to the explorer; noise as soft rings on the ground around the feet; the creature's suspicion as a small
> glyph above it; three echo abilities as tiny orbiting lights around the backpack. Information lives in the world
> and fades out. Elegant, calm, cinematic.

**D. Mesa de Cartas:**
> Design direction: the HUD is made of collectible cards. The three echo abilities are fanned trading cards in the
> bottom-right corner (active one raised, with illustrated art, gold chamfered frame, cooldown shown as a sweep over
> the card). Scanning reveals a face-down card floating beside the creature that uncovers piece by piece as abilities
> are observed. Gold (#e8b75a) chamfered frames, dark navy (#181a26) panels, fantasy serif titles (Cinzel), like
> Hearthstone and Slay the Spire.

**E. Visor Tático Angular:**
> Design direction: bold stylized angular HUD like Persona 5 and Hades. Diagonal slanted blocks, sharp cut corners,
> high contrast black / gold (#e8b75a) / cyan (#00d2ff), big bold numbers. Player status (stamina, noise, posture)
> in one slanted block bottom-left, echoes in a mirrored block bottom-right, a detection alert slashing across the
> screen as a diagonal banner. Energetic, graphic, full of personality.

## Conceitos gerados (2026-12-12)

Nano Banana 2.1 (Runware), edição sobre a captura sem HUD, 2 variações por direção, 1376×768; custo total ≈ US$ 0,36.
Arquivos em `docs/gui-conceito/hud-regiao/` (`A1`…`E2`). Os textos das imagens são inventados pela IA (e uma
variação do B usou botões de PlayStation): valem o desenho e a organização, não as palavras.

| Direção | O que funciona | O que não funciona |
|---|---|---|
| A. Lente do Scanner | Anel de progresso em volta do visor; etiqueta "marcada" ao lado da criatura; ecos em arco junto do boneco | A moldura ciano nas bordas cobre a tela inteira o tempo todo; ar de ficção científica que não combina com o mundo toon de fantasia |
| B. Caderno de Campo | Personalidade forte; o esboço da criatura que se completa a cada habilidade é ótimo para o scan; ondas de tinta nos pés | Os papéis são grandes e tampam o cenário; muito texto para ler no meio da ação |
| C. Mundo Primeiro | Tela limpa; partículas no vento até o Portal; anéis no chão para o ruído; ícone pequeno sobre a criatura | Sozinho, falta onde ver os ecos e o progresso do scan com clareza |
| D. Mesa de Cartas | É a cara do jogo (cartas); a carta virada que se revela ao lado da criatura; ecos como cartas em leque; leitura fácil | Painéis fixos nos quatro cantos o tempo todo, se ficarem sempre visíveis |
| E. Tático Angular | Muita energia, leitura imediata | Tampa metade da tela; ruído visual demais para um jogo de observação calma |

## Rodada 2: design limpo com hierarquia de foco (2026-12-12)

Pedido do William: design limpo, mas sem esvaziar a tela; muitos elementos podem existir, nenhum com foco total
fora o que está em uso; elementos translúcidos com fade ajudam; o que não é usado o tempo todo fica escondido ou
apagado. Gerado com GPT-Image 2.6 Sunburst (Runware), 1536×864, qualidade alta; custo ≈ US$ 0,12 (3 imagens).

Regra comum aos três: **três níveis de foco**. (1) Nítido: o que está sendo usado agora (visor e progresso do scan na
criatura, aviso de suspeita). (2) Translúcido, ~35–40%, com fade nas bordas: navegação e contexto (bússola, objetivo,
período/clima, furtividade). (3) Fantasma, ~15–25%: o que não está em uso (ecos, Fôlego cheio).

| Conceito | Ideia | Destaques |
|---|---|---|
| F. Camadas de foco (`F-gpt-camadas-de-foco.jpg`) | Cantos tradicionais, mas em vidro fosco e com opacidade por relevância | Etiqueta do scan presa à criatura por uma linha; ecos como 3 cartinhas fantasmas no canto (RB); objetivo numa linha que some para a direita |
| G. Bordas que respiram (`G-gpt-bordas-que-respiram.jpg`) | A informação vive em faixas de degradê escuro que nascem das bordas de cima e de baixo, sem caixas | O centro fica livre; balão pequeno sobre a criatura com 2 pontos; Fôlego como barra fina sob o boneco; ecos em ícones redondos apagados (LB/RB) |
| H. Ancorado no mundo (`H-gpt-ancorado-no-mundo.jpg`) | Cada informação fica perto do que descreve | Ondas no chão para o ruído; arco de Fôlego ao lado do boneco; ecos num arco aos pés (o ativo aceso); marcador do Portal flutuando sobre o próprio Portal com trilha pontilhada no chão |

## Direção escolhida: F + H (2026-12-12)

O William escolheu misturar F e H. Três momentos gerados com o GPT-Image 2.6 Sunburst usando a captura e os
conceitos F e H como referência (≈ US$ 0,18): `FH1-explorando.jpg`, `FH2-escaneando.jpg`, `FH3-notado-eco.jpg`.

- **Cantos em vidro fosco (do F), apagados (~30%)**: objetivo numa linha no canto superior esquerdo que some para a
  direita; bússola fina no topo; período e clima no canto superior direito. Furtividade ("escondido" + barrinhas de
  ruído) no canto inferior esquerdo, só com algo a dizer.
- **No mundo (do H)**: ondas no chão em volta do Explorador para o ruído (maiores ao correr); arco de Fôlego ao lado
  dele, só abaixo do máximo; marcador do Portal sobre o próprio Portal com a distância e trilha pontilhada no chão.
- **Na criatura**: anel de scan com arco de progresso; etiqueta em forma de carta presa por uma linha, com o ícone da
  criatura e um losango por habilidade (cheio = vista); "?" com anel de suspeita, "!" vermelho no Alerta, e um pulso
  vermelho na borda da tela do lado dela.
- **Ecos (do F)**: três cartinhas no canto inferior direito, fantasmas (~15%) até trocar ou usar; aí sobem, a ativa
  levantada com nome e o glifo de usar, recarga como varredura na carta.
- Glifos reais do Input Map no lugar dos inventados pela IA (o "LT" do FH3 é o botão de usar eco, `expl_eco`).

## Próximo passo

Gerar as cinco direções (2 variações cada) sobre a mesma captura, mostrar lado a lado ao William, escolher uma (ou
misturar), e só então reescrever o `hud-exploracao.md` e implementar.
