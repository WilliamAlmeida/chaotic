#!/bin/bash
# Dunamonte: refaz os clipes pelo gerador (prototipo/ferramentas/criaturas/dunamonte.py: CLIPES e CLIPES_BASE) e
# reconstrói o modelo do jogo em cima deles. O GLB do gerador (malha antiga + clipes novos) só leva os clipes.
# Saída: prototipo/modelos/dunamonte/dunamonte.glb (o do jogo) e review/comparacao_clipes.txt.
set -e
RAIZ=/mnt/c/wamp/www/claude/projects/chaotic
C=$RAIZ/assets/criaturas
B=$C/dunamonte/v2/build
R=$C/_comum/rodar.sh
M=$C/dunamonte/v2/dunamonte_v2.blend
CLIPES=$C/dunamonte/v2/clipes/dunamonte_clipes.glb
JOGO=$RAIZ/prototipo/modelos/dunamonte/dunamonte.glb
mkdir -p $C/dunamonte/v2/clipes
cd $RAIZ/prototipo/ferramentas/criaturas
~/.venvs/bpy/bin/python gerar_criatura.py dunamonte $CLIPES 2>&1 | grep -E "exportado|Error|Traceback|line [0-9]"
bash $R $C/_comum/base.py $CLIPES $M | grep -c salvo
bash $R $B/01_modelo.py $M | grep -E "triângulos|Error|Traceback|line [0-9]"
bash $R $B/02_checar.py $M $C/dunamonte/v2/review/checagem.json | grep -E "checagem|Error|Traceback"
bash $R $C/_comum/exportar.py $M $JOGO | grep -E "exportado|Error|Traceback"
~/.venvs/bpy/bin/python $C/_comum/glb_comparar.py $CLIPES $JOGO > $C/dunamonte/v2/review/comparacao_clipes.txt || true
grep -E "^[a-z_0-9]+ +[0-9.]+s|RESULTADO" $C/dunamonte/v2/review/comparacao_clipes.txt
