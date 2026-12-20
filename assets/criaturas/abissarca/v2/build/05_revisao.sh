#!/bin/bash
# Abissarca v2: renders de revisão (vistas ortográficas e 3/4 no repouso) e as 6 poses.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/abissarca/v2/abissarca_v2.blend
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/abissarca/v2/review/vistas --vistas frente,lado,costas,3q \
  --lado-de=+X --res 1.0 --amostras 6 --mpx 0.0046 --zc 1.05 --largura 820 --altura 520 \
  --alvo-3q 0,0.05,0.95 --dist-3q 9.0 | grep -c Saved
[ -n "$SO_VISTAS" ] || bash $C/abissarca/v2/build/03_poses.sh
