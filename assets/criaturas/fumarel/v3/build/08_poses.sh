#!/bin/bash
# Fumarel v3 (PASTA=pasta de saída em review/, padrão poses): renders 3/4 de 6 poses dos clipes do jogo (para a folha de poses).
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
for par in andar:15 correr:8 atacar:9 salto:12 clipe_001:15 derrota:54; do
  a=${par%%:*}; q=${par##*:}
  bash $C/_comum/rodar.sh $C/_comum/render.py $C/fumarel/v3/fumarel_v3.blend $C/fumarel/v3/review/${PASTA:-poses} --vistas 3q \
    --modo textura --acao $a --quadro $q --sufixo _$a --res 1 --amostras 8 --mpx 0.0042 --largura 820 --altura 756 \
    --zc 0.8274 --lado-de +X --alvo-3q 0,0,0.85 --dist-3q 6.2 | grep -c Saved
done
