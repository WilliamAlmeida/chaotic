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

## Ainda não refeitas (conceito pronto)

Abissarca, Aerisca (manter o conceito atual), Braseonte, Cindravil, Cinzalar, Craguil, Sirocal.
