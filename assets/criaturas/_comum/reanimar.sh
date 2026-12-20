#!/bin/bash
# Refaz as animações de uma criatura do jogo a partir do arquivo da espécie (CLIPES e CLIPES_BASE em
# prototipo/ferramentas/criaturas/<id>.py), sem refazer a malha: gera o GLB portador pelo gerador antigo e troca os
# clipes pedidos do GLB do jogo pelos dele (trocar_clipes.py). Uso: bash reanimar.sh <id> <clipe,clipe,...> [saida.glb]
# A lista é obrigatória: os outros clipes continuam os do jogo (alguns foram corrigidos à mão e o .py não os tem).
# Saída padrão: o próprio prototipo/modelos/<id>/<id>.glb. Relatório: assets/criaturas/<id>/clipes/comparacao.txt.
set -e
ID=$1
RAIZ=/mnt/c/wamp/www/claude/projects/chaotic
C=$RAIZ/assets/criaturas
JOGO=$RAIZ/prototipo/modelos/$ID/$ID.glb
SO=$2
SAIDA=${3:-$JOGO}
[ -n "$SO" ] || { echo 'informe os clipes: reanimar.sh <id> atacar,derrota,clipe_0NN'; exit 1; }
PORTADOR=$C/$ID/clipes/${ID}_clipes.glb
mkdir -p $C/$ID/clipes
cd $RAIZ/prototipo/ferramentas/criaturas
~/.venvs/bpy/bin/python gerar_criatura.py $ID $PORTADOR 2>&1 | grep -E "exportado|Error|Traceback|line [0-9]"
# Base fixa: o GLB do jogo como estava no último commit (git HEAD), guardado uma vez em clipes/base.glb. Cada passada
# pela importação/exportação do Blender divide alguns vértices; partir sempre da base evita acumular entre rodadas.
BASE=$C/$ID/clipes/base.glb
if [ ! -f $BASE ]; then
  (cd $RAIZ && git show HEAD:prototipo/modelos/$ID/$ID.glb > $BASE) || cp $JOGO $BASE
fi
TMP=$C/$ID/clipes/_novo.glb
bash $C/_comum/rodar.sh $C/_comum/trocar_clipes.py $BASE $PORTADOR $TMP $SO | grep -E "clipes trocados|exportado|Error|Traceback"
# Contra o jogo: mesma malha, ossos e bind; só os clipes trocados podem diferir (aparecem como ERRO, esperado).
~/.venvs/bpy/bin/python $C/_comum/glb_comparar.py $BASE $TMP > $C/$ID/clipes/comparacao.txt || true
grep -E "^malhas|bind|ERRO|RESULTADO|ausente|novo " $C/$ID/clipes/comparacao.txt
mv $TMP $SAIDA
echo "saída: $SAIDA"
