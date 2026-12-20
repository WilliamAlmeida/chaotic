#!/bin/bash
# Talhuno v2: renders 3/4 de 6 poses dos clipes do jogo (parado, andar, atacar, investida = clipe_027 "Avanço do
# Monólito", área = clipe_028 "Pilar Erguido", derrota). Uso: 05_poses.sh [pasta em review/ (padrão: poses)]
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
for par in ${POSES:-parado:15 andar:8 atacar:9 clipe_027:22 clipe_028:15 derrota:40}; do
  a=${par%%:*}; q=${par##*:}
  bash $C/_comum/rodar.sh $C/_comum/render.py $C/talhuno/v2/talhuno_v2.blend $C/talhuno/v2/review/${1:-poses} \
    --vistas 3q --modo cor --acao $a --quadro $q --sufixo _$a --res 1 --amostras 6 --mpx 0.0045 \
    --largura 660 --altura 640 --zc 1.38 --alvo-3q 0,0.2,1.25 --dist-3q 10.5 | grep -c Saved
done
