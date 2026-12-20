# Pendências dos modelos de criaturas

Lista do que ficou diferente do conceito do Gemini (`<id>/ref/conceito_gemini.jpeg`) em cada
versão refeita. Fica para um reajuste futuro.

**Decisão (2026-12-20):** o Tripo (via Runware) tende a acertar forma e textura de uma vez, mas é
pago. Por enquanto seguimos com Blender por código. Só usar o Tripo quando o William pedir.

Evidências em `production/qa/evidence/<id>-v2-comparacao.webp` (conceito × v2 × atual) e
`<id>-v2-godot.webp`.

## No jogo

### Fumarel (`prototipo/modelos/fumarel/fumarel.glb`, v3)
- Juba ainda atravessa os espinhos do pescoço na pose de repouso.

## Versões de comparação (galeria, ainda não estão no jogo)

### Velamar v3 (`velamar_v3`)
- Aparece uma pontinha branca entre as pernas.
- Em alguns clipes as mãos atravessam os leques da cabeça.
- Ainda não foi vista dentro do jogo.

### Prismolito v2 (`prismolito_v2`)
- Ficou próximo do conceito depois da segunda passada. Nenhum problema grande anotado.

### Talhuno v2 (`talhuno_v2`)
- Rachaduras saem âmbar-amarelado no Godot: o brilho do shader clareia o laranja.
- Blocos mais retos e geométricos que as pedras arredondadas do conceito.
- Punho é uma caixa de dedos, menos orgânico.

### Nacarim v2 (`nacarim_v2`)
- Braços finos e dobrados, meio robóticos; mãos pequenas parecendo garras.
- Mangas de membrana parecem lâminas rígidas.
- No Godot a concha fica quase branca (o brilho apaga os tons pastel).
- Tentáculos e pescoço mais curtos que no conceito (limite do esqueleto atual).
- Concha de lado é uma placa fina, não a "lente" grossa do conceito.
- Faixa dos ombros é um tubo rígido, em vez de drapeado.
- Véu opaco, sem translucidez; sino um pouco mais largo e baixo.

### Miralume v2 (`miralume_v2`)
- Tronco e ombreiras mais robustos que o corpo esguio do conceito.
- No Godot a máscara do rosto sai quase branca e os olhos ficam pequenos.
- Asas opacas, sem transparência (o alfa da cor é usado pelo brilho).
- Ondas de calor do cachecol e da cauda saem como facetas, não linhas suaves.
- Auréola mais perto da cabeça que no conceito (de lado ela flutua mais longe).
- Um par de barbatanas a mais na cauda.

### Dunamonte v2 (`dunamonte_v2`)
- Placas da carapaça são retângulos chanfrados em anéis regulares; nas costas lembra uma grade,
  não o mosaico irregular do conceito.
- De frente, a cauda aparece pendurada entre as pernas (no conceito ela fica atrás).
- Na pose "conjurar" (3/4) aparece um pouco do oco escuro da carapaça atrás do braço.
- Cabeça menos avançada que no desenho de lado (osso `Head` curto).
- No Godot a gema do peito fica bem clara (brilho do shader ×1,8).
- Filetes de areia são fitas sobre as placas, não areia caindo.
- Bem maior que o modelo atual: o espinho do topo chega a ~2,5 m. Conferir a escala no jogo.
- O esqueleto não tem ossos de cauda: a cauda está presa ao `Hips` e não balança.

### Braseonte v2 (`braseonte_v2`)
- Rosto lê mais como javali/porco que como gorila (focinho achatado, testa baixa).
- Corpo bem curvado pela pose do esqueleto; o conceito de frente é mais ereto, cabeça mais alta.
- Fissuras sorteadas saem como marquinhas em "Y" soltas; no conceito são veios contínuos.
- Chamas dos punhos são espetos laranja e os dedos ficaram pouco definidos (tachas pretas viram bolinhas).
- Sem fumaça nas crateras (melhor como partícula no jogo).
- Ombreiras com mais ouro na lateral que o conceito.

### Aerisca v2 (`aerisca_v2`)
- Ficou muito próxima do conceito (asas, crista, cores no Godot).
- De lado, no clipe "parado", flâmulas da cauda e pés pendem na vertical; no conceito a cauda vai
  comprida para trás e a garra fica fechada em gancho.
- Flâmulas mais curtas (1,02 m × ~1,4 m) e envergadura menor (~3,3 m × ~3,7 m) para manter a escala.
- Parte das flâmulas além do `Tail5` é rígida.
- No planeio (clipe "andar") a asa fica levemente caída (bordo de fuga inclinado 30° no repouso).
- Sem as pedrinhas flutuantes (seriam efeito) e sem os riscos em V do peito.

### Cindravil v2 (`cindravil_v2`)
- Cabeça comprida, achatada e lisa: de lado lembra focinho de rato/urso; no conceito é cunha de
  dragão com escamas e crista. Pescoço curto e cabeça baixa (limite do esqueleto).
- Fissuras de lava formam uma malha hexagonal regular e grossa (lembra girafa); no conceito são
  linhas finas e irregulares.
- Raios são zigue-zagues brancos chapados colados no corpo; no conceito são azul-claros e soltos no ar.
- Chamas mais geométricas e crista mais baixa e uniforme; o colar de fogo em volta da cabeça
  parece juba de leão de frente.

### Abissarca v2 (`abissarca_v2`)
- Pernas são pilares retos e facetados; no conceito são roliças e musculosas, com pintas redondas
  (aqui as pintas são por face e saem triangulares).
- Plastrão da frente parece caixas empilhadas.
- Faixa turquesa sob o casco aparece mais que no conceito.
- Maior que o atual: casco ~1,7 m e espinhos ~1,95 m (atual ~1,5 m). Conferir a escala no jogo.
- Casco rígido no `Spine` (não acompanha o quadril); cabeça gira perto do queixo.
- Âncora da cauda de lado parece só uma ponta; corrente não dá a volta no casco.
- Escudos das costas um pouco regulares.

## Ainda não refeitas (conceito pronto)

Cinzalar, Craguil, Sirocal (em produção).
