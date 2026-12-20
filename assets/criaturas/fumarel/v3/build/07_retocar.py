"""Fumarel v3, passo 7: retoque do atlas.

A textura do Tripo projetou o rosto da vista de frente também no traseiro (um "rosto" na anca, já presente na
malha gerada original). Aqui os triângulos do tronco que olham para trás na anca são repintados com a pelagem cinza
do próprio tronco (mediana dos pixels da ilha do tronco, com estrias leves) e a borda é suavizada.

Uso: python 07_retocar.py -- <mestre.blend> <atlas_entrada.png> <atlas_saida.png>
"""
import os
import sys

import bpy
import numpy as np
from PIL import Image, ImageFilter

mestre, atlas_in, atlas_out = sys.argv[sys.argv.index("--") + 1:][:3]
bpy.ops.wm.open_mainfile(filepath=mestre)
corpo = bpy.data.collections["LOW"].objects[0]
me = corpo.data
nomes = corpo["pecas"].split(",")
peca = [d.value for d in me.attributes["peca"].data]
uv = me.uv_layers["UVMap"].data
TAM = 2048
atlas = np.asarray(Image.open(atlas_in).convert("RGB").resize((TAM, TAM)), float).copy()
i_tronco = nomes.index("Tronco")
me.calc_loop_triangles()


def raster(lt):
    pts = np.array([[uv[l].uv.x * (TAM - 1), (1 - uv[l].uv.y) * (TAM - 1)] for l in lt.loops])
    x0, y0 = np.maximum(0, np.floor(pts.min(0)).astype(int) - 1)
    x1, y1 = np.minimum(TAM - 1, np.ceil(pts.max(0)).astype(int) + 1)
    if x1 < x0 or y1 < y0:
        return None
    gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
    (ax_, ay), (bx, by), (cx, cy) = pts
    den = (by - cy) * (ax_ - cx) + (cx - bx) * (ay - cy)
    if abs(den) < 1e-12:
        return None
    l1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
    l2 = ((cy - ay) * (gx - cx) + (ax_ - cx) * (gy - cy)) / den
    m = (l1 >= -0.02) & (l2 >= -0.02) & (1 - l1 - l2 >= -0.02)
    return x0, y0, x1, y1, m


tronco = np.zeros((TAM, TAM), bool)
anca = np.zeros((TAM, TAM), bool)
for lt in me.loop_triangles:
    if peca[lt.vertices[0]] != i_tronco:
        continue
    r = raster(lt)
    if r is None:
        continue
    x0, y0, x1, y1, m = r
    tronco[y0:y1 + 1, x0:x1 + 1] |= m
    c = lt.center
    if c.y > 0.50 and lt.normal.y > 0.05 and c.z > 0.45:
        anca[y0:y1 + 1, x0:x1 + 1] |= m
pelo = np.median(atlas[tronco & ~anca], axis=0)
rng = np.random.default_rng(7)
estrias = (rng.normal(0, 1, (TAM, 1)) * 7.0).repeat(TAM, axis=1)
novo = np.clip(pelo[None, None, :] + estrias[..., None] + rng.normal(0, 2.0, (TAM, TAM, 1)), 0, 255)
# Borda suave: máscara desfocada.
mascara = np.asarray(Image.fromarray((anca * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6)), float) / 255
mascara = np.where(anca, np.maximum(mascara, 0.85), mascara * 0.6)[..., None]
atlas = atlas * (1 - mascara) + novo * mascara
Image.fromarray(np.clip(atlas, 0, 255).astype(np.uint8)).save(atlas_out)
img = next(n.image for m in me.materials if m for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
if img.packed_file:
    img.unpack(method="REMOVE")
img.filepath = os.path.abspath(atlas_out)
img.source = "FILE"
img.reload()
img.pack()
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print(f"anca repintada: {int(anca.sum())} px com o cinza {pelo.round()}")
