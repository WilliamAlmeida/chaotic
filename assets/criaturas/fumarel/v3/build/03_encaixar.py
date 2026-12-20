"""Fumarel v3, passo 3: encaixa a malha gerada no esqueleto ATUAL (sem mudar ossos nem clipes) e liga a ele.

1. Abre o mestre com o esqueleto e os 18 clipes do fumarel.glb atual (feito por _comum/base.py) e traz a malha
   preparada (02_preparar.py).
2. Esqueleto temporário: os mesmos ossos, mas com as juntas onde elas estão NA MALHA (medidas por fatias: colunas das
   patas, linha do corpo, cabeça, linha da cauda). Pesos automáticos da malha nele; depois cada osso temporário é
   posado em cima do osso real (rotação mínima, sem torcer, e esticado no comprimento) e a deformação é aplicada:
   as patas em passada ficam na pose de descanso do esqueleto, afastadas a ±0,29, a cabeça sobe para o osso dela
   (só translado: o rosto não vira) e a cauda baixa e curta sobe para a cadeia Tail1..Tail5.
3. Liga a malha encaixada ao esqueleto real com pesos automáticos e confere vértices sem peso.

Uso: python 03_encaixar.py -- <mestre_com_esqueleto.blend> <preparado.blend>
"""
import sys

import bpy
from mathutils import Matrix, Vector

mestre, preparado = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
real = bpy.data.objects["Esqueleto"]
LOW = bpy.data.collections["LOW"]
for ob in list(LOW.objects):
    bpy.data.objects.remove(ob)
with bpy.data.libraries.load(preparado) as (origem, destino):
    destino.objects = ["Fumarel"]
corpo = destino.objects[0]
LOW.objects.link(corpo)
corpo.parent = None
for m in list(corpo.modifiers):
    corpo.modifiers.remove(m)

# --- Juntas medidas na malha (espaço do esqueleto, depois do 02) -------------------------------------------------
V = Vector
J = {
    # tronco
    "Hips": (V((0, 0.50, 0.88)), V((0, 0.20, 0.90))),
    "Spine": (V((0, 0.06, 0.93)), V((0, -0.40, 0.98))),
    "Chest": (V((0, -0.40, 0.98)), V((0, -0.70, 1.01))),
    "Neck": (V((0, -0.70, 1.01)), V((0, -0.92, 1.03))),
    # cabeça: só translado (a ponta temporária segue a direção do osso real)
    "Head": (V((0, -0.92, 1.03)), None),
    # patas dianteiras (passada: a esquerda à frente)
    "UpperArm.L": (V((0.20, -0.60, 0.80)), V((0.15, -0.56, 0.52))),
    "Forearm.L": (V((0.15, -0.56, 0.52)), V((0.17, -0.57, 0.22))),
    "Hand.L": (V((0.17, -0.57, 0.22)), V((0.18, -0.77, 0.05))),
    "UpperArm.R": (V((-0.24, -0.50, 0.80)), V((-0.13, -0.48, 0.52))),
    "Forearm.R": (V((-0.13, -0.48, 0.52)), V((-0.17, -0.51, 0.22))),
    "Hand.R": (V((-0.17, -0.51, 0.22)), V((-0.20, -0.71, 0.05))),
    # patas traseiras (a esquerda à frente, a direita atrás)
    "Thigh.L": (V((0.25, 0.44, 0.80)), V((0.21, 0.33, 0.52))),
    "Shin.L": (V((0.21, 0.33, 0.52)), V((0.21, 0.40, 0.30))),
    "Foot.L": (V((0.21, 0.40, 0.30)), V((0.195, 0.30, 0.10))),
    "Toe.L": (V((0.195, 0.30, 0.10)), V((0.195, 0.15, 0.05))),
    "Thigh.R": (V((-0.21, 0.53, 0.80)), V((-0.19, 0.55, 0.52))),
    "Shin.R": (V((-0.19, 0.55, 0.52)), V((-0.21, 0.64, 0.30))),
    "Foot.R": (V((-0.21, 0.64, 0.30)), V((-0.205, 0.58, 0.10))),
    "Toe.R": (V((-0.205, 0.58, 0.10)), V((-0.21, 0.45, 0.05))),
    # cauda: desce, faz a curva baixa e a chama sobe enrolando para a direita da criatura
    "Tail1": (V((0, 0.68, 0.80)), V((-0.10, 0.80, 0.52))),
    "Tail2": (V((-0.10, 0.80, 0.52)), V((-0.07, 0.92, 0.32))),
    "Tail3": (V((-0.07, 0.92, 0.32)), V((-0.12, 1.02, 0.27))),
    "Tail4": (V((-0.12, 1.02, 0.27)), V((-0.18, 1.12, 0.45))),
    "Tail5": (V((-0.18, 1.12, 0.45)), V((-0.20, 1.22, 0.78))),
}
rest_real = {b.name: (b.head_local.copy(), b.tail_local.copy(), b.parent.name if b.parent else None)
             for b in real.data.bones}

# --- Esqueleto temporário com as juntas da malha ---------------------------------------------------------------
dados = bpy.data.armatures.new("_temp")
temp = bpy.data.objects.new("_temp", dados)
cena.collection.objects.link(temp)
bpy.context.view_layer.objects.active = temp
bpy.ops.object.mode_set(mode="EDIT")
for nome, (h, t) in J.items():
    hr, tr, _p = rest_real[nome]
    if t is None:
        t = h + (tr - hr)
    eb = dados.edit_bones.new(nome)
    eb.head, eb.tail = h, t
for nome in J:
    pai = rest_real[nome][2]
    if pai in J:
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

# Pose: cada osso temporário vai para cima do osso real.
bpy.ops.object.mode_set(mode="POSE")
for nome in J:  # J está em ordem de pai para filho
    pb = temp.pose.bones[nome]
    b = pb.bone
    h0, t0 = b.head_local, b.tail_local
    hr, tr, _p = rest_real[nome]
    d0, d1 = (t0 - h0), (tr - hr)
    rot = d0.normalized().rotation_difference(d1.normalized()).to_matrix().to_4x4()
    esticar = d1.length / d0.length if nome != "Head" else 1.0
    m_rest = b.matrix_local.copy()
    m = Matrix.Translation(hr) @ rot @ Matrix.Translation(-h0) @ m_rest @ Matrix.Diagonal((1.0, esticar, 1.0, 1.0))
    pb.matrix = m
    bpy.context.view_layer.update()
bpy.ops.object.mode_set(mode="OBJECT")
# Aplica a deformação.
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

# --- Liga ao esqueleto real --------------------------------------------------------------------------------------
real.animation_data.action = None
for pb in real.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
real.select_set(True)
bpy.context.view_layer.objects.active = real
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
sem = [v.index for v in corpo.data.vertices if not any(g.weight > 1e-4 for g in v.groups)]
print("real: vértices sem peso =", len(sem))

# Afina a parte de baixo das pernas (a malha gerada tem patas bem mais grossas que as de uma pantera, e no galope a
# dianteira e a traseira do mesmo lado se tocavam): puxa cada vértice para o eixo do osso, na proporção do peso.
AFINAR = {"Forearm": 0.85, "Hand": 0.88, "Shin": 0.85, "Foot": 0.88}
TETO = 0.16  # raio máximo (m) da parte de baixo da perna; o excesso cai a 35%
gidx = {g.index: g.name for g in corpo.vertex_groups}
for v in corpo.data.vertices:
    desloc = Vector()
    for g in v.groups:
        nome = gidx[g.group]
        base = nome.split(".")[0]
        if base not in AFINAR or g.weight < 1e-3:
            continue
        h, t, _p = rest_real[nome]
        ab = t - h
        k = max(0.0, min(1.0, (v.co - h).dot(ab) / ab.length_squared))
        eixo = h + ab * k
        radial = v.co - eixo
        alvo_r = radial.length * AFINAR[base]
        if alvo_r > TETO:  # fiapo da malha gerada saindo da pata: fica junto da perna
            alvo_r = TETO + (alvo_r - TETO) * 0.35
        if radial.length > 1e-6:
            desloc += (radial.normalized() * alvo_r - radial) * g.weight
    v.co += desloc
co = [v.co for v in corpo.data.vertices]
print("caixa encaixada:", [round(min(c[i] for c in co), 3) for i in range(3)], [round(max(c[i] for c in co), 3) for i in range(3)])
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
