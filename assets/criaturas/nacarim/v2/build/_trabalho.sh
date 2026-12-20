#!/bin/bash
# Nacarim v2: ciclo de trabalho (refaz o mestre, modela e renderiza vistas rápidas de revisão).
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
R=$C/_comum/rodar.sh
M=$C/nacarim/v2/nacarim_v2.blend
bash $R $C/_comum/base.py /mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos/nacarim/nacarim.glb $M | grep -c salvo
bash $R $C/nacarim/v2/build/01_modelo.py $M | grep -v "^Info\|Read blend" | tail -20
bash $R $C/nacarim/v2/build/02_checar.py $M $C/nacarim/v2/review/checagem.json | grep -E "checagem|Error|Traceback"
bash $R $C/_comum/render.py $M $C/nacarim/v2/review/trabalho --vistas frente,lado,costas,3q,rosto --lado-de +X --res 1.5 --amostras 4 --alvo-rosto 0,-0.05,1.78 --dist-rosto 1.3 | grep -ci "saved"
