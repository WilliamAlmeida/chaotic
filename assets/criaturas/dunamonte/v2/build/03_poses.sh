#!/bin/bash
# Dunamonte v2: renders 3/4 de 6 poses dos clipes do jogo (parado, andar, atacar, conjurar, esquiva, derrota).
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/dunamonte/v2/dunamonte_v2.blend
for par in parado:20 andar:8 atacar:9 conjurar:12 esquiva:5 derrota:54; do
  a=${par%%:*}; q=${par##*:}
  bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/dunamonte/v2/review/${PASTA:-poses} --vistas 3q \
    --modo cor --acao $a --quadro $q --sufixo _$a --res 1.4 --amostras 6 --largura 640 --altura 640 \
    --alvo-3q 0,0.1,1.15 --dist-3q 8.5 | grep -c Saved
done
