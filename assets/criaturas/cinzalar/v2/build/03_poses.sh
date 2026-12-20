#!/bin/bash
# Cinzalar v2: renders 3/4 de 6 poses dos clipes do jogo (parado, andar, atacar, habilidade clipe_012 = Pena Cadente
# com as asas erguidas, esquiva, derrota).
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/cinzalar/v2/cinzalar_v2.blend
for par in parado:20 andar:8 atacar:9 clipe_012:9 esquiva:5 derrota:53; do
  a=${par%%:*}; q=${par##*:}
  bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/cinzalar/v2/review/${PASTA:-poses} --vistas 3q \
    --modo cor --acao $a --quadro $q --sufixo _$a --res 1.0 --amostras 6 --mpx 0.0052 --largura 640 --altura 640 \
    --zc 1.05 --alvo-3q 0,0.05,1.0 --dist-3q 7.5 | grep -c Saved
done
