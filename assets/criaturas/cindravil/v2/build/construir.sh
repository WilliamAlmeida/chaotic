#!/bin/bash
# Cindravil v2: refaz tudo a partir do GLB do jogo (esqueleto + 18 clipes) e da modelagem por código.
# Saída: cindravil_v2.blend (mestre), prototipo/modelos/cindravil_v2/cindravil_v2.glb e review/.
set -e
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/cindravil/v2/build
R=$C/_comum/rodar.sh
M=$C/cindravil/v2/cindravil_v2.blend
G=/mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos
mkdir -p $G/cindravil_v2 $C/cindravil/v2/review
bash $R $C/_comum/base.py $G/cindravil/cindravil.glb $M | grep -c salvo
bash $R $B/01_modelo.py $M | grep -E "triângulos|Error|Traceback|line [0-9]"
bash $R $B/02_checar.py $M $C/cindravil/v2/review/checagem.json | grep -E "checagem|Error|Traceback"
bash $R $C/_comum/exportar.py $M $G/cindravil_v2/cindravil_v2.glb | grep -E "exportado|Error|Traceback"
~/.venvs/bpy/bin/python $C/_comum/glb_comparar.py $G/cindravil/cindravil.glb $G/cindravil_v2/cindravil_v2.glb \
  > $C/cindravil/v2/review/comparacao_glb.txt || true
grep RESULTADO $C/cindravil/v2/review/comparacao_glb.txt
