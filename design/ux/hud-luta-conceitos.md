# HUD da luta: referências e direções de conceito

*Criado: 2026-12-12. Status: briefing para gerar conceitos por IA (Runware) antes de implementar. O HUD atual do
protótipo **não** é a base (memória "interface: não seguir o protótipo"): este documento parte do que a luta precisa
comunicar (`design/gdd/hud-luta.md`), de como outros jogos resolvem o mesmo problema e de cinco direções diferentes.
O HUD da Região (direção F + H, `hud-regiao-conceitos.md`) dá o idioma visual: vidro fosco, linhas finas que somem,
foco só no que está em uso.*

## O que o HUD da luta precisa comunicar

Luta 1 x 1 em 3ª pessoa numa arena, melhor de 3 rodadas de 90 s, jogada no controle do Xbox. O jogador controla uma
criatura; o deck vira uma mão de 3 cartas; a criatura tem 1–2 habilidades inatas; há um equipamento ativo.

| Informação | Leitura | Frequência |
|---|---|---|
| Vida dos dois (com rastro de dano) e escudo | periférica, o tempo todo | sempre |
| Tempo da rodada e placar de rodadas (●○) | olhada rápida | sempre |
| Mão de 3 cartas: botão (LB / Y / RB), custo/efeito curto, recarga, chip de condição aceso quando vale | periférica: "pronta" pela cor e brilho | o tempo todo |
| Habilidades inatas (LT / L3) com recarga | periférica | o tempo todo |
| Equipamento ativo (RT) com recarga | periférica | ocasional |
| Próxima carta do deck; tamanho do deck e descarte | olhada | ocasional |
| Esquiva pronta (B) | periférica | o tempo todo |
| Nome, facção e retrato de cada criatura | identificação | início da luta |
| Selos: INSPIRADO / ABALADO, traço | ocasional | por rodada |
| Banners: LUTEM!, RODADA 2, VITÓRIA, Cenário | momento | eventos |
| Textos no mundo: dano, CRÍTICO, Esquivou!, Duelo! | momento | durante a luta |

Problemas do HUD atual (captura `production/qa/evidence/hud-luta-atual.webp`): os painéis do topo ocupam muito; as
cartas embaixo são caixas cheias de números e texto pequeno (custo, recarga em segundos, efeito); as inatas e o
equipamento viram uma pilha de caixas no canto; linha de texto de controles fixa no canto esquerdo; o centro da tela
(onde a luta acontece) disputa com tudo isso.

## Referências

| Jogo | O que resolve bem | O que levar |
|---|---|---|
| *Street Fighter 6* / *Tekken 8* | Vida grande nos cantos de cima, tempo no centro, medidor de recurso fino sob a Vida; a Vida muda de cor quando está baixa. | Vida e tempo como "moldura" da luta; cor em vez de número. |
| *Kingdom Hearts: Chain of Memories* | Combate em tempo real com cartas: um "carretel" de cartas no canto, os ombros giram o deck, a carta selecionada é jogada com o ataque. | A mão como objeto físico de cartas, lida de relance. |
| *Hearthstone* / *Slay the Spire* | Cartas em leque com peso, brilho quando jogáveis, custo num canto. | Carta "pronta" = brilho; cartas que parecem cartas. |
| *Pokémon Unite* | Só duas habilidades e o ataque, agrupadas perto do polegar, com recarga radial; a interface evita poluição. | Habilidades agrupadas por botão do controle, recarga radial. |
| *Hades* | Habilidades com o botão do controle desenhado no ícone, Vida num canto só, muita personalidade. | Glifo do botão dentro do ícone. |
| *Smash Bros.* | Porcentagem e retrato embaixo, o resto da tela livre para a luta. | Vida e retrato podem ficar embaixo; o topo livre. |

Fontes: [Chain of Memories: carretel de cartas](https://www.khwiki.com/Card_(KHCOM)),
[Chain of Memories: jogabilidade](https://strategywiki.org/wiki/Kingdom_Hearts%3A_Chain_of_Memories/Gameplay),
[Street Fighter 6: HUD](https://srk.shib.live/w/Street_Fighter_6/HUD),
[Street Fighter 6: crítica da HUD](https://dashfight.com/news/street-fighter-6-new-battle-ui-update-leaves-a-lot-to-be-desired-8231),
[Pokémon Unite: barra de ações](https://game8.co/games/Pokemon-UNITE/archives/337106),
[Pokémon Unite: duas habilidades](https://gamerbraves.com/?p=87119).

## Cinco direções

### A. Arena refinada (luta clássica, limpa)
Vida dos dois em barras finas e inclinadas nos cantos de cima, sem painel grande; retrato pequeno num losango; tempo
no centro com os pontos de rodada; a mão de 3 cartas embaixo como cartinhas compactas (arte + glifo), recarga como
varredura; inatas e equipamento como medalhões redondos à direita da mão. Vidro fosco, ouro e ciano.

### B. Mão de cartas em leque (o jogo é de cartas)
A mão é um leque de 3 cartas de verdade no centro de baixo, a pronta levantada e brilhando; as inatas são dois
medalhões dourados nas pontas do leque (LT, L3); a Vida dos lutadores em brasões ornamentados nos cantos de cima;
tempo num octógono pequeno.

### C. Ancorado nos lutadores (como o H da Região)
A Vida de cada criatura fica sob ela no mundo (anel/arco no chão + barra fina flutuante), o topo só com tempo e
rodadas; a mão bem discreta embaixo, que acende quando uma carta fica pronta; o resto translúcido.

### D. Painel do polegar (MOBA / Pokémon Unite)
Ataque, esquiva, inatas e equipamento agrupados num arco no canto inferior direito, cada um com o glifo do botão e
recarga radial; as 3 cartas num arco menor ao lado (LB / Y / RB); Vida dos dois numa barra no topo.

### E. Transmissão de torneio
Visual de transmissão esportiva: uma faixa fina no topo atravessando a tela com os dois nomes, Vidas e o tempo no
meio; um "terço inferior" elegante com a mão; tudo baixo, largo e fino, deixando o meio livre.

## Prompts

Base comum (antes de cada direção), com a captura `production/qa/evidence/hud-luta-base-sem-hud.webp`:
> Edit this exact 3D game screenshot: keep the arena, both creatures and the camera exactly, and paint a professional
> game HUD overlay on top. Game: stylized toon-shaded 3D creature fighting game where your deck becomes a hand of
> cards, Xbox controller, 16:9. Player creature: golden bird "Aerisca" (Nomads of the Sand), 215/250 HP. Opponent:
> crystal creature "Prismolito" (Rock Hive), 195/270 HP. Round 1, timer 01:26, best of 3 rounds. The HUD must show:
> both health bars with a damage trail, both names and small portraits, the round timer and round pips, a hand of 3
> attack cards on LB / Y / RB with cooldown and one card glowing ready, 2 innate creature abilities on LT and L3 with
> radial cooldown, an equipment ability on RT, dodge ready on B, deck count and next card. Clean, readable, premium
> AAA, minimal text, use Xbox button glyphs. Visual language: frosted dark navy glass (#181a26), thin gold lines
> (#e8b75a), cyan (#00d2ff) only on what is ready or active, alert red (#ff455e) for low health.

Cada direção acrescenta o parágrafo dela (ver o pedido no Runware).

## Conceitos gerados (2026-12-12)

GPT-Image 2.6 Sunburst (Runware), edição sobre a captura sem HUD com o conceito aprovado da Região
(`docs/gui-conceito/hud-regiao/FH2-escaneando.jpg`) como referência de estilo; 1536×864, qualidade alta; custo
≈ US$ 0,25 (5 imagens). Arquivos em `docs/gui-conceito/hud-luta/`. A IA redesenhou um pouco as criaturas e
inventou textos e números: valem a organização e o desenho do HUD.

| Direção | O que funciona | O que não funciona |
|---|---|---|
| A. Arena refinada | Topo limpo (Vida fina, retrato no losango, tempo no octógono com pontos de rodada); cartas com arte e glifo; inatas, equipamento e esquiva como medalhões redondos à direita; deck e próxima carta à esquerda | A faixa de baixo escurece a parte de baixo inteira da tela |
| B. Mão em leque | As cartas parecem cartas de verdade, com custo e recarga; inatas como medalhões nas pontas do leque; tudo bem legível | O conjunto de baixo é grande e cobre a arena perto do jogador |
| C. Ancorado nos lutadores | Vida do oponente presa a ele e anel de Vida no chão sob o jogador; topo quase vazio; cartas fantasmas que acendem quando prontas | Duas leituras da Vida do jogador (anel e barra) é redundante |
| D. Painel do polegar | Ataque, esquiva, inatas e equipamento em volta do polegar direito, como no controle; cartas logo ao lado | Fica com cara de jogo de celular; o canto direito pesa |
| E. Transmissão de torneio | Muito limpo, cartas com nome legível, centro livre | Visual de transmissão esportiva, menos fantasia; as faixas largas tampam o chão |

## Direção escolhida: A + C (2026-12-12)

O William escolheu misturar A e C. Três momentos gerados com o GPT-Image 2.6 Sunburst usando a captura e os
conceitos A e C como referência (≈ US$ 0,18): `AC1-meio-da-rodada.jpg`, `AC2-vida-baixa.jpg`, `AC3-rodada-2.jpg`.

- **Topo (do A)**: Vida fina e inclinada de cada lutador com rastro de dano e o valor; retrato pequeno num losango
  dourado; nome em cima; tempo num octógono pequeno no centro, "RODADA N" acima e os pontos de rodada embaixo. Selos
  (INSPIRADO, ABALADO, traço) como chips dourados sob a Vida do jogador.
- **No mundo (do C)**: a Vida do oponente também flutua sobre ele, com o nome, presa por uma linha.
- **Mão (do C)**: 3 cartas com arte e o glifo (LB / Y / RB); fantasmas com a varredura da recarga, a pronta acende
  em ciano e sobe.
- **Medalhões (do A)**: inatas (LT, L3), equipamento (RT) e esquiva (B) em círculos com recarga radial e o glifo;
  ciano quando prontos.
- **Deck (do A)**: contador e a próxima carta no canto inferior esquerdo.
- **Sem faixa escura embaixo**: só um degradê bem leve.
- **Perigo**: Vida baixa fica vermelha e pulsa, borda do retrato vermelha, vinheta vermelha leve nos cantos.
- **Início de rodada**: banner central em faixa de vidro com moldura dourada ("RODADA 2" + a mudança da arena); a
  parte de baixo apagada até "LUTEM!".
