#!/bin/bash
# Aerisca v2: refaz tudo a partir do GLB do jogo (esqueleto "ave" + 18 clipes) e da modelagem por código.
# Saída: aerisca_v2.blend (mestre), prototipo/modelos/aerisca_v2/aerisca_v2.glb e review/.
# Depois: 05_revisao.sh (renders e poses, WSL), 04_folhas.py (Windows: python 04_folhas.py <assets/criaturas> <evidence>),
# godot --headless --path prototipo --import e 06_godot.gd (sem --headless) para a captura com toon + contorno.
set -eo pipefail
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/aerisca/v2/build
R=$C/_comum/rodar.sh
M=$C/aerisca/v2/aerisca_v2.blend
G=/mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos
mkdir -p $G/aerisca_v2 $C/aerisca/v2/review
bash $R $C/_comum/base.py $G/aerisca/aerisca.glb $M | grep -c salvo
bash $R $B/01_modelo.py $M | grep -E "triângulos|Error|Traceback|line [0-9]"
bash $R $B/02_checar.py $M $C/aerisca/v2/review/checagem.json | grep -E "checagem|Error|Traceback" || true
bash $R $C/_comum/exportar.py $M $G/aerisca_v2/aerisca_v2.glb | grep -E "exportado|Error|Traceback"
~/.venvs/bpy/bin/python $C/_comum/glb_comparar.py $G/aerisca/aerisca.glb $G/aerisca_v2/aerisca_v2.glb \
  > $C/aerisca/v2/review/comparacao_glb.txt || true
grep RESULTADO $C/aerisca/v2/review/comparacao_glb.txt
