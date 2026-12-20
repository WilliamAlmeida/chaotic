"""Cinzalar v2: folhas de evidência (conceito x v2 x atual; 6 poses). Python com Pillow.

Uso: python 04_folhas.py <assets/criaturas> <production/qa/evidence>
Lê ref/conceito_gemini.jpeg, ref/modelo_atual.png, v2/review/vistas/cor_*.png e v2/review/poses/cor_3q_*.png.
"""
import sys

from PIL import Image, ImageDraw, ImageFont

C, E = sys.argv[1:3]
P = C + "/cinzalar"
FUNDO_CLARO = (225, 226, 230)
FUNDO_ESCURO = (43, 52, 66)
FONTE = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 15)


def caixa(im, W, H, fundo):
    im = im.convert("RGBA")
    if im.getbbox() and im.getextrema()[3][0] < 255:  # com transparência: recorta pelo conteúdo
        im = im.crop(im.getbbox())
    e = min((W - 24) / im.width, (H - 24) / im.height)
    im = im.resize((max(1, int(im.width * e)), max(1, int(im.height * e))), Image.LANCZOS)
    f = Image.new("RGBA", (W, H), fundo + (255,))
    f.alpha_composite(im, ((W - im.width) // 2, (H - im.height) // 2))
    return f.convert("RGB")


ref = Image.open(P + "/ref/conceito_gemini.jpeg").convert("RGB")
conceito = [ref.crop((30, 180, 960, 1180)), ref.crop((960, 180, 1680, 1180)), ref.crop((1700, 180, 2660, 1180))]
atual_folha = Image.open(P + "/ref/modelo_atual.png").convert("RGB")
w3 = atual_folha.width // 3
atual = [atual_folha.crop((i * w3, 0, (i + 1) * w3, atual_folha.height)) for i in range(3)]
v2 = [Image.open(P + "/v2/review/vistas/cor_" + n + ".png") for n in ("frente", "lado", "costas")]
v2_3q = Image.open(P + "/v2/review/vistas/cor_3q.png")

W, H = 520, 470
f = Image.new("RGB", (W * 4, (H + 26) * 3 + 34), FUNDO_ESCURO)
d = ImageDraw.Draw(f)
d.text((8, 10), "Cinzalar: conceito (Gemini) x v2 (modelado por código no Blender, esqueleto e clipes atuais) x atual "
                "do jogo (cauda com descanso novo: pende em gancho)", fill=(255, 255, 255), font=FONTE)
cols = ["frente", "lado", "costas", "3/4"]
linhas = (("conceito", conceito, FUNDO_CLARO), ("v2", v2 + [v2_3q], FUNDO_CLARO), ("atual", atual, FUNDO_ESCURO))
for r, (nome, ims, fundo) in enumerate(linhas):
    y = 34 + r * (H + 26)
    for c, im in enumerate(ims):
        f.paste(caixa(im, W, H, fundo), (c * W, y + 22))
        d.text((c * W + 6, y + 6), f"{nome} - {cols[c]}", fill=(255, 255, 255), font=FONTE)
f.save(E + "/cinzalar-v2-comparacao.webp", quality=90)

nomes = ["parado", "andar", "atacar", "clipe_012", "esquiva", "derrota"]
CW, CH = 420, 460
g = Image.new("RGB", (CW * 3, (CH + 24) * 2 + 34), FUNDO_ESCURO)
d = ImageDraw.Draw(g)
d.text((8, 10), "Cinzalar v2: poses dos clipes do jogo (3/4; clipe_012 = Pena Cadente); penas presas aos ossos das asas, asas de baixo na bacia",
       fill=(255, 255, 255), font=FONTE)
for i, n in enumerate(nomes):
    x, y = (i % 3) * CW, 34 + (i // 3) * (CH + 24)
    g.paste(caixa(Image.open(P + "/v2/review/poses/cor_3q_" + n + ".png"), CW, CH, FUNDO_CLARO), (x, y + 22))
    d.text((x + 6, y + 6), n, fill=(255, 255, 255), font=FONTE)
g.save(E + "/cinzalar-v2-poses.webp", quality=90)
print("ok")
