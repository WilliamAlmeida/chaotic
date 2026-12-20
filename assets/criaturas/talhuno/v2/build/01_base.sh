#!/bin/bash
# Talhuno v2, fase 1: arquivo de trabalho a partir do GLB atual do jogo (esqueleto de 19 ossos + 18 clipes, sem a
# malha antiga). Usa a base comum (_comum/base.py): cena a 30 q/s, faixas NLA no quadro 0.
C=/mnt/c/wamp/www/claude/projects/chaotic
bash $C/assets/criaturas/_comum/rodar.sh $C/assets/criaturas/_comum/base.py \
  $C/prototipo/modelos/talhuno/talhuno.glb $C/assets/criaturas/talhuno/v2/talhuno_v2.blend
