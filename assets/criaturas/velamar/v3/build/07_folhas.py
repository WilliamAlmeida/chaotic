"""Velamar v3: folhas de evidência (conceito x atual x v3, e 6 poses).

Os três painéis do conceito (frente, lado, costas) são achados pelas colunas que têm sujeito (fundo cinza liso); o
close do rosto é o quarto de cima do painel de frente. O lado e as costas se tocam (barbatana) e são separados
em x = 1920.

Uso: python 07_folhas.py <pasta_criaturas> <pasta_evidence>
"""
import sys

import numpy as np
from PIL import Image, ImageDraw

C, E = sys.argv[1:3]


def caixa(im, W, H, fundo=(43, 52, 66, 255)):
    im = im.convert("RGBA")
    bb = im.getbbox() or (0, 0, im.width, im.height)
    im = im.crop(bb)
    e = min((W - 20) / im.width, (H - 20) / im.height)
    im = im.resize((max(1, int(im.width * e)), max(1, int(im.height * e))), Image.LANCZOS)
    f = Image.new("RGBA", (W, H), fundo)
    f.alpha_composite(im, ((W - im.width) // 2, (H - im.height) // 2))
    return f.convert("RGB")


ref = Image.open(C + "/velamar/ref/conceito_gemini.jpeg").convert("RGB")
a = np.asarray(ref).astype(np.float32)
fundo = np.median(a[:20].reshape(-1, 3), axis=0)
masc = np.sqrt(((a - fundo) ** 2).sum(axis=2)) > 38
masc = masc & np.roll(masc, 3, axis=0) & np.roll(masc, -3, axis=0)  # tira a linha de chão tracejada
ocup = masc.sum(axis=0) > 2
trechos, ini = [], None
for x, o in enumerate(ocup):
    if o and ini is None:
        ini = x
    if not o and ini is not None:
        trechos.append((ini, x))
        ini = None
grupos = []
for t in trechos:
    if grupos and t[0] - grupos[-1][1] < 60:
        grupos[-1] = (grupos[-1][0], t[1])
    else:
        grupos.append(t)
grupos = sorted(grupos, key=lambda g: g[1] - g[0], reverse=True)[:3]
grupos.sort()
paineis = []
for x0, x1 in grupos:
    linhas = np.where(masc[:, x0:x1].any(axis=1))[0]
    paineis.append((x0 - 10, int(linhas.min()) - 10, x1 + 10, int(linhas.max()) + 10))
if len(paineis) == 2:
    # a ponta da barbatana do lado encosta no painel de costas: separa pelo vão medido na folha (x = 1920)
    x0, y0, x1, y1 = paineis[1]
    paineis[1:] = [(x0, y0, 1918, y1), (1922, y0, x1, y1)]
print("painéis do conceito:", paineis)
fx0, fy0, fx1, fy1 = paineis[0]
alt = fy1 - fy0
cx = (fx0 + fx1) // 2
rosto = (cx - int(alt * 0.13), fy0, cx + int(alt * 0.13), fy0 + int(alt * 0.27))
conceito = [ref.crop(paineis[0]), ref.crop(paineis[1]), ref.crop(paineis[2]), ref.crop(rosto)]
atual = [Image.open(C + "/velamar/v3/review/atual/cor_" + n + ".png") for n in ("frente", "lado", "3q", "rosto")]
v3 = [Image.open(C + "/velamar/v3/review/textura_" + n + ".png") for n in ("frente", "lado", "3q", "rosto")]
W, H = 460, 400
cols = ["frente", "lado", "3/4 (conceito: costas)", "close do rosto"]
f = Image.new("RGB", (W * 4, (H + 22) * 3 + 30), (43, 52, 66))
d = ImageDraw.Draw(f)
d.text((8, 8), "Velamar: conceito (Gemini) x atual do jogo (primitivas) x v3 (malha Tripo 3D encaixada no esqueleto "
               "atual, cauda refeita, textura rebakeada)", fill=(255, 255, 255))
for r, (nome, lin) in enumerate((("conceito", conceito), ("atual", atual), ("v3", v3))):
    for c, im in enumerate(lin):
        y = 30 + r * (H + 22)
        bg = (220, 222, 226, 255) if nome == "conceito" else (43, 52, 66, 255)
        f.paste(caixa(im, W, H, bg), (c * W, y + 20))
        d.text((c * W + 6, y + 4), nome + " - " + cols[c], fill=(255, 255, 255))
f.save(E + "/velamar-v3-comparacao.webp", quality=90)
nomes = ["andar", "correr", "atacar", "salto", "clipe_029", "derrota"]
ims = [caixa(Image.open(C + "/velamar/v3/review/poses/textura_3q_" + n + ".png"), 460, 400) for n in nomes]
g = Image.new("RGB", (460 * 3, (400 + 22) * 2 + 30), (43, 52, 66))
d = ImageDraw.Draw(g)
d.text((8, 8), "Velamar v3: poses dos clipes do jogo (esqueleto e clipes do velamar.glb atual, sem mudança)",
       fill=(255, 255, 255))
for i, (n, im) in enumerate(zip(nomes, ims)):
    x, y = (i % 3) * 460, 30 + (i // 3) * 422
    g.paste(im, (x, y + 20))
    d.text((x + 6, y + 4), n, fill=(255, 255, 255))
g.save(E + "/velamar-v3-poses.webp", quality=90)
print("ok")
