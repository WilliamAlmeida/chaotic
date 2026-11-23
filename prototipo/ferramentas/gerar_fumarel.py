"""
Gera o modelo 3D do Fumarel (felino quadrúpede de cinza) inteiro por script: malha, pintura por cores de
vértice, esqueleto de quadrúpede, pesos e as 12 animações que o jogo usa (ModeloGlb). Exporta um GLB.

Uso (Blender como módulo Python: `pip install bpy`, Python 3.13):
    python gerar_fumarel.py <saida.glb>

Como é feito:
  1. Corpo: um "esqueleto de pele" (vértices com raio ligados por arestas) vira malha pelo modificador Skin
     e é alisado por subdivisão. Os raios da tabela NOS são o raio final de cada trecho.
  2. Esqueleto: ossos nas mesmas posições dos nós; pesos automáticos (difusão de calor).
  3. Peças rígidas (chifres, lâminas de brasa, garras, olhos, chama da cauda): cones e esferas presos a um
     osso só, unidos à malha depois dos pesos.
  4. Pintura: cores de vértice por região (dorso carvão, barriga clara, patas escuras, brasa nas pontas).
  5. Animações: 12 clipes por funções de pose (ângulos em torno dos eixos do esqueleto), um por trilha NLA.

Espaço do Blender: X = esquerda da criatura, -Y = frente, Z = cima. O GLB sai com Y para cima e a frente em
+Z; a cena do Godot gira a malha 180° (a frente do jogo é -Z). Design: design/conteudo/criaturas-modelos.md.
"""
import math
import sys

import bpy
import bmesh
from mathutils import Matrix, Quaternion, Vector

SAIDA = sys.argv[-1]
FPS = 30
NOME_COR = "Cor"

# Paleta (sRGB). O cinza é a cor do Fumarel de primitivas; a brasa vem das barbatanas e dos chifres dele.
CINZA = (0.44, 0.42, 0.47)
CARVAO = (0.20, 0.19, 0.23)
CLARO = (0.63, 0.61, 0.66)
BRASA = (1.00, 0.52, 0.12)
BRASA_CLARA = (1.00, 0.84, 0.30)
BRASA_ESCURA = (0.78, 0.24, 0.08)
PRETO = (0.05, 0.04, 0.06)

# ---------------------------------------------------------------------------
# 1. Corpo: nós do esqueleto de pele. (nome, posição, raio, pai)
# ---------------------------------------------------------------------------
NOS = [
    ("bacia", (0, 0.50, 0.95), 0.36, None),
    ("lombo", (0, 0.06, 0.96), 0.30, "bacia"),
    ("peito", (0, -0.40, 0.97), 0.42, "lombo"),
    ("cernelha", (0, -0.70, 1.08), 0.36, "peito"),
    ("pescoco", (0, -0.95, 1.26), 0.28, "cernelha"),
    ("cabeca", (0, -1.17, 1.42), 0.35, "pescoco"),
    ("focinho", (0, -1.45, 1.32), 0.20, "cabeca"),
    ("nariz", (0, -1.60, 1.28), 0.12, "focinho"),
    ("cauda0", (0, 0.85, 1.02), 0.16, "bacia"),
    ("cauda1", (0, 1.12, 1.00), 0.125, "cauda0"),
    ("cauda2", (0, 1.38, 1.08), 0.105, "cauda1"),
    ("cauda3", (0, 1.56, 1.26), 0.09, "cauda2"),
    ("cauda4", (0, 1.62, 1.50), 0.075, "cauda3"),
    ("cauda5", (0, 1.55, 1.72), 0.055, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.27, -0.48, 0.80), 0.22, "peito"),
        (f"cotovelo.{lado}", (s * 0.29, -0.36, 0.52), 0.16, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.29, -0.48, 0.22), 0.12, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.29, -0.58, 0.11), 0.14, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.29, -0.74, 0.09), 0.11, f"pata_d.{lado}"),
        (f"quadril.{lado}", (s * 0.27, 0.50, 0.78), 0.27, "bacia"),
        (f"joelho.{lado}", (s * 0.31, 0.26, 0.50), 0.18, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.30, 0.62, 0.33), 0.11, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.30, 0.52, 0.11), 0.13, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.30, 0.36, 0.09), 0.11, f"pata_t.{lado}"),
    ]
P = {nome: Vector(pos) for nome, pos, _r, _pai in NOS}

# (osso, nó da cabeça, nó da ponta, osso pai)
OSSOS = [
    ("Hips", "bacia", "lombo", None),
    ("Spine", "lombo", "peito", "Hips"),
    ("Chest", "peito", "cernelha", "Spine"),
    ("Neck", "cernelha", "pescoco", "Chest"),
    ("Head", "pescoco", "focinho", "Neck"),
    ("Tail1", "cauda0", "cauda1", "Hips"),
    ("Tail2", "cauda1", "cauda2", "Tail1"),
    ("Tail3", "cauda2", "cauda3", "Tail2"),
    ("Tail4", "cauda3", "cauda4", "Tail3"),
    ("Tail5", "cauda4", "cauda5", "Tail4"),
]
for lado in ("L", "R"):
    OSSOS += [
        (f"UpperArm.{lado}", f"ombro.{lado}", f"cotovelo.{lado}", "Chest"),
        (f"Forearm.{lado}", f"cotovelo.{lado}", f"pulso.{lado}", f"UpperArm.{lado}"),
        (f"Hand.{lado}", f"pulso.{lado}", f"dedos_d.{lado}", f"Forearm.{lado}"),
        (f"Thigh.{lado}", f"quadril.{lado}", f"joelho.{lado}", "Hips"),
        (f"Shin.{lado}", f"joelho.{lado}", f"jarrete.{lado}", f"Thigh.{lado}"),
        (f"Foot.{lado}", f"jarrete.{lado}", f"pata_t.{lado}", f"Shin.{lado}"),
        (f"Toe.{lado}", f"pata_t.{lado}", f"dedos_t.{lado}", f"Foot.{lado}"),
    ]
N_CAUDA = 5


def linear(cor):
    """sRGB -> linear (as cores de vértice do glTF são lineares)."""
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in cor) + (1.0,)


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def ativar(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene

indice = {nome: i for i, (nome, _p, _r, _pai) in enumerate(NOS)}
malha_nos = bpy.data.meshes.new("Nos")
malha_nos.from_pydata([pos for _n, pos, _r, _pai in NOS],
    [(indice[pai], indice[nome]) for nome, _p, _r, pai in NOS if pai], [])
obj_nos = bpy.data.objects.new("Nos", malha_nos)
cena.collection.objects.link(obj_nos)
ativar(obj_nos)
bpy.ops.object.modifier_add(type="SKIN")
for i, (_nome, _pos, raio, pai) in enumerate(NOS):
    sv = malha_nos.skin_vertices[0].data[i]
    sv.radius = (raio, raio)
    sv.use_root = pai is None
sub = obj_nos.modifiers.new("Subdivisao", "SUBSURF")
sub.levels = 2
malha_corpo = bpy.data.meshes.new_from_object(obj_nos.evaluated_get(bpy.context.evaluated_depsgraph_get()))
malha_corpo.name = "Fumarel"
corpo = bpy.data.objects.new("Fumarel", malha_corpo)
cena.collection.objects.link(corpo)
bpy.data.objects.remove(obj_nos)
for poligono in malha_corpo.polygons:
    poligono.use_smooth = True
print("corpo:", len(malha_corpo.vertices), "vértices,", len(malha_corpo.polygons), "faces")

# ---------------------------------------------------------------------------
# 2. Esqueleto e pesos automáticos
# ---------------------------------------------------------------------------
dados_arm = bpy.data.armatures.new("Esqueleto")
arm = bpy.data.objects.new("Esqueleto", dados_arm)
cena.collection.objects.link(arm)
ativar(arm)
bpy.ops.object.mode_set(mode="EDIT")
for nome, cabeca, ponta, pai in OSSOS:
    osso = dados_arm.edit_bones.new(nome)
    osso.head = P[cabeca]
    osso.tail = P[ponta]
    if pai:
        osso.parent = dados_arm.edit_bones[pai]
        osso.use_connect = False
bpy.ops.object.mode_set(mode="OBJECT")

bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
sem_peso = sum(1 for v in malha_corpo.vertices if not v.groups)
print("pesos automáticos: vértices sem peso =", sem_peso)

# ---------------------------------------------------------------------------
# 3. Pintura do corpo (por região)
# ---------------------------------------------------------------------------
nome_grupo = {g.index: g.name for g in corpo.vertex_groups}
atributo = malha_corpo.color_attributes.new(NOME_COR, "FLOAT_COLOR", "POINT")
for v in malha_corpo.vertices:
    osso = max(v.groups, key=lambda g: g.weight).group if v.groups else -1
    osso = nome_grupo.get(osso, "")
    p, n = v.co, v.normal
    cor = CINZA
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.z < -0.25:
            cor = mistura(CINZA, CLARO, (-n.z - 0.25) / 0.45)  # barriga e peito claros
        elif n.z > 0.35 and abs(p.x) < 0.24:
            cor = mistura(CINZA, CARVAO, (0.24 - abs(p.x)) / 0.10)  # faixa de carvão no dorso
    elif osso == "Head":
        if p.y < -1.40 and p.z < 1.36:
            cor = mistura(CINZA, CLARO, (-1.40 - p.y) / 0.08)  # focinho claro
        elif n.z > 0.35 and abs(p.x) < 0.20:
            cor = mistura(CINZA, CARVAO, (0.20 - abs(p.x)) / 0.08)
        if p.y < P["nariz"].y - 0.03 and p.z > P["nariz"].z - 0.02:
            cor = PRETO  # ponta do nariz
    elif osso.startswith("Tail"):
        cor = mistura(CINZA, CARVAO, (int(osso[4]) - 1) / 2.0)
        cor = mistura(cor, BRASA_ESCURA, (p.z - 1.45) / 0.22)  # a ponta esquenta
    elif osso.split(".")[0] in ("Forearm", "Hand", "Shin", "Foot", "Toe", "UpperArm", "Thigh"):
        cor = mistura(CINZA, CARVAO, (0.42 - p.z) / 0.22)  # "meias" de carvão
    atributo.data[v.index].color = linear(cor)

# ---------------------------------------------------------------------------
# 4. Peças rígidas (um osso cada)
# ---------------------------------------------------------------------------
pecas = []


def _fechar_peca(bm, nome, osso):
    malha = bpy.data.meshes.new(nome)
    bm.to_mesh(malha)
    bm.free()
    for poligono in malha.polygons:
        poligono.use_smooth = True
    obj = bpy.data.objects.new(nome, malha)
    cena.collection.objects.link(obj)
    obj.vertex_groups.new(name=osso).add(range(len(malha.vertices)), 1.0, "REPLACE")
    pecas.append(obj)


def cone(nome, osso, base, ponta, raio, cor_base, cor_ponta, achatar=1.0, segmentos=10):
    """Cone da `base` até a `ponta`; `achatar` < 1 vira lâmina (fina no eixo X local)."""
    base, ponta = Vector(base), Vector(ponta)
    eixo = ponta - base
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=True, segments=segmentos, radius1=raio, radius2=raio * 0.04,
        depth=eixo.length)
    camada = bm.verts.layers.float_color.new(NOME_COR)
    for v in bm.verts:
        k = v.co.z / eixo.length + 0.5
        v[camada] = linear(mistura(cor_base, cor_ponta, k))
    giro = Vector((0, 0, 1)).rotation_difference(eixo.normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation((base + ponta) / 2) @ giro
        @ Matrix.Diagonal((achatar, 1.0, 1.0, 1.0)))
    _fechar_peca(bm, nome, osso)


def esfera(nome, osso, centro, raio, cor, escala=(1.0, 1.0, 1.0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=raio)
    camada = bm.verts.layers.float_color.new(NOME_COR)
    for v in bm.verts:
        v[camada] = linear(cor)
    bmesh.ops.transform(bm, verts=bm.verts,
        matrix=Matrix.Translation(Vector(centro)) @ Matrix.Diagonal((*escala, 1.0)))
    _fechar_peca(bm, nome, osso)


for lado, s in (("L", 1.0), ("R", -1.0)):
    # Chifres curvados para trás, no lugar das orelhas.
    cone(f"Chifre.{lado}", "Head", (s * 0.17, -1.12, 1.64), (s * 0.29, -0.82, 2.00), 0.085, BRASA, BRASA_CLARA)
    # Lâminas de brasa nos ombros (as "barbatanas" do Fumarel de primitivas).
    cone(f"LaminaOmbro.{lado}", "Chest", (s * 0.24, -0.60, 1.24), (s * 0.50, -0.16, 1.70), 0.17, BRASA, BRASA_CLARA, 0.35)
    # Olhos em brasa, com pupila em fenda.
    esfera(f"Olho.{lado}", "Head", (s * 0.165, -1.385, 1.50), 0.072, BRASA_CLARA)
    esfera(f"Pupila.{lado}", "Head", (s * 0.180, -1.443, 1.503), 0.034, PRETO, (0.45, 0.6, 1.25))
    # Tufos de pelo nas bochechas.
    cone(f"Tufo.{lado}", "Head", (s * 0.22, -1.22, 1.34), (s * 0.44, -1.06, 1.26), 0.09, CINZA, CARVAO, 0.5)
    # Garras em brasa: três por pata.
    for i, dx in enumerate((-0.055, 0.0, 0.055)):
        d = P[f"dedos_d.{lado}"] + Vector((dx, -0.05, -0.01))
        cone(f"GarraD{i}.{lado}", f"Hand.{lado}", d, d + Vector((dx * 0.3, -0.10, -0.045)), 0.022, BRASA, BRASA_CLARA,
            segmentos=6)
        t = P[f"dedos_t.{lado}"] + Vector((dx, -0.05, -0.01))
        cone(f"GarraT{i}.{lado}", f"Toe.{lado}", t, t + Vector((dx * 0.3, -0.09, -0.045)), 0.020, BRASA, BRASA_CLARA,
            segmentos=6)
# Cristas de brasa no dorso, cada vez menores.
cone("Crista1", "Chest", (0, -0.50, 1.30), (0, -0.22, 1.66), 0.12, BRASA_ESCURA, BRASA, 0.3)
cone("Crista2", "Spine", (0, -0.10, 1.20), (0, 0.12, 1.46), 0.10, BRASA_ESCURA, BRASA, 0.3)
cone("Crista3", "Hips", (0, 0.26, 1.22), (0, 0.44, 1.42), 0.08, BRASA_ESCURA, BRASA, 0.3)
# Chama na ponta da cauda.
cone("ChamaCauda", "Tail5", P["cauda5"] + Vector((0, 0.02, -0.05)), P["cauda5"] + Vector((0, -0.12, 0.38)), 0.11,
    BRASA, BRASA_CLARA)

bpy.ops.object.select_all(action="DESELECT")
for peca in pecas:
    peca.select_set(True)
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.object.join()
malha_corpo.color_attributes.active_color = malha_corpo.color_attributes[NOME_COR]
malha_corpo.color_attributes.render_color_index = malha_corpo.color_attributes.find(NOME_COR)
material = bpy.data.materials.new("Fumarel")
malha_corpo.materials.append(material)
print("modelo final:", len(malha_corpo.vertices), "vértices,", len(malha_corpo.polygons), "faces")

# ---------------------------------------------------------------------------
# 5. Animações
# ---------------------------------------------------------------------------
pose = arm.pose
for pb in pose.bones:
    pb.rotation_mode = "QUATERNION"
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# Convenções (eixos do esqueleto):
#   X: negativo leva a ponta do membro para a frente; no tronco/pescoço/cabeça, negativo ergue a frente.
#   Z: positivo vira para a esquerda da criatura.   Y: positivo rola para a esquerda (abre a pata direita).


def rot_mundo(nome, eixo, graus):
    """Quaternion local que gira o osso `graus` em torno de um eixo do espaço do esqueleto."""
    rest = pose.bones[nome].bone.matrix_local.to_3x3()
    return Quaternion((rest.inverted() @ eixo).normalized(), math.radians(graus))


def chave(acao_poses, quadro):
    """acao_poses: {osso: [(eixo, graus), ...]} e "Hips_loc": deslocamento do corpo no espaço do esqueleto."""
    for pb in pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    for nome, rotacoes in acao_poses.items():
        if nome == "Hips_loc":
            rest = pose.bones["Hips"].bone.matrix_local.to_3x3()
            pose.bones["Hips"].location = rest.inverted() @ Vector(rotacoes)
            continue
        q = Quaternion()
        for eixo, graus in rotacoes:
            q = rot_mundo(nome, eixo, graus) @ q
        pose.bones[nome].rotation_quaternion = q
    for pb in pose.bones:
        pb.keyframe_insert("rotation_quaternion", frame=quadro)
        pb.keyframe_insert("location", frame=quadro)


def criar_acao(nome, quadros, funcao):
    acao = bpy.data.actions.new(nome)
    acao.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = acao
    for f in range(quadros + 1):
        chave(funcao(f / quadros), f)
    trilha = arm.animation_data.nla_tracks.new()
    trilha.name = nome
    trilha.strips.new(nome, 0, acao)
    arm.animation_data.action = None


def mescla(*dicts):
    saida = {}
    for d in dicts:
        for k, v in d.items():
            if k == "Hips_loc":
                saida[k] = v
            else:
                saida.setdefault(k, []).extend(v)
    return saida


def cauda(fase, amp=10.0, erguer=0.0):
    """Onda lateral que corre pela cauda; `erguer` > 0 levanta a ponta."""
    return {f"Tail{i}": [(Z, amp * math.sin(fase - i * 0.8)), (X, erguer / N_CAUDA)] for i in range(1, N_CAUDA + 1)}


def pata_dianteira(lado, fase, amp=1.0):
    """Passo de uma pata da frente: balança o braço e recolhe o antebraço enquanto vai para a frente."""
    s, erguer = math.sin(fase), max(0.0, math.cos(fase))
    return {f"UpperArm.{lado}": [(X, -24 * amp * s)], f"Forearm.{lado}": [(X, 42 * amp * erguer)],
        f"Hand.{lado}": [(X, 30 * amp * erguer)]}


def pata_traseira(lado, fase, amp=1.0):
    s, erguer = math.sin(fase), max(0.0, math.cos(fase))
    return {f"Thigh.{lado}": [(X, -22 * amp * s)], f"Shin.{lado}": [(X, 30 * amp * erguer)],
        f"Foot.{lado}": [(X, -28 * amp * erguer)], f"Toe.{lado}": [(X, 20 * amp * erguer)]}


def agachar(k, frente=1.0, tras=1.0):
    """Dobra as quatro patas (k de 0 a 1) para o corpo descer sem as patas afundarem."""
    saida = {}
    for lado in ("L", "R"):
        saida[f"UpperArm.{lado}"] = [(X, 28 * k * frente)]
        saida[f"Forearm.{lado}"] = [(X, -50 * k * frente)]
        saida[f"Hand.{lado}"] = [(X, 22 * k * frente)]
        saida[f"Thigh.{lado}"] = [(X, -30 * k * tras)]
        saida[f"Shin.{lado}"] = [(X, 48 * k * tras)]
        saida[f"Foot.{lado}"] = [(X, -18 * k * tras)]
    return saida


def suave(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


def parado(t):
    f = t * math.tau
    s = math.sin(f)
    return mescla({
        "Chest": [(X, 1.5 * s)], "Neck": [(X, -2.0 * s)], "Head": [(Z, 5 * math.sin(f + 1.0)), (X, 1.5 * s)],
        "Hips_loc": (0, 0, 0.008 * s),
    }, cauda(f, 14, 10 + 6 * s))


def andar(t):
    # Trote lento: pares diagonais juntos.
    f = t * math.tau
    s = math.sin(f)
    return mescla(pata_dianteira("L", f), pata_traseira("R", f + 0.4),
        pata_dianteira("R", f + math.pi), pata_traseira("L", f + math.pi + 0.4), {
            "Spine": [(Z, 4 * s)], "Chest": [(Z, -5 * s)], "Neck": [(X, 2 * math.sin(2 * f))],
            "Head": [(Z, 2 * s)], "Hips_loc": (0, 0, 0.018 * abs(math.cos(f))),
        }, cauda(f, 12, 8))


def correr(t):
    # Galope: as patas da frente quase juntas, as de trás meio ciclo depois; a coluna arqueia e estica.
    f = t * math.tau
    s = math.sin(f)
    return mescla(pata_dianteira("L", f, 1.9), pata_dianteira("R", f + 0.5, 1.9),
        pata_traseira("L", f + math.pi, 1.9), pata_traseira("R", f + math.pi + 0.5, 1.9), {
            "Hips": [(X, 5 * s)], "Spine": [(X, -9 * s)], "Chest": [(X, 4 * s)],
            "Neck": [(X, 10 - 5 * s)], "Head": [(X, -8)],
            "Hips_loc": (0, 0, 0.07 * abs(math.sin(f)) - 0.05),
        }, cauda(f, 6, -12))


def atacar(t):
    # Garra direita: ergue a frente e arma a pata (0-0.35), risca na diagonal (0.35-0.6), volta (0.6-1).
    if t < 0.35:
        k = suave(t / 0.35)
        erguer, braco, giro = k, -75 * k, 16 * k
    elif t < 0.6:
        k = suave((t - 0.35) / 0.25)
        erguer, braco, giro = 1 - 0.5 * k, -75 + 105 * k, 16 - 40 * k
    else:
        k = suave((t - 0.6) / 0.4)
        erguer, braco, giro = 0.5 * (1 - k), 30 * (1 - k), -24 * (1 - k)
    return mescla({
        "Hips": [(X, -16 * erguer)], "Thigh.L": [(X, 16 * erguer)], "Thigh.R": [(X, 16 * erguer)],
        "UpperArm.R": [(X, braco), (Y, 14 * erguer)], "Forearm.R": [(X, 35 * erguer)], "Hand.R": [(X, -30 * erguer)],
        "UpperArm.L": [(X, 16 * erguer)], "Chest": [(Z, giro)], "Spine": [(Z, giro * 0.4)],
        "Neck": [(X, 12 * erguer)], "Head": [(Z, -giro * 0.5)],
    }, cauda(t * math.tau, 16, 20))


def conjurar(t):
    # Rugido: abaixa a frente e a cabeça (0-0.4), depois joga a cabeça para cima e para a frente (0.4-0.65).
    if t < 0.4:
        k = suave(t / 0.4)
        baixo, rugido = k, 0.0
    elif t < 0.65:
        k = suave((t - 0.4) / 0.25)
        baixo, rugido = 1 - k, k
    else:
        k = suave((t - 0.65) / 0.35)
        baixo, rugido = 0.0, 1 - k
    return mescla(agachar(0.5 * baixo, 1.0, 0.2), {
        "Hips": [(X, 6 * baixo - 5 * rugido)], "Chest": [(X, 6 * baixo - 6 * rugido)],
        "Neck": [(X, 20 * baixo - 24 * rugido)], "Head": [(X, 12 * baixo - 22 * rugido)],
        "Thigh.L": [(X, 5 * rugido)], "Thigh.R": [(X, 5 * rugido)],
    }, cauda(t * math.tau, 10, 30 * rugido + 10))


def investida(t):
    # Arrancada: corpo baixo e esticado, patas da frente lançadas e as de trás empurrando, com um pulso rápido.
    p = math.sin(t * math.tau)
    return mescla({
        "Hips": [(X, 4 + 2 * p)], "Spine": [(X, -6 - 3 * p)], "Neck": [(X, 22)], "Head": [(X, -14)],
        "UpperArm.L": [(X, -58 - 10 * p)], "UpperArm.R": [(X, -50 + 10 * p)],
        "Forearm.L": [(X, -18)], "Forearm.R": [(X, -18)], "Hand.L": [(X, 20)], "Hand.R": [(X, 20)],
        "Thigh.L": [(X, 46 - 10 * p)], "Thigh.R": [(X, 52 + 10 * p)],
        "Shin.L": [(X, -20)], "Shin.R": [(X, -20)], "Foot.L": [(X, 26)], "Foot.R": [(X, 26)],
        "Hips_loc": (0, 0, -0.16 + 0.02 * p),
    }, cauda(t * math.tau, 5, -18))


def salto(t):
    # Bote: agacha (0-0.2), estica no ar com a frente erguida e depois mergulha (0.2-0.8), amortece (0.8-1).
    if t < 0.2:
        k = suave(t / 0.2)
        return mescla(agachar(k, 0.8, 1.0), {"Hips": [(X, 6 * k)], "Neck": [(X, -10 * k)],
            "Hips_loc": (0, 0, -0.20 * k)}, cauda(0, 0, -10 * k))
    if t < 0.8:
        k = (t - 0.2) / 0.6
        inclinar = -22 + 44 * suave(k)  # frente erguida -> nariz para baixo
        return mescla({
            "Hips": [(X, inclinar)], "Spine": [(X, -8)], "Neck": [(X, 12)], "Head": [(X, -6)],
            "UpperArm.L": [(X, -62)], "UpperArm.R": [(X, -62)], "Forearm.L": [(X, -10)], "Forearm.R": [(X, -10)],
            "Hand.L": [(X, -25)], "Hand.R": [(X, -25)],
            "Thigh.L": [(X, 50)], "Thigh.R": [(X, 50)], "Shin.L": [(X, -15)], "Shin.R": [(X, -15)],
            "Foot.L": [(X, 30)], "Foot.R": [(X, 30)],
        }, cauda(0, 0, 25))
    k = 1 - suave((t - 0.8) / 0.2)
    return mescla(agachar(0.9 * k, 1.0, 0.7), {"Hips": [(X, 8 * k)], "Neck": [(X, -8 * k)],
        "Hips_loc": (0, 0, -0.20 * k)}, cauda(0, 0, 10 * k))


def esquiva(t):
    k = math.sin(t * math.pi)
    return mescla(agachar(0.8 * k), {
        "Hips": [(Y, 14 * k)], "Spine": [(Z, 10 * k)], "Neck": [(X, 14 * k)],
        "Hips_loc": (0, 0, -0.18 * k),
    }, cauda(0, 0, -15 * k))


def cantar(t):
    # Senta e uiva: bacia no chão, frente erguida, cabeça para o alto balançando.
    f = t * math.tau
    s = math.sin(f)
    saida = {
        "Hips": [(X, -27)], "Hips_loc": (0, 0, -0.44),
        "Neck": [(X, -8 - 3 * s)], "Head": [(X, -20 - 6 * s), (Z, 7 * math.sin(f + 0.8))],
        "Chest": [(X, -4)],
    }
    for lado in ("L", "R"):
        saida[f"UpperArm.{lado}"] = [(X, 27)]
        saida[f"Thigh.{lado}"] = [(X, -40)]
        saida[f"Shin.{lado}"] = [(X, 62)]
        saida[f"Foot.{lado}"] = [(X, -22)]
    return mescla(saida, cauda(f, 16, 30))


def dano(t):
    k = math.sin(t * math.pi)
    return mescla(agachar(0.3 * k, 0.4, 1.0), {
        "Hips": [(X, -9 * k)], "Chest": [(Z, 10 * k)], "Neck": [(X, -16 * k)], "Head": [(X, 14 * k), (Z, 16 * k)],
        "Hips_loc": (0, 0.07 * k, -0.04 * k),
    }, cauda(0, 0, 35 * k))


def atordoado(t):
    f = t * math.tau
    s = math.sin(f)
    return mescla(agachar(0.25), {
        "Hips": [(Y, 5 * s)], "Neck": [(X, 26)], "Head": [(Z, 18 * s), (X, 6), (Y, 10 * math.sin(f + 1.2))],
        "UpperArm.L": [(Y, -9)], "UpperArm.R": [(Y, 9)], "Thigh.L": [(Y, -7)], "Thigh.R": [(Y, 7)],
        "Hips_loc": (0.03 * s, 0, -0.07),
    }, cauda(f, 4, -30))


def derrota(t):
    # Tomba de lado e fica.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return mescla({
        "Hips": [(Y, 84 * k)], "Hips_loc": (0, 0, -0.66 * k),
        "Spine": [(Z, -8 * k)], "Neck": [(X, 18 * k), (Z, -12 * k)], "Head": [(X, 10 * k)],
        "UpperArm.L": [(X, -22 * k)], "UpperArm.R": [(X, 14 * k)], "Forearm.L": [(X, 20 * k)], "Forearm.R": [(X, 12 * k)],
        "Thigh.L": [(X, 24 * k)], "Thigh.R": [(X, -12 * k)], "Shin.L": [(X, 14 * k)], "Shin.R": [(X, 22 * k)],
    }, cauda(0, 0, -20 * k))


ANIMACOES = [
    ("parado", 60, parado), ("andar", 30, andar), ("correr", 16, correr),
    ("atacar", 18, atacar), ("conjurar", 21, conjurar), ("investida", 12, investida),
    ("salto", 27, salto), ("esquiva", 9, esquiva), ("cantar", 36, cantar),
    ("dano", 12, dano), ("atordoado", 30, atordoado), ("derrota", 36, derrota),
]
cena.render.fps = FPS
for nome, quadros, funcao in ANIMACOES:
    criar_acao(nome, quadros, funcao)
for pb in pose.bones:
    pb.rotation_quaternion = Quaternion()
    pb.location = Vector()

# ---------------------------------------------------------------------------
# 6. Exportar
# ---------------------------------------------------------------------------
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(
    filepath=SAIDA,
    export_format="GLB",
    use_selection=True,
    export_skins=True,
    export_animations=True,
    export_animation_mode="NLA_TRACKS",
    export_vertex_color="ACTIVE",
    export_all_vertex_colors=False,
    export_yup=True,
)
print("exportado:", SAIDA)
