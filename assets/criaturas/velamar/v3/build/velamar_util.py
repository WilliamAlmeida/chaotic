"""Funções do Velamar v3 usadas por mais de um passo (03 e 04): achar as barbatanas dos antebraços na malha.

A barbatana do antebraço (meia-lua ciano, por fora e atrás do antebraço, do pulso até acima do cotovelo) precisa
ficar RÍGIDA no antebraço: se metade dela pesasse no braço, ela dobraria no cotovelo.
Critério: longe do eixo do braço (mais que `LONGE`), com cor ciano ou branca na textura, e depois cresce pelos
vizinhos claros que também estão fora do braço (`PERTO`), mais um anel; o ombro (ombreira) fica de fora pela altura.
"""
import numpy as np
from mathutils import Vector
from mathutils.geometry import intersect_point_line

LONGE = 0.075
PERTO = 0.058


def distancia_eixo(p, eixo):
    """Distância de p (no lado +X, |x|) à poligonal `eixo` (ombro, cotovelo, pulso) e o ponto mais perto."""
    q = Vector((abs(p.x), p.y, p.z))
    melhor = (9.0, None, 0)
    for i in range(len(eixo) - 1):
        a, b = eixo[i], eixo[i + 1]
        _c, t = intersect_point_line(q, a, b)
        t = max(0.0, min(1.0, t))
        c = a + (b - a) * t
        d = (q - c).length
        if d < melhor[0]:
            melhor = (d, c, i)
    return melhor


def cor_por_vertice(me, imagem):
    """Cor sRGB (0..1) da textura em cada vértice (média dos cantos)."""
    W, H = imagem.size
    pix = np.array(imagem.pixels[:], dtype=np.float32).reshape(H, W, 4)
    uv = me.uv_layers.active.data
    soma = np.zeros((len(me.vertices), 3), np.float32)
    n = np.zeros(len(me.vertices), np.float32)
    for poli in me.polygons:
        for li, vi in zip(poli.loop_indices, poli.vertices):
            u, v = uv[li].uv
            x = min(W - 1, max(0, int(u * W)))
            y = min(H - 1, max(0, int(v * H)))
            soma[vi] += pix[y, x, :3]
            n[vi] += 1
    return soma / np.maximum(n, 1)[:, None]


def aletas_braco(me, cores, eixo, z_min, z_max):
    """Índices dos vértices das barbatanas dos dois antebraços. `eixo`: ombro, cotovelo, pulso (lado +X)."""
    vs = me.vertices
    info = {}
    for v in vs:
        p = v.co
        if abs(p.x) < eixo[0].x or not (z_min < p.z < z_max):
            continue
        d, c, _i = distancia_eixo(p, eixo)
        if abs(p.x) - c.x < 0.0:  # só o lado de fora do braço
            continue
        info[v.index] = d
    r, g, b = cores[:, 0], cores[:, 1], cores[:, 2]
    clara = (g > 0.62) & (b > 0.62)
    sementes = {i for i, d in info.items() if d > LONGE and clara[i]}
    viz = {}
    for e in me.edges:
        a, b_ = e.vertices
        viz.setdefault(a, []).append(b_)
        viz.setdefault(b_, []).append(a)
    sel = set()
    pilha = list(sementes)
    while pilha:
        i = pilha.pop()
        if i in sel:
            continue
        sel.add(i)
        for j in viz.get(i, []):
            if j not in sel and info.get(j, 0.0) > PERTO and clara[j]:
                pilha.append(j)
    # Um anel a mais (a base azul da barbatana, colada no antebraço).
    borda = {j for i in sel for j in viz.get(i, []) if info.get(j, 0.0) > PERTO} - sel
    return sel | borda
