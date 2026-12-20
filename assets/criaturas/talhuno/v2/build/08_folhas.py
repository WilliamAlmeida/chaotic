"""Talhuno v2: folhas de evidência em production/qa/evidence/.

  talhuno-v2-comparacao.webp: conceito (Gemini) x v2 (render toon do Blender) x atual do jogo, em frente / lado /
      costas, e uma linha da v2 no renderer do próprio Godot (material toon do jogo, se as imagens existirem).
  talhuno-v2-poses.webp: 6 poses dos clipes do jogo (parado, andar, atacar, investida = clipe_027, área =
      clipe_028, derrota), vista 3/4.

Uso: python 08_folhas.py <assets/criaturas> <evidence> [pasta com godot_0..3.png]
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

C, E = sys.argv[1:3]
GODOT = sys.argv[3] if len(sys.argv) > 3 else ""
FUNDO = (43, 52, 66, 255)
try:
    FONTE = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)
except OSError:
    FONTE = ImageFont.load_default()


def caixa(im, W, H, fundo=FUNDO):
    im = im.convert("RGBA")
    if fundo != FUNDO or im.getextrema()[3][0] < 255:
        bb = im.getbbox() or (0, 0, im.width, im.height)
    else:
        bb = (0, 0, im.width, im.height)
    im = im.crop(bb)
    e = min((W - 20) / im.width, (H - 20) / im.height)
    im = im.resize((max(1, int(im.width * e)), max(1, int(im.height * e))), Image.LANCZOS)
    f = Image.new("RGBA", (W, H), fundo)
    f.alpha_composite(im, ((W - im.width) // 2, (H - im.height) // 2))
    return f.convert("RGB")


def recorte_godot(caminho):
    """Imagem do Godot sem o fundo (vira transparente, para o recorte por bbox)."""
    im = Image.open(caminho).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, _a = px[x, y]
            if abs(r - 43) + abs(g - 52) + abs(b - 66) < 12:
                px[x, y] = (0, 0, 0, 0)
    return im


ESC = 1.04348  # caixas marcadas na folha mostrada a 2576 px; a original tem 2688
ref = Image.open(os.path.join(C, "talhuno/ref/conceito_gemini.jpeg")).convert("RGB")
caixas = [(60, 250, 990, 1230), (1000, 250, 1600, 1240), (1600, 250, 2500, 1230)]
conceito = [ref.crop(tuple(int(v * ESC) for v in c)) for c in caixas]
vistas = ("frente", "lado", "costas")
v2 = [Image.open(os.path.join(C, f"talhuno/v2/review/final/cor_{n}.png")) for n in vistas]
atual = [Image.open(os.path.join(C, f"talhuno/v2/review/atual/cor_{n}.png")) for n in vistas]
linhas = [("conceito (Gemini)", conceito, (220, 222, 226, 255)), ("v2 por código (render toon no Blender)", v2, FUNDO),
          ("atual do jogo", atual, FUNDO)]
if GODOT and os.path.exists(os.path.join(GODOT, "godot_0.png")):
    linhas.insert(2, ("v2 no Godot (material toon do jogo)",
                      [recorte_godot(os.path.join(GODOT, f"godot_{i}.png")) for i in (0, 1, 2)], FUNDO))
W, H = 520, 500
f = Image.new("RGB", (W * 3, (H + 22) * len(linhas) + 30), FUNDO[:3])
d = ImageDraw.Draw(f)
d.text((8, 8), "Talhuno v2: conceito x modelo novo (malha por código, esqueleto e clipes atuais) x atual  |  "
               "frente / lado / costas", fill=(255, 255, 255), font=FONTE)
for r, (nome, ims, fundo) in enumerate(linhas):
    for c, im in enumerate(ims):
        y = 30 + r * (H + 22)
        f.paste(caixa(im, W, H, fundo), (c * W, y + 20))
        d.text((c * W + 6, y + 4), f"{nome} - {vistas[c]}", fill=(255, 255, 255), font=FONTE)
f.save(os.path.join(E, "talhuno-v2-comparacao.webp"), quality=90)

poses = [("parado", "parado"), ("andar", "andar"), ("atacar", "atacar"), ("clipe_027", "investida (clipe_027)"),
         ("clipe_028", "área (clipe_028)"), ("derrota", "derrota")]
CW, CH = 440, 420
g = Image.new("RGB", (CW * 3, (CH + 22) * 2 + 30), FUNDO[:3])
d = ImageDraw.Draw(g)
d.text((8, 8), "Talhuno v2: 6 poses dos clipes do jogo (3/4), blocos rígidos presos aos ossos", fill=(255, 255, 255), font=FONTE)
for i, (clipe, rotulo) in enumerate(poses):
    im = caixa(Image.open(os.path.join(C, f"talhuno/v2/review/poses/cor_3q_{clipe}.png")), CW, CH)
    x, y = (i % 3) * CW, 30 + (i // 3) * (CH + 22)
    g.paste(im, (x, y + 20))
    d.text((x + 6, y + 4), rotulo, fill=(255, 255, 255), font=FONTE)
g.save(os.path.join(E, "talhuno-v2-poses.webp"), quality=90)
print("ok")
