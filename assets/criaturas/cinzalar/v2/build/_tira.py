"""Tira de revisão rápida (conceito em cima, v2 embaixo). Uso: python _tira.py <pasta_review>"""
import sys
from PIL import Image
R = sys.argv[1]
ims = [Image.open(f"{R}/vistas/cor_{n}.png").convert("RGBA") for n in ("frente", "lado", "costas", "3q")]
ref = Image.open(f"{R}/../../ref/conceito_gemini.jpeg").convert("RGB")
conc = [ref.crop((30, 200, 960, 1130)), ref.crop((940, 200, 1870, 1130)), ref.crop((1720, 200, 2650, 1130))]
W = 640
f = Image.new("RGB", (W * 4, W * 2), (225, 226, 230))
for i, c in enumerate(conc):
    f.paste(c.resize((W, W)), (i * W, 0))
for i, im in enumerate(ims):
    g = Image.new("RGBA", im.size, (225, 226, 230, 255)); g.alpha_composite(im)
    f.paste(g.convert("RGB").resize((W, W)), (i * W, W))
f.save(f"{R}/_tira.png")
