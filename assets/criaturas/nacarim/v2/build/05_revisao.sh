#!/bin/bash
# Nacarim v2: renders de revisão (vistas ortográficas e 3/4 no repouso) e as 6 poses.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/nacarim/v2/nacarim_v2.blend
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/nacarim/v2/review/vistas --vistas frente,lado,costas,3q \
  --lado-de +X --res 1.5 --amostras 6 | grep -c Saved
bash $C/nacarim/v2/build/03_poses.sh
