"""Talhuno v2: folha conceito x modelo nas três vistas (mesma escala e mesma linha de chão) e sobreposição das
silhuetas (vermelho = só no conceito, azul = só no modelo), com a IoU de cada vista.

Uso: python 04_folha_conceito.py <conceito.jpeg> <pasta_render> <saida.png> [--modo cor] [--titulo texto]
Os renders vêm de 03_revisar.sh (0,0045 m/px vezes --res, 660 x 640, z do centro 1,38). O conceito é recortado nas
três vistas e reduzido de 0,00272 m/px (medida da folha: chão em z = 0, topo das lajes em pé em z ~ 2,45).
"""
import argparse
import json
import os

import numpy as np
from PIL import Image, ImageDraw

ap = argparse.ArgumentParser()
ap.add_argument("conceito")
ap.add_argument("render")
ap.add_argument("saida")
ap.add_argument("--modo", default="cor")
ap.add_argument("--titulo", default="Talhuno v2: conceito x modelo")
op = ap.parse_args()

S_CONC = 0.00272       # m/px do recorte do conceito (no tamanho original da folha / 1,04348)
S_REND = 0.0045        # m/px do render com --res 1
L, H = 660, 640
Z_CENTRO = 1.38
CHAO = H / 2 + Z_CENTRO / S_REND  # linha do chão no render (px)
ESC_TELA = 1.04348     # a folha original tem 2688 px; as caixas foram marcadas na folha mostrada a 2576 px
# Recortes: caixa (na folha mostrada), x do eixo do corpo e y do chão dentro do recorte (px da folha original).
VISTAS = {
    "frente": ((60, 250, 990, 1230), 490, 1010),
    "lado": ((1000, 250, 1600, 1240), 370, 1015),
    "costas": ((1600, 250, 2500, 1230), 470, 1010),
}

folha_conc = Image.open(op.conceito).convert("RGB")
a = np.asarray(folha_conc).astype(np.float32)
fundo = np.median(a[:30].reshape(-1, 3), axis=0)
mascara_folha = Image.fromarray(((np.sqrt(((a - fundo) ** 2).sum(axis=2)) > 30) * 255).astype(np.uint8))

linhas, numeros = [], {}
for vista, ((x0, y0, x1, y1), eixo, chao) in VISTAS.items():
    caixa = tuple(int(v * ESC_TELA) for v in (x0, y0, x1, y1))
    rec = folha_conc.crop(caixa)
    rec_m = mascara_folha.crop(caixa)
    k = S_CONC / S_REND
    w, h = int(rec.width * k), int(rec.height * k)  # o recorte está em px da folha original (= medidas)
    rec =rec.resize((w, h), Image.LANCZOS)
    rec_m = rec_m.resize((w, h), Image.LANCZOS)
    # Posiciona: eixo do corpo no meio, chão na linha do chão do render.
    dx = int(L / 2 - eixo * k)
    dy = int(CHAO - chao * k)
    conc = Image.new("RGB", (L, H), tuple(int(c) for c in fundo))
    conc.paste(rec, (dx, dy))
    mc = Image.new("L", (L, H), 0)
    mc.paste(rec_m, (dx, dy))
    r = Image.open(os.path.join(op.render, f"{op.modo}_{vista}.png")).convert("RGBA").resize((L, H), Image.LANCZOS)
    fundo_r = Image.new("RGBA", (L, H), (218, 221, 226, 255))
    fundo_r.alpha_composite(r)
    mr = np.asarray(r)[:, :, 3] > 128
    mf = np.asarray(mc) > 128
    iou = (mr & mf).sum() / max(1, (mr | mf).sum())
    numeros[vista] = round(float(iou), 3)
    sob = np.zeros((H, L, 3), np.uint8) + 235
    sob[mf & ~mr] = (230, 70, 60)
    sob[mr & ~mf] = (40, 150, 230)
    sob[mr & mf] = (120, 120, 120)
    linha = Image.new("RGB", (L * 3, H + 20), (255, 255, 255))
    linha.paste(conc, (0, 20))
    linha.paste(fundo_r.convert("RGB"), (L, 20))
    linha.paste(Image.fromarray(sob), (2 * L, 20))
    d = ImageDraw.Draw(linha)
    d.text((4, 4), f"{vista}: conceito", fill=(0, 0, 0))
    d.text((L + 4, 4), f"{vista}: modelo v2 ({op.modo})", fill=(0, 0, 0))
    d.text((2 * L + 4, 4), f"silhuetas (vermelho só conceito, azul só modelo)  IoU {iou:.3f}", fill=(0, 0, 0))
    linhas.append(linha)

f = Image.new("RGB", (L * 3, sum(l.height for l in linhas) + 24), (255, 255, 255))
ImageDraw.Draw(f).text((4, 6), op.titulo, fill=(0, 0, 0))
y = 24
for l in linhas:
    f.paste(l, (0, y))
    y += l.height
f.save(op.saida)
with open(os.path.splitext(op.saida)[0] + ".json", "w") as arq:
    json.dump(numeros, arq)
print("IoU", numeros)
