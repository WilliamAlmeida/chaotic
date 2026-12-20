"""Layout de UV do Fumarel rotulado por PAPEL de material, para o modelo de imagem saber o que é cada ilha.

Mesmo canvas do uv-layout.png (2048 px, v para cima). O papel vem da peça e da cor de vértice da face. O verso das
peças chatas (fiapos de fumaça, chamas, placas, chifres, orelhas: atributo "lk" = -1) sai num tom mais escuro do
mesmo papel, com "(verso)" na legenda, para o modelo não juntar frente e verso numa "gema" lapidada.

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
nomes = corpo["pecas"].split(",")
peca = me.attributes["peca"].data
lk = me.attributes["lk"].data
TAM, SS = 2048, 2

PAPEIS = {
    "pelagem cinza (dorso, flancos, cabeca)": (150, 148, 160),
    "pelagem clara (peito, barriga, focinho)": (225, 222, 230),
    "carvao (listras, meias das patas, lagrimas)": (40, 38, 48),
    "nariz": (120, 60, 70),
    "obsidiana (chifres, placas, garras)": (70, 40, 120),
    "brasa (rachaduras de lava, raiz da fumaca, miolo da orelha)": (255, 110, 20),
    "fumaca (fiapos da juba e das patas)": (120, 190, 220),
    "chama (ponta da cauda, crista)": (255, 200, 40),
    "olhos acesos": (255, 255, 160),
    "presas": (250, 245, 230),
}


def srgb(c):
    return [((x * 12.92) if x <= 0.0031308 else (1.055 * x ** (1 / 2.4) - 0.055)) for x in c]


def papel(nome, r, g, b, brilho):
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    if nome == "Rosto":
        return "olhos acesos" if brilho > 0.5 else "presas"
    if nome.startswith(("ChamaCauda", "Crista")):
        return "chama (ponta da cauda, crista)"
    if nome.startswith(("Juba", "Fiapo")):
        return "brasa (rachaduras de lava, raiz da fumaca, miolo da orelha)" if brilho > 0.2 else \
            "fumaca (fiapos da juba e das patas)"
    if nome.startswith(("Chifres", "Placas", "Garras")):
        return "brasa (rachaduras de lava, raiz da fumaca, miolo da orelha)" if brilho > 0.3 else \
            "obsidiana (chifres, placas, garras)"
    if brilho > 0.3 or (s > 0.5 and h * 360 < 40 and l > 0.3):
        return "brasa (rachaduras de lava, raiz da fumaca, miolo da orelha)"
    if s > 0.2 and h * 360 > 330 or (0.15 < l < 0.4 and s > 0.15 and h * 360 < 20):
        return "nariz"
    if l < 0.3:
        return "carvao (listras, meias das patas, lagrimas)"
    if l > 0.72:
        return "pelagem clara (peito, barriga, focinho)"
    return "pelagem cinza (dorso, flancos, cabeca)"


uv = me.uv_layers.active.data
cor = me.color_attributes["Cor"].data
img = Image.new("RGB", (TAM * SS, TAM * SS), (110, 111, 117))
d = ImageDraw.Draw(img)
area = {}
usados = set()
for poli in me.polygons:
    cs = [cor[li].color for li in poli.loop_indices]
    media = [sum(c[i] for c in cs) / len(cs) for i in range(4)]
    r, g, b = srgb(media[:3])
    nome = nomes[peca[poli.vertices[0]].value]
    p = papel(nome, r, g, b, 1 - media[3])
    c = PAPEIS[p]
    verso = sum(lk[v].value for v in poli.vertices) / len(poli.vertices) < -0.3
    if verso:
        c = tuple(int(x * 0.62) for x in c)
        p = p + " (verso)"
    usados.add((p, c))
    pts = [(uv[li].uv.x * (TAM * SS - 1), (1 - uv[li].uv.y) * (TAM * SS - 1)) for li in poli.loop_indices]
    d.polygon(pts, fill=c, outline=c)
    area[p] = area.get(p, 0.0) + poli.area
img.resize((TAM, TAM), Image.LANCZOS).save(os.path.join(pasta, "uv-layout-rotulado.png"))

usados = sorted(usados)
leg = Image.new("RGB", (720, 28 * len(usados) + 20), (255, 255, 255))
dl = ImageDraw.Draw(leg)
fonte = ImageFont.load_default()
for i, (nome, c) in enumerate(usados):
    dl.rectangle((10, 10 + 28 * i, 40, 32 + 28 * i), fill=c, outline=(0, 0, 0))
    dl.text((52, 15 + 28 * i), nome, fill=(0, 0, 0), font=fonte)
leg.save(os.path.join(pasta, "uv-layout-rotulado-legenda.png"))
with open(os.path.join(pasta, "uv-layout-rotulado.json"), "w") as f:
    json.dump({"cores_rgb": {n: c for n, c in usados}, "area_3d_m2": {k: round(v, 4) for k, v in area.items()}}, f,
              indent=1, ensure_ascii=False)
print("papéis (m²):", {k: round(v, 3) for k, v in sorted(area.items())})
