#!/bin/bash
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
M=$C/abissarca/v2/abissarca_v2.blend
G=/mnt/c/wamp/www/claude/projects/chaotic/prototipo/modelos
bash $C/_comum/rodar.sh $C/_comum/base.py $G/abissarca/abissarca.glb $M | grep -c salvo
bash $C/_comum/rodar.sh $C/abissarca/v2/build/00_ossos.py $M
