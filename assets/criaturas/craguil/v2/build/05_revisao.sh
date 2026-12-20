#!/bin/bash
# Craguil v2: renders de revisão (vistas ortográficas e 3/4 no repouso) e as 6 poses.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/craguil/v2/craguil_v2.blend
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/craguil/v2/review/vistas --vistas frente,lado,costas,3q \
  --lado-de +X --res 1.4 --amostras 6 --mpx 0.0055 --zc 0.95 --largura 640 --altura 400 \
  --alvo-3q 0,0.0,0.85 --dist-3q 5.6 | grep -c Saved
[ "$1" = "--sem-poses" ] || bash $C/craguil/v2/build/03_poses.sh
