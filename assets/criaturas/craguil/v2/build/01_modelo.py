"""Craguil v2, passo 1: modela o anquilossauro de placas por código em volta do esqueleto ATUAL e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto quadrúpede + 18 clipes do craguil.glb do jogo, sem a malha antiga).
Reexecutável: apaga e refaz a malha "Craguil" da coleção LOW.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala medida no lado: pata da frente
(y ~ -0,60) até a de trás (y ~ 0,34) = ~350 px -> ~0,0027 m/px, chão em z = 0. Daí: focinho em y ~ -1,50, olho em
z ~ 1,0, dorso de pele em z ~ 0,9, barriga em z ~ 0,40, topo das placas em z ~ 1,17, espigão mais alto em z ~ 1,72,
clava da cauda em y ~ 1,45-1,65 e z ~ 0,8; de frente, beiral das placas a ~0,7 m do eixo.

Como é feito (biblioteca de facetas em geo.py, copiada do Braseonte v2 e estendida com o mosaico de Voronoi):
  * Corpo de pele (tronco, pescoço, cabeça de bico, pernas grossas, pés e cauda) = metaball de elipsoides
    "esculpidos" convertido em malha e decimado (colapso com triangulação) para o visual low-poly facetado.
    Pesos: osso mais próximo (distância ao segmento dividida pela grossura do osso) misturado com o pai e os filhos.
  * Carapaça: casco de seção elíptica sobre o dorso (pintado de magma por cima e escuro por baixo) coberto por um
    mosaico de placas grossas de Voronoi (células de uma grade irregular com semente fixa), separadas por frestas que
    deixam ver o magma: fileira da espinha = espigões inclinados para trás; segunda fileira = placas com bico; fileira
    de baixo = beiral que sai para fora. Pesos de casco e placas só pela posição ao longo da espinha (y), iguais para
    os dois: as placas acompanham o casco sem se separar.
  * Capacete da cabeça: mosaico de placas projetado na própria cabeça (vista azimutal a partir do alto), crista no
    meio, borda logo acima dos olhos. Chifres grandes curvos, chifre do focinho, espinhos das bochechas, olhos acesos,
    narinas e boca (Head).
  * Cauda com placas no dorso (pesos da cauda) e clava de pedra facetada com quatro espinhos (Tail5).
  * Garras creme: três por pata.
  * Rachaduras acesas (fitas) nos espigões e em algumas placas.
Cor: só cor de vértice (sem textura), por papel de face com variação por faceta (claros em cima, escuros embaixo).
Alfa = 1 - brilho (toon.gdshader). Laranja saturado e escuro de propósito: no jogo o brilho (x1,8) clareia muito.
"""
import math
import os
import random
import sys

import bpy  # noqa: I001
import bmesh
from mathutils import Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import geo  # noqa: E402
from geo import Peca, rigido  # noqa: E402

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
arm = bpy.data.objects["Esqueleto"]
OSSOS = [b.name for b in arm.data.bones]
B = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
PAI = {b.name: (b.parent.name if b.parent else None) for b in arm.data.bones}
FILHOS = {o: [b for b in OSSOS if PAI[b] == o] for o in OSSOS}
V = Vector

# --- Paleta (sRGB) ---------------------------------------------------------------------------------------------------
PELE_CLARA = (0.70, 0.56, 0.39)
PELE = (0.62, 0.48, 0.33)
PELE_ESCURA = (0.50, 0.38, 0.27)
PELE_FUNDO = (0.38, 0.28, 0.20)
PLACA_CLARA = (0.40, 0.38, 0.39)
PLACA = (0.31, 0.29, 0.30)
PLACA_ESCURA = (0.23, 0.21, 0.22)
PLACA_FUNDO = (0.13, 0.12, 0.13)
MAGMA = (0.92, 0.38, 0.02)        # saturado e escuro: no jogo o brilho clareia até o amarelo-laranja do conceito
MAGMA_CLARO = (0.98, 0.56, 0.06)
CHIFRE_CLARO = (0.74, 0.66, 0.50)
CHIFRE = (0.64, 0.56, 0.41)
CHIFRE_ESCURO = (0.50, 0.42, 0.30)
PRETO = (0.06, 0.04, 0.04)


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def _tom(v, tons):
    """Escolhe o tom pela nota v (escuro -> claro)."""
    for limite, tom in tons[:-1]:
        if v < limite:
            return tom
    return tons[-1][1]


def cor_do_papel(papel, n, c):
    """(rgb sRGB, brilho) da face pelo papel, pela normal n e pelo centro c (variação por faceta)."""
    h = _hash(c)
    if papel == "pele":
        # Claros em cima e de frente para a luz, escuros embaixo, na barriga e no pé das patas.
        v = 0.55 * n.z + 0.32 * (c.z - 0.55) + (h - 0.5) * 0.14
        if c.z < 0.22:
            v -= 0.18
        return _tom(v, ((-0.38, PELE_FUNDO), (-0.10, PELE_ESCURA), (0.20, PELE), (9, PELE_CLARA))), 0.0
    if papel == "rosto":
        v = 0.5 * n.z - 0.25 * n.y + (h - 0.5) * 0.14
        return _tom(v, ((-0.25, PELE_ESCURA), (0.12, PELE), (9, PELE_CLARA))), 0.0
    if papel == "placa":
        v = 0.55 * n.z + (h - 0.5) * 0.55
        return _tom(v, ((-0.22, PLACA_ESCURA), (0.18, PLACA), (9, PLACA_CLARA))), 0.0
    if papel == "placa_lado":
        return (PLACA_ESCURA if (n.z > 0.2 and h < 0.4) else PLACA_FUNDO), 0.0
    if papel == "placa_fundo":
        return PLACA_FUNDO, 0.0
    if papel == "casco":
        # Por cima, magma (aparece nas frestas entre as placas); por baixo do beiral, escuro.
        if n.z < -0.15 or n.y < -0.55:
            return PLACA_FUNDO, 0.0
        return (MAGMA_CLARO if h < 0.3 else MAGMA), 0.6
    if papel == "magma":
        return (MAGMA_CLARO if h < 0.35 else MAGMA), 0.6
    if papel == "olho":
        return MAGMA_CLARO, 1.0
    if papel == "chifre":
        v = 0.5 * n.z + (h - 0.5) * 0.5
        return _tom(v, ((-0.2, CHIFRE_ESCURO), (0.2, CHIFRE), (9, CHIFRE_CLARO))), 0.0
    if papel == "preto":
        return PRETO, 0.0
    raise ValueError(papel)


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


# --- Pesos do corpo: osso mais próximo (pela grossura) misturado com o pai e os filhos ----------------------------
RAIO_OSSO = {"Hips": 0.42, "Spine": 0.45, "Chest": 0.45, "Neck": 0.26, "Head": 0.26, "UpperArm": 0.19,
             "Forearm": 0.16, "Hand": 0.14, "Thigh": 0.21, "Shin": 0.16, "Foot": 0.14, "Toe": 0.12, "Tail": 0.15}
MARGEM = 0.5
TRONCO = ("Hips", "Spine", "Chest", "Neck")
CAUDA = ("Hips", "Tail1", "Tail2", "Tail3", "Tail4", "Tail5")


def _raio(o):
    base = o.split(".")[0]
    return RAIO_OSSO["Tail" if base.startswith("Tail") else base]


def dist_seg(q, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (q - a).dot(ab) / ab.length_squared))
    return (q - (a + ab * t)).length


def pesos_corpo(q, permitidos=None):
    dn = {o: dist_seg(q, *B[o]) / _raio(o) for o in (permitidos or OSSOS)}
    b0 = min(dn, key=dn.get)
    viz = [b0] + ([PAI[b0]] if PAI[b0] else []) + FILHOS[b0]
    w = {}
    for o in viz:
        if o in dn and dn[o] - dn[b0] < MARGEM:
            w[o] = (1 - (dn[o] - dn[b0]) / MARGEM) ** 2
    top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
    soma = sum(x for _o, x in top)
    return {o: x / soma for o, x in top}


def pesos_dorso(q):
    """Casco e placas: só pela posição ao longo da espinha (iguais para os dois, sem se separar)."""
    return pesos_corpo(V((0, q.y, 0.96)), TRONCO)


def pesos_cauda(q):
    return pesos_corpo(q, CAUDA)


def osso_dominante(w):
    return max(w.items(), key=lambda kv: kv[1])[0]


# --- Metaball -> malha decimada ---------------------------------------------------------------------------------------
def _k(rigidez):
    """Fração do raio de influência onde fica a superfície de um elemento sozinho (limiar 0,6)."""
    return math.sqrt(1 - (0.6 / rigidez) ** (1 / 3))


class Massa:
    """Lista de elementos de metaball em coordenadas do mundo, com tamanhos VISÍVEIS (semi-eixos)."""

    def __init__(self, rigidez=3.0):
        self.rig = rigidez
        self.el = []

    def elip(self, c, semi, eixo_x=None, neg=False, rig=None):
        rig = rig or self.rig
        rot = Quaternion()
        if eixo_x is not None:
            rot = V((1, 0, 0)).rotation_difference(V(eixo_x).normalized())
        self.el.append(("ELLIPSOID", V(c), 1 / _k(rig), tuple(semi), rot, neg, rig))

    def bola(self, c, r, neg=False, rig=None):
        self.elip(c, (r, r, r), None, neg, rig)

    def capsula(self, a, b, r, rig=None):
        rig = rig or self.rig
        a, b = V(a), V(b)
        rot = V((1, 0, 0)).rotation_difference((b - a).normalized())
        self.el.append(("CAPSULE", (a + b) / 2, r / _k(rig), ((b - a).length / 2, 1, 1), rot, False, rig))

    def malha(self, nome, resolucao, tris_alvo):
        mb = bpy.data.metaballs.new(nome)
        mb.resolution = resolucao
        mb.render_resolution = resolucao
        mb.threshold = 0.6
        ob = bpy.data.objects.new(nome, mb)
        cena.collection.objects.link(ob)
        for tipo, c, raio, size, rot, neg, rig in self.el:
            e = mb.elements.new(type=tipo)
            e.co = c
            e.radius = raio
            e.size_x, e.size_y, e.size_z = size
            e.rotation = rot
            e.stiffness = rig
            e.use_negative = neg
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        bpy.data.objects.remove(ob)
        bpy.data.metaballs.remove(mb)
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.triangulate(bm, faces=list(bm.faces))
        bm.to_mesh(me)
        bm.free()
        tmp = bpy.data.objects.new(nome + "_tmp", me)
        cena.collection.objects.link(tmp)
        mod = tmp.modifiers.new("Dec", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.use_collapse_triangulate = True
        mod.use_symmetry = True
        mod.symmetry_axis = "X"
        # O colapso às vezes deixa uma aresta com 4 faces no plano de simetria: tenta alvos vizinhos até sair limpo.
        for tentativa in range(12):
            mod.ratio = min(1.0, (tris_alvo + 30 * tentativa) / max(1, len(me.polygons)))
            dg = bpy.context.evaluated_depsgraph_get()
            me2 = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
            bt = bmesh.new()
            bt.from_mesh(me2)
            ruins = sum(1 for e in bt.edges if len(e.link_faces) != 2)
            bt.free()
            if ruins == 0:
                break
            bpy.data.meshes.remove(me2)
        bpy.data.objects.remove(tmp)
        bpy.data.meshes.remove(me)
        bm = bmesh.new()
        bm.from_mesh(me2)
        bmesh.ops.triangulate(bm, faces=list(bm.faces))
        vs = [v.co.copy() for v in bm.verts]
        fs = [[v.index for v in f.verts] for f in bm.faces]
        bm.free()
        bpy.data.meshes.remove(me2)
        # Arestas com mais de 2 faces (aleta de 2 triângulos colados que o colapso deixa): tira os pares repetidos.
        cont = {}
        for f in fs:
            k = tuple(sorted(f))
            cont[k] = cont.get(k, 0) + 1
        repetidas = {k for k, n in cont.items() if n > 1}
        if repetidas:
            print("faces repetidas tiradas:", len(repetidas))
            fs = [f for f in fs if tuple(sorted(f)) not in repetidas]
        return vs, fs


H0 = V((0, -0.95, 0.95))
ESC_CAB = 1.14
ERGUER_CAB = 0.05


def hc(x, y, z):
    return H0 + (V((x, y, z)) - H0) * ESC_CAB + V((0, 0, ERGUER_CAB))


def hs(*semi):
    return tuple(x * ESC_CAB for x in semi)


# =====================================================================================================================
# 1. Corpo de pele (metaball esculpido)
# =====================================================================================================================
M = Massa(3.0)
# Tronco: peito largo, barriga funda, anca, enchimento do dorso (fica sob a carapaça), peito na frente e pescoço.
M.elip((0, -0.42, 0.71), (0.39, 0.38, 0.30))
M.elip((0, 0.02, 0.69), (0.37, 0.40, 0.24))
M.elip((0, 0.44, 0.71), (0.35, 0.32, 0.26))
M.elip((0, -0.05, 0.86), (0.36, 0.62, 0.15))
M.elip((0, -0.74, 0.74), (0.30, 0.20, 0.24))
M.capsula((0, -0.74, 0.90), hc(0, -0.96, 0.94), 0.21)
for s in (1, -1):
    # Ombros e ancas musculosos (de frente o peito é mais largo que a carapaça é alta).
    M.elip((s * 0.32, -0.50, 0.64), (0.16, 0.22, 0.24))
    M.elip((s * 0.30, 0.42, 0.66), (0.16, 0.25, 0.25))
# Patas da frente: braço com cotovelo para trás, antebraço grosso, pé largo.
for s in (1, -1):
    x = s * 0.34
    M.capsula((x, -0.47, 0.62), (x, -0.38, 0.40), 0.165)
    M.elip((x, -0.33, 0.47), (0.12, 0.10, 0.12))
    M.capsula((x, -0.40, 0.40), (x, -0.48, 0.15), 0.150)
    M.elip((x, -0.55, 0.075), (0.155, 0.17, 0.075))
    M.elip((x, -0.47, 0.17), (0.14, 0.13, 0.08))
# Patas de trás: coxa grande, joelho para a frente, jarrete atrás, pé largo.
for s in (1, -1):
    x = s * 0.33
    M.elip((x, 0.38, 0.60), (0.17, 0.27, 0.26))
    M.capsula((x, 0.36, 0.56), (x, 0.25, 0.42), 0.165)
    M.capsula((x, 0.25, 0.42), (x, 0.47, 0.27), 0.14)
    M.capsula((x, 0.47, 0.27), (x, 0.43, 0.12), 0.13)
    M.elip((x, 0.36, 0.07), (0.15, 0.17, 0.07))
# Cabeça: tudo passa por hc()/hs() (escala ESC_CAB em volta de H0 e erguida ERGUER_CAB): cabeça grande do conceito.
# Cabeça de bico: crânio, focinho, ponta do bico, mandíbula funda, bochechas.
M.elip(hc(0, -1.08, 0.99), hs(0.24, 0.23, 0.23))
M.elip(hc(0, -1.31, 0.91), hs(0.17, 0.20, 0.14))
M.elip(hc(0, -1.46, 0.88), hs(0.11, 0.08, 0.10))
M.elip(hc(0, -1.22, 0.77), hs(0.18, 0.22, 0.09))
for s in (1, -1):
    M.elip(hc(s * 0.16, -1.08, 0.86), hs(0.10, 0.13, 0.12))
# Cauda: baixa e quase reta até a clava (centro abaixo dos ossos, que fazem um arco).
CAUDA_EIXO = [V((0, 0.66, 0.80)), V((0, 0.90, 0.85)), V((0, 1.10, 0.85)), V((0, 1.27, 0.83)), V((0, 1.40, 0.81)),
              V((0, 1.50, 0.80))]
CAUDA_RAIO = [0.20, 0.155, 0.125, 0.10, 0.085, 0.075]
for i in range(len(CAUDA_EIXO) - 1):
    M.capsula(CAUDA_EIXO[i], CAUDA_EIXO[i + 1], (CAUDA_RAIO[i] + CAUDA_RAIO[i + 1]) / 2 * 0.95)

v_corpo, f_corpo = M.malha("CorpoMeta", 0.024, 3000)
corpo = peca("Corpo", "pele", pesos_corpo)
corpo.v = list(v_corpo)
corpo.f = [list(f) for f in f_corpo]
bvh_corpo = BVHTree.FromPolygons([tuple(q) for q in corpo.v], corpo.f)


def _centro_normal(vs, f):
    a, b, c = (vs[i] for i in f[:3])
    return (a + b + c) / 3, (b - a).cross(c - a).normalized()


DOM = []
for f in corpo.f:
    c, n = _centro_normal(corpo.v, f)
    o = osso_dominante(pesos_corpo(c))
    DOM.append(o)
    if o == "Head":
        papel = "rosto"
    elif c.y > 0.78 and n.z > 0.55:
        papel = "placa_fundo"  # dorso da cauda, sob as placas
    else:
        papel = "pele"
    corpo.papeis.append(papel)

# =====================================================================================================================
# 2. Mosaico de Voronoi (placas com frestas) sobre uma superfície parametrizada S2(a, b)
# =====================================================================================================================


def _cortar(poli, n, c):
    """Mantém a parte do polígono 2D onde n·p <= c."""
    saida = []
    for i, a in enumerate(poli):
        b = poli[(i + 1) % len(poli)]
        da = n[0] * a[0] + n[1] * a[1] - c
        db = n[0] * b[0] + n[1] * b[1] - c
        if da <= 0:
            saida.append(a)
        if da * db < 0:
            t = da / (da - db)
            saida.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return saida


def celulas(sementes, dominio, fresta, alcance=0.8):
    """Células de Voronoi das sementes recortadas pelo domínio (polígono convexo), encolhidas `fresta` para o centro."""
    saida = []
    for i, s in enumerate(sementes):
        poli = list(dominio)
        for j, t in enumerate(sementes):
            if i == j or (t[0] - s[0]) ** 2 + (t[1] - s[1]) ** 2 > alcance ** 2:
                continue
            n = (t[0] - s[0], t[1] - s[1])
            m = ((s[0] + t[0]) / 2, (s[1] + t[1]) / 2)
            poli = _cortar(poli, n, n[0] * m[0] + n[1] * m[1])
            if len(poli) < 3:
                break
        if len(poli) < 3:
            saida.append(None)
            continue
        cx = sum(p[0] for p in poli) / len(poli)
        cy = sum(p[1] for p in poli) / len(poli)
        enc = []
        for p in poli:
            dx, dy = cx - p[0], cy - p[1]
            d = math.hypot(dx, dy)
            k = min(fresta / d, 0.45) if d > 1e-6 else 0
            q = (p[0] + dx * k, p[1] + dy * k)
            if not enc or math.hypot(q[0] - enc[-1][0], q[1] - enc[-1][1]) > 0.012:
                enc.append(q)
        if len(enc) > 3 and math.hypot(enc[0][0] - enc[-1][0], enc[0][1] - enc[-1][1]) < 0.012:
            enc.pop()
        saida.append((enc, (cx, cy)) if len(enc) >= 3 else None)
    return saida


def placa_pico(p, S, N, contorno, centro, alto, fundo, inset, apice, desl=(0.0, 0.0), desl3=None):
    """Placa grossa (sólido fechado) na superfície S(a, b): base do contorno enterrada `fundo`, anel de cima recuado
    `inset` e erguido `alto`, ápice no centro (+desl nos parâmetros) erguido `apice` (+desl3 em 3D)."""
    n = len(contorno)
    base, cima = [], []
    for uv in contorno:
        base.append(p.vert(S(*uv) - N(*uv) * fundo))
        uv2 = (uv[0] + (centro[0] - uv[0]) * inset, uv[1] + (centro[1] - uv[1]) * inset)
        cima.append(p.vert(S(*uv2) + N(*uv2) * alto))
    ca = (centro[0] + desl[0], centro[1] + desl[1])
    topo = S(*ca) + N(*ca) * apice
    if desl3 is not None:
        topo = topo + V(desl3)
    it = p.vert(topo)
    fc = p.vert(S(*centro) - N(*centro) * fundo)
    for k in range(n):
        k2 = (k + 1) % n
        p.face([base[k], base[k2], cima[k2], cima[k]], "placa_lado")
        p.face([cima[k], cima[k2], it], "placa")
        p.face([base[k2], base[k], fc], "placa_lado")
    return topo


# --- Casco do dorso: seção elíptica (A = meia-largura, Bz = meia-altura, Z0 = centro) que varia ao longo de y -----
CASCO = [(-0.84, 0.34, 0.30, 0.91), (-0.62, 0.52, 0.42, 0.78), (-0.25, 0.57, 0.45, 0.76), (0.20, 0.55, 0.42, 0.75),
         (0.55, 0.46, 0.34, 0.73), (0.86, 0.28, 0.22, 0.77)]
RREF = 0.5      # parâmetro b = ângulo x RREF (comprimento de arco aproximado, para as células saírem redondas)
V1 = 1.25       # o casco vai até este ângulo; além dele as placas do beiral saem para fora
VMAX = 1.50


def casco_param(u):
    u = max(CASCO[0][0], min(CASCO[-1][0], u))
    for i in range(len(CASCO) - 1):
        a, b = CASCO[i], CASCO[i + 1]
        if u <= b[0]:
            t = (u - a[0]) / (b[0] - a[0])
            t = t * t * (3 - 2 * t)
            return tuple(a[j] + (b[j] - a[j]) * t for j in (1, 2, 3))
    return CASCO[-1][1:]


def S_casco(u, w):
    A, Bz, Z0 = casco_param(u)
    v = w / RREF
    sg = 1 if v >= 0 else -1
    v = abs(v)
    if v <= V1:
        x, z = A * math.sin(v), Z0 + Bz * math.cos(v)
    else:
        x = A * math.sin(V1) + (v - V1) * A * 0.6
        z = Z0 + Bz * math.cos(V1) - (v - V1) * Bz * 0.55
    return V((sg * x, u, z))


def N_casco(u, w):
    e = 0.01
    du = S_casco(u + e, w) - S_casco(u - e, w)
    dw = S_casco(u, w + e) - S_casco(u, w - e)
    n = dw.cross(du)
    if n.length < 1e-9:
        return V((0, 0, 1))
    n.normalize()
    _A, _B, Z0 = casco_param(u)
    if n.dot(S_casco(u, w) - V((0, u, Z0 - 0.2))) < 0:
        n = -n
    return n


# Casco sólido: anéis com o arco de cima e dois pontos de fechamento por dentro do corpo.
casco = peca("Casco", "casco", pesos_dorso)
aneis, fases = [], []
for i in range(15):
    u = -0.82 + (0.86 + 0.82) * i / 14
    A, Bz, Z0 = casco_param(u)
    arco = [S_casco(u, RREF * (-V1 + 2 * V1 * k / 11)) for k in range(12)]
    fecho = [V((A * 0.5, u, Z0 - 0.06)), V((-A * 0.5, u, Z0 - 0.06))]
    aneis.append(arco + fecho)
    fases.append(0.0)
geo.loft(casco, aneis, fases, polo_ini=V((0, -0.87, CASCO[0][3])), polo_fim=V((0, 0.90, CASCO[-1][3])))

# Sementes: espinha (espigões), fileiras de cada lado com passo e defasagem próprios, sorteio leve (semente fixa).
rnd = random.Random(5)
ESPIGOES = [(-0.66, 0.30), (-0.34, 0.50), (-0.02, 0.46), (0.30, 0.32), (0.58, 0.18)]
FILEIRAS = [(0.24, 0.33, 0.5, "bico"), (0.46, 0.30, 0.0, "placa"), (0.655, 0.25, 0.5, "beiral")]
U0, U1 = -0.86, 0.84
sementes, tipos = [], []
for y, h in ESPIGOES:
    sementes.append((y, 0.0))
    tipos.append(("espigao", h))
for w, passo, fase, tipo in FILEIRAS:
    for s in (1, -1):
        y = U0 + passo * (0.5 + fase) - passo
        while y < U1 + passo * 0.4:
            if y > U0 - passo * 0.3:
                sementes.append((y + rnd.uniform(-0.03, 0.03), s * (w + rnd.uniform(-0.02, 0.02))))
                tipos.append((tipo, s))
            y += passo
DOMINIO = [(U0, -RREF * VMAX), (U1, -RREF * VMAX), (U1, RREF * VMAX), (U0, RREF * VMAX)]
CELS = celulas(sementes, DOMINIO, 0.024)


def _perfil_y(y, pico=-0.25, larg=0.75):
    return max(0.0, 1 - ((y - pico) / larg) ** 2)


ESPIGOES_PONTAS = []
PLACAS_RACHA = []
for (s, (tipo, extra)), cel in zip(zip(sementes, tipos), CELS):
    if cel is None:
        continue
    contorno, centro = cel
    pl = peca(f"Placa_{tipo}", "placa", pesos_dorso)
    if tipo == "espigao":
        # Espigão da espinha: pirâmide alta inclinada para trás (ponta para cima e para trás, como no conceito).
        ponta = placa_pico(pl, S_casco, N_casco, contorno, centro, 0.07, 0.04, 0.10, extra,
                           desl3=(0, 0.20 * extra + 0.02, 0))
        ESPIGOES_PONTAS.append((pl, centro, ponta))
    elif tipo == "bico":
        alt = 0.08 + 0.10 * _perfil_y(centro[0]) + rnd.uniform(0, 0.03)
        placa_pico(pl, S_casco, N_casco, contorno, centro, 0.065, 0.04, 0.16, alt, desl=(0.04, 0.03 * extra),
                   desl3=(0, 0.04, 0))
    elif tipo == "beiral":
        # Beiral: ponta para fora e um pouco para baixo (de frente, o "telhado" que sai dos lados).
        placa_pico(pl, S_casco, N_casco, contorno, centro, 0.06, 0.04, 0.16, 0.085, desl=(0.0, 0.05 * extra))
    else:
        placa_pico(pl, S_casco, N_casco, contorno, centro, 0.065, 0.04, 0.16, 0.10 + rnd.uniform(-0.01, 0.02),
                   desl=(0.02, 0.0))
        if rnd.random() < 0.25:
            PLACAS_RACHA.append(pl)

# =====================================================================================================================
# 3. Rachaduras acesas nos espigões e em parte das placas
# =====================================================================================================================
rr = random.Random(9)
for pl, centro, ponta in ESPIGOES_PONTAS:
    bvh = pl.bvh()
    base = S_casco(*centro)
    for s in (1, -1):
        q0 = base.lerp(ponta, 0.35) + V((s * 0.12, 0, 0))
        cam = geo.andar_superficie(bvh, q0, ponta - base, 4, (ponta - base).length * 0.13, 0.5, rr)
        if len(cam) >= 2:
            fis = peca("Racha", "magma", pesos_dorso)
            geo.fita(fis, cam, [0.018 if 0 < i < len(cam) - 1 else 0.008 for i in range(len(cam))],
                     espessura=0.012, saliencia=0.003)
for pl in PLACAS_RACHA:
    bvh = pl.bvh()
    c = sum(pl.v, V()) / len(pl.v)
    q, n, _i, _d = bvh.find_nearest(c + V((0, 0, 0.3)))
    if q is None:
        continue
    d = V((rr.uniform(-1, 1), rr.uniform(-1, 1), 0))
    cam = geo.andar_superficie(bvh, q - d.normalized() * 0.04, d, 3, 0.035, 0.6, rr)
    if len(cam) >= 2:
        fis = peca("Racha", "magma", pesos_dorso)
        geo.fita(fis, cam, [0.014 if 0 < i < len(cam) - 1 else 0.006 for i in range(len(cam))],
                 espessura=0.010, saliencia=0.003)

# =====================================================================================================================
# 4. Cabeça: capacete de placas, chifres, olhos, narinas e boca
# =====================================================================================================================
fs_cab = [f for f, o in zip(corpo.f, DOM) if o in ("Head", "Neck")]
bvh_cabeca = BVHTree.FromPolygons([tuple(q) for q in corpo.v], fs_cab)
CC = hc(0, -1.12, 0.97)   # centro do capacete (dentro do crânio)


def _dir_az(a, b):
    th = math.hypot(a, b)
    ph = math.atan2(a, b)
    return V((math.sin(th) * math.sin(ph), -math.sin(th) * math.cos(ph), math.cos(th)))


def S_cab(a, b):
    d = _dir_az(a, b)
    hit = bvh_corpo.ray_cast(CC, d, 0.5)
    return hit[0] if hit[0] is not None else CC + d * 0.3


def N_cab(a, b):
    d = _dir_az(a, b)
    hit = bvh_corpo.ray_cast(CC, d, 0.5)
    n = hit[1] if hit[0] is not None else d
    n = n.normalized()
    if n.dot(d) < 0:
        n = -n
    # Mistura com a direção radial: placas menos tortas nas quinas das facetas.
    return (n * 0.4 + d).normalized()


def _borda_capacete(ph):
    """Ângulo polar (theta) da borda do capacete em função do azimute (0 = frente, +-pi = nuca)."""
    pts = [(0.0, 1.50), (0.40, 1.40), (0.85, 1.33), (1.30, 1.34), (1.80, 1.38), (2.40, 1.25), (math.pi, 1.05)]
    ph = abs(ph)
    for (a0, t0), (a1, t1) in zip(pts, pts[1:]):
        if ph <= a1:
            k = (ph - a0) / (a1 - a0)
            return t0 + (t1 - t0) * k
    return pts[-1][1]


DOM_CAB = [(_borda_capacete(2 * math.pi * k / 20 - math.pi) * math.sin(2 * math.pi * k / 20 - math.pi),
            _borda_capacete(2 * math.pi * k / 20 - math.pi) * math.cos(2 * math.pi * k / 20 - math.pi))
           for k in range(20)]
DOM_CAB = DOM_CAB[::-1] if sum(DOM_CAB[i][0] * DOM_CAB[(i + 1) % 20][1] - DOM_CAB[(i + 1) % 20][0] * DOM_CAB[i][1]
                               for i in range(20)) < 0 else DOM_CAB
SEM_CAB = [(0.0, -0.20), (0.0, 0.45), (0.0, 1.00), (0.0, 1.42)]
for th, phs in ((0.85, (1.00, 2.10)), (1.22, (0.62, 1.30, 1.95))):
    for ph in phs:
        for s in (1, -1):
            SEM_CAB.append((th * math.sin(s * ph), th * math.cos(s * ph)))


CELS_CAB = celulas(SEM_CAB, DOM_CAB, 0.02, alcance=1.5)
capacete = []
for s, cel in zip(SEM_CAB, CELS_CAB):
    if cel is None:
        continue
    contorno, centro = cel
    # Domínio em estrela: aproxima cada ponto da borda (theta limitado pelo azimute).
    cont2 = []
    for a, b in contorno:
        th, ph = math.hypot(a, b), math.atan2(a, b)
        tm = _borda_capacete(ph) - 0.03
        if th > tm:
            a, b = tm * math.sin(ph), tm * math.cos(ph)
        cont2.append((a, b))
    pl = peca("Capacete", "placa", rigido("Head"))
    crista = abs(s[0]) < 1e-6 and s[1] > 0
    placa_pico(pl, S_cab, N_cab, cont2, centro, 0.06, 0.03, 0.25, 0.12 if crista else 0.075,
               desl=(0.0, -0.05) if crista else (0.0, 0.0))

for s, lado in ((1, "L"), (-1, "R")):
    # Chifres grandes: saem do alto da cabeça para a frente e para fora e sobem na ponta.
    chifre = peca(f"Chifre.{lado}", "chifre", rigido("Head"))
    geo.cone(chifre, hc(s * 0.19, -1.02, 1.14), hc(s * 0.29, -1.38, 1.27), 0.095, lados=7, ref=(0, 0, 1),
             curva=(s * 0.05, -0.07, 0.20), aneis=4)
    # Espinhos das bochechas, para os lados e para trás.
    bo = peca(f"Bochecha.{lado}", "chifre", rigido("Head"))
    geo.cone(bo, hc(s * 0.22, -1.12, 0.86), hc(s * 0.40, -1.02, 0.86), 0.06, lados=6, ref=(0, 0, 1), aneis=2)
    # Olho aceso, fundo sob a borda do capacete.
    am = geo.projetar_dir(bvh_cabeca, [(s * 0.17, hc(0, 0, 0.985).z)], (0, 1, 0))
    if am:
        q, n = am[0]
        olho = peca(f"Olho.{lado}", "olho", rigido("Head"))
        geo.losango(olho, q - n * 0.01, (n + V((s * 0.4, -0.3, 0))).normalized(), (s * -0.35, 0, 1), 0.075, 0.040,
                    0.022, 0.03)
    am = geo.projetar_dir(bvh_cabeca, [(s * 0.05, hc(0, 0, 0.90).z)], (0, 1, 0))
    if am:
        q, n = am[0]
        na = peca(f"Narina.{lado}", "preto", rigido("Head"))
        geo.losango(na, q, n, (0, 0, 1), 0.017, 0.011, 0.008, 0.02)
    # Boca: risco escuro do bico até o canto, subindo no fim (o "sorriso" do conceito).
    linha = [hc(0, -1.50, 0.84), hc(s * 0.07, -1.46, 0.82), hc(s * 0.14, -1.39, 0.80), hc(s * 0.19, -1.29, 0.80),
             hc(s * 0.21, -1.20, 0.83)]
    am = []
    for q in geo.densificar([tuple(x) for x in linha], 0.03):
        r = bvh_cabeca.find_nearest(V(q))
        if r[0] is not None:
            am.append((r[0], r[1]))
    boca = peca(f"Boca.{lado}", "preto", rigido("Head"))
    geo.fita(boca, am, [0.011] * len(am), espessura=0.010, saliencia=0.002)
# Chifre do focinho.
cf = peca("ChifreFocinho", "chifre", rigido("Head"))
hit = bvh_cabeca.ray_cast(hc(0, -1.40, 1.6), V((0, 0, -1)), 1.5)
b0 = (hit[0] if hit[0] is not None else V((0, -1.40, 1.0))) - V((0, 0, 0.03))
geo.cone(cf, b0, b0 + V((0, -0.10, 0.17)), 0.065, lados=6, ref=(1, 0, 0), curva=(0, 0.03, 0.02), aneis=3)
# Pele sob o capacete (aparece nas frestas entre as placas): escura.
for i, (f, o) in enumerate(zip(corpo.f, DOM)):
    if o not in ("Head", "Neck"):
        continue
    c, _n = _centro_normal(corpo.v, f)
    d = c - CC
    if d.length > 0.5 or d.length < 1e-6:
        continue
    d.normalize()
    th = math.acos(max(-1.0, min(1.0, d.z)))
    ph = math.atan2(d.x, -d.y)
    if th < _borda_capacete(ph) - 0.06:
        corpo.papeis[i] = "placa_fundo"

# =====================================================================================================================
# 5. Cauda: placas no dorso e clava facetada com quatro espinhos
# =====================================================================================================================
PLACAS_CAUDA = [(0.80, 0.16, 0.11), (0.96, 0.14, 0.095), (1.11, 0.12, 0.085), (1.25, 0.105, 0.075),
                (1.36, 0.09, 0.065)]


def _eixo_cauda(y):
    for a, b, ra, rb in zip(CAUDA_EIXO, CAUDA_EIXO[1:], CAUDA_RAIO, CAUDA_RAIO[1:]):
        if y <= b.y:
            t = max(0.0, (y - a.y) / (b.y - a.y))
            return a.lerp(b, t), ra + (rb - ra) * t, (b - a).normalized()
    return CAUDA_EIXO[-1], CAUDA_RAIO[-1], (CAUDA_EIXO[-1] - CAUDA_EIXO[-2]).normalized()


for y, larg, comp in PLACAS_CAUDA:
    c, r, t = _eixo_cauda(y)
    hit = bvh_corpo.ray_cast(c + V((0, 0, 0.5)), V((0, 0, -1)), 1.0)
    topo = hit[0] if hit[0] is not None else c + V((0, 0, r))
    n = V((0, -t.z, t.y)).normalized()  # para cima, perpendicular ao eixo da cauda
    pc = peca("PlacaCauda", "placa", pesos_cauda)
    geo.torno(pc, topo - n * 0.03, n, (1, 0, 0),
              [(0.0, -0.03), (larg, -0.03), (larg * 1.02, 0.015), (larg * 0.62, 0.05), (0.0, 0.075)], n=6,
              papeis=["placa_lado", "placa_lado", "placa", "placa"], fase=0.0, achatar=comp / larg)
    # Fileira de placas menores dos lados da cauda (as que descem pelos flancos no conceito).
    for s in (1, -1):
        if y > 1.2:
            continue
        hit = bvh_corpo.ray_cast(c + V((s * 0.6, 0, 0.05)), V((-s, 0, -0.2)).normalized(), 1.0)
        if hit[0] is None:
            continue
        q, nn = hit[0], hit[1]
        if nn.x * s < 0:
            nn = -nn
        pl = peca("PlacaCaudaLado", "placa", pesos_cauda)
        geo.torno(pl, q - nn * 0.02, nn, (0, 0, 1),
                  [(0.0, -0.02), (larg * 0.55, -0.02), (larg * 0.56, 0.01), (larg * 0.3, 0.035), (0.0, 0.045)],
                  n=5, papeis=["placa_lado", "placa_lado", "placa", "placa"], fase=0.0, achatar=1.3)

PONTA = CAUDA_EIXO[-1]
clava = peca("Clava", "placa", rigido("Tail5"))
geo.prisma(clava, PONTA + V((0, -0.12, 0.0)), PONTA + V((0, 0.20, -0.01)),
           [(0.12, 0.10), (0.32, 0.16), (0.58, 0.17), (0.84, 0.12)], lados=8, ref=(1, 0, 0), achatar=0.82)
CC_CLAVA = PONTA + V((0, 0.05, 0.0))
for d in (V((1, 0, 0)), V((-1, 0, 0)), V((0, 0, 1)), V((0, 0, -1)), V((0, 1, 0))):
    esp = peca("EspinhoClava", "chifre", rigido("Tail5"))
    raio = 0.16 if d.z == 0 else 0.13
    if d.y > 0:
        raio = 0.15
    b0 = CC_CLAVA + d * (raio - 0.03) + (V((0, 0.05, 0)) if d.y > 0 else V())
    geo.cone(esp, b0, b0 + d * 0.11, 0.04, lados=5, ref=(0, 1, 0) if d.y == 0 else (1, 0, 0), aneis=2)

# =====================================================================================================================
# 6. Garras creme: três por pata, na frente do pé
# =====================================================================================================================
for s, lado in ((1, "L"), (-1, "R")):
    for i, dx in enumerate((-0.085, 0.0, 0.085)):
        gd = peca(f"GarraD.{lado}", "chifre", rigido(f"Hand.{lado}"))
        b0 = V((s * 0.34 + dx, -0.66 - (0.01 if dx == 0 else 0.0), 0.06))
        geo.cone(gd, b0, b0 + V((dx * 0.15, -0.09, -0.045)), 0.042, lados=5, ref=(0, 0, 1), achatar=0.75, aneis=2)
        gt = peca(f"GarraT.{lado}", "chifre", rigido(f"Toe.{lado}"))
        b1 = V((s * 0.33 + dx, 0.235 - (0.01 if dx == 0 else 0.0), 0.06))
        geo.cone(gt, b1, b1 + V((dx * 0.15, -0.085, -0.045)), 0.04, lados=5, ref=(0, 0, 1), achatar=0.75, aneis=2)

# =====================================================================================================================
# Junta tudo numa malha, acerta as normais, pinta e liga ao esqueleto
# =====================================================================================================================
LOW = bpy.data.collections["LOW"]
for ob in list(LOW.objects):
    bpy.data.objects.remove(ob)
for me in list(bpy.data.meshes):
    if me.users == 0:
        bpy.data.meshes.remove(me)

verts, faces, papeis, pesos, nome_peca = [], [], [], [], []
for p in PECAS:
    base = len(verts)
    verts += [tuple(q) for q in p.v]
    faces += [[base + i for i in f] for f in p.f]
    papeis += p.papeis
    pesos += [p.pesos(q) for q in p.v]
    nome_peca += [p.nome] * len(p.f)
for p in PECAS:
    if p.nome == "Corpo":
        continue
    bmx = bmesh.new()
    for q in p.v:
        bmx.verts.new(q)
    bmx.verts.ensure_lookup_table()
    for f in p.f:
        try:
            bmx.faces.new([bmx.verts[i] for i in f])
        except ValueError:
            print("face repetida em", p.nome)
    bmesh.ops.recalc_face_normals(bmx, faces=list(bmx.faces))
    if abs(bmx.calc_volume(signed=True)) < 1e-6:
        print("peça sem volume:", p.nome, len(p.v))
    bmx.free()
me = bpy.data.meshes.new("Craguil")
me.from_pydata(verts, [], faces)
me.update()
assert len(me.polygons) == len(faces)

bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
bm.to_mesh(me)
bm.free()
me.update()

cor = me.color_attributes.new("Cor", "FLOAT_COLOR", "CORNER")
for poli in me.polygons:
    rgb, brilho = cor_do_papel(papeis[poli.index], poli.normal, poli.center)
    c = linear(rgb, brilho)
    for li in poli.loop_indices:
        cor.data[li].color = c
me.color_attributes.active_color = cor
me.color_attributes.render_color_index = me.color_attributes.find("Cor")
for poli in me.polygons:
    poli.use_smooth = False
papel_at = me.attributes.new("papel", "INT", "FACE")
NOMES_PAPEIS = sorted(set(papeis))
papel_at.data.foreach_set("value", [NOMES_PAPEIS.index(x) for x in papeis])

mat = bpy.data.materials.get("Craguil") or bpy.data.materials.new("Craguil")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

ob = bpy.data.objects.new("Craguil", me)
LOW.objects.link(ob)
ob["pecas"] = ",".join(sorted({p.nome for p in PECAS}))
grupos = {o: ob.vertex_groups.new(name=o) for o in OSSOS}
for vi, w in enumerate(pesos):
    soma = sum(w.values())
    for o, x in w.items():
        grupos[o].add([vi], x / soma, "REPLACE")
ob.parent = arm
mod = ob.modifiers.new("Armature", "ARMATURE")
mod.object = arm

tris = sum(len(p.vertices) - 2 for p in me.polygons)
por_peca = {}
for nome, poli in zip(nome_peca, me.polygons):
    k = nome.split(".")[0].rstrip("0123456789")
    por_peca[k] = por_peca.get(k, 0) + len(poli.vertices) - 2
print("tris por peça:", sorted(por_peca.items(), key=lambda kv: -kv[1]))
print(f"peças: {len(PECAS)}  vértices: {len(me.vertices)}  faces: {len(me.polygons)}  triângulos: {tris}")
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
