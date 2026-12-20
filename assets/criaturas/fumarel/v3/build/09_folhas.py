"""Fumarel v3: folhas de evidência (conceito x atual x v3, e 6 poses antes x depois). Uso: python 07_folhas.py <criaturas> <evidence>"""
import sys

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


ref = Image.open(C + "/fumarel/ref/conceito_gemini.jpeg").convert("RGB")
conceito = [ref.crop((95, 175, 315, 585)), ref.crop((360, 175, 1015, 585)), ref.crop((1025, 175, 1255, 585)),
            ref.crop((140, 215, 275, 365))]
atual = [Image.open(C + "/fumarel/review/atual/cor_" + n + ".png") for n in ("frente", "lado", "3q", "rosto")]
v3 = [Image.open(C + "/fumarel/v3/review/textura_" + n + ".png") for n in ("frente", "lado", "3q", "rosto")]
W, H = 430, 380
cols = ["frente", "lado", "3/4 (conceito: costas)", "close do rosto"]
f = Image.new("RGB", (W * 4, (H + 22) * 3 + 30), (43, 52, 66))
d = ImageDraw.Draw(f)
d.text((8, 8), "Fumarel: conceito (Gemini) x atual do jogo (primitivas) x v3 (malha Tripo 3D encaixada no esqueleto "
               "atual, textura rebakeada)", fill=(255, 255, 255))
for r, (nome, lin) in enumerate((("conceito", conceito), ("atual", atual), ("v3", v3))):
    for c, im in enumerate(lin):
        y = 30 + r * (H + 22)
        bg = (220, 222, 226, 255) if nome == "conceito" else (43, 52, 66, 255)
        f.paste(caixa(im, W, H, bg), (c * W, y + 20))
        d.text((c * W + 6, y + 4), nome + " - " + cols[c], fill=(255, 255, 255))
f.save(E + "/fumarel-v3-comparacao.webp", quality=90)
nomes = ["andar", "correr", "atacar", "salto", "clipe_001", "derrota"]
# Antes/depois do ajuste de esqueleto (patas e cauda), juba e fumaça: linha de cima = review/poses_antes,
# linha de baixo = review/poses.
CW, CH = 330, 300
g = Image.new("RGB", (CW * 6, (CH + 22) * 2 + 30), (43, 52, 66))
d = ImageDraw.Draw(g)
d.text((8, 8), "Fumarel v3: antes (em cima) x depois (embaixo): patas abertas, cauda pendendo em gancho, juba de "
               "fiapos, flancos sem esticar", fill=(255, 255, 255))
for r, pasta in enumerate(("poses_antes", "poses")):
    for i, n in enumerate(nomes):
        im = caixa(Image.open(C + "/fumarel/v3/review/" + pasta + "/textura_3q_" + n + ".png"), CW, CH)
        x, y = i * CW, 30 + r * (CH + 22)
        g.paste(im, (x, y + 20))
        d.text((x + 6, y + 4), ("antes - " if r == 0 else "depois - ") + n, fill=(255, 255, 255))
g.save(E + "/fumarel-v3-poses-antes-depois.webp", quality=90)
print("ok")
