#!/bin/bash
# Sirocal v2: renders 3/4 de 6 poses dos clipes do jogo (parado, andar, atacar, habilidade clipe_026 = Passo de
# Vendaval no chute com a garra em foice, esquiva, derrota).
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/sirocal/v2/sirocal_v2.blend
for par in parado:20 andar:8 atacar:9 clipe_026:27 esquiva:5 derrota:54; do
  a=${par%%:*}; q=${par##*:}
  bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/sirocal/v2/review/${PASTA:-poses} --vistas 3q \
    --modo cor --acao $a --quadro $q --sufixo _$a --res 1.0 --amostras 6 --largura 640 --altura 560 \
    --alvo-3q 0,0.25,0.85 --dist-3q 6.4 | grep -c Saved
done
