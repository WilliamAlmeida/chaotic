#!/bin/bash
# Braseonte v2: renders de revisão (vistas ortográficas e 3/4 no repouso) e as 6 poses.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/braseonte/v2/braseonte_v2.blend
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/braseonte/v2/review/vistas --vistas frente,lado,costas,3q \
  --lado-de +X --res 1.4 --amostras 6 --zc 1.18 --largura 560 --alvo-3q 0,-0.1,1.1 --dist-3q 6.0 | grep -c Saved
[ "$1" = "--sem-poses" ] || bash $C/braseonte/v2/build/03_poses.sh
