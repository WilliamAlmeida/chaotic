#!/bin/bash
# Talhuno v2: refaz tudo do zero (base do GLB atual -> modelagem por código -> checagem -> GLB -> contrato).
# Os renders de revisão e as folhas são à parte: 03_revisar.sh, 05_poses.sh, 04_folha_conceito.py, 08_folhas.py.
set -e
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/talhuno/v2/build
bash $B/01_base.sh | grep salvo
bash $C/_comum/rodar.sh $B/02_modelo.py $C/talhuno/v2/talhuno_v2.blend | grep -E "peças|triângulos por"
bash $C/_comum/rodar.sh $B/06_checar.py $C/talhuno/v2/talhuno_v2.blend | grep -E "peças:|ERRO|RESULTADO"
bash $B/07_exportar.sh | grep -E "exportado|RESULTADO|ERRO"
