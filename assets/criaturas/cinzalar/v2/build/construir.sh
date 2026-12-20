#!/bin/bash
# Cinzalar v2: refaz tudo a partir do GLB do jogo (esqueleto "serpente" + 18 clipes) e da modelagem por código.
# Saída: cinzalar_v2.blend (mestre), prototipo/modelos/cinzalar_v2/cinzalar_v2.glb e review/.
# Depois: 05_revisao.sh (renders e poses, WSL), 04_folhas.py (Windows: python 04_folhas.py <assets/criaturas> <evidence>),
# godot --headless --path prototipo --import e 06_godot.gd (sem --headless) para a captura com toon + contorno.
set -eo pipefail
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/cinzalar/v2/build
R=$C/_comum/rodar.sh
M=$C/cinzalar/v2/cinzalar_v2.blend
G=/mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos
mkdir -p $G/cinzalar_v2 $C/cinzalar/v2/review
bash $R $C/_comum/base.py $G/cinzalar/cinzalar.glb $M | grep -c salvo
bash $R $B/00b_esqueleto.py $M | grep -c "cauda Tail"
bash $R $B/01_modelo.py $M | grep -E "triângulos|tris por|Error|Traceback|line [0-9]|^\s+\w+Error"
bash $R $B/02_checar.py $M $C/cinzalar/v2/review/checagem.json | grep -E "checagem|Error|Traceback"
bash $R $C/_comum/exportar.py $M $G/cinzalar_v2/cinzalar_v2.glb | grep -E "exportado|Error|Traceback"
# Descanso da cauda mudado de propósito (00b_esqueleto.py): só Tail1..Tail9.
~/.venvs/bpy/bin/python $C/_comum/glb_comparar.py $G/cinzalar/cinzalar.glb $G/cinzalar_v2/cinzalar_v2.glb \
  --permitir-repouso Tail1,Tail2,Tail3,Tail4,Tail5,Tail6,Tail7,Tail8,Tail9 > $C/cinzalar/v2/review/comparacao_glb.txt || true
grep RESULTADO $C/cinzalar/v2/review/comparacao_glb.txt
