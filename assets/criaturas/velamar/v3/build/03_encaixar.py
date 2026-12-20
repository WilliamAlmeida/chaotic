"""Velamar v3, passo 3: encaixa a malha preparada (02) no esqueleto ATUAL do velamar.glb (sem mudar ossos nem clipes)
e refaz a cauda, que no Tripo saiu solta.

1. Abre o mestre com o esqueleto e os 18 clipes (feito por _comum/base.py) e traz "Corpo" e "Barbatana" do 02.
2. Esqueleto temporário: os mesmos ossos com as juntas onde elas estão NA MALHA (medidas em fatias e vistas com
   grade). Pesos automáticos nele; as barbatanas dos antebraços ficam 100% no antebraço (não dobram no cotovelo).
   Cada osso temporário é posado em cima do real (rotação mínima e esticado no comprimento; a cabeça só translada)
   e a deformação é aplicada: o tronco reto do Tripo inclina para a postura do esqueleto, braços e pernas vão para
   as juntas reais, e a ponta da vela dorsal (que descia atrás do quadril) sobe para a cadeia da cauda.
3. Cauda nova, seguindo Tail1..Tail5 do esqueleto real: um tubo afunilado (seção oval, mais alta que larga) que
   nasce dentro do quadril; a vela dorsal continua por cima dele, afinando até sumir perto da barbatana; a barbatana
   em meia-lua do Tripo é girada para o plano do meio (vertical), com o pedúnculo dela entrando na ponta do tubo.
   Material próprio (procedural): azul-escuro em cima, barriga clara embaixo, riscas turquesa de raio nos lados e
   vela ciano com faixas; as cores são amostradas da textura do corpo.
4. União booleana (exata) de corpo + tubo + vela + barbatana numa malha fechada só, "Alta", que é a fonte do bake.
   Grava o mestre com "Alta" na coleção HIGH.

Uso: python 03_encaixar.py -- <mestre.blend> <preparado.blend>
"""
import math
import os
import sys

import bpy  # noqa: I001
import bmesh
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import velamar_util as vu  # noqa: E402

mestre, preparado = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
real = bpy.data.objects["Esqueleto"]
LOW = bpy.data.collections["LOW"]
HIGH = bpy.data.collections.get("HIGH") or bpy.data.collections.new("HIGH")
if HIGH.name not in cena.collection.children:
    cena.collection.children.link(HIGH)
for col in (LOW, HIGH):
    for ob in list(col.objects):
        bpy.data.objects.remove(ob)
with bpy.data.libraries.load(preparado) as (origem, destino):
    destino.objects = ["Corpo", "Barbatana"]
corpo, fin = destino.objects
for ob in (corpo, fin):
    HIGH.objects.link(ob)
    ob.parent = None
    for m in list(ob.modifiers):
        ob.modifiers.remove(m)

V = Vector
# --- 2. Juntas medidas na malha preparada (lado esquerdo = espelho do direito) -----------------------------------
J = {
    "Hips": (V((0, 0.05, 1.0)), V((0, 0.03, 1.2))),
    "Spine": (V((0, 0.03, 1.2)), V((0, 0.02, 1.46))),
    "Chest": (V((0, 0.02, 1.46)), V((0, 0.0, 1.66))),
    "Neck": (V((0, 0.0, 1.66)), V((0, -0.05, 1.79))),
    "Head": (V((0, -0.05, 1.79)), None),
    # ponta da vela dorsal que desce atrás do quadril
    "Tail1": (V((0, 0.22, 1.0)), V((0, 0.48, 0.80))),
    "Tail2": (V((0, 0.48, 0.80)), V((0, 0.70, 0.66))),
    "Tail3": (V((0, 0.70, 0.66)), V((0, 0.90, 0.56))),
    "Tail4": (V((0, 0.90, 0.56)), V((0, 1.10, 0.50))),
    "Tail5": (V((0, 1.10, 0.50)), V((0, 1.30, 0.48))),
}
BRACO = [V((0.30, 0.04, 1.55)), V((0.45, -0.05, 1.2)), V((0.50, -0.13, 0.98)), V((0.53, -0.18, 0.76))]
PERNA = [V((0.20, 0.03, 0.92)), V((0.23, -0.04, 0.58)), V((0.24, 0.12, 0.28)), V((0.26, 0.0, 0.07)),
         V((0.27, -0.22, 0.04))]
for lado, s in (("L", 1), ("R", -1)):
    esp = lambda p: V((s * p.x, p.y, p.z))  # noqa: E731
    for i, nome in enumerate(("UpperArm", "Forearm", "Hand")):
        J[f"{nome}.{lado}"] = (esp(BRACO[i]), esp(BRACO[i + 1]))
    for i, nome in enumerate(("Thigh", "Shin", "Foot", "Toe")):
        J[f"{nome}.{lado}"] = (esp(PERNA[i]), esp(PERNA[i + 1]))
rest_real = {b.name: (b.head_local.copy(), b.tail_local.copy(), b.parent.name if b.parent else None)
             for b in real.data.bones}
assert set(J) == set(rest_real), set(rest_real) ^ set(J)

# Barbatanas dos antebraços (pela cor e distância do eixo do braço, na malha antes do encaixe).
img_corpo = next(n.image for n in corpo.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE")
cores = vu.cor_por_vertice(corpo.data, img_corpo)
aletas = vu.aletas_braco(corpo.data, cores, BRACO[:3], 0.9, 1.53)
print("barbatanas dos antebraços (vértices):", len(aletas))

# Ordem de pai para filho.
ordem = []
while len(ordem) < len(J):
    for nome in J:
        p = rest_real[nome][2]
        if nome not in ordem and (p is None or p in ordem):
            ordem.append(nome)

dados = bpy.data.armatures.new("_temp")
temp = bpy.data.objects.new("_temp", dados)
cena.collection.objects.link(temp)
bpy.context.view_layer.objects.active = temp
bpy.ops.object.mode_set(mode="EDIT")
for nome in ordem:
    h, t = J[nome]
    hr, tr, _p = rest_real[nome]
    if t is None:
        t = h + (tr - hr)
    eb = dados.edit_bones.new(nome)
    eb.head, eb.tail = h, t
for nome in ordem:
    pai = rest_real[nome][2]
    if pai:
        dados.edit_bones[nome].parent = dados.edit_bones[pai]
        dados.edit_bones[nome].use_connect = False
bpy.ops.object.mode_set(mode="OBJECT")
for b in dados.bones:
    b.inherit_scale = "NONE"

bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
temp.select_set(True)
bpy.context.view_layer.objects.active = temp
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
sem = sum(1 for v in corpo.data.vertices if not any(g.weight > 1e-4 for g in v.groups))
print("temporário: vértices sem peso =", sem)
# Barbatanas: 100% no antebraço do lado.
for gi in list(corpo.vertex_groups):
    gi.remove(list(aletas))
for lado, s in (("L", 1), ("R", -1)):
    corpo.vertex_groups[f"Forearm.{lado}"].add([i for i in aletas if corpo.data.vertices[i].co.x * s > 0], 1.0,
                                               "REPLACE")
# Vértices sem peso (a cabeça às vezes fica sem, por ser grande): herdam do vizinho mais próximo.
from mathutils.kdtree import KDTree  # noqa: E402

com = [v for v in corpo.data.vertices if any(g.weight > 1e-4 for g in v.groups)]
kd = KDTree(len(com))
for i, v in enumerate(com):
    kd.insert(v.co, i)
kd.balance()
for v in corpo.data.vertices:
    if not any(g.weight > 1e-4 for g in v.groups):
        _c, i, _d = kd.find(v.co)
        for g in com[i].groups:
            corpo.vertex_groups[g.group].add([v.index], g.weight, "REPLACE")

bpy.ops.object.mode_set(mode="POSE")
for nome in ordem:
    pb = temp.pose.bones[nome]
    b = pb.bone
    h0, t0 = b.head_local, b.tail_local
    hr, tr, _p = rest_real[nome]
    d0, d1 = (t0 - h0), (tr - hr)
    rot = d0.normalized().rotation_difference(d1.normalized()).to_matrix().to_4x4()
    esticar = d1.length / d0.length if nome != "Head" else 1.0
    m = Matrix.Translation(hr) @ rot @ Matrix.Translation(-h0) @ b.matrix_local.copy() @ Matrix.Diagonal(
        (1.0, esticar, 1.0, 1.0))
    pb.matrix = m
    bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
mod = next(m for m in corpo.modifiers if m.type == "ARMATURE")
bpy.ops.object.modifier_apply(modifier=mod.name)
corpo.parent = None
corpo.matrix_world = Matrix.Identity(4)
for g in list(corpo.vertex_groups):
    corpo.vertex_groups.remove(g)
bpy.data.objects.remove(temp)
bpy.data.armatures.remove(dados)
co = np.array([v.co[:] for v in corpo.data.vertices])
print("corpo encaixado:", co.min(0).round(3), co.max(0).round(3))


# --- 3. Cauda nova -------------------------------------------------------------------------------------------------
def amostra_cor(ponto):
    """Cor sRGB da textura do corpo no vértice mais perto de `ponto` (malha já encaixada)."""
    me = corpo.data
    i = min(range(len(me.vertices)), key=lambda k: (me.vertices[k].co - ponto).length_squared)
    return tuple(float(c) for c in cores[i])


def linear(c):
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c)


rb = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in real.data.bones}
# Espinha da cauda: começa dentro do quadril, segue as juntas Tail1..Tail5.
esp_pts = [V((0, 0.10, 1.00)), rb["Tail1"][0]] + [rb[f"Tail{i}"][1] for i in range(1, 6)]
# Curva suave (Catmull-Rom) amostrada a cada ~4 cm.


def catmull(pts, passos):
    saida = []
    for i in range(len(pts) - 1):
        p0 = pts[max(0, i - 1)]
        p1, p2 = pts[i], pts[i + 1]
        p3 = pts[min(len(pts) - 1, i + 2)]
        n = max(2, int((p2 - p1).length / passos))
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            saida.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                                + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    saida.append(pts[-1])
    return saida


curva = catmull(esp_pts, 0.04)
comp = [0.0]
for a, b in zip(curva, curva[1:]):
    comp.append(comp[-1] + (b - a).length)
TOTAL = comp[-1]


def interp(tab, s):
    """Interpolação linear numa tabela [(s, valor)] por comprimento de arco s (m)."""
    for (s0, v0), (s1, v1) in zip(tab, tab[1:]):
        if s <= s1:
            k = (s - s0) / (s1 - s0) if s1 > s0 else 0
            return v0 + (v1 - v0) * k
    return tab[-1][1]


# Raio (meia-largura em x, meia-altura em z) por comprimento ao longo da cauda.
RX = [(0.0, 0.135), (0.20, 0.13), (0.45, 0.10), (0.75, 0.075), (1.05, 0.055), (1.30, 0.036), (TOTAL, 0.024)]
RZ = [(0.0, 0.15), (0.20, 0.145), (0.45, 0.115), (0.75, 0.088), (1.05, 0.066), (1.30, 0.045), (TOTAL, 0.034)]
N_LADOS = 16
bm = bmesh.new()
aneis = []
for i, p in enumerate(curva):
    t = (curva[min(i + 1, len(curva) - 1)] - curva[max(i - 1, 0)]).normalized()
    lat = V((1, 0, 0))
    cima = t.cross(lat).normalized()
    if cima.z < 0:
        cima = -cima
    rx, rz = interp(RX, comp[i]), interp(RZ, comp[i])
    anel = []
    for k in range(N_LADOS):
        a = 2 * math.pi * k / N_LADOS
        anel.append(bm.verts.new(p + lat * (math.cos(a) * rx) + cima * (math.sin(a) * rz)))
    aneis.append(anel)
for a, b in zip(aneis, aneis[1:]):
    for k in range(N_LADOS):
        bm.faces.new((a[k], a[(k + 1) % N_LADOS], b[(k + 1) % N_LADOS], b[k]))
bm.faces.new(list(reversed(aneis[0])))
bm.faces.new(aneis[-1])
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
me_cauda = bpy.data.meshes.new("Cauda")
bm.to_mesh(me_cauda)
bm.free()
cauda = bpy.data.objects.new("Cauda", me_cauda)
HIGH.objects.link(cauda)

# Vela dorsal da cauda: lâmina fina por cima do tubo, nasce dentro dele; altura cai até zero perto da barbatana.
ALTURA = [(0.0, 0.16), (0.30, 0.15), (0.60, 0.115), (0.95, 0.075), (1.20, 0.035), (1.38, 0.0)]
ESP = [(0.0, 0.022), (0.6, 0.018), (1.38, 0.008)]
bm = bmesh.new()
aneis = []
idx_fim = max(i for i in range(len(curva)) if comp[i] <= 1.38)
for i in range(2, idx_fim + 1):
    p = curva[i]
    t = (curva[min(i + 1, len(curva) - 1)] - curva[max(i - 1, 0)]).normalized()
    cima = t.cross(V((1, 0, 0))).normalized()
    if cima.z < 0:
        cima = -cima
    rz = interp(RZ, comp[i])
    h = max(0.004, interp(ALTURA, comp[i]))
    e = interp(ESP, comp[i])
    base = p + cima * (rz * 0.55)
    topo = p + cima * (rz + h)
    # seção: losango achatado (base dentro do tubo, dois flancos, crista)
    meio = base + (topo - base) * 0.45
    anel = [bm.verts.new(base), bm.verts.new(meio + V((e, 0, 0))), bm.verts.new(topo),
            bm.verts.new(meio - V((e, 0, 0)))]
    aneis.append(anel)
for a, b in zip(aneis, aneis[1:]):
    for k in range(4):
        bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
bm.faces.new(list(reversed(aneis[0])))
bm.faces.new(aneis[-1])
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
me_vela = bpy.data.meshes.new("VelaCauda")
bm.to_mesh(me_vela)
bm.free()
vela = bpy.data.objects.new("VelaCauda", me_vela)
HIGH.objects.link(vela)

# Barbatana: eixos principais (0 = ao longo do pedúnculo para as pontas, 1 = entre as pontas, 2 = espessura).
cf = np.array([v.co[:] for v in fin.data.vertices])
centro = cf.mean(0)
_u, _s, vt = np.linalg.svd(cf - centro, full_matrices=False)
proj = (cf - centro) @ vt.T
if abs(proj[:, 0].min()) < abs(proj[:, 0].max()):  # o pedúnculo (ponta fina) fica no lado negativo do eixo 0
    vt[0] = -vt[0]
    proj[:, 0] = -proj[:, 0]
if proj[:, 1].max() < -proj[:, 1].min():  # a ponta maior para cima
    vt[1] = -vt[1]
a_src = V(vt[0].tolist())
c_src = V(vt[1].tolist())
n_src = a_src.cross(c_src)
ponta_ped = V(centro.tolist()) + a_src * float(proj[:, 0].min())
# Alvo: ao longo da ponta da cauda (Tail4 -> fim do Tail5), "cima" no plano do meio.
t_fim = (rb["Tail5"][1] - rb["Tail4"][0]).normalized()
c_alvo = t_fim.cross(V((1, 0, 0))).normalized()
if c_alvo.z < 0:
    c_alvo = -c_alvo
n_alvo = t_fim.cross(c_alvo)
src = Matrix((a_src, c_src, n_src)).transposed()
alvo = Matrix((t_fim, c_alvo, n_alvo)).transposed()
R = (alvo @ src.transposed()).to_4x4()
# O garfo (onde as duas pontas se separam: ~0,36 m depois da ponta do pedúnculo) fica no fim do Tail5; o pedúnculo
# entra no tubo.
GARFO = 0.36
destino = rb["Tail5"][1] - t_fim * GARFO
fin.data.transform(Matrix.Translation(destino) @ R @ Matrix.Translation(-ponta_ped))
fin.data.update()
cf2 = np.array([v.co[:] for v in fin.data.vertices])
print("barbatana no lugar:", cf2.min(0).round(3), cf2.max(0).round(3))

# Material da cauda (procedural, cores do corpo).
COR_AZUL = amostra_cor(V((0.12, 0.20, 0.98)))      # flanco da anca
COR_BARRIGA = amostra_cor(V((0.0, -0.33, 1.15)))   # placas da barriga
COR_VELA = amostra_cor(V((0.0, 0.30, 1.35)))       # vela dorsal
print("cores amostradas (sRGB):", [tuple(round(c, 2) for c in x) for x in (COR_AZUL, COR_BARRIGA, COR_VELA)])
COR_ESCURO = tuple(c * 0.62 for c in COR_AZUL)
COR_TURQ = (0.35, 0.95, 0.98)
mat = bpy.data.materials.new("Cauda")
nt = mat.node_tree
nt.nodes.clear()
N = nt.nodes.new
Lk = nt.links.new


def rgb(c):
    no = N("ShaderNodeRGB")
    no.outputs[0].default_value = linear(c) + (1.0,)
    return no.outputs[0]


def mistura(fator, a, b):
    no = N("ShaderNodeMix")
    no.data_type = "RGBA"
    Lk(fator, next(s for s in no.inputs if s.identifier == "Factor_Float"))
    Lk(a, next(s for s in no.inputs if s.identifier == "A_Color"))
    Lk(b, next(s for s in no.inputs if s.identifier == "B_Color"))
    return next(s for s in no.outputs if s.identifier == "Result_Color")


def mapa(valor, de0, de1):
    no = N("ShaderNodeMapRange")
    no.inputs["From Min"].default_value = de0
    no.inputs["From Max"].default_value = de1
    no.clamp = True
    Lk(valor, no.inputs["Value"])
    return no.outputs[0]


geo = N("ShaderNodeNewGeometry")
sepn = N("ShaderNodeSeparateXYZ")
Lk(geo.outputs["Normal"], sepn.inputs[0])
pos = N("ShaderNodeSeparateXYZ")
Lk(geo.outputs["Position"], pos.inputs[0])
# barriga: normal para baixo
barriga = mapa(sepn.outputs["Z"], -0.25, -0.6)
base = mistura(barriga, rgb(COR_AZUL), rgb(COR_BARRIGA))
# dorso mais escuro
dorso = mapa(sepn.outputs["Z"], 0.55, 0.95)
base = mistura(dorso, base, rgb(COR_ESCURO))
# riscas de raio nos flancos: onda distorcida ao longo da cauda, só onde a normal é de lado
onda = N("ShaderNodeTexWave")
onda.wave_type = "BANDS"
onda.bands_direction = "Y"
onda.inputs["Scale"].default_value = 2.2
onda.inputs["Distortion"].default_value = 9.0
onda.inputs["Detail"].default_value = 3.0
onda.inputs["Detail Scale"].default_value = 2.5
Lk(geo.outputs["Position"], onda.inputs["Vector"])
risca = mapa(onda.outputs["Fac"], 0.86, 0.97)
absx = N("ShaderNodeMath")
absx.operation = "ABSOLUTE"
Lk(sepn.outputs["X"], absx.inputs[0])
lado = mapa(absx.outputs[0], 0.45, 0.8)
mult = N("ShaderNodeMath")
mult.operation = "MULTIPLY"
Lk(risca, mult.inputs[0])
Lk(lado, mult.inputs[1])
cor = mistura(mult.outputs[0], base, rgb(COR_TURQ))
emi = N("ShaderNodeEmission")
Lk(cor, emi.inputs["Color"])
out = N("ShaderNodeOutputMaterial")
Lk(emi.outputs[0], out.inputs["Surface"])
mat_vela = bpy.data.materials.new("VelaCauda")
nt = mat_vela.node_tree
nt.nodes.clear()
N = nt.nodes.new
Lk = nt.links.new
geo = N("ShaderNodeNewGeometry")
pos = N("ShaderNodeSeparateXYZ")
Lk(geo.outputs["Position"], pos.inputs[0])
# faixas ao longo da cauda (segmentos da vela) e crista clara
faixa = N("ShaderNodeMath")
faixa.operation = "PINGPONG"
faixa.inputs[1].default_value = 0.07
Lk(pos.outputs["Y"], faixa.inputs[0])
seg = mapa(faixa.outputs[0], 0.0, 0.012)
cor = mistura(seg, rgb(tuple(c * 0.75 for c in COR_VELA)), rgb(COR_VELA))
emi = N("ShaderNodeEmission")
Lk(cor, emi.inputs["Color"])
out = N("ShaderNodeOutputMaterial")
Lk(emi.outputs[0], out.inputs["Surface"])
cauda.data.materials.append(mat)
vela.data.materials.append(mat_vela)

# --- 4. União ------------------------------------------------------------------------------------------------------
alta = corpo
for outro in (cauda, vela, fin):
    mod = alta.modifiers.new("Uniao_" + outro.name, "BOOLEAN")
    mod.operation = "UNION"
    mod.solver = "EXACT"
    mod.material_mode = "TRANSFER"
    mod.object = outro
    bpy.context.view_layer.objects.active = alta
    bpy.ops.object.modifier_apply(modifier=mod.name)
for outro in (cauda, vela, fin):
    outro.hide_set(True)
    outro.hide_render = True
alta.name = "Alta"
alta.data.name = "Alta"
bm = bmesh.new()
bm.from_mesh(alta.data)
# A união deixa frestas de largura zero onde a base da vela cruza o tubo: solda, tira degeneradas e fecha.
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bmesh.ops.dissolve_degenerate(bm, dist=1e-4, edges=list(bm.edges))
for rodada in range(6):
    ruins = [e for e in bm.edges if e.is_boundary or len(e.link_faces) > 2]
    if not ruins:
        break
    if rodada:
        faces = {f for e in ruins for v in e.verts for f in v.link_faces}
        bmesh.ops.delete(bm, geom=list(faces), context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    res = bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    bmesh.ops.triangulate(bm, faces=res["faces"])
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
bm.to_mesh(alta.data)
bm.free()
if "custom_normal" in alta.data.attributes:  # normais próprias que vieram do GLB do Tripo
    alta.data.attributes.remove(alta.data.attributes["custom_normal"])
for p in alta.data.polygons:
    p.use_smooth = True
bm = bmesh.new()
bm.from_mesh(alta.data)
ilhas = 0
visto = set()
for v in bm.verts:
    if v.index in visto:
        continue
    ilhas += 1
    pilha = [v]
    while pilha:
        u = pilha.pop()
        if u.index in visto:
            continue
        visto.add(u.index)
        pilha.extend(e.other_vert(u) for e in u.link_edges)
print("alta: tris", sum(len(f.verts) - 2 for f in bm.faces), "ilhas", ilhas,
      "bordas", sum(1 for e in bm.edges if e.is_boundary),
      "não-manifold", sum(1 for e in bm.edges if len(e.link_faces) > 2),
      "materiais", [m.name for m in alta.data.materials])
bm.free()
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
