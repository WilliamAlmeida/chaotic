#!/bin/bash
# Velamar v3: refaz tudo a partir da malha do Tripo e do GLB atual (esqueleto e clipes).
set -e
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
P=/mnt/c/wamp/www/claude/projects/chaotic/prototipo
B=$C/velamar/v3/build
R=$C/_comum/rodar.sh
M=$C/velamar/v3/velamar_v3.blend
T=$C/velamar/v3/texturas
bash $R $B/02_preparar.py $C/velamar/gerado/tripo_v31.glb $C/velamar/v3/velamar_v3_preparado.blend $T | grep -E "simetria|salvo"
bash $R $C/_comum/base.py $P/modelos/velamar/velamar.glb $M | grep -c salvo
bash $R $B/03_encaixar.py $M $C/velamar/v3/velamar_v3_preparado.blend | grep -E "peso|barbatana|alta:|cores|Error|rror"
bash $R $B/04_baixa.py $M | grep -E "baixa:|barbatanas|vela|cauda:|regiões"
bash $R $B/05_uv_bake.py $M $T/velamar_v3_atlas.png | grep -E "SLIM|brilho|salvo"
bash $R $C/_comum/exportar.py $M $P/modelos/velamar_v3/velamar_v3.glb | grep exportado
python3 $C/_comum/glb_comparar.py $P/modelos/velamar/velamar.glb $P/modelos/velamar_v3/velamar_v3.glb | tail -1
bash $R $C/_comum/checar.py $M $C/velamar/v3/review/checagem.json $B/pares_colisao.json | grep -E "triângulos|faces \(total|pesos|uv:|colisões|pior"
# Renders de revisão (conceito x atual x v3, e poses) e as folhas em production/qa/evidence.
RV="--res 1 --amostras 8 --mpx 0.0042 --largura 1000 --altura 640 --zc 1.15 --lado-de +X --alvo-3q 0,0.35,1.05 --dist-3q 7.2 --alvo-rosto 0,-0.42,1.92 --dist-rosto 1.5"
bash $R $C/_comum/importar_para_render.py $P/modelos/velamar/velamar.glb $C/velamar/v3/review/atual.blend | grep -c salvo
bash $R $C/_comum/render.py $C/velamar/v3/review/atual.blend $C/velamar/v3/review/atual --vistas frente,lado,3q,rosto --modo cor $RV | grep -c Saved
bash $R $C/_comum/render.py $M $C/velamar/v3/review --vistas frente,lado,3q,rosto --modo textura $RV | grep -c Saved
bash $B/06_poses.sh
python3 $B/07_folhas.py $C /mnt/c/wamp/www/claude/projects/chaotic/production/qa/evidence
