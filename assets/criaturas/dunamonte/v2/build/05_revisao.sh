#!/bin/bash
# Dunamonte v2: renders de revisão (vistas ortográficas e 3/4 no repouso) e as 6 poses.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/dunamonte/v2/dunamonte_v2.blend
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/dunamonte/v2/review/vistas --vistas frente,lado,costas,3q \
  --lado-de=+X --res 1.4 --amostras 6 --mpx 0.0046 --zc 1.30 --largura 500 --altura 640 \
  --alvo-3q 0,0.1,1.25 --dist-3q 7.5 | grep -c Saved
[ -n "$SO_VISTAS" ] || bash $C/dunamonte/v2/build/03_poses.sh
