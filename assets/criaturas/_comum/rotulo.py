"""Layout de UV rotulado por PAPEL de material (para o modelo de imagem saber o que é cada ilha).

Mesmo canvas do uv-layout.png do export_guides.py (2048 px, v para cima). Cada face é pintada com uma cor chapada pelo
papel, deduzido da cor de vértice da própria face (a pintura de cor de vértice já separa os materiais):
carvão (rosto, mãos), manto (vermelho), dentro do manto/mangas (vinho), chamas (laranja), dourado, bronze (tubos) e
brilho (núcleo, olhos, boca, pontas acesas). Também grava a legenda à parte e a contagem de área por papel.

Uso: python 09_rotulo.py -- <master.blend> <pasta_texturas>
"""
import colorsys
import json
import os
import sys

import bpy
from PIL import Image, ImageDraw, ImageFont

mestre, pasta = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=mestre)
corpo = next(o for o in bpy.data.collections["LOW"].objects if o.type == "MESH")
me = corpo.data
TAM, SS = 2048, 2

PAPEIS = {
    "carvao (rosto, maos)": (45, 42, 52),
    "manto vermelho": (190, 38, 40),
    "vinho (dentro do manto e das mangas)": (95, 18, 30),
    "chamas (laranja)": (250, 130, 25),
    "dourado (gola, cinto, frisos, raios)": (235, 195, 60),
    "bronze (tubos de orgao)": (140, 92, 45),
    "brilho (nucleo, olhos, boca, pontas acesas)": (255, 255, 190),
    "preto (boca dos tubos, borda da boca)": (10, 10, 12),
}


def srgb(c):
    return [((x * 12.92) if x <= 0.0031308 else (1.055 * x ** (1 / 2.4) - 0.055)) for x in c]


def papel(r, g, b, brilho):
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    h *= 360
    if brilho > 0.55:
        return "brilho (nucleo, olhos, boca, pontas acesas)"
    if l < 0.1:
        return "preto (boca dos tubos, borda da boca)"
    if l < 0.24 and s < 0.35:
        return "carvao (rosto, maos)"
    if h < 18 or h > 340:
        return "vinho (dentro do manto e das mangas)" if l < 0.3 else "manto vermelho"
    if h < 33:
        return "bronze (tubos de orgao)" if (s < 0.55 and l < 0.55) else "chamas (laranja)"
    if h < 46:
        return "bronze (tubos de orgao)" if l < 0.55 and s < 0.6 else "dourado (gola, cinto, frisos, raios)"
    return "dourado (gola, cinto, frisos, raios)" if brilho < 0.3 else "brilho (nucleo, olhos, boca, pontas acesas)"


uv = me.uv_layers.active.data
cor = me.color_attributes["Cor"].data
img = Image.new("RGB", (TAM * SS, TAM * SS), (110, 111, 117))
d = ImageDraw.Draw(img)
area = {}
for poli in me.polygons:
    cs = [cor[li].color for li in poli.loop_indices]
    media = [sum(c[i] for c in cs) / len(cs) for i in range(4)]
    r, g, b = srgb(media[:3])
    p = papel(r, g, b, 1 - media[3])
    pts = [(uv[li].uv.x * (TAM * SS - 1), (1 - uv[li].uv.y) * (TAM * SS - 1)) for li in poli.loop_indices]
    d.polygon(pts, fill=PAPEIS[p], outline=PAPEIS[p])
    area[p] = area.get(p, 0.0) + poli.area
img.resize((TAM, TAM), Image.LANCZOS).save(os.path.join(pasta, "uv-layout-rotulado.png"))

leg = Image.new("RGB", (620, 30 * len(PAPEIS) + 20), (255, 255, 255))
dl = ImageDraw.Draw(leg)
fonte = ImageFont.load_default()
for i, (nome, c) in enumerate(PAPEIS.items()):
    dl.rectangle((10, 10 + 30 * i, 40, 34 + 30 * i), fill=c, outline=(0, 0, 0))
    dl.text((52, 16 + 30 * i), nome, fill=(0, 0, 0), font=fonte)
leg.save(os.path.join(pasta, "uv-layout-rotulado-legenda.png"))
with open(os.path.join(pasta, "uv-layout-rotulado.json"), "w") as f:
    json.dump({"cores_rgb": PAPEIS, "area_3d_m2": {k: round(v, 4) for k, v in area.items()}}, f, indent=1,
              ensure_ascii=False)
print("papéis (m²):", {k: round(v, 3) for k, v in area.items()})
