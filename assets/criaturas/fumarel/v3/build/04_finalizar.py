"""Fumarel v3, passo 4: acabamento da malha encaixada.

1. Cor de vértice "Cor" (no canto da face) amostrada da textura rebakeada: o RGB é a reserva se a textura faltar; o
   alfa é a máscara de brilho do shader toon (1 - brilho): rachaduras de lava e chamas laranja-acesas e olhos âmbar
   brilham, o resto não.
2. Pesos: vértices sem peso herdam os do vizinho mais próximo com peso; no máximo 4 influências, normalizados.
3. Região por osso dominante (atributo "peca" + lista em corpo["pecas"]) só para a checagem de colisão entre partes.

Uso: python 04_finalizar.py -- <mestre.blend>
"""
import sys

import bpy
import numpy as np
from mathutils.kdtree import KDTree

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
corpo = bpy.data.collections["LOW"].objects[0]
me = corpo.data
img = next(n.image for m in me.materials if m for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
W, H = img.size
pix = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)  # imagem 8 bits: valores sRGB, de baixo para cima
uv = me.uv_layers.active.data

# --- 1. Cor e brilho ----------------------------------------------------------------------------------------------
if "Cor" in me.color_attributes:
    me.color_attributes.remove(me.color_attributes["Cor"])
cor = me.color_attributes.new("Cor", "FLOAT_COLOR", "CORNER")
n_brilho = 0
for li, l in enumerate(uv):
    x = min(W - 1, max(0, int(l.uv.x * W)))
    y = min(H - 1, max(0, int(l.uv.y * H)))
    sr, sg, sb, _a = pix[y, x]
    r, g, b = [(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in (sr, sg, sb)]  # linear
    brilho = 0.0
    if sr > 0.85 and 0.35 < sg < 0.85 and sb < 0.35 and sr - sb > 0.55:
        brilho = 0.8 if sg > 0.55 else 0.6   # lava/chama acesa
    if sr > 0.75 and sg > 0.55 and sb < 0.30 and sr - sb > 0.5 and sg > 0.65:
        brilho = 0.9                         # amarelo/âmbar (olhos, miolo da chama)
    n_brilho += brilho > 0
    cor.data[li].color = (r, g, b, 1.0 - brilho)
me.color_attributes.active_color = cor
me.color_attributes.render_color_index = me.color_attributes.find("Cor")
print(f"cantos com brilho: {n_brilho} de {len(uv)}")

# --- 2. Pesos -----------------------------------------------------------------------------------------------------
arm = bpy.data.objects["Esqueleto"]
ossos = {b.name for b in arm.data.bones}
gnome = {g.index: g.name for g in corpo.vertex_groups}
com = [v for v in me.vertices if any(g.weight > 1e-4 and gnome[g.group] in ossos for g in v.groups)]
kd = KDTree(len(com))
for i, v in enumerate(com):
    kd.insert(v.co, i)
kd.balance()
copiados = 0
for v in me.vertices:
    if not any(g.weight > 1e-4 and gnome[g.group] in ossos for g in v.groups):
        _co, i, _d = kd.find(v.co)
        for g in com[i].groups:
            corpo.vertex_groups[g.group].add([v.index], g.weight, "REPLACE")
        copiados += 1
limpos = 0
for v in me.vertices:
    ws = sorted(((g.group, g.weight) for g in v.groups if gnome[g.group] in ossos), key=lambda t: -t[1])
    manter = [(gi, w) for gi, w in ws[:4] if w > 0.01]
    soma = sum(w for _gi, w in manter) or 1.0
    for gi, _w in ws:
        corpo.vertex_groups[gi].remove([v.index])
    for gi, w in manter:
        corpo.vertex_groups[gi].add([v.index], w / soma, "REPLACE")
    limpos += len(ws) > len(manter)
print(f"pesos: {copiados} vértices herdaram do vizinho; {limpos} vértices aparados para <= 4 influências")

# --- 3. Regiões para a checagem de colisão ------------------------------------------------------------------------
REGIAO = {"Head": "Cabeca", "Neck": "Cabeca", "Chest": "Tronco", "Spine": "Tronco", "Hips": "Tronco"}
for lado in ("L", "R"):
    for o in ("UpperArm", "Forearm", "Hand"):
        REGIAO[f"{o}.{lado}"] = f"PernaD.{lado}"
    for o in ("Thigh", "Shin", "Foot", "Toe"):
        REGIAO[f"{o}.{lado}"] = f"PernaT.{lado}"
for i in range(1, 6):
    REGIAO[f"Tail{i}"] = "Cauda" if i < 5 else "ChamaCauda"
nomes = sorted(set(REGIAO.values()))
if "peca" in me.attributes:
    me.attributes.remove(me.attributes["peca"])
at = me.attributes.new("peca", "INT", "POINT")
vals = []
for v in me.vertices:
    g = max(v.groups, key=lambda g: g.weight)
    vals.append(nomes.index(REGIAO.get(gnome[g.group], "Tronco")))
at.data.foreach_set("value", vals)
corpo["pecas"] = ",".join(nomes)
for p in me.polygons:
    p.use_smooth = True
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre, "regiões", nomes)
