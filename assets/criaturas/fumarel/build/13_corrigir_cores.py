"""Corrige as ilhas em que o modelo de imagem copiou a cor do RÓTULO em vez de pintar o material:
  - fumaça (Juba.*, Fiapo.*): frente azul-gelo e verso azul-petróleo -> cinza-fumaça da mesma luminosidade (o verso
    fica naturalmente mais escuro); a brasa laranja da raiz (matiz quente) fica como está;
  - verso das chamas (ChamaCauda, Crista): verde-oliva -> laranja de chama da mesma luminosidade.
Só mexe dentro das ilhas dessas peças (mais 16 px de sangria em volta delas).

Uso: python 13_corrigir_cores.py -- <master.blend> <atlas_registrado.png> <saida.png>
"""
import sys

import bpy
import numpy as np
from PIL import Image, ImageDraw

mestre, entrada, saida = sys.argv[sys.argv.index("--") + 1:][:3]
bpy.ops.wm.open_mainfile(filepath=mestre)
corpo = next(o for o in bpy.data.collections["LOW"].objects if o.type == "MESH")
me = corpo.data
nomes = corpo["pecas"].split(",")
peca = me.attributes["peca"].data
uv = me.uv_layers.active.data
TAM = 2048
mascara = {"fumaca": Image.new("L", (TAM, TAM), 0), "chama": Image.new("L", (TAM, TAM), 0)}
desenho = {k: ImageDraw.Draw(v) for k, v in mascara.items()}
for p in me.polygons:
    nome = nomes[peca[p.vertices[0]].value]
    grupo = "fumaca" if nome.startswith(("Juba", "Fiapo")) else ("chama" if nome.startswith(("ChamaCauda", "Crista")) else "")
    if grupo:
        pts = [(uv[l].uv.x * (TAM - 1), (1 - uv[l].uv.y) * (TAM - 1)) for l in p.loop_indices]
        desenho[grupo].polygon(pts, fill=255, outline=255)
img = np.asarray(Image.open(entrada).convert("RGB"), float) / 255
r, g, b = img[..., 0], img[..., 1], img[..., 2]
mx, mn = img.max(axis=2), img.min(axis=2)
d = np.where(mx - mn < 1e-6, 1e-6, mx - mn)
h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
s = np.where(mx < 1e-6, 0, (mx - mn) / np.maximum(mx, 1e-6))
lum = 0.299 * r + 0.587 * g + 0.114 * b
saida_img = img.copy()


def dilatar(m, n):
    m = m.copy()
    for _ in range(n):
        m = m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1)
    return m


m_f = dilatar(np.asarray(mascara["fumaca"]) > 0, 16)
fria = (h > 150) & (h < 260)  # azuis e verde-azulados (cor do rótulo)
alvo = m_f & fria
cinza = np.clip(lum * 1.02 + 0.02, 0, 1)
tom = np.stack([cinza * 0.98, cinza * 0.97, cinza * 1.02], axis=-1)  # cinza-fumaça levemente frio
saida_img[alvo] = tom[alvo]

m_c = dilatar(np.asarray(mascara["chama"]) > 0, 16)
oliva = m_c & (h > 38) & (h < 80) & (s > 0.25)
v = np.clip(mx * 1.15, 0, 1)
laranja = np.stack([v, np.clip(v * (0.45 + 0.45 * lum), 0, 1), np.clip(v * 0.12, 0, 1)], axis=-1)
saida_img[oliva] = laranja[oliva]
Image.fromarray((np.clip(saida_img, 0, 1) * 255).astype(np.uint8)).save(saida)
print(f"fumaça recolorida: {int(alvo.sum())} px; chama recolorida: {int(oliva.sum())} px -> {saida}")
