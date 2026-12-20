"""Folha de comparação "atual x nova" (frente, lado, 3/4 e close do rosto) a partir de duas pastas de render.

Uso: python comparacao.py <pasta_atual> <modo_atual> <pasta_nova> <modo_nova> <saida.webp> "<título>"
     (modo = prefixo dos PNG do render.py: cor, textura...)
"""
import sys

from PIL import Image, ImageDraw

atual, modo_a, nova, modo_n, saida, titulo = sys.argv[1:7]
cols = [("frente", "frente"), ("lado", "lado"), ("3q", "3/4"), ("rosto", "close do rosto")]
W, H = 460, 460
f = Image.new("RGB", (W * 4, (H + 24) * 2 + 30), (43, 52, 66))
d = ImageDraw.Draw(f)
d.text((8, 8), titulo, fill=(255, 255, 255))
for r, (pasta, modo, rotulo) in enumerate(((atual, modo_a, "atual"), (nova, modo_n, "v2"))):
    for c, (nome, t) in enumerate(cols):
        im = Image.open(f"{pasta}/{modo}_{nome}.png").convert("RGBA")
        bb = im.getbbox() or (0, 0, im.width, im.height)
        im = im.crop(bb)
        esc = min((W - 20) / im.width, (H - 20) / im.height)
        im = im.resize((max(1, int(im.width * esc)), max(1, int(im.height * esc))), Image.LANCZOS)
        fundo = Image.new("RGBA", (W, H), (43, 52, 66, 255))
        fundo.alpha_composite(im, ((W - im.width) // 2, (H - im.height) // 2))
        y = 30 + r * (H + 24)
        f.paste(fundo.convert("RGB"), (c * W, y + 20))
        d.text((c * W + 6, y + 4), f"{rotulo} - {t}", fill=(255, 255, 255))
f.save(saida, quality=90)
print("folha", saida, f.size)
