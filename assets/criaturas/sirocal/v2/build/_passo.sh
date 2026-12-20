#!/bin/bash
# Atalho de iteração: refaz só a malha (01) e as vistas de repouso, sem base/exportação/poses.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
bash $C/_comum/rodar.sh $C/sirocal/v2/build/01_modelo.py $C/sirocal/v2/sirocal_v2.blend | grep -E "triângulos|tris por|Error|Traceback|line [0-9]|Erro"
SO_VISTAS=1 bash $C/sirocal/v2/build/05_revisao.sh
