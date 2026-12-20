#!/bin/bash
# Talhuno v2: exporta o GLB de comparação (galeria) e confere o contrato com o GLB atual do jogo (mesmos ossos, mesmo
# repouso, mesmos 18 clipes e durações). NÃO substitui prototipo/modelos/talhuno/talhuno.glb.
set -o pipefail
C=/mnt/c/wamp/www/claude/projects/chaotic
A=$C/assets/criaturas
SAIDA=$C/prototipo/modelos/talhuno_v2/talhuno_v2.glb
bash $A/_comum/rodar.sh $A/_comum/exportar.py $A/talhuno/v2/talhuno_v2.blend $SAIDA | grep -E "exportando|exportado"
~/.venvs/bpy/bin/python $A/_comum/glb_comparar.py $C/prototipo/modelos/talhuno/talhuno.glb $SAIDA \
  | tee $A/talhuno/v2/review/comparacao_glb.txt
