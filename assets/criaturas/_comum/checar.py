"""Checagem própria da malha final "Pirocanto" (complementa o validate.py da skill):

1. Faces, por peça (atributo "peca"): arestas abertas, arestas com mais de 2 faces, vértices duplicados, faces de área
   zero, vértices soltos, faces viradas para dentro (comparando com um recálculo por ilha fechada) e ilhas.
2. Pesos: vértices sem peso, com mais de 4 influências, ou que não somam 1.
3. UVs: fora de 0-1, sobreposição (rasterizando o atlas a 1024 px) e densidade de texel por peça.
4. Animação: para cada um dos 18 clipes, quadro a quadro (passo 2), quais pares de peças se atravessam (BVH),
   comparando com a pose de repouso (encaixes de propósito, como a manga entrando no ombro, já se tocam no repouso).

Uso: python checar.py -- <master.blend> <saida.json> [pares.json]  (pares.json: [["PecaA", "PecaB"], ...])
"""
import json
import math
import sys
from collections import defaultdict

import bpy
import bmesh
import numpy as np
from mathutils.bvhtree import BVHTree

_args = sys.argv[sys.argv.index("--") + 1:]
mestre, saida = _args[:2]
PARES_ARQ = _args[2] if len(_args) > 2 else ""
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
corpo = next(o for o in bpy.data.collections["LOW"].objects if o.type == "MESH")
arm = bpy.data.objects["Esqueleto"]
me = corpo.data
nomes = corpo["pecas"].split(",")
peca_v = np.array([d.value for d in me.attributes["peca"].data])
rel = {"pecas": {}, "pesos": {}, "uv": {}, "animacao": {}}

# ---------------------------------------------------------------------------------------------------------------
# 1. Faces por peça
# ---------------------------------------------------------------------------------------------------------------
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
bm.faces.ensure_lookup_table()
peca_face = [int(peca_v[f.verts[0].index]) for f in bm.faces]
# Ilhas (componentes conexos por arestas).
ilha = [-1] * len(bm.verts)
n_ilhas = 0
for v in bm.verts:
    if ilha[v.index] >= 0:
        continue
    pilha = [v]
    while pilha:
        u = pilha.pop()
        if ilha[u.index] >= 0:
            continue
        ilha[u.index] = n_ilhas
        pilha.extend(e.other_vert(u) for e in u.link_edges)
    n_ilhas += 1
# Volume assinado por ilha: casca fechada virada para fora tem volume > 0 (pega casca toda virada ou que se cruza,
# que o recálculo de normais não acusa).
vol_ilha = [0.0] * n_ilhas
for f in bm.faces:
    vs = [x.co for x in f.verts]
    for k in range(1, len(vs) - 1):
        vol_ilha[ilha[f.verts[0].index]] += vs[0].dot(vs[k].cross(vs[k + 1])) / 6
# Faces viradas: recálculo numa cópia (o recalc trabalha por ilha fechada).
bm2 = bm.copy()
bmesh.ops.recalc_face_normals(bm2, faces=list(bm2.faces))
bm2.faces.ensure_lookup_table()
viradas = [bm.faces[i].normal.dot(bm2.faces[i].normal) < 0 for i in range(len(bm.faces))]
bm2.free()
for idx, nome in enumerate(nomes):
    vs = [v for v in bm.verts if peca_v[v.index] == idx]
    if not vs:
        continue
    conj = set(v.index for v in vs)
    es = {e for v in vs for e in v.link_edges}
    fs = [f for f in bm.faces if peca_face[f.index] == idx]
    dup = bmesh.ops.find_doubles(bm, verts=vs, dist=1e-5)["targetmap"]
    rel["pecas"][nome] = {
        "vertices": len(vs),
        "triangulos": sum(len(f.verts) - 2 for f in fs),
        "ilhas": len({ilha[i] for i in conj}),
        "arestas_abertas": sum(1 for e in es if len(e.link_faces) == 1),
        "arestas_nao_manifold": sum(1 for e in es if len(e.link_faces) > 2),
        "vertices_duplicados": len(dup),
        "faces_area_zero": sum(1 for f in fs if f.calc_area() < 1e-10),
        "vertices_soltos": sum(1 for v in vs if not v.link_edges),
        "faces_viradas": sum(1 for f in fs if viradas[f.index]),
        "ilhas_volume_negativo_ou_zero": sum(1 for i in {ilha[j] for j in conj} if vol_ilha[i] <= 1e-9),
    }
tot = {k: sum(p[k] for p in rel["pecas"].values()) for k in next(iter(rel["pecas"].values()))}
rel["faces_total"] = tot
rel["triangulos"] = sum(len(f.verts) - 2 for f in bm.faces)
rel["ilhas_total"] = n_ilhas

# ---------------------------------------------------------------------------------------------------------------
# 2. Pesos
# ---------------------------------------------------------------------------------------------------------------
ossos = {b.name for b in arm.data.bones}
grupos = {g.index: g.name for g in corpo.vertex_groups}
sem, demais, nao_soma, max_inf = 0, 0, 0, 0
for v in me.vertices:
    ws = [(grupos[g.group], g.weight) for g in v.groups if g.weight > 1e-4 and grupos[g.group] in ossos]
    soma = sum(w for _n, w in ws)
    sem += soma < 1e-6
    demais += len(ws) > 4
    nao_soma += abs(soma - 1) > 0.01 and soma > 1e-6
    max_inf = max(max_inf, len(ws))
rel["pesos"] = {"sem_peso": sem, "mais_de_4": demais, "nao_somam_1": nao_soma, "max_influencias": max_inf,
                "grupos_sem_osso": sorted(n for n in grupos.values() if n not in ossos)}

# ---------------------------------------------------------------------------------------------------------------
# 3. UVs
# ---------------------------------------------------------------------------------------------------------------
uv = me.uv_layers.active.data
N = 1024
conta = np.zeros((N, N), np.uint16)
area_uv = defaultdict(float)
area_3d = defaultdict(float)
fora = 0
for poli in me.polygons:
    pts = [uv[li].uv.copy() for li in poli.loop_indices]
    fora += sum(1 for p in pts if not (0 <= p.x <= 1 and 0 <= p.y <= 1))
    idx = int(peca_v[poli.vertices[0]])
    area_3d[idx] += poli.area
    for k in range(1, len(pts) - 1):
        a, b, c = pts[0], pts[k], pts[k + 1]
        area_uv[idx] += abs((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)) / 2
        # Rasteriza pelo centro do pixel (pixels de borda contam para os dois lados só se o centro cair nos dois).
        xs = np.array([a.x, b.x, c.x]) * N
        ys = np.array([a.y, b.y, c.y]) * N
        x0, x1 = max(0, int(xs.min())), min(N - 1, int(math.ceil(xs.max())))
        y0, y1 = max(0, int(ys.min())), min(N - 1, int(math.ceil(ys.max())))
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        d = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
        if abs(d) < 1e-12:
            continue
        l1 = ((ys[1] - ys[2]) * (gx - xs[2]) + (xs[2] - xs[1]) * (gy - ys[2])) / d
        l2 = ((ys[2] - ys[0]) * (gx - xs[2]) + (xs[0] - xs[2]) * (gy - ys[2])) / d
        l3 = 1 - l1 - l2
        dentro = (l1 > 1e-6) & (l2 > 1e-6) & (l3 > 1e-6)
        conta[y0:y1 + 1, x0:x1 + 1] += dentro.astype(np.uint16)
densidade = {nomes[i]: area_uv[i] / max(area_3d[i], 1e-9) for i in area_uv}
med = float(np.median(list(densidade.values())))
rel["uv"] = {
    "cantos_fora_0_1": fora,
    "pixels_sobrepostos_1024": int((conta > 1).sum()),
    "pixels_ocupados_1024": int((conta > 0).sum()),
    "ocupacao": round(float((conta > 0).mean()), 3),
    "densidade_relativa_por_peca": {k: round(v / med, 2) for k, v in sorted(densidade.items())},
}

# ---------------------------------------------------------------------------------------------------------------
# 4. Colisões nas animações
# ---------------------------------------------------------------------------------------------------------------
PARES = [("Coroa", "Orgao"), ("Coroa", "Gola"), ("Rosto", "Gola"), ("Tronco", "Orgao"), ("Coroa", "Brasas"),
         ("Batuta", "Manto"), ("Batuta", "MantoDentro"), ("Batuta", "Tronco"), ("Batuta", "Cinto"),
         ("Mao.L", "Manto"), ("Mao.R", "Manto"), ("Manga.L", "Manto"), ("Manga.R", "Manto"),
         ("Manga.L", "Cinto"), ("Manga.R", "Cinto"), ("ChamaPunho.L", "Manto"), ("ChamaPunho.R", "Manto"),
         ("Manga.L", "Orgao"), ("Manga.R", "Orgao"), ("Manga.L", "Brasas"), ("Manga.R", "Brasas"),
         ("Brasas.L", "Tronco"), ("Brasas.R", "Tronco"), ("Brasas.L", "Gola"), ("Brasas.R", "Gola"),
         ("Brasas.L", "Orgao"), ("Brasas.R", "Orgao"), ("Brasas.L", "Manto"), ("Brasas.R", "Manto"),
         ("Brasas.L", "Coroa"), ("Brasas.R", "Coroa"), ("Brasas", "Manga.L"), ("Brasas", "Manga.R"),
         ("Mao.L", "Coroa"), ("Mao.R", "Coroa"), ("Batuta", "Coroa"), ("Batuta", "Gola"),
         ("Manga.L", "Gola"), ("Manga.R", "Gola"), ("Manto", "MantoDentro"), ("Gola", "Tronco")]
if PARES_ARQ:
    PARES = [tuple(p) for p in json.load(open(PARES_ARQ))]
PARES = [(a, b) for a, b in PARES if a in nomes and b in nomes]
indice = {n: i for i, n in enumerate(nomes)}
tris_peca = defaultdict(list)
for poli in me.polygons:
    vs = list(poli.vertices)
    for k in range(1, len(vs) - 1):
        tris_peca[int(peca_v[vs[0]])].append((vs[0], vs[k], vs[k + 1]))


def sobreposicoes(cos):
    arvores = {}
    for a, b in PARES:
        for n in (a, b):
            if n not in arvores:
                arvores[n] = BVHTree.FromPolygons(cos, tris_peca[indice[n]], all_triangles=True)
    return {f"{a}x{b}": len(arvores[a].overlap(arvores[b])) for a, b in PARES}


def posicoes():
    dg = bpy.context.evaluated_depsgraph_get()
    ev = corpo.evaluated_get(dg)
    m = ev.to_mesh()
    cos = [v.co.copy() for v in m.vertices]
    ev.to_mesh_clear()
    return cos


ad = arm.animation_data
for t in ad.nla_tracks:
    t.mute = True
ad.action = None
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
cena.frame_set(0)
repouso = sobreposicoes(posicoes())
rel["animacao"]["repouso"] = {k: v for k, v in repouso.items() if v}
pior = defaultdict(lambda: (0, "", 0))
por_clipe = {}
for acao in sorted(bpy.data.actions, key=lambda a: a.name):
    ad.action = acao
    if hasattr(ad, "action_slot") and len(acao.slots):
        ad.action_slot = acao.slots[0]
    novos = defaultdict(int)
    f0, f1 = int(acao.frame_range[0]), int(acao.frame_range[1])
    for f in range(f0, f1 + 1, 2):
        cena.frame_set(f)
        s = sobreposicoes(posicoes())
        for par, n in s.items():
            extra = n - repouso[par] if repouso[par] else n
            if extra > 0 and repouso[par] == 0:
                novos[par] = max(novos[par], n)
                if n > pior[par][0]:
                    pior[par] = (n, acao.name, f)
    por_clipe[acao.name] = dict(novos)
rel["animacao"]["novas_por_clipe"] = por_clipe
rel["animacao"]["pior_por_par"] = {k: {"tris": v[0], "clipe": v[1], "quadro": v[2]} for k, v in pior.items()}

with open(saida, "w") as f:
    json.dump(rel, f, indent=1, ensure_ascii=False)
print("triângulos:", rel["triangulos"], "ilhas:", rel["ilhas_total"])
print("faces (total):", tot)
for n, p in rel["pecas"].items():
    ruim = {k: v for k, v in p.items() if k not in ("vertices", "triangulos", "ilhas") and v}
    print(f"  {n:14s} tris {p['triangulos']:5d} ilhas {p['ilhas']:3d} {ruim if ruim else 'ok'}")
print("pesos:", rel["pesos"])
print("uv:", {k: v for k, v in rel["uv"].items() if k != "densidade_relativa_por_peca"})
print("uv densidade relativa:", rel["uv"]["densidade_relativa_por_peca"])
print("encaixes no repouso:", rel["animacao"]["repouso"])
print("colisões novas por clipe:")
for k, v in por_clipe.items():
    if v:
        print("  ", k, v)
print("pior por par:", rel["animacao"]["pior_por_par"])
