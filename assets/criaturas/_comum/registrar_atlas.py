"""Registra o atlas pintado pelo modelo de imagem nas ilhas de UV reais e grava o atlas final.

1. Amplia a pintura crua para 2048 (Lanczos), sem mexer no arquivo cru.
2. Rasteriza as ilhas de UV da malha "Pirocanto" (cada ilha com seu número) no mesmo canvas e procura o melhor
   deslocamento global (±12 px) entre "onde há pintura" e "onde há ilha"; aplica se melhorar.
3. Dentro de cada ilha usa só a pintura que não é fundo cinza; buracos (fundo dentro da ilha, borda deslocada) são
   preenchidos a partir do interior da própria ilha (propagação dos vizinhos da mesma ilha). Ilha sem nenhuma pintura
   recebe a cor do seu papel (rótulo).
4. Sangra ~16 px para fora das ilhas (cor do vizinho mais próximo) para a costura não puxar cinza nos mipmaps.
5. Grava atlas_final.png, uma sobreposição com o wire (conferência) e um relatório por ilha (buracos).

Uso: python 11_registrar_atlas.py -- <master.blend> <atlas_cru> <pasta_texturas> [<nome_saida>]
A pasta precisa ter uv-layout-rotulado.png e uv-wire.png (do mesmo UV). Saída padrão: atlas_final.png.
"""
import json
import os
import sys

import bpy
import numpy as np
from bpy_extras import mesh_utils
from PIL import Image, ImageDraw

args = sys.argv[sys.argv.index("--") + 1:]
mestre, cru, pasta = args[:3]
nome_saida = args[3] if len(args) > 3 else "atlas_final"
LIMIAR = float(args[4]) if len(args) > 4 else 26.0  # distância RGB ao cinza do fundo abaixo da qual o pixel é "fundo"
COR_FUNDO = [float(v) for v in args[5].split(",")] if len(args) > 5 else None
TAM = 2048
SANGRIA = 16
FUNDO = np.array([110, 111, 117], float)  # cinza do uv-layout / rotulado
bpy.ops.wm.open_mainfile(filepath=mestre)
corpo = next(o for o in bpy.data.collections["LOW"].objects if o.type == "MESH")
me = corpo.data
nomes = corpo["pecas"].split(",")
peca = [d.value for d in me.attributes["peca"].data]
uv = me.uv_layers.active.data

# --- ilhas ----------------------------------------------------------------------------------------------------------
ilhas = mesh_utils.mesh_linked_uv_islands(me)
ids = Image.new("I", (TAM, TAM), 0)
d = ImageDraw.Draw(ids)
nome_ilha = {}
for n, polis in enumerate(ilhas, start=1):
    for pi in polis:
        p = me.polygons[pi]
        pts = [(uv[li].uv.x * (TAM - 1), (1 - uv[li].uv.y) * (TAM - 1)) for li in p.loop_indices]
        d.polygon(pts, fill=n, outline=n)
    nome_ilha[n] = nomes[peca[me.polygons[polis[0]].vertices[0]]]
ilha = np.asarray(ids, np.int32)
dentro = ilha > 0
rotulo = np.asarray(Image.open(os.path.join(pasta, "uv-layout-rotulado.png")).convert("RGB"), float)

# --- pintura crua ampliada ------------------------------------------------------------------------------------------
img = Image.open(cru).convert("RGB")
tam_cru = img.size
pint = np.asarray(img.resize((TAM, TAM), Image.LANCZOS), float)
if COR_FUNDO:
    FUNDO = np.array(COR_FUNDO)
e_fundo = np.sqrt(((pint - FUNDO) ** 2).sum(axis=2)) < LIMIAR
tem_tinta = ~e_fundo


def deslocar(a, dx, dy, vazio=0):
    s = np.full_like(a, vazio)
    h, w = a.shape[:2]
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    s[yd, xd] = a[ys, xs]
    return s


# Melhor deslocamento global (em 1/4 da resolução, depois confirmado).
peq_t = tem_tinta[::4, ::4]
peq_d = dentro[::4, ::4]
melhor = (0, 0, (peq_t == peq_d).mean())
for dy in range(-3, 4):
    for dx in range(-3, 4):
        c = (deslocar(peq_t, dx, dy, False) == peq_d).mean()
        if c > melhor[2] + 1e-4:
            melhor = (dx, dy, c)
dx, dy = melhor[0] * 4, melhor[1] * 4
concordancia_antes = float((tem_tinta == dentro).mean())
if dx or dy:
    pint = deslocar(pint, dx, dy)
    e_fundo = deslocar(e_fundo, dx, dy, True)
    tem_tinta = ~e_fundo
concordancia = float((tem_tinta == dentro).mean())

# --- preenchimento dentro das ilhas ---------------------------------------------------------------------------------
cor = np.where(dentro[..., None] & tem_tinta[..., None], pint, 0.0)
feito = dentro & tem_tinta
viz = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)]
for _ in range(400):
    falta = dentro & ~feito
    if not falta.any():
        break
    soma = np.zeros_like(cor)
    n = np.zeros(feito.shape, float)
    for ox, oy in viz:
        f = deslocar(feito, ox, oy, False) & (deslocar(ilha, ox, oy, -1) == ilha)
        soma += np.where(f[..., None], deslocar(cor, ox, oy), 0)
        n += f
    novo = falta & (n > 0)
    if not novo.any():
        break
    cor[novo] = soma[novo] / n[novo][:, None]
    feito |= novo
sem_tinta = dentro & ~feito
cor[sem_tinta] = rotulo[sem_tinta]  # ilha inteira sem pintura: cor do papel
feito |= sem_tinta

# --- sangria para fora ----------------------------------------------------------------------------------------------
for _ in range(SANGRIA):
    soma = np.zeros_like(cor)
    n = np.zeros(feito.shape, float)
    for ox, oy in viz:
        f = deslocar(feito, ox, oy, False)
        soma += np.where(f[..., None], deslocar(cor, ox, oy), 0)
        n += f
    novo = ~feito & (n > 0)
    cor[novo] = soma[novo] / n[novo][:, None]
    feito |= novo
cor[~feito] = np.array([70, 30, 28], float)  # resto do fundo: vermelho escuro neutro (não aparece no modelo)
final = Image.fromarray(np.clip(cor, 0, 255).astype(np.uint8))
final.save(os.path.join(pasta, nome_saida + ".png"))

# --- conferência ----------------------------------------------------------------------------------------------------
fio = Image.open(os.path.join(pasta, "uv-wire.png")).convert("RGBA")
sob = final.convert("RGBA")
fio_a = np.asarray(fio).copy()
fio_a[..., 3] = (fio_a[..., 3] * 0.45).astype(np.uint8)
sob.alpha_composite(Image.fromarray(fio_a))
sob.convert("RGB").save(os.path.join(pasta, nome_saida + "_conferencia_wire.png"))
relatorio = []
for n_, nome in nome_ilha.items():
    m = ilha == n_
    area = int(m.sum())
    if area == 0:
        continue
    buraco = float((m & e_fundo).sum() / area)
    relatorio.append({"ilha": n_, "peca": nome, "area_px": area, "buraco": round(buraco, 3)})
ruins = sorted([r for r in relatorio if r["buraco"] > 0.25 and r["area_px"] > 400], key=lambda r: -r["area_px"])
res = {"cru": cru, "tamanho_cru": tam_cru, "deslocamento_px_2048": [dx, dy],
       "concordancia_pintura_x_ilhas": [round(concordancia_antes, 4), round(concordancia, 4)],
       "ilhas": len(relatorio), "ilhas_sem_pintura": int(len({int(i) for i in np.unique(ilha[sem_tinta])})),
       "buraco_medio_ponderado": round(sum(r["buraco"] * r["area_px"] for r in relatorio)
                                       / sum(r["area_px"] for r in relatorio), 4),
       "ilhas_com_mais_de_25pc_buraco": ruins}
with open(os.path.join(pasta, nome_saida + "_registro.json"), "w") as f:
    json.dump(res, f, indent=1, ensure_ascii=False)
print(json.dumps({k: v for k, v in res.items() if k != "ilhas_com_mais_de_25pc_buraco"}, ensure_ascii=False))
print("ilhas ruins:", [(r["peca"], r["area_px"], r["buraco"]) for r in ruins])
