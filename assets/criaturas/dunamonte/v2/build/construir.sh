#!/bin/bash
# Dunamonte v2: refaz tudo a partir do GLB do jogo (esqueleto + clipes) e da modelagem por código.
# Saída: dunamonte_v2.blend (mestre), prototipo/modelos/dunamonte_v2/dunamonte_v2.glb e review/.
set -e
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/dunamonte/v2/build
R=$C/_comum/rodar.sh
M=$C/dunamonte/v2/dunamonte_v2.blend
G=/mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos
mkdir -p $G/dunamonte_v2 $C/dunamonte/v2/review
bash $R $C/_comum/base.py $G/dunamonte/dunamonte.glb $M | grep -c salvo
bash $R $B/01_modelo.py $M | grep -E "triângulos|Error|Traceback|line [0-9]"
bash $R $B/02_checar.py $M $C/dunamonte/v2/review/checagem.json | grep -E "checagem|Error|Traceback"
bash $R $C/_comum/exportar.py $M $G/dunamonte_v2/dunamonte_v2.glb | grep -E "exportado|Error|Traceback"
~/.venvs/bpy/bin/python $C/_comum/glb_comparar.py $G/dunamonte/dunamonte.glb $G/dunamonte_v2/dunamonte_v2.glb \
  > $C/dunamonte/v2/review/comparacao_glb.txt || true
grep RESULTADO $C/dunamonte/v2/review/comparacao_glb.txt
