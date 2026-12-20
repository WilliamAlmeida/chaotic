#!/bin/bash
# Cinzalar v2: renders de revisão (vistas ortográficas e 3/4 no repouso) e as 6 poses.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/cinzalar/v2/cinzalar_v2.blend
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/cinzalar/v2/review/vistas --vistas frente,lado,costas,3q \
  --lado-de +X --res 1.0 --amostras 6 --mpx 0.0052 --largura 640 --altura 640 --zc 1.05 --alvo-3q 0,0.05,1.0 \
  --dist-3q 7.5 | grep -c Saved
[ "$1" = "--sem-poses" ] || bash $C/cinzalar/v2/build/03_poses.sh
