"""Folha de portão: referência x render x sobreposição das silhuetas, nas três vistas ortográficas, mais a faixa no
tamanho de jogo (128 px de altura do corpo) e as medidas (IoU da silhueta e largura por faixa de altura).

Uso: python 05_folha.py <pasta_ref> <pasta_render> <saida.png> [--modo cor] [--titulo "texto"]
Renders vêm de 04_render.py (eixo do corpo no centro, mesma escala da referência vezes --res).
A IoU é registrada no mundo (mesma escala e mesma linha de chão): altura errada ou corpo fora do eixo contam.
"""
import argparse
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ap = argparse.ArgumentParser()
ap.add_argument("ref")
ap.add_argument("render")
ap.add_argument("saida")
ap.add_argument("--modo", default="cor")
ap.add_argument("--titulo", default="")
ap.add_argument("--imagem", default="conceito_v2_gemini.jpeg")
ap.add_argument("--mpx", type=float, default=0.00381)
ap.add_argument("--ztopo", type=float, default=2.4895, help="z (m) da linha 0 da folha")
ap.add_argument("--largura", type=int, default=420)
ap.add_argument("--altura", type=int, default=640)
ap.add_argument("--eixos", default="", help="x (px da folha) do eixo de cada painel: front:203,side:698,back:1140")
op = ap.parse_args()

L, H = op.largura, op.altura
img = Image.open(os.path.join(op.ref, op.imagem)).convert("RGB")
EIXOS = {k: float(v) for k, v in (p.split(":") for p in op.eixos.split(",") if p)}
a = np.asarray(img).astype(np.float32)
fundo = np.median(a[:20, :, :].reshape(-1, 3), axis=0)
masc_total = np.sqrt(((a - fundo) ** 2).sum(axis=2)) > 38
medidas = json.load(open(os.path.join(op.ref, "medidas.json")))


def eixo(painel):
    """Eixo do corpo no painel: centro do trecho contínuo da cintura (linha 318) mais perto do meio do painel."""
    x0, x1 = medidas["paineis"][painel]["x"]
    linha = masc_total[318, x0:x1]
    trechos, ini = [], None
    for x, v in enumerate(linha):
        if v and ini is None:
            ini = x
        if not v and ini is not None:
            trechos.append((ini, x - 1)); ini = None
    meio = (x1 - x0) / 2
    t = min(trechos, key=lambda r: abs((r[0] + r[1]) / 2 - meio))
    return x0 + (t[0] + t[1]) / 2


def recorte_ref(painel):
    c = EIXOS.get(painel) or eixo(painel)
    x0 = int(round(c - L / 2))
    caixa = (x0, 0, x0 + L, H)
    return img.crop(caixa), Image.fromarray((masc_total * 255).astype(np.uint8)).crop(caixa), c


PAINEIS = [("frente", "front"), ("lado", "side"), ("costas", "back")]
linhas, numeros = [], {}
fonte = ImageFont.load_default()
for vista, painel in PAINEIS:
    ref, mref, c = recorte_ref(painel)
    r = Image.open(os.path.join(op.render, f"{op.modo}_{vista}.png")).convert("RGBA").resize((L, H), Image.LANCZOS)
    fundo_r = Image.new("RGBA", (L, H), (218, 221, 226, 255))
    fundo_r.alpha_composite(r)
    mr = np.asarray(r)[:, :, 3] > 128
    mf = np.asarray(mref) > 128
    inter, uniao = (mr & mf).sum(), (mr | mf).sum()
    iou = inter / max(1, uniao)
    # Larguras por faixa de altura (metros) e alturas extremas.
    M = op.mpx
    faixas = {}
    for nome_f, (y0, y1) in {f"faixa{i}": (i * H // 6, (i + 1) * H // 6) for i in range(6)}.items():
        def larg(m):
            cols = np.where(m[y0:y1].any(axis=0))[0]
            return (cols.max() - cols.min() + 1) * M if len(cols) else 0.0
        faixas[nome_f] = [round(larg(mf), 3), round(larg(mr), 3)]
    def alturas(m):
        lin = np.where(m.any(axis=1))[0]
        return (round(op.ztopo - lin.min() * M, 3), round(op.ztopo - lin.max() * M, 3)) if len(lin) else (0, 0)
    numeros[vista] = {"iou": round(float(iou), 3), "larguras_ref_x_modelo_m": faixas,
                      "topo_base_ref_m": alturas(mf), "topo_base_modelo_m": alturas(mr)}
    sob = np.zeros((H, L, 3), np.uint8) + 235
    sob[mf & ~mr] = (230, 70, 60)     # só na referência
    sob[mr & ~mf] = (40, 150, 230)    # só no modelo
    sob[mr & mf] = (120, 120, 120)    # nos dois
    linha = Image.new("RGB", (L * 3, H + 18), (255, 255, 255))
    linha.paste(ref, (0, 18))
    linha.paste(fundo_r.convert("RGB"), (L, 18))
    linha.paste(Image.fromarray(sob), (2 * L, 18))
    d = ImageDraw.Draw(linha)
    d.text((4, 3), f"{vista}: referência", fill=(0, 0, 0), font=fonte)
    d.text((L + 4, 3), f"modelo ({op.modo})", fill=(0, 0, 0), font=fonte)
    d.text((2 * L + 4, 3), f"silhuetas: vermelho só ref, azul só modelo  IoU {iou:.3f}", fill=(0, 0, 0), font=fonte)
    linhas.append(linha)

# Faixa no tamanho de jogo: corpo com ~128 px de altura (o recorte tem 567 px de corpo em 640).
esc = 128 / 567
jogo = Image.new("RGB", (L * 3, int(H * esc) + 18), (60, 66, 80))
dj = ImageDraw.Draw(jogo)
dj.text((4, 3), "tamanho de jogo (128 px de corpo): referência | modelo, frente / lado / costas", fill=(255, 255, 255),
        font=fonte)
x = 4
for vista, painel in PAINEIS:
    ref, _m, _c = recorte_ref(painel)
    pr = ref.resize((int(L * esc), int(H * esc)), Image.LANCZOS)
    r = Image.open(os.path.join(op.render, f"{op.modo}_{vista}.png")).convert("RGBA")
    pm = Image.new("RGBA", r.size, (60, 66, 80, 255)); pm.alpha_composite(r)
    pm = pm.convert("RGB").resize((int(L * esc), int(H * esc)), Image.LANCZOS)
    jogo.paste(pr, (x, 18)); jogo.paste(pm, (x + pr.width + 2, 18))
    x += pr.width * 2 + 24

folha = Image.new("RGB", (L * 3, sum(l.height for l in linhas) + jogo.height + 24), (255, 255, 255))
d = ImageDraw.Draw(folha)
d.text((4, 6), op.titulo or "portão", fill=(0, 0, 0), font=fonte)
y = 24
for l in linhas:
    folha.paste(l, (0, y)); y += l.height
folha.paste(jogo, (0, y))
folha.save(op.saida)
with open(os.path.splitext(op.saida)[0] + ".json", "w") as f:
    json.dump(numeros, f, indent=1, ensure_ascii=False)
print(json.dumps(numeros, indent=1, ensure_ascii=False))
