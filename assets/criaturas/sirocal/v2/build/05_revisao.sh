#!/bin/bash
# Sirocal v2: renders de revisão (lado largo; frente, costas e 3/4 no repouso) e as 6 poses.
# SO_VISTAS=1 pula as poses; AMOSTRAS muda as amostras do Cycles.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/sirocal/v2/sirocal_v2.blend
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/sirocal/v2/review/vistas --vistas lado \
  --lado-de=+X --res 1.0 --amostras ${AMOSTRAS:-6} --mpx 0.0048 --zc 1.0 --largura 900 --altura 440 | grep -c Saved
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/sirocal/v2/review/vistas --vistas frente,costas,3q,rosto,rosto_frente --alvo-rosto 0,-0.85,1.52 --dist-rosto 2.2 \
  --res 1.4 --amostras ${AMOSTRAS:-6} --mpx 0.0042 --zc 0.98 --largura 440 --altura 500 \
  --alvo-3q 0,0.3,0.95 --dist-3q 7.0 | grep -c Saved
[ -n "$SO_VISTAS" ] || bash $C/sirocal/v2/build/03_poses.sh
