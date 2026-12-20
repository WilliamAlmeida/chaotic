#!/bin/bash
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
G=/mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos
M=$C/cinzalar/v2/cinzalar_v2.blend
bash $C/_comum/rodar.sh $C/_comum/base.py $G/cinzalar/cinzalar.glb $M | grep -E "salvo|ações"
bash $C/_comum/rodar.sh $C/cinzalar/v2/build/00_ossos.py $M
