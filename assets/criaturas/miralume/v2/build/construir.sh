#!/bin/bash
# Miralume v2: refaz tudo a partir do GLB do jogo (esqueleto "mistico" + 18 clipes) e da modelagem por código.
# Saída: miralume_v2.blend (mestre), prototipo/modelos/miralume_v2/miralume_v2.glb e review/.
# Depois: 05_revisao.sh (renders e poses, WSL), 04_folhas.py (Windows: python 04_folhas.py <assets/criaturas> <evidence>),
# godot --headless --path prototipo --import e 06_godot.gd (sem --headless) para a captura com toon + contorno.
set -eo pipefail
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/miralume/v2/build
R=$C/_comum/rodar.sh
M=$C/miralume/v2/miralume_v2.blend
G=/mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos
mkdir -p $G/miralume_v2 $C/miralume/v2/review
bash $R $C/_comum/base.py $G/miralume/miralume.glb $M | grep -c salvo
bash $R $B/01_modelo.py $M | grep -E "triângulos|Error|Traceback|line [0-9]"
bash $R $B/02_checar.py $M $C/miralume/v2/review/checagem.json | grep -E "checagem|Error|Traceback"
bash $R $C/_comum/exportar.py $M $G/miralume_v2/miralume_v2.glb | grep -E "exportado|Error|Traceback"
~/.venvs/bpy/bin/python $C/_comum/glb_comparar.py $G/miralume/miralume.glb $G/miralume_v2/miralume_v2.glb \
  > $C/miralume/v2/review/comparacao_glb.txt || true
grep RESULTADO $C/miralume/v2/review/comparacao_glb.txt
