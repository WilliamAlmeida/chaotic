"""Fase 0/1: recorta a folha do Gemini em três painéis (frente, lado, costas) com a mesma escala e linha de chão,
gera as máscaras de silhueta (fundo cinza claro -> preto/branco) e mede o perfil de largura por altura.

Uso: python referencia.py <pasta_ref> [imagem.jpeg]
Saídas em <pasta_ref>: front.png, side.png, back.png, mascara_*.png, medidas.json
"""
import json, sys, os
import numpy as np
from PIL import Image

pasta = sys.argv[1]
img = Image.open(os.path.join(pasta, sys.argv[2] if len(sys.argv) > 2 else "conceito_v2_gemini.jpeg")).convert("RGB")
a = np.asarray(img).astype(np.float32)
# Fundo: cinza-azulado claro quase uniforme. Sujeito: saturado ou escuro.
fundo = np.median(a[:20, :, :].reshape(-1, 3), axis=0)
dist = np.sqrt(((a - fundo) ** 2).sum(axis=2))
masc = dist > 38
# Tira linhas finas horizontais (linha de chão desenhada na folha): um pixel só conta se também há sujeito 3 px
# acima e 3 px abaixo.
masc = masc & np.roll(masc, 3, axis=0) & np.roll(masc, -3, axis=0)
# Painéis: colunas sem sujeito separam as vistas.
colunas = masc.sum(axis=0)
ocupado = colunas > 2
trechos, ini = [], None
for x, o in enumerate(ocupado):
    if o and ini is None:
        ini = x
    if not o and ini is not None:
        if x - ini > 5:
            trechos.append((ini, x))
        ini = None
if ini is not None:
    trechos.append((ini, len(ocupado)))
# Junta trechos próximos (brasas soltas ao lado do corpo).
grupos = []
for t in trechos:
    if grupos and t[0] - grupos[-1][1] < 60:
        grupos[-1] = (grupos[-1][0], t[1])
    else:
        grupos.append(t)
print("painéis (x):", grupos, "fundo", fundo)
nomes = ["front", "side", "back"]
medidas = {"fundo_rgb": fundo.tolist(), "paineis": {}}
for nome, (x0, x1) in zip(nomes, grupos):
    sub = masc[:, x0:x1]
    linhas = np.where(sub.sum(axis=1) > 0)[0]
    y0, y1 = int(linhas.min()), int(linhas.max())
    # Recorte com margem e mesma altura para as três vistas (mesma escala, mesma linha de chão).
    m = 20
    X0, X1 = max(0, x0 - m), min(a.shape[1], x1 + m)
    img.crop((X0, 0, X1, a.shape[0])).save(os.path.join(pasta, f"{nome}.png"))
    Image.fromarray((masc[:, X0:X1] * 255).astype(np.uint8)).save(os.path.join(pasta, f"mascara_{nome}.png"))
    # Perfil: largura do sujeito a cada 10 px de altura (só o maior trecho contínuo, sem as brasas soltas).
    perfil = []
    for y in range(y0, y1 + 1, 10):
        cols = np.where(masc[y, X0:X1])[0]
        perfil.append([y, int(cols.min()) + X0 if len(cols) else None, int(cols.max()) + X0 if len(cols) else None])
    medidas["paineis"][nome] = {"x": [int(x0), int(x1)], "y": [y0, y1], "recorte_x": [int(X0), int(X1)], "perfil": perfil}
    print(nome, "x", x0, x1, "y", y0, y1)
with open(os.path.join(pasta, "medidas.json"), "w") as f:
    json.dump(medidas, f, indent=1)
