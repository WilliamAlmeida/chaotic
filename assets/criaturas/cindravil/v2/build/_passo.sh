#!/bin/bash
# Trabalho: refaz só a malha a partir do mestre (sem reimportar) e renderiza as vistas.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/cindravil/v2/build
M=$C/cindravil/v2/cindravil_v2.blend
bash $C/_comum/rodar.sh $B/01_modelo.py $M | grep -E "triângulos|Error|Traceback|line [0-9]|Exception"
bash $C/_comum/rodar.sh $B/02_checar.py $M $C/cindravil/v2/review/checagem.json | grep -E "checagem|Error|Traceback"
SO_VISTAS=1 bash $B/05_revisao.sh
