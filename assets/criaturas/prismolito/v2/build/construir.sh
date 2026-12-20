#!/bin/bash
# Prismolito v2: refaz tudo a partir do GLB do jogo (esqueleto + 18 clipes) e da modelagem por código.
# Saída: prismolito_v2.blend (mestre), prototipo/modelos/prismolito_v2/prismolito_v2.glb e review/.
set -e
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/prismolito/v2/build
R=$C/_comum/rodar.sh
M=$C/prismolito/v2/prismolito_v2.blend
G=/mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos
mkdir -p $G/prismolito_v2 $C/prismolito/v2/review
bash $R $C/_comum/base.py $G/prismolito/prismolito.glb $M | grep -c salvo
bash $R $B/01_modelo.py $M | grep -E "triângulos|Error|Traceback"
bash $R $B/02_checar.py $M $C/prismolito/v2/review/checagem.json | grep -E "checagem|Error|Traceback"
bash $R $C/_comum/exportar.py $M $G/prismolito_v2/prismolito_v2.glb | grep -E "exportado|Error|Traceback"
~/.venvs/bpy/bin/python $C/_comum/glb_comparar.py $G/prismolito/prismolito.glb $G/prismolito_v2/prismolito_v2.glb \
  > $C/prismolito/v2/review/comparacao_glb.txt || true
grep RESULTADO $C/prismolito/v2/review/comparacao_glb.txt
