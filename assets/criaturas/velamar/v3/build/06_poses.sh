#!/bin/bash
# Velamar v3: renders 3/4 de 6 poses dos clipes do jogo (para a folha de poses). PASTA= muda a pasta de saída.
# A criatura é girada -30° numa cópia temporária do mestre, para a cauda não sumir atrás do corpo no 3/4.
C=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas
G=$C/velamar/v3/review/_girado.blend
bash $C/_comum/rodar.sh $C/velamar/v3/build/06_girar.py $C/velamar/v3/velamar_v3.blend $G -30 | grep -c girado
for par in andar:15 correr:8 atacar:9 salto:12 clipe_029:15 derrota:54; do
  a=${par%%:*}; q=${par##*:}
  bash $C/_comum/rodar.sh $C/_comum/render.py $G $C/velamar/v3/review/${PASTA:-poses} \
    --vistas 3q --modo textura --acao $a --quadro $q --sufixo _$a --res 1 --amostras 8 --mpx 0.0042 --largura 820 \
    --altura 756 --zc 1.0 --lado-de +X --alvo-3q 0,0.35,1.0 --dist-3q 7.6 | grep -c Saved
done
rm -f $G ${G}1
