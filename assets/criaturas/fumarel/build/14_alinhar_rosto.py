"""Alinha as peças do rosto (olhos acesos e presas) ao rosto que o modelo de imagem pintou na ilha da cabeça.

O atlas trouxe olhos âmbar, nariz, boca e presas pintados; as peças modeladas ficavam ao lado (olhos duplicados).
Aqui a pintura manda: amostra o atlas em cada vértice da cabeça, acha em 3D o centro e o tamanho de cada olho pintado
(âmbar) e a ponta de cada presa pintada (branco, embaixo do focinho), e refaz o "Rosto" com a MESMA topologia (o UV
não muda): cada olho vira uma pupila de gato em fenda vertical, acesa (o brilho vem do alfa da cor de vértice), no
meio da íris pintada; as presas modeladas ficam por cima das pintadas.

Rodar depois de 03_modelo.py e de aplicar o atlas (textura.py); aplica no .blend indicado (mestre e texturizado).
Uso: python 14_alinhar_rosto.py -- <arquivo.blend> <atlas_final.png> [<outro.blend> ...]
"""
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.normpath(os.path.join(AQUI, "..", "..", "_comum")))
import pecas as P  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:]
arquivos, atlas = [args[0]] + args[2:], args[1]
img = np.asarray(Image.open(atlas).convert("RGB"), float)
TAM = img.shape[0]
Y_CABECA = -1.0  # a ilha da cabeça começa no anel do pescoço (ESPINHA[I_CABECA - 1] em 03_modelo.py)

for arquivo in arquivos:
    bpy.ops.wm.open_mainfile(filepath=arquivo)
    corpo = next(o for o in bpy.data.collections["LOW"].objects if o.type == "MESH")
    me = corpo.data
    nomes = corpo["pecas"].split(",")
    peca = [d.value for d in me.attributes["peca"].data]
    uv = me.uv_layers.active.data
    i_tronco, i_rosto = nomes.index("Tronco"), nomes.index("Rosto")
    olho = {1: [], -1: []}
    presa = {1: [], -1: []}
    # Máscaras no atlas: íris âmbar e presas brancas.
    R_, G_, B_ = img[..., 0], img[..., 1], img[..., 2]
    m_olho = (R_ > 170) & (G_ > 80) & (G_ < 200) & (B_ < 90) & (R_ - B_ > 120)
    m_presa = (R_ > 225) & (G_ > 215) & (B_ > 195)
    me.calc_loop_triangles()
    for lt in me.loop_triangles:
        vs = list(lt.vertices)
        if peca[vs[0]] != i_tronco or max(me.vertices[v].co.y for v in vs) > Y_CABECA:
            continue
        cos = [me.vertices[v].co for v in vs]
        pts = np.array([[uv[l].uv.x * (TAM - 1), (1 - uv[l].uv.y) * (TAM - 1)] for l in lt.loops])
        x0, y0 = np.floor(pts.min(axis=0)).astype(int)
        x1, y1 = np.ceil(pts.max(axis=0)).astype(int)
        sub_o = m_olho[y0:y1 + 1, x0:x1 + 1]
        sub_p = m_presa[y0:y1 + 1, x0:x1 + 1]
        if not (sub_o.any() or sub_p.any()):
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        (ax_, ay), (bx, by), (cx, cy) = pts
        den = (by - cy) * (ax_ - cx) + (cx - bx) * (ay - cy)
        if abs(den) < 1e-9:
            continue
        l1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
        l2 = ((cy - ay) * (gx - cx) + (ax_ - cx) * (gy - cy)) / den
        l3 = 1 - l1 - l2
        dentro = (l1 >= 0) & (l2 >= 0) & (l3 >= 0)
        for mascara, destino, cond in ((sub_o, olho, lambda q: q.z > 1.22), (sub_p, presa,
                                        lambda q: q.z < 1.17 and q.y < -1.33 and abs(q.x) > 0.012)):
            sel = dentro & mascara
            for a_, b_, c_ in zip(l1[sel], l2[sel], l3[sel]):
                q = cos[0] * a_ + cos[1] * b_ + cos[2] * c_
                if cond(q):
                    destino[1 if q.x >= 0 else -1].append(q)
    bvh = BVHTree.FromPolygons([v.co.copy() for v in me.vertices],
                               [tuple(p.vertices) for p in me.polygons if peca[p.vertices[0]] == i_tronco])
    c = P.Construtor("Rosto", 0)
    info = {}
    for s in (1, -1):
        pts_o = olho[s]
        assert len(pts_o) >= 3, f"olho pintado não encontrado ({s})"
        cen = sum(pts_o, Vector()) / len(pts_o)
        alt = max(0.035, min(0.07, (max(p.z for p in pts_o) - min(p.z for p in pts_o)) * 0.85))
        espinha = []
        for t in (0.0, 0.25, 0.5, 0.75, 1.0):
            z = cen.z + alt * (0.5 - t)
            hit = bvh.ray_cast(Vector((cen.x, -3.0, z)), Vector((0, 1, 0)), 5.0)[0]
            espinha.append(Vector((cen.x, hit.y - 0.002, z)))
        P.varrer(c, espinha, [0.0, 0.005, 0.0065, 0.005, 0.0], [0.0, 0.003, 0.0035, 0.003, 0.0], Vector((1, 0, 0)),
                 lados=6, base="nenhuma")
        info[f"olho{s:+d}"] = (tuple(round(x, 3) for x in cen), round(alt, 3), len(pts_o))
    for s in (1, -1):
        pts_p = presa[s]
        if len(pts_p) < 2:
            pts_p = [Vector((s * 0.034, -1.40, 1.14)), Vector((s * 0.034, -1.40, 1.09))]
        topo = max(pts_p, key=lambda p: p.z)
        ponta = min(pts_p, key=lambda p: p.z)
        x = sum(p.x for p in pts_p) / len(pts_p)
        hit = bvh.ray_cast(Vector((x, -3.0, topo.z + 0.006)), Vector((0, 1, 0)), 5.0)[0]
        b0 = Vector((x, hit.y + 0.008, topo.z + 0.006))
        comp = max(0.035, topo.z - ponta.z + 0.012)
        P.varrer(c, [b0, b0 + Vector((0, -0.007, -comp * 0.55)), b0 + Vector((0, -0.004, -comp))], [0.012, 0.008, 0.0],
                 [0.009, 0.007, 0.0], Vector((1, 0, 0)), lados=5)
        info[f"presa{s:+d}"] = (tuple(round(v, 3) for v in b0), round(comp, 3), len(presa[s]))
    vs = [i for i, p in enumerate(peca) if p == i_rosto]
    assert len(vs) == len(c.v), (len(vs), len(c.v))
    for i, p in zip(vs, c.v):
        me.vertices[i].co = p
    me.update()
    bpy.ops.wm.save_mainfile()
    print(os.path.basename(arquivo), info)
