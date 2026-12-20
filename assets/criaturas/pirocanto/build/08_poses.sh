#!/bin/bash
# Folha de poses extremas: renderiza a vista 3/4 em quadros-chave de cada clipe e monta uma grade.
A=/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas/pirocanto
OUT=$A/review/poses
mkdir -p $OUT
for par in parado:30 atacar:9 conjurar:12 investida:6 cantar:18 clipe_021:18 clipe_022:12 recuo:2 vitoria:24 derrota:54 salto:12 esquiva:5; do
  acao=${par%%:*}; q=${par##*:}
  bash $A/build/rodar.sh 04_render.py $A/pirocanto_master.blend $OUT --vistas 3q --acao $acao --quadro $q --res 1 --sufixo _${acao} --amostras 8 | grep -c Saved >/dev/null
done
~/.venvs/bpy/bin/python - <<'PY'
from PIL import Image, ImageDraw
import glob, os
OUT="/mnt/c/wamp/www/claude/projects/chaotic/assets/criaturas/pirocanto/review/poses"
nomes=["parado","atacar","conjurar","investida","cantar","clipe_021","clipe_022","recuo","vitoria","derrota","salto","esquiva"]
ims=[Image.open(f"{OUT}/cor_3q_{n}.png") for n in nomes]
w,h=ims[0].size; col=6
folha=Image.new("RGB",(w*col,h*2+40),(60,66,80)); d=ImageDraw.Draw(folha)
for i,(n,im) in enumerate(zip(nomes,ims)):
    x,y=(i%col)*w,(i//col)*(h+20)
    folha.paste(im,(x,y+20),im); d.text((x+6,y+4),n,fill=(255,255,255))
folha.save(f"{OUT}/../portao_poses.png"); print("ok", folha.size)
PY
