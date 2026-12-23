# Plano: Salão da Rede expandido (núcleo + 4 extensões)

*Criado em 2026-12-20, a partir da imagem de conceito `salao-expandido-conceito.jpg` (nesta pasta), que parte da
vista aérea do Salão do plano de finalização v1 (G1). Decisões do William na mesma data.*

## A ideia

O átrio circular de hoje vira o **núcleo**, com o Portal ao norte. Quatro extensões temáticas se ligam a ele por
pontes, mantendo o cel shading low-poly, o fundo índigo e as placas das estações:

| Extensão | Onde (ângulo da ponte) | O que é | Função de jogo (estação) |
|---|---|---|---|
| **Arena de Desafios** | nordeste (120°), atrás do Desafiar | miradouro redondo com braseiros, estandartes e selos no chão | as **bases dos 6 rivais** (desafiar direto pela base) |
| **Observatório do Portal** | norte (180°), atrás do Portal | escada até um terraço 3 m acima, esfera armilar, telescópio, obeliscos | **Portal** (`Saida`): a saída para a Região; com 2+ destinos liberados abre o "Para onde?" |
| **Anexo de Treino** | noroeste (240°), atrás do Treino | plataforma aberta com tatame, bonecos, alvos, suportes de armas | **Treino**: fala-se com a **Treinadora Nara**, que abre a Sala de Treino |
| **Claustro do Acervo** | sudoeste (300°), atrás do Acervo | pátio com colunata, estantes, mesas de consulta, lanternas, tapete | **Pasta**: o Acervo, no centro; no canto, **Consulta**: o Bestiário (que também fica na Pausa) |

Ilhotas, pedras flutuantes e cristais ficam **só como paisagem ao longe**: as pontes são o único caminho entre o
núcleo e as extensões. O núcleo não tem estações: só quatro portões, um por ponte.

## Decisões (2026-12-22, depois de o William jogar o greybox)

- **Sem repetição no núcleo**: saem o Treino, o Acervo e o Portal grande. Cada função fica só na extensão dela.
- **Portões**: todas as pontes ganham o portão do Desafiar (véu, braseiros, emblema, placa), cada um com a sua cor:
  Desafiar (espadas), Portal (redemoinho), Treino (alvo), Acervo (leque de cartas). Função `portao()` do gerador.
- **Arena**: o holograma fica no meio das bases e mostra a criatura do rival de quem se chega perto (rival ainda não
  encontrado: marcador vazio). Desafia-se **falando com o rival**, não com o projetor. A tela antiga da escada
  (`EscadaRede`) saiu; a lista dos rivais virou consulta na Pausa (`tela-rivais.md`).
- **Mesa do Portal**: bacia com o redemoinho do Portal deitado e Teralume em miniatura girando em cima.
- **Claustro**: o altar com o fichário e as cartas girando no centro; o livro simples do Bestiário no canto.
- **Chegada** em z = 10,5 (era 5,5), para os quatro portões caberem na primeira vista. O do Acervo aparece de lado.
- **Volta da luta**: quem sai de uma luta (pelo Resultado ou pela Pausa) reaparece na frente do rival, na Arena; do
  treino, na frente da treinadora com a tela aberta (`Fluxo.voltar_da_luta`, `Salao.configurar`).
- **Setas de luz** passam pelos portões e pontes (`CaminhoExtensoes`, marcadores `Caminho/P*` de cada extensão).

## Polimento (2026-12-22, noite)

- **Arena concêntrica**: projetor, selos e semicírculo das bases ficam todos no centro do piso (antes cada um tinha o
  seu centro, e visto de cima aparecia torto).
- **Exposição de armas** no Anexo: as 8 cartas de Equipamento à direita e 8 armas inspiradas nas criaturas no fundo. Arma
  que o jogador não tem = **holograma do modelo inteiro**; com a carta na coleção, o modelo normal e a placa dourada
  (`ExposicaoEquipamentos`). As 8 das criaturas ainda não são cartas: ficam sempre em holograma.
- **Treinadora Nara** (`NpcSalao`, `dados/npcs/salao/treinadora.tres`): falar com uma placa não fazia sentido para quem
  começa. A primeira conversa explica o Anexo; as outras têm uma fala só; sem carta, ela diz o que falta. A placa ficou
  de enfeite. O losango dourado sobre a cabeça some depois da primeira conversa.
- **Telescópio** (estação `Telescopio`, `TelaTelescopio`): a câmera vai até a ocular, a íris fecha e abre dentro da
  luneta. Move com WASD, setas, os dois analógicos ou o mouse; parada perto de uma ilha, a luneta desliza até ela. Cinco
  ilhas de expansões futuras, sem nome ("???", "Sem registro"): sombria, gelo, engrenagens, cogumelos e a partida.
  Cenas de `ferramentas/gerar_telescopio.py`; ilha nova = uma função e uma linha em `ILHAS`. Funciona sem nenhuma carta.

### As cinco ilhas do telescópio (expansões futuras)

Ideia do William (2026-12-22): ilhas que ainda não existem no jogo, vistas só de longe, para dar curiosidade sobre as
expansões. No jogo **não têm nome**: aparecem como "???" e "Sem registro". Os apelidos abaixo são só de trabalho.
**Desde 2026-12-23, cada ilha é a terra de um povo esquecido** (`design/conteudo/historia-completa.md`): começam apagadas e
paradas (`IlhaTelescopio`), acendem com a história, e na partida um ponto pisca três vezes de tempos em tempos. Nomes,
criaturas e ordem de lançamento continuam em aberto. Da esquerda para a direita:

| Apelido (função e cena) | Clima | O que se vê | Cores |
|---|---|---|---|
| **Sombria** (`sombria`) | assombrada, a mais escura | torre torta de cinco andares com janelas vermelhas acesas, quatro árvores mortas, lápides tortas na frente, morcegos em volta da torre, névoa baixa | roxo quase preto, clarão magenta, janelas vermelhas |
| **Gelo** (`gelo`) | fria e calma | castelo de cinco torres pontudas com vitrais acesos, agulhas de gelo em volta, lago congelado na frente, pingentes embaixo da ilha, neve caindo | branco e azul-claro, clarão azul |
| **Engrenagens** (`engrenagens`) | cidade-máquina, quente | torre do relógio com o ponteiro andando, quatro rodas dentadas girando (uma presa na rocha de baixo), três chaminés com fumaça, casinhas de janela acesa | cobre, latão e ferro, clarão laranja |
| **Cogumelos** (`cogumelos`) | mágica, brilha no escuro | nove cogumelos (o maior, rosa, no meio), riacho de luz que cai em cachoeira pela borda, cipós com gotas acesas, esporos subindo | rosa, verde e roxo sobre verde-azulado, clarão verde |
| **Partida** (`partida`) | tempestade, ruína | ilha rachada em duas metades que balançam separadas, cristal gigante flutuando no meio com um aro, raios até as metades e para o céu, colunas de templo quebradas, destroços flutuando em volta | azul e índigo, raios amarelos, clarão azul-violeta |

- **Onde está**: `prototipo/ferramentas/gerar_telescopio.py` (uma função por ilha; posições em `ILHAS`) gera
  `prototipo/cenas/salao/telescopio/<apelido>.tscn`. Fotos: `production/qa/evidence/salao-telescopio-ilhas.webp`.
- **Quando uma virar região de verdade**: tirar a linha dela de `ILHAS` e criar a região e a ilha da tela "Para onde?"
  (`tela-para-onde.md`); a função daqui serve de ponto de partida para o visual.

## Decisões (2026-12-20)

- **Greybox primeiro.** Cada extensão entra em blocos simples para conferir tamanho, caminhada e câmera; o
  acabamento da imagem vem depois que o William aprovar o greybox.
- **Cada extensão ganha uma função** (tabela acima).
- **Começar pela Arena de Desafios**, que continua o G1 (bases dos rivais). Depois, no mesmo dia, o William pediu
  as outras três.
- **Ilhotas só como decoração**, sem colisão nem caminho com pulo.
- **Arena a 120° e não a 90°**: a 90° o portão e a placa do Desafiar ficavam cortados na beira direita da vista da
  chegada. As outras seguem de 60° em 60°, cada uma atrás da estação do núcleo que combina com ela.

## Estado: as quatro em greybox (2026-12-20)

- Tudo sai de `prototipo/ferramentas/gerar_salao.py`. A tabela `EXTENSOES` dá, para cada uma, o ângulo da ponte, a
  distância do centro do átrio ao centro da plataforma (33 m; 34 m o Observatório), o raio (9 m; 7,5 m o
  Observatório) e a altura do piso (0; 3 m o Observatório). `LARGURA_PONTE` = 4 m e `INCLINACAO_ESCADA` = 24°.
- `base_extensao()` faz o que é comum: piso (camada terreno), casco, borda, mureta de 20 lados sem a entrada (com a
  barreira invisível), pórtico, ponte e, se a plataforma é alta, a escada (degraus sobre uma rampa de colisão que
  chega à altura do terraço 2 cm dentro da borda, para o Explorador não travar). Cada extensão é uma função e uma
  cena: `arena_desafios`, `observatorio`, `anexo_treino`, `claustro_acervo` (`cenas/salao/<nome>.tscn`), instanciadas
  em `Extensoes/<Nome>` no `salao.tscn`.
- No átrio: o vão de cada ponte não tem mureta e a barreira da borda virou dois pedaços em cada vão. Saíram do
  caminho os postes dos flancos do Nó (128°/232° → 140°/220°), um canteiro (288° → 278°) e um poste do fundo
  (308° → 316°); os cristais flutuantes a menos de 15° de uma ponte não são mais gerados.
- `salao.gd`: as estações são as `EstacaoSalao` dentro de `Extensoes` (o nome do nó é o id; `estacao(id)` devolve o
  nó): `pasta`, `treino`, `saida`, `consulta`. Os portões ficam em `Portoes`.
- Testes: `tests/integration/salao/arena_desafios_test.gd` e `extensoes_salao_test.gd` (andar do átrio até cada
  plataforma, subir a escada do Observatório, muretas da ponte e da escada, borda, cada estação acende e abre a tela
  certa, setas pelos portões). Vistos falhando sem as barreiras e sem as estações novas (2026-12-20).
- Evidência: `production/qa/evidence/salao-arena-*.webp` e `salao-ext-*.webp` (`capturar_salao.tscn --
  --so=arena,extensoes`), incluindo `salao-ext-00-aerea-completa.webp` (o Salão inteiro de cima).
- Custo na vista da chegada (2026-12-22): 778 chamadas de desenho, 3,4 ms por quadro nesta máquina.

## Próximas

1. William joga as quatro em greybox e aprova ou pede ajuste de tamanho, caminho e lugar.
2. ~~Refazer a tela "Para onde?"~~ Feito em 2026-12-22: `tela-para-onde.md`.
3. Acabamento visual das extensões aprovadas (braseiros acesos, cascatas de energia, arcos, telescópio de verdade).

## Cuidados

- O `salao.tscn` e as cenas de `cenas/salao/` saem do gerador: **mudança à mão nelas se perde**. Desde 2026-12-22 o
  gerador bate de novo com todas (placa "Acervo", `Sonar` do Explorador) e pode ser rodado inteiro.
- `estacao_saida.tscn` não é mais usada no Salão, mas é o **Portal das regiões** (`cenas/mundo/no_teralume.tscn`).
