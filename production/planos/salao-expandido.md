# Plano: Salão da Rede expandido (núcleo + 4 extensões)

*Criado em 2026-12-20, a partir da imagem de conceito `salao-expandido-conceito.jpg` (nesta pasta), que parte da
vista aérea do Salão do plano de finalização v1 (G1). Decisões do William na mesma data.*

## A ideia

O átrio circular de hoje vira o **núcleo**, com o Portal ao norte. Quatro extensões temáticas se ligam a ele por
pontes, mantendo o cel shading low-poly, o fundo índigo e as placas das estações:

| Extensão | Onde (ângulo da ponte) | O que é | Função de jogo (estação) |
|---|---|---|---|
| **Arena de Desafios** | nordeste (120°), atrás do Desafiar | miradouro redondo com braseiros, estandartes e selos no chão | as **bases dos 6 rivais** (desafiar direto pela base) |
| **Observatório do Portal** | norte (180°), atrás do Portal | escada até um terraço 3 m acima, esfera armilar, telescópio, obeliscos | **Mapa**: o "Para onde?" a qualquer hora |
| **Anexo de Treino** | noroeste (240°), atrás do Treino | plataforma aberta com tatame, bonecos, alvos, suportes de armas | **Tatame**: a Sala de Treino |
| **Claustro do Acervo** | sudoeste (300°), atrás do Acervo | pátio com colunata, estantes, mesas de consulta, lanternas, tapete | **Consulta**: o Bestiário |

Ilhotas, pedras flutuantes e cristais ficam **só como paisagem ao longe**: as pontes são o único caminho entre o
núcleo e as extensões. As estações do núcleo (Acervo, Desafiar, Treino, Saída) continuam onde estavam e fazem o
mesmo de antes; as das extensões são entradas a mais, no lugar temático.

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
- Desafiar: no eixo da ponte da Arena (7,8; −4,5), virado para o centro. As bases dos rivais ficam no miradouro
  (marcador `Bases`; `BasesRivais.LUGARES` ainda aceita o lugar antigo).
- `salao.gd`: as estações das extensões são as `EstacaoSalao` dentro de `Extensoes` (o nome do nó é o id): `mapa`
  abre o "Para onde?" com a origem no último Portal, `tatame` abre a Sala de Treino (travado até o 1º scan, como o
  Treino), `consulta` abre o Bestiário (`abrir_bestiario()`).
- Testes: `tests/integration/salao/arena_desafios_test.gd` e `extensoes_salao_test.gd` (andar do átrio até cada
  plataforma, subir a escada do Observatório, muretas da ponte e da escada, borda, cada estação acende e abre a tela
  certa, Tatame travado sem scan). Vistos falhando sem as barreiras e sem as estações novas.
- Evidência: `production/qa/evidence/salao-arena-*.webp` e `salao-ext-*.webp` (`capturar_salao.tscn --
  --so=arena,extensoes`), incluindo `salao-ext-00-aerea-completa.webp` (o Salão inteiro de cima).
- Custo na vista da chegada, com as quatro: 718 chamadas de desenho, 3,4 ms por quadro (~297 qps sem V-Sync) nesta
  máquina.

## Próximas

1. William joga as quatro em greybox e aprova ou pede ajuste de tamanho, caminho e lugar.
2. Decidir se as estações do núcleo continuam lá junto das das extensões ou se passam a ser só as das extensões.
3. Acabamento visual das extensões aprovadas (braseiros acesos, cascatas de energia, arcos, telescópio de verdade).

## Cuidados

- O `salao.tscn` e as cenas de `cenas/salao/` saem do gerador: **mudança à mão nelas se perde** na próxima
  geração. Em 2026-12-20 o gerador já não batia com `estacao_pasta.tscn` (placa "Acervo" feita à mão),
  `estacao_saida.tscn` e `cenas/mundo/explorador.tscn` (nó `Sonar` feito à mão). Por isso, até levar essas mudanças
  para o gerador, gere só as extensões e o salão:
  `python prototipo/ferramentas/gerar_salao.py arena observatorio anexo claustro salao`.
