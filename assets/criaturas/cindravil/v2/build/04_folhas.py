"""Cindravil v2: folhas de evidência (conceito x v2 x atual; 6 poses). Python com Pillow (Windows).

Uso: python 04_folhas.py <assets/criaturas> <production/qa/evidence>
Lê ref/conceito_gemini.jpeg, ref/modelo_atual.png, v2/review/vistas/cor_*.png e v2/review/poses/cor_3q_*.png.
"""
import sys

from PIL import Image, ImageDraw, ImageFont

C, E = sys.argv[1:3]
P = C + "/cindravil"
FUNDO_CLARO = (225, 226, 230)
FUNDO_ESCURO = (43, 52, 66)
FONTE = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 15)


def caixa(im, W, H, fundo):
    im = im.convert("RGBA")
    if im.getbbox() and im.getextrema()[3][0] < 255:  # com transparência: recorta pelo conteúdo
        im = im.crop(im.getbbox())
    e = min((W - 20) / im.width, (H - 20) / im.height)
    im = im.resize((max(1, int(im.width * e)), max(1, int(im.height * e))), Image.LANCZOS)
    f = Image.new("RGBA", (W, H), fundo + (255,))
    f.alpha_composite(im, ((W - im.width) // 2, (H - im.height) // 2))
    return f.convert("RGB")


def recorte_fundo(im, fundo, limiar=40):
    """Recorta a folha pelo que difere do fundo (o atual tem fundo escuro chapado)."""
    from PIL import ImageChops
    d = ImageChops.difference(im, Image.new("RGB", im.size, fundo)).convert("L").point(lambda v: 255 if v > limiar else 0)
    return im.crop(d.getbbox())


ref = Image.open(P + "/ref/conceito_gemini.jpeg").convert("RGB")
conceito = [ref.crop((150, 470, 650, 1090)), ref.crop((700, 470, 2060, 1090)), ref.crop((2040, 470, 2560, 1110))]
conceito = [recorte_fundo(c, (226, 226, 228), 30) for c in conceito]
atual_folha = Image.open(P + "/ref/modelo_atual.png").convert("RGB")
w3 = atual_folha.width // 3
atual = [recorte_fundo(atual_folha.crop((i * w3, 0, (i + 1) * w3, atual_folha.height)), (43, 52, 66))
         for i in range(3)]
v2 = [Image.open(P + "/v2/review/vistas/cor_" + n + ".png") for n in ("frente", "lado", "costas", "3q")]

COLS = [("frente", 360), ("lado", 860), ("costas", 360), ("3/4", 420)]
H = 360
f = Image.new("RGB", (sum(w for _n, w in COLS), (H + 26) * 3 + 34), FUNDO_ESCURO)
d = ImageDraw.Draw(f)
d.text((8, 10), "Cindravil: conceito (Gemini) x v2 (modelado por código no Blender, esqueleto e clipes atuais) x atual "
                "do jogo", fill=(255, 255, 255), font=FONTE)
linhas = (("conceito", conceito, FUNDO_CLARO), ("v2", v2, FUNDO_CLARO), ("atual", atual, FUNDO_ESCURO))
for r, (nome, ims, fundo) in enumerate(linhas):
    y = 34 + r * (H + 26)
    x = 0
    for c, im in enumerate(ims):
        W = COLS[c][1]
        f.paste(caixa(im, W, H, fundo), (x, y + 22))
        d.text((x + 6, y + 6), f"{nome} - {COLS[c][0]}", fill=(255, 255, 255), font=FONTE)
        x += W
f.save(E + "/cindravil-v2-comparacao.webp", quality=90)

nomes = ["parado", "andar", "atacar", "conjurar", "esquiva", "derrota"]
CW, CH = 440, 360
g = Image.new("RGB", (CW * 3, (CH + 24) * 2 + 34), FUNDO_ESCURO)
d = ImageDraw.Draw(g)
d.text((8, 10), "Cindravil v2: poses dos clipes do jogo (3/4); crista, colar, cauda e patas presos aos ossos",
       fill=(255, 255, 255), font=FONTE)
for i, n in enumerate(nomes):
    x, y = (i % 3) * CW, 34 + (i // 3) * (CH + 24)
    g.paste(caixa(Image.open(P + "/v2/review/poses/cor_3q_" + n + ".png"), CW, CH, FUNDO_CLARO), (x, y + 22))
    d.text((x + 6, y + 6), n, fill=(255, 255, 255), font=FONTE)
g.save(E + "/cindravil-v2-poses.webp", quality=90)
print("ok")
