#!/bin/bash
# Fumarel v3: refaz tudo a partir da malha gerada preparada (02) e do GLB antigo (esqueleto e clipes).
set -e
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
B=$C/fumarel/v3/build
R=$C/_comum/rodar.sh
bash $R $C/_comum/base.py $C/fumarel/antigo/fumarel_antigo.glb $C/fumarel/v3/fumarel_v3.blend | grep -c salvo
bash $R $B/02b_esqueleto.py $C/fumarel/v3/fumarel_v3.blend | grep -c ajustado
bash $R $B/03_encaixar.py $C/fumarel/v3/fumarel_v3.blend $C/fumarel/v3/fumarel_v3_preparado.blend | grep -E "peso"
bash $R $B/04_finalizar.py $C/fumarel/v3/fumarel_v3.blend | grep -E "brilho"
bash $R $B/05_uv.py $C/fumarel/v3/fumarel_v3.blend $C/fumarel/v3/texturas/atlas_v3.png $C/fumarel/v3/texturas/atlas_v3_uv_limpa.png | grep -E "Tronco|salvo|resolveu|nula|alças|pedaços"
bash $R $B/04_finalizar.py $C/fumarel/v3/fumarel_v3.blend | grep -E "brilho"
bash $R $B/06_fumaca.py $C/fumarel/v3/fumarel_v3.blend $C/fumarel/v3/texturas/atlas_v3_uv_limpa.png $C/fumarel/v3/texturas/atlas_v3_final.png | grep -E "retângulo|fiapos"
bash $R $B/07_retocar.py $C/fumarel/v3/fumarel_v3.blend $C/fumarel/v3/texturas/atlas_v3_final.png $C/fumarel/v3/texturas/atlas_v3_final.png | grep -E "anca"
