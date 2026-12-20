"""Velamar v3, passo 4: malha do jogo a partir da "Alta" (03), ligada ao esqueleto real.

1. Cópia da Alta, decimada (collapse) para ~11.000 triângulos e triangulada; confere que continua fechada.
2. Pesos automáticos no esqueleto real; depois, à mão:
   - barbatanas dos antebraços: 100% no antebraço (achadas na Alta pela cor e distância do eixo do braço real e
     passadas para a baixa pelo vértice mais perto);
   - vela dorsal das costas (lâmina fina no meio, atrás da coluna): só ossos da coluna/cauda (Hips, Spine, Chest,
     Neck, Head, Tail1..), pela projeção na cadeia; os pesos automáticos puxavam parte dela para os ombros;
   - cauda atrás do quadril: pela projeção na cadeia Tail1..Tail5 (a barbatana da ponta toda no Tail5);
   - vértices sem peso herdam do vizinho; no máximo 4 influências, normalizados.
3. Regiões por osso dominante (atributo "peca" + lista em corpo["pecas"]) para a checagem de colisão.

Uso: python 04_baixa.py -- <mestre.blend>
"""
import os
import sys

import bpy  # noqa: I001
import bmesh
from mathutils import Vector
from mathutils.geometry import intersect_point_line
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import velamar_util as vu  # noqa: E402

mestre = sys.argv[sys.argv.index("--") + 1]
ALVO_TRIS = 11000
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
arm = bpy.data.objects["Esqueleto"]
LOW = bpy.data.collections["LOW"]
for ob in list(LOW.objects):
    bpy.data.objects.remove(ob)
alta = bpy.data.objects["Alta"]
alta.hide_set(False)

# --- 1. Decimação ---------------------------------------------------------------------------------------------------
corpo = alta.copy()
corpo.data = alta.data.copy()
corpo.name = corpo.data.name = "Velamar"
LOW.objects.link(corpo)
for c in list(corpo.users_collection):
    if c is not LOW:
        c.objects.unlink(corpo)
corpo.vertex_groups.clear()
tris = sum(len(p.vertices) - 2 for p in corpo.data.polygons)
dec = corpo.modifiers.new("Decimar", "DECIMATE")
dec.decimate_type = "COLLAPSE"
dec.ratio = ALVO_TRIS / tris
dec.use_collapse_triangulate = True
bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.object.modifier_apply(modifier=dec.name)
bm = bmesh.new()
bm.from_mesh(corpo.data)
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=list(bm.edges))
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
print("baixa: tris", tris, "->", len(bm.faces), "bordas", sum(1 for e in bm.edges if e.is_boundary),
      "não-manifold", sum(1 for e in bm.edges if len(e.link_faces) > 2))
bm.to_mesh(corpo.data)
bm.free()
for p in corpo.data.polygons:
    p.use_smooth = True

# --- 2. Pesos -------------------------------------------------------------------------------------------------------
arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
me = corpo.data
ossos = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
print("automáticos: vértices sem peso =", sum(1 for v in me.vertices if not any(g.weight > 1e-4 for g in v.groups)))

# Barbatanas dos antebraços, achadas na Alta (tem a textura) e levadas para a baixa.
EIXO_REAL = [ossos["UpperArm.L"][0], ossos["Forearm.L"][0], ossos["Hand.L"][0]]
img = next(n.image for n in alta.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE")
cores = vu.cor_por_vertice(alta.data, img)
# Só as faces do material do corpo têm UV de verdade: as outras (cauda, vela, barbatana) ficam fora.
do_corpo = set()
for p in alta.data.polygons:
    if p.material_index == 0:
        do_corpo.update(p.vertices)
for i in range(len(alta.data.vertices)):
    if i not in do_corpo:
        cores[i] = 0.0
aletas_alta = vu.aletas_braco(alta.data, cores, EIXO_REAL, 0.85, 1.52)
kd = KDTree(len(alta.data.vertices))
for v in alta.data.vertices:
    kd.insert(v.co, v.index)
kd.balance()
aletas = {v.index for v in me.vertices if kd.find(v.co)[1] in aletas_alta}
print("barbatanas dos antebraços: alta", len(aletas_alta), "baixa", len(aletas))
for g in corpo.vertex_groups:
    g.remove(list(aletas))
for lado, s in (("L", 1), ("R", -1)):
    corpo.vertex_groups[f"Forearm.{lado}"].add([i for i in aletas if me.vertices[i].co.x * s > 0], 1.0, "REPLACE")

# Vela dorsal das costas: lâmina no meio (|x| pequeno), bem atrás da cadeia da coluna.
CADEIA = ["Hips", "Spine", "Chest", "Neck", "Head"]
COLUNA = set(CADEIA) | {f"Tail{i}" for i in range(1, 6)}


def projeta(p, nomes):
    """Os dois ossos mais perto de p na cadeia e o peso do mais perto (mistura linear perto das juntas)."""
    ds = []
    for n in nomes:
        h, t = ossos[n]
        _c, k = intersect_point_line(p, h, t)
        k = max(0.0, min(1.0, k))
        ds.append(((p - (h + (t - h) * k)).length, n, k))
    ds.sort()
    return ds


gidx = {g.name: g.index for g in corpo.vertex_groups}
gnome = {g.index: g.name for g in corpo.vertex_groups}
vela = []
for v in me.vertices:
    p = v.co
    if abs(p.x) > 0.04 or p.z < 0.95 or v.index in aletas:
        continue
    d, n, _k = projeta(p, CADEIA)[0]
    h, t = ossos[n]
    # atrás da coluna (para +Y, no plano perpendicular ao osso) e longe dela
    if p.y - (h.y + t.y) / 2 > 0.16 and d > 0.17:
        vela.append(v.index)
for i in vela:
    v = me.vertices[i]
    ds = projeta(v.co, CADEIA)
    (d0, n0, _k0), (d1, n1, _k1) = ds[0], ds[1]
    w0 = d1 / (d0 + d1) if d0 + d1 > 0 else 1.0
    w0 = min(1.0, max(0.5, (w0 - 0.5) * 2.5 + 0.5))
    for g in list(v.groups):
        corpo.vertex_groups[g.group].remove([i])
    corpo.vertex_groups[n0].add([i], w0, "REPLACE")
    if w0 < 1.0:
        corpo.vertex_groups[n1].add([i], 1.0 - w0, "REPLACE")
print("vela dorsal das costas: vértices repesados", len(vela))

# Cauda atrás do quadril (y > 0,55): pesos pela projeção na cadeia Tail1..Tail5, com mistura linear só perto das
# juntas (±7 cm). Os automáticos deixavam a barbatana da ponta presa em Hips/Spine (fora do alcance dos ossos), e ela
# achatava quando a cauda balançava.
CAUDA = [f"Tail{i}" for i in range(1, 6)]
R_JUNTA = 0.07
n_cauda = 0
for v in me.vertices:
    p = v.co
    if p.y < 0.55 or v.index in aletas:
        continue
    melhor = None
    for i, n in enumerate(CAUDA):
        h, t = ossos[n]
        _c, k = intersect_point_line(p, h, t)
        if i == len(CAUDA) - 1:
            k = max(0.0, k)       # depois do fim do Tail5 (a barbatana) continua no Tail5
        else:
            k = max(0.0, min(1.0, k))
        if i == 0:
            k = max(0.0, k)
        d = (p - (h + (t - h) * min(k, 1.0))).length
        if melhor is None or d < melhor[0]:
            melhor = (d, i, k)
    _d, i, k = melhor
    comp_i = (ossos[CAUDA[i]][1] - ossos[CAUDA[i]][0]).length
    pesos = {CAUDA[i]: 1.0}
    if i > 0 and k * comp_i < R_JUNTA:
        w = 0.5 + 0.5 * (k * comp_i) / R_JUNTA
        pesos = {CAUDA[i]: w, CAUDA[i - 1]: 1.0 - w}
    elif i < len(CAUDA) - 1 and (1.0 - k) * comp_i < R_JUNTA:
        w = 0.5 + 0.5 * ((1.0 - k) * comp_i) / R_JUNTA
        pesos = {CAUDA[i]: w, CAUDA[i + 1]: 1.0 - w}
    for g in list(v.groups):
        corpo.vertex_groups[g.group].remove([v.index])
    for n, w in pesos.items():
        corpo.vertex_groups[n].add([v.index], w, "REPLACE")
    n_cauda += 1
print("cauda: vértices repesados pela cadeia", n_cauda)

# Sem peso: herdam do vizinho; no máximo 4 influências, normalizados.
com = [v for v in me.vertices if any(g.weight > 1e-4 and gnome[g.group] in ossos for g in v.groups)]
kd = KDTree(len(com))
for i, v in enumerate(com):
    kd.insert(v.co, i)
kd.balance()
copiados = 0
for v in me.vertices:
    if not any(g.weight > 1e-4 and gnome[g.group] in ossos for g in v.groups):
        _c, i, _d = kd.find(v.co)
        for g in com[i].groups:
            corpo.vertex_groups[g.group].add([v.index], g.weight, "REPLACE")
        copiados += 1
limpos = 0
for v in me.vertices:
    ws = sorted(((g.group, g.weight) for g in v.groups if gnome[g.group] in ossos), key=lambda t: -t[1])
    manter = [(gi, w) for gi, w in ws[:4] if w > 0.01]
    soma = sum(w for _gi, w in manter) or 1.0
    for gi, _w in ws:
        corpo.vertex_groups[gi].remove([v.index])
    for gi, w in manter:
        corpo.vertex_groups[gi].add([v.index], w / soma, "REPLACE")
    limpos += len(ws) > len(manter)
print(f"pesos: {copiados} vértices herdaram do vizinho; {limpos} aparados para <= 4 influências")

# --- 3. Regiões para a checagem de colisão --------------------------------------------------------------------------
REGIAO = {"Head": "Cabeca", "Neck": "Cabeca", "Chest": "Tronco", "Spine": "Tronco", "Hips": "Tronco"}
for lado in ("L", "R"):
    for o in ("UpperArm", "Forearm"):
        REGIAO[f"{o}.{lado}"] = f"Braco.{lado}"
    REGIAO[f"Hand.{lado}"] = f"Mao.{lado}"
    for o in ("Thigh", "Shin", "Foot", "Toe"):
        REGIAO[f"{o}.{lado}"] = f"Perna.{lado}"
for i in range(1, 6):
    REGIAO[f"Tail{i}"] = "Cauda" if i < 4 else "PontaCauda"
nomes = sorted(set(REGIAO.values()) | {"Aleta.L", "Aleta.R", "Vela"})
if "peca" in me.attributes:
    me.attributes.remove(me.attributes["peca"])
at = me.attributes.new("peca", "INT", "POINT")
vela_set = set(vela)
vals = []
for v in me.vertices:
    if v.index in aletas:
        nome = "Aleta.L" if v.co.x > 0 else "Aleta.R"
    elif v.index in vela_set:
        nome = "Vela"
    else:
        g = max(v.groups, key=lambda g: g.weight)
        nome = REGIAO.get(gnome[g.group], "Tronco")
    vals.append(nomes.index(nome))
at.data.foreach_set("value", vals)
corpo["pecas"] = ",".join(nomes)
contagem = {n: vals.count(i) for i, n in enumerate(nomes)}
print("regiões:", contagem)
alta.hide_set(True)
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
