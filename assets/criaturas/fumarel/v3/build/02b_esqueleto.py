"""Fumarel v3, passo 2b: ajuste INTENCIONAL do esqueleto do Fumarel (aprovado pelo dono do jogo; só desta espécie).

Muda apenas a pose de DESCANSO de alguns ossos; nomes, hierarquia e os 18 clipes (nomes, durações e as rotações
locais de cada quadro) ficam iguais. Como as rotações dos clipes são relativas ao descanso, o efeito é:
  - patas: as da frente um pouco para dentro (x ±0,21, sob o peito, como gato pisa) e as de trás com o quadril em
    ±0,33 e a pata descendo aberta até ±0,45 (~9°). O plano da passada traseira inclina para fora e, no
    galope ("correr"), a pata traseira passa por fora da dianteira em vez de atravessá-la;
  - cauda: o descanso deixa de ser erguido e passa a pender e subir em gancho com a chama na ponta (como no
    conceito). No "parado" ela fica assim; nos clipes de ação, as mesmas rotações balançam a cauda em volta disso.
  - clipes "correr", "atacar" e "clipe_001": a dobra para trás do antebraço e da pata dianteira (Forearm, Hand) fica
    30% (correr) ou 45% (atacar, clipe_001) mais perto do descanso (slerp para a identidade), porque no fundo da passada a pata dobrada por baixo da
    barriga encostava na parte de dentro da coxa traseira. Os outros ossos e clipes não mudam.
Ossos com o descanso alterado (o contrato glb_comparar --permitir-repouso aceita só estes):
  UpperArm/Forearm/Hand.L/R, Thigh/Shin/Foot/Toe.L/R, Tail1..Tail5.

Uso: python 02b_esqueleto.py -- <mestre.blend>
"""
import sys

import bpy
from mathutils import Vector

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
arm = bpy.data.objects["Esqueleto"]
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
eb = arm.data.edit_bones
X_FRENTE = 0.21
for lado, s in (("L", 1.0), ("R", -1.0)):
    for nome in ("UpperArm", "Forearm", "Hand"):
        b = eb[f"{nome}.{lado}"]
        b.head.x = s * X_FRENTE
        b.tail.x = s * X_FRENTE
    # Traseira: x por junta (quadril, joelho, jarrete, pé, dedos) abrindo para baixo.
    xs = {"Thigh": (0.33, 0.38), "Shin": (0.38, 0.43), "Foot": (0.43, 0.45), "Toe": (0.45, 0.45)}
    for nome, (xh, xt) in xs.items():
        b = eb[f"{nome}.{lado}"]
        b.head.x = s * xh
        b.tail.x = s * xt
# Cauda pendendo em gancho: sai da anca, desce e sobe na ponta (medido no conceito e na malha gerada).
CAUDA = [Vector((0, 0.85, 0.98)), Vector((0, 1.02, 0.74)), Vector((0, 1.12, 0.48)), Vector((0, 1.22, 0.34)),
         Vector((0, 1.36, 0.37)), Vector((0, 1.44, 0.62))]
for i in range(5):
    b = eb[f"Tail{i + 1}"]
    b.head = CAUDA[i]
    b.tail = CAUDA[i + 1]
    b.roll = 0.0
bpy.ops.object.mode_set(mode="OBJECT")

# Clipes com a pata dianteira dobrando demais para trás: aproxima Forearm e Hand do descanso.
from mathutils import Quaternion  # noqa: E402

FATORES = {"correr": 0.7, "atacar": 0.55, "clipe_001": 0.55}
for nome_acao, FATOR in FATORES.items():
    acao = bpy.data.actions[nome_acao]
    for camada in acao.layers:
        for faixa in camada.strips:
            for cb in faixa.channelbags:
                for osso in ("Forearm.L", "Forearm.R", "Hand.L", "Hand.R"):
                    caminho = f'pose.bones["{osso}"].rotation_quaternion'
                    curvas = [cb.fcurves.find(caminho, index=i) for i in range(4)]
                    if any(c is None for c in curvas):
                        continue
                    for k in range(len(curvas[0].keyframe_points)):
                        q = Quaternion([c.keyframe_points[k].co[1] for c in curvas])
                        q2 = Quaternion().slerp(q, FATOR)
                        for i, c in enumerate(curvas):
                            c.keyframe_points[k].co[1] = q2[i]
                            c.keyframe_points[k].handle_left[1] = q2[i]
                            c.keyframe_points[k].handle_right[1] = q2[i]
                    for c in curvas:
                        c.update()
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("esqueleto ajustado:", {b.name: tuple(round(v, 3) for v in b.head_local) for b in arm.data.bones
                              if b.name.startswith(("Thigh", "Hand", "Tail"))})
