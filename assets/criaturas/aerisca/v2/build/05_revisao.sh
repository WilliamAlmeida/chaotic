#!/bin/bash
# Aerisca v2: renders de revisão (vistas ortográficas e 3/4) no quadro Q do clipe "parado" (o pairar do jogo, que é
# a pose do conceito) e, sem --sem-poses, as 6 poses. Uso: 05_revisao.sh [--sem-poses] (Q em $QUADRO, padrão 1).
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/aerisca/v2/aerisca_v2.blend
Q=${QUADRO:-1}
bash $C/_comum/rodar.sh $C/_comum/render.py $M $C/aerisca/v2/review/${VISTAS_DIR:-vistas} --vistas frente,lado,costas,3q \
  --acao parado --quadro $Q --lado-de +X --res 1.0 --amostras 4 --mpx 0.0062 --zc 0.95 --largura 620 --altura 460 \
  --alvo-3q 0,0.1,0.9 --dist-3q 8.5 | grep -c Saved
[ "$1" = "--sem-poses" ] || bash $C/aerisca/v2/build/03_poses.sh
