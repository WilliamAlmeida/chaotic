#!/bin/bash
# Talhuno v2: renders de revisão (Cycles, poucas amostras) nas vistas do conceito: frente, lado (frente à esquerda,
# como na folha) e costas, mais 3/4. Uso: 03_revisar.sh [pasta em review/ (padrão: trabalho)] [res] [modo]
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
PASTA=${1:-trabalho}; RES=${2:-1}; MODO=${3:-cor}
bash $C/_comum/rodar.sh $C/_comum/render.py $C/talhuno/v2/talhuno_v2.blend $C/talhuno/v2/review/$PASTA \
  --vistas ${VISTAS:-frente,lado,costas,3q} --modo $MODO --res $RES --amostras ${AMOSTRAS:-6} --mpx 0.0045 \
  --largura 660 --altura 640 --zc 1.38 --lado-de +X --alvo-3q 0,0,1.3 --dist-3q 7.2 \
  --alvo-rosto 0,-0.6,1.95 --dist-rosto 2.4 | grep -c Saved
