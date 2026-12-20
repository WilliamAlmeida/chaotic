#!/bin/bash
# Cindravil v2: renders 3/4 de 6 poses dos clipes do jogo (parado, andar, atacar, conjurar, esquiva, derrota).
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/cindravil/v2/cindravil_v2.blend
for par in parado:20 andar:8 atacar:9 conjurar:12 esquiva:5 derrota:54; do
  a=${par%%:*}; q=${par##*:}
  bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/cindravil/v2/review/${PASTA:-poses} --vistas 3q \
    --modo cor --acao $a --quadro $q --sufixo _$a --res 1.0 --amostras 6 --largura 640 --altura 560 \
    --alvo-3q 0,0.35,0.6 --dist-3q 6.3 | grep -c Saved
done
