#!/bin/bash
# Cindravil v2: renders de revisão (lado largo; frente, costas e 3/4 no repouso) e as 6 poses.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/cindravil/v2/cindravil_v2.blend
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/cindravil/v2/review/vistas --vistas lado \
  --lado-de=+X --res 1.0 --amostras ${AMOSTRAS:-6} --mpx 0.0052 --zc 0.90 --largura 1160 --altura 440 | grep -c Saved
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/cindravil/v2/review/vistas --vistas frente,costas,3q \
  --res 1.4 --amostras ${AMOSTRAS:-6} --mpx 0.0042 --zc 0.85 --largura 500 --altura 500 \
  --alvo-3q 0,0.4,0.75 --dist-3q 7.5 | grep -c Saved
[ -n "$SO_VISTAS" ] || bash $C/cindravil/v2/build/03_poses.sh
