#!/bin/bash
# Craguil v2: refaz tudo a partir do GLB do jogo (esqueleto quadrúpede + 18 clipes) e da modelagem por código.
# Saída: craguil_v2.blend (mestre), prototipo/modelos/craguil_v2/craguil_v2.glb e review/.
# Depois: 05_revisao.sh (renders e poses, WSL), 04_folhas.py (Windows: python 04_folhas.py <assets/criaturas> <evidence>),
# godot --headless --path prototipo --import e 06_godot.gd (sem --headless) para a captura com toon + contorno.
set -eo pipefail
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/craguil/v2/build
R=$C/_comum/rodar.sh
M=$C/craguil/v2/craguil_v2.blend
G=/mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos
mkdir -p $G/craguil_v2 $C/craguil/v2/review
bash $R $C/_comum/base.py $G/craguil/craguil.glb $M | grep -c salvo
bash $R $B/01_modelo.py $M | grep -E "triângulos|tris por|Error|Traceback|line [0-9]"
bash $R $B/02_checar.py $M $C/craguil/v2/review/checagem.json | grep -E "checagem|Error|Traceback"
bash $R $C/_comum/exportar.py $M $G/craguil_v2/craguil_v2.glb | grep -E "exportado|Error|Traceback"
~/.venvs/bpy/bin/python $C/_comum/glb_comparar.py $G/craguil/craguil.glb $G/craguil_v2/craguil_v2.glb \
  > $C/craguil/v2/review/comparacao_glb.txt || true
grep RESULTADO $C/craguil/v2/review/comparacao_glb.txt
