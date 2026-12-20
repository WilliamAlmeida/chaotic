"""Cinzalar v2, passo 1: modela a serpe alada de brasa por código em volta do esqueleto (cauda já ajustada pelo 00b) e
liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto "serpente" + 18 clipes do cinzalar.glb do jogo, sem a malha antiga) e de
00b_esqueleto.py (descanso novo da cauda). Reexecutável: apaga e refaz a malha "Cinzalar" da coleção LOW.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala medida na frente: dos olhos ao
ombro ~120 px = 0,4 m do esqueleto -> ~0,0033 m/px; a envergadura da asa de cima (~880 px) dá ~2,9 m, igual à do
modelo atual. Abaixo da bacia o conceito é mais comprido do que cabe até o chão: a cauda pendente e as asas de baixo
ficam um pouco achatadas na vertical.

Como é feito:
  * Corpo = tubo único (pescoço, peito, ventre e cauda) varrido ao longo de uma curva que passa pelos ossos, com seção
    elíptica e anéis aos pares: cada placa tem uma "costura" estreita na frente. No ventre as placas são as escamas
    claras em V (chevron) do conceito; no dorso a costura é de lava acesa entre escamas escuras. Pesos: osso mais perto
    da cadeia Hips/Spine/Chest/Neck/Head/Tail1..9 (pela grossura), misturado com o pai e os filhos.
  * Cabeça = metaball de elipsoides (crânio, sobrancelhas, focinho, bochechas, mandíbula aberta) convertido em malha e
    decimado (facetado); chifres anelados, dentes, olhos acesos, narinas, bigodes de brasa e babados de chama (Head).
  * Quatro asas de penas: cada pena é uma lâmina com nervura (seção em losango) que sai da borda de ataque e vai até a
    ponta medida no conceito, em três camadas (rêmiges, coberteiras e penas pequenas do braço) e coberteiras por baixo.
    As de cima seguem UpperArm/Forearm/Hand; as de baixo (o esqueleto não tem osso para elas) vão presas à bacia e
    acompanham um quarto do bater da asa de cima (pesos misturados com UpperArm).
  * Chamas: crina de labaredas da testa até o meio das costas, babados nas bochechas e o leque de fogo da ponta da
    cauda (Tail9), cada labareda com miolo claro.
  * Rachaduras de lava andando sobre os flancos (fitas sorteadas com semente fixa).
Cor: só cor de vértice (sem textura), por papel de face, claros em cima e escuros embaixo. Alfa = 1 - brilho
(toon.gdshader). Laranjas saturados e um pouco escuros de propósito: no jogo o brilho (x1,8) clareia muito.
"""
import math
import os
import random
import sys

import bpy  # noqa: I001
import bmesh
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import geo  # noqa: E402
from geo import Peca, rigido, congelar, mistura_pesos  # noqa: E402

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
DORSO_CLARO = (0.29, 0.22, 0.20)
DORSO = (0.21, 0.16, 0.15)
DORSO_ESCURO = (0.14, 0.10, 0.10)
DORSO_FUNDO = (0.09, 0.07, 0.07)
VENTRE_CLARO = (0.95, 0.72, 0.32)
VENTRE = (0.92, 0.62, 0.22)
VENTRE_LADO = (0.80, 0.40, 0.10)
VENTRE_COSTURA = (0.62, 0.22, 0.05)
LAVA = (0.95, 0.30, 0.03)
LAVA_CLARA = (1.00, 0.50, 0.06)
LAVA_ESCURA = (0.78, 0.20, 0.03)
DORSO_COSTURA = (0.34, 0.11, 0.06)
CABECA_CLARA = (0.27, 0.21, 0.19)
CABECA = (0.19, 0.15, 0.14)
CABECA_ESCURA = (0.12, 0.09, 0.09)
CHIFRE_CLARO = (0.46, 0.32, 0.22)
CHIFRE = (0.33, 0.22, 0.15)
CHIFRE_ESCURO = (0.20, 0.13, 0.09)
DENTE = (0.86, 0.80, 0.68)
PRETO = (0.05, 0.03, 0.03)
BOCA = (0.30, 0.05, 0.03)
CHAMA = (0.97, 0.33, 0.03)
CHAMA_MEIO = (1.00, 0.48, 0.06)
CHAMA_CLARA = (1.00, 0.68, 0.16)
OLHO = (1.00, 0.62, 0.10)
BRACO_CLARO = (0.28, 0.19, 0.16)
BRACO = (0.19, 0.13, 0.11)
GARRA = (0.12, 0.09, 0.08)
# Penas: degradê da base (escura, vermelha) à ponta (laranja claro), por camada. Frente e verso.
PENA = [(0.32, 0.07, 0.03), (0.48, 0.11, 0.03), (0.68, 0.19, 0.03), (0.84, 0.30, 0.04), (0.95, 0.44, 0.08)]
COBERTA = [(0.30, 0.07, 0.03), (0.40, 0.09, 0.03), (0.54, 0.13, 0.03), (0.68, 0.19, 0.03), (0.78, 0.25, 0.04)]
MIUDA = [(0.24, 0.08, 0.05), (0.32, 0.10, 0.05), (0.42, 0.12, 0.04), (0.52, 0.14, 0.04), (0.62, 0.18, 0.04)]
VERSO = [(0.26, 0.09, 0.06), (0.36, 0.11, 0.06), (0.50, 0.15, 0.05), (0.66, 0.22, 0.05), (0.80, 0.32, 0.06)]


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def _tom(v, tons):
    for limite, tom in tons[:-1]:
        if v < limite:
            return tom
    return tons[-1][1]


def _escurecer(rgb, k):
    return tuple(x * k for x in rgb)


def cor_do_papel(papel, n, c):
    """(rgb sRGB, brilho) da face pelo papel, pela normal n e pelo centro c (variação por faceta)."""
    h = _hash(c)
    if papel.startswith(("pena:", "coberta:", "miuda:", "verso:")):
        # "camada:nivel:lado" (nivel 0 = base .. 4 = ponta; lado f = frente, t = trás).
        camada, nivel, lado = papel.split(":")
        nivel = int(nivel)
        tabela = {"pena": PENA, "coberta": COBERTA, "miuda": MIUDA, "verso": VERSO}[camada]
        rgb = tabela[nivel]
        if lado == "t":
            rgb = tuple(a * 0.62 + b * 0.38 for a, b in zip(VERSO[nivel], rgb)) if camada != "verso" else rgb
        if h < 0.25:
            rgb = _escurecer(rgb, 0.9)
        brilho = (0.0, 0.0, 0.0, 0.0, 0.1)[nivel] if (camada == "pena" and lado == "f") else 0.0
        return rgb, brilho
    if papel == "dorso":
        v = 0.45 * n.z + (h - 0.5) * 0.55
        return _tom(v, ((-0.28, DORSO_ESCURO), (0.12, DORSO), (9, DORSO_CLARO))), 0.0
    if papel == "dorso_fundo":
        return DORSO_FUNDO, 0.0
    if papel == "escama":
        v = 0.5 * n.z + (h - 0.5) * 0.5
        return _tom(v, ((-0.3, DORSO_ESCURO), (0.15, DORSO), (9, DORSO_CLARO))), 0.0
    if papel == "lava":
        return (LAVA_CLARA if h < 0.3 else LAVA), 0.6
    if papel == "lava_dorso":
        return LAVA_ESCURA, 0.3
    if papel == "dorso_costura":
        return DORSO_COSTURA, 0.0
    if papel == "ventre":
        v = 0.4 * n.z + (h - 0.5) * 0.3
        return _tom(v, ((-0.2, VENTRE), (9, VENTRE_CLARO))), 0.12
    if papel == "ventre_lado":
        return VENTRE_LADO, 0.05
    if papel == "ventre_costura":
        return VENTRE_COSTURA, 0.15
    if papel == "cabeca":
        v = 0.6 * n.z + (h - 0.5) * 0.4
        return _tom(v, ((-0.25, CABECA_ESCURA), (0.25, CABECA), (9, CABECA_CLARA))), 0.0
    if papel == "chifre":
        return (CHIFRE_CLARO if n.z > 0.3 and h < 0.5 else CHIFRE), 0.0
    if papel == "chifre_anel":
        return CHIFRE_ESCURO, 0.0
    if papel == "dente":
        return DENTE, 0.0
    if papel == "preto":
        return PRETO, 0.0
    if papel == "boca":
        return BOCA, 0.2
    if papel == "olho":
        return OLHO, 1.0
    if papel == "chama":
        return CHAMA, 0.5
    if papel == "chama_meio":
        return CHAMA_MEIO, 0.6
    if papel == "chama_clara":
        return CHAMA_CLARA, 0.75
    if papel == "bigode":
        return (CHAMA_MEIO if h < 0.5 else CHAMA), 0.8
    if papel == "braco":
        v = 0.5 * n.z + (h - 0.5) * 0.5
        return _tom(v, ((-0.1, BRACO), (9, BRACO_CLARO))), 0.0
    if papel == "garra":
        return GARRA, 0.0
    raise ValueError(papel)


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


# --- Pesos: osso mais próximo (pela grossura) misturado com o pai e os filhos ----------------------------------------
RAIO_OSSO = {"Hips": 0.15, "Spine": 0.17, "Chest": 0.19, "Neck": 0.13, "Head": 0.15, "UpperArm": 0.10,
             "Forearm": 0.08, "Hand": 0.07, "Tail1": 0.12, "Tail2": 0.11, "Tail3": 0.10, "Tail4": 0.095,
             "Tail5": 0.088, "Tail6": 0.08, "Tail7": 0.07, "Tail8": 0.06, "Tail9": 0.05}
MARGEM = 0.5
CADEIA = ("Hips", "Spine", "Chest", "Neck", "Head") + tuple(f"Tail{i}" for i in range(1, 10))


def dist_seg(q, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (q - a).dot(ab) / ab.length_squared))
    return (q - (a + ab * t)).length


def pesos_corpo(q, permitidos=CADEIA):
    dn = {o: dist_seg(q, *B[o]) / RAIO_OSSO[o.split(".")[0]] for o in permitidos}
    b0 = min(dn, key=dn.get)
    viz = [b0] + ([PAI[b0]] if PAI[b0] else []) + FILHOS[b0]
    w = {}
    for o in viz:
        if o in dn and dn[o] - dn[b0] < MARGEM:
            w[o] = (1 - (dn[o] - dn[b0]) / MARGEM) ** 2
    top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
    soma = sum(x for _o, x in top)
    return {o: x / soma for o, x in top}


def pesos_braco(lado):
    ossos = ("Chest", f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}")
    return lambda q: pesos_corpo(q, ossos)


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


# --- Metaball -> malha decimada (do Braseonte v2, com rotação livre) --------------------------------------------------
def _k(rigidez):
    return math.sqrt(1 - (0.6 / rigidez) ** (1 / 3))


class Massa:
    def __init__(self, rigidez=3.0):
        self.rig = rigidez
        self.el = []

    def elip(self, c, semi, rot=None, neg=False, rig=None):
        rig = rig or self.rig
        if rot is None:
            rot = Quaternion()
        elif not isinstance(rot, Quaternion):
            rot = V((1, 0, 0)).rotation_difference(V(rot).normalized())
        self.el.append(("ELLIPSOID", V(c), 1 / _k(rig), tuple(semi), rot, neg, rig))

    def malha(self, nome, resolucao, tris_alvo, simetria=True):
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
        tmp = bpy.data.objects.new(nome + "_tmp", me)
        cena.collection.objects.link(tmp)
        mod = tmp.modifiers.new("Dec", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = min(1.0, tris_alvo / max(1, 2 * len(me.polygons)))
        mod.use_collapse_triangulate = True
        mod.use_symmetry = simetria
        mod.symmetry_axis = "X"
        dg = bpy.context.evaluated_depsgraph_get()
        me2 = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
        bpy.data.objects.remove(tmp)
        bpy.data.meshes.remove(me)
        bm = bmesh.new()
        bm.from_mesh(me2)
        bmesh.ops.triangulate(bm, faces=list(bm.faces))
        vs = [v.co.copy() for v in bm.verts]
        fs = [[v.index for v in f.verts] for f in bm.faces]
        bm.free()
        bpy.data.meshes.remove(me2)
        return vs, fs


def rot_base(x, y):
    """Quaternion que leva os eixos X, Y do elemento para x, y (ortogonalizados)."""
    x = V(x).normalized()
    y = (V(y) - x * V(y).dot(x)).normalized()
    z = x.cross(y)
    return Matrix((x, y, z)).transposed().to_quaternion()


# --- Lâmina (pena, labareda): seção em losango com nervura, contorno por estações -------------------------------------
PERFIL_PENA = ((0.0, 0.32), (0.22, 0.88), (0.55, 1.0), (0.82, 0.62))
PERFIL_CHAMA = ((0.0, 0.45), (0.18, 0.95), (0.42, 1.0), (0.66, 0.66), (0.85, 0.30))


def lamina(p, base, ponta, normal, largura, espessura, papel_fn, perfil=PERFIL_PENA, curva=None, dobra=0.0):
    """Lâmina fechada de base a ponta: contorno pelas estações [(t, fração da largura)], nervura de `espessura` nos dois
    lados (normal), `curva` (vetor) entorta a linha do meio (t^2) e `dobra` arqueia a lâmina pela normal (sin pi t).
    papel_fn(nivel, lado): nivel 0..len(perfil) (base -> ponta), lado "f" (lado da normal) ou "t"."""
    base, ponta = V(base), V(ponta)
    eixo = ponta - base
    L = eixo.length
    d = eixo / L
    n = V(normal) - d * V(normal).dot(d)
    n.normalize()
    lat = d.cross(n)
    curva = V(curva) if curva is not None else V()

    def centro(t):
        return base + eixo * t + curva * (t * t) + n * (dobra * L * math.sin(math.pi * t))

    aneis = []
    for t, k in perfil:
        c = centro(t)
        w = largura * k * 0.5
        h = espessura * (0.4 + 0.6 * k) * 0.5
        aneis.append([p.vert(c + lat * w), p.vert(c + n * h), p.vert(c - lat * w), p.vert(c - n * h)])
    lados = ("f", "f", "t", "t")  # faces 0-1 e 1-2 ficam do lado +n
    m = len(aneis)
    nb = p.vert(base - d * 0.01)
    for k in range(4):
        p.face([aneis[0][(k + 1) % 4], aneis[0][k], nb], papel_fn(0, lados[k]))
    for i in range(m - 1):
        a, b = aneis[i], aneis[i + 1]
        nivel = min(4, round((i + 1) * 4 / m))
        for k in range(4):
            k2 = (k + 1) % 4
            p.face([a[k], a[k2], b[k2]], papel_fn(nivel, lados[k]))
            p.face([a[k], b[k2], b[k]], papel_fn(nivel, lados[k]))
    np_ = p.vert(centro(1.0))
    for k in range(4):
        p.face([aneis[-1][k], aneis[-1][(k + 1) % 4], np_], papel_fn(4, lados[k]))


def papel_camada(camada):
    return lambda nivel, lado: f"{camada}:{nivel}:{lado}"


def papel_chama(nivel, _lado):
    return "chama" if nivel < 3 else "chama_meio"


def papel_miolo(nivel, _lado):
    return "chama_clara"


def labareda(p_fora, p_miolo, base, ponta, normal, largura, curva=None, miolo=True, espessura=0.03):
    lamina(p_fora, base, ponta, normal, largura, espessura, papel_chama, PERFIL_CHAMA, curva)
    if miolo:
        base, ponta = V(base), V(ponta)
        cv = V(curva) * 0.5 if curva is not None else None
        lamina(p_miolo, base + (ponta - base) * 0.05, base.lerp(ponta, 0.62) + (cv * 0.4 if cv is not None else V()), normal,
               largura * 0.5, espessura * 1.9, papel_miolo, PERFIL_CHAMA, cv)


# =====================================================================================================================
# 1. Corpo: tubo varrido ao longo da curva da cadeia (pescoço -> ponta da cauda), placas com costura
# =====================================================================================================================
T = [B[f"Tail{i}"][0] for i in range(1, 10)] + [B["Tail9"][1]]
RT = [0.125, 0.115, 0.105, 0.098, 0.092, 0.085, 0.077, 0.067, 0.056, 0.040]
# (ponto, raio lateral, raio de profundidade)
CTRL = [((0, -0.53, 1.635), 0.095, 0.095), ((0, -0.47, 1.55), 0.105, 0.105), ((0, -0.40, 1.455), 0.12, 0.115),
        ((0, -0.335, 1.36), 0.145, 0.135), ((0, -0.31, 1.255), 0.185, 0.16), ((0, -0.285, 1.145), 0.20, 0.17),
        ((0, -0.225, 1.035), 0.188, 0.165), ((0, -0.145, 0.935), 0.168, 0.155), ((0, -0.05, 0.845), 0.15, 0.145),
        ((0, 0.045, 0.76), 0.136, 0.135)]
CTRL += [(tuple(T[i]), RT[i], RT[i]) for i in range(10)]


def catmull(pts, n_por):
    saida = []
    P = [V(p) for p in pts]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(n_por):
            t = k / n_por
            saida.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                                + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    saida.append(P[-2])
    return saida


N_POR = 24
DENSO = catmull([c[0] for c in CTRL], N_POR)
RLAT = []
RDEP = []
for i in range(len(CTRL) - 1):
    for k in range(N_POR):
        t = k / N_POR
        t2 = t * t * (3 - 2 * t)
        RLAT.append(CTRL[i][1] + (CTRL[i + 1][1] - CTRL[i][1]) * t2)
        RDEP.append(CTRL[i][2] + (CTRL[i + 1][2] - CTRL[i][2]) * t2)
RLAT.append(CTRL[-1][1])
RDEP.append(CTRL[-1][2])
# Comprimento acumulado, tangentes e referencial por transporte paralelo (ventre = -Y no pescoço).
S = [0.0]
for i in range(1, len(DENSO)):
    S.append(S[-1] + (DENSO[i] - DENSO[i - 1]).length)
TAN = []
for i in range(len(DENSO)):
    a, b = DENSO[max(0, i - 1)], DENSO[min(len(DENSO) - 1, i + 1)]
    TAN.append((b - a).normalized())
VEN = []
v = V((0, -1, 0))
for t in TAN:
    v = (v - t * v.dot(t)).normalized()
    VEN.append(v.copy())
S_TOTAL = S[-1]


def amostra(s):
    """(ponto, tangente, ventre, lateral, raio_lat, raio_dep) na distância s da curva."""
    s = max(0.0, min(S_TOTAL, s))
    lo, hi = 0, len(S) - 1
    while hi - lo > 1:
        m = (lo + hi) // 2
        if S[m] <= s:
            lo = m
        else:
            hi = m
    t = (s - S[lo]) / max(1e-9, S[hi] - S[lo])
    p = DENSO[lo].lerp(DENSO[hi], t)
    tg = TAN[lo].lerp(TAN[hi], t).normalized()
    ve = VEN[lo].lerp(VEN[hi], t)
    ve = (ve - tg * ve.dot(tg)).normalized()
    la = tg.cross(ve).normalized()
    return p, tg, ve, la, RLAT[lo] + (RLAT[hi] - RLAT[lo]) * t, RDEP[lo] + (RDEP[hi] - RDEP[lo]) * t


N_LADOS = 12
corpo = peca("Corpo", "escama", pesos_corpo)
estacoes = []  # (s, tipo) tipo "a" = começo da costura, "b" = começo da placa
s = 0.0
while s < S_TOTAL - 0.02:
    r = amostra(s)[4]
    P_ = max(0.034, 0.56 * r)
    estacoes.append((s, "a"))
    estacoes.append((s + 0.2 * P_, "b"))
    s += P_


def anel_corpo(s, tipo):
    r_lat = amostra(s)[4]
    A = 1.0 * max(0.034, 0.56 * r_lat)
    ids = []
    for k in range(N_LADOS):
        phi = 2 * math.pi * k / N_LADOS
        cphi, sphi = math.cos(phi), math.sin(phi)
        # Chevron em V: o meio da placa (ventre e dorso) desce rumo à cauda, linear no ângulo até o flanco.
        ang = math.acos(min(1.0, abs(cphi)))
        s2 = s + A * max(0.0, 1 - ang / (math.pi * 0.42)) if s > 0.05 else s
        p, tg, ve, la, rl, rd = amostra(s2)
        fator = 0.9 if cphi > 0 else 1.0  # ventre um pouco achatado
        ids.append(corpo.vert(p + ve * (cphi * rd * fator) + la * (sphi * rl)))
    return ids


aneis_corpo = [anel_corpo(s, t) for s, t in estacoes]
FACE_PHI = []
for j in range(len(aneis_corpo) - 1):
    a, b = aneis_corpo[j], aneis_corpo[j + 1]
    costura = estacoes[j][1] == "a"
    for k in range(N_LADOS):
        k2 = (k + 1) % N_LADOS
        phi = 2 * math.pi * (k + 0.5) / N_LADOS
        c = math.cos(phi)
        if c > 0.55:
            papel = "ventre_costura" if costura else "ventre"
        elif c > 0.2:
            papel = "ventre_costura" if costura else "ventre_lado"
        elif c < -0.5:
            papel = "dorso_costura" if costura else "dorso"
        else:
            papel = "dorso_fundo" if costura else "escama"
        corpo.face([a[k], a[k2], b[k2]], papel)
        corpo.face([a[k], b[k2], b[k]], papel)
p0, tg0 = amostra(0.0)[:2]
pf, tgf = amostra(S_TOTAL)[:2]
c_ini = corpo.vert(p0 - tg0 * 0.03)
c_fim = corpo.vert(pf + tgf * 0.03)
for k in range(N_LADOS):
    k2 = (k + 1) % N_LADOS
    corpo.face([aneis_corpo[0][k2], aneis_corpo[0][k], c_ini], "escama")
    corpo.face([aneis_corpo[-1][k], aneis_corpo[-1][k2], c_fim], "escama")
bvh_corpo = corpo.bvh()

# =====================================================================================================================
# 2. Cabeça (metaball esculpido): crânio, sobrancelhas, focinho, bochechas, mandíbula aberta
# =====================================================================================================================
FR = V((0, -0.97, -0.12)).normalized()  # frente da cabeça (um pouco para baixo)
CI = V((0, 0.12, 1.0))
MH = Massa(3.0)


def el(c, semi, frente=FR, cima=CI, neg=False, rig=None):
    MH.elip(c, semi, rot_base(V(frente).cross(V(cima)).normalized() * -1, frente), neg=neg, rig=rig)


# Eixos do elemento: X = lateral, Y = frente, Z = cima (semi = (lat, frente, cima)).
el((0, -0.555, 1.685), (0.118, 0.135, 0.098))                     # crânio
el((0, -0.48, 1.65), (0.10, 0.08, 0.08))                          # nuca
for s_ in (1, -1):
    el((s_ * 0.072, -0.665, 1.735), (0.058, 0.085, 0.032), frente=(s_ * -0.35, -0.94, 0.25), rig=4.0)  # sobrancelha
    el((s_ * 0.098, -0.585, 1.625), (0.06, 0.10, 0.068))          # bochecha
    el((s_ * 0.085, -0.50, 1.59), (0.06, 0.07, 0.06))             # canto da mandíbula
el((0, -0.745, 1.655), (0.084, 0.15, 0.062))                      # focinho
el((0, -0.86, 1.632), (0.064, 0.065, 0.052), rig=3.5)             # ponta do focinho
el((0, -0.80, 1.69), (0.05, 0.07, 0.03), rig=4.0)                 # dorso do focinho
el((0, -0.695, 1.545), (0.075, 0.16, 0.036), frente=(0, -0.92, -0.38))   # mandíbula (aberta, desce na frente)
el((0, -0.80, 1.515), (0.055, 0.06, 0.03), rig=4.0)               # queixo
el((0, -0.79, 1.585), (0.062, 0.115, 0.026), neg=True, rig=4.0)   # vão da boca
for s_ in (1, -1):
    el((s_ * 0.075, -0.705, 1.69), (0.032, 0.032, 0.026), neg=True, rig=4.0)  # órbita
v_cab, f_cab = MH.malha("CabecaMeta", 0.012, 1150)
cabeca = peca("Cabeca", "cabeca", rigido("Head"))
cabeca.v = list(v_cab)
cabeca.f = [list(f) for f in f_cab]
cabeca.papeis = ["cabeca"] * len(cabeca.f)
bvh_cabeca = cabeca.bvh()

# Olhos acesos (fenda inclinada, brava), narinas, interior da boca.
for s_, lado in ((1, "L"), (-1, "R")):
    olho = peca(f"Olho.{lado}", "olho", rigido("Head"))
    geo.losango(olho, (s_ * 0.080, -0.712, 1.692), (s_ * 0.55, -0.83, 0.05), (s_ * -0.35, 0, 1), 0.030, 0.014, 0.014,
                0.02)
    narina = peca(f"Narina.{lado}", "preto", rigido("Head"))
    geo.losango(narina, (s_ * 0.03, -0.895, 1.668), (0, -0.6, 0.8), (0, 0.8, 0.6), 0.016, 0.009, 0.008, 0.02)
boca = peca("Boca", "boca", rigido("Head"))
geo.losango(boca, (0, -0.76, 1.585), (0, -1, 0), (0, 0, 1), 0.052, 0.02, 0.10, 0.06)

# Dentes: fileira de cima (para baixo) e de baixo (para cima), presas maiores na frente.
dentes = peca("Dentes", "dente", rigido("Head"))
for s_ in (1, -1):
    for i, (y, comp) in enumerate(((-0.865, 0.05), (-0.835, 0.034), (-0.805, 0.03), (-0.775, 0.028), (-0.745, 0.026),
                                   (-0.715, 0.024))):
        x = s_ * (0.040 + 0.012 * i)
        geo.cone(dentes, (x, y, 1.608), (x, y - 0.004, 1.608 - comp), 0.011 if i else 0.014, lados=4, aneis=1)
    for i, (y, comp) in enumerate(((-0.835, 0.04), (-0.80, 0.03), (-0.765, 0.026), (-0.73, 0.024))):
        x = s_ * (0.036 + 0.012 * i)
        geo.cone(dentes, (x, y, 1.548 + 0.02 * (i / 3)), (x, y, 1.548 + 0.02 * (i / 3) + comp), 0.010, lados=4, aneis=1)

# Chifres: par grande que sobe e varre para trás (anelado) e par menor para os lados.
for s_, lado in ((1, "L"), (-1, "R")):
    ch = peca(f"Chifre.{lado}", "chifre", rigido("Head"))
    base = V((s_ * 0.068, -0.56, 1.76))
    pts = [base, base + V((s_ * 0.03, 0.01, 0.10)), base + V((s_ * 0.05, 0.06, 0.19)),
           base + V((s_ * 0.055, 0.14, 0.26)), base + V((s_ * 0.045, 0.23, 0.30)), base + V((s_ * 0.025, 0.32, 0.31))]
    raios = [0.05, 0.043, 0.034, 0.024, 0.014]
    aneis, fases = [], []
    for i in range(5):
        d = (pts[i + 1] - pts[max(0, i - 1)]).normalized()
        aneis.append(geo.anel(pts[i], d, (s_, 0, 0), raios[i], raios[i], 6, 0.0))
        fases.append(0.0)
    ids = geo.loft(ch, aneis, fases, polo_ini=base - V((0, 0, 0.03)), polo_fim=pts[-1])
    # Anéis escuros: faixas entre o 1º-2º e o 3º-4º anel.
    n_f = len(ch.f)
    for fi in range(n_f):
        c = sum((ch.v[i] for i in ch.f[fi]), V()) / len(ch.f[fi])
        t = (c - base).length
        if 0.07 < t < 0.10 or 0.18 < t < 0.21:
            ch.papeis[fi] = "chifre_anel"
    ch2 = peca(f"Chifre2.{lado}", "chifre", rigido("Head"))
    geo.cone(ch2, (s_ * 0.11, -0.55, 1.70), (s_ * 0.23, -0.47, 1.74), 0.028, lados=5, ref=(0, 0, 1),
             curva=(0, 0.04, 0.03), aneis=2)
    ch3 = peca(f"Chifre3.{lado}", "chifre", rigido("Head"))
    geo.cone(ch3, (s_ * 0.105, -0.53, 1.58), (s_ * 0.19, -0.44, 1.55), 0.022, lados=5, ref=(0, 0, 1),
             curva=(0, 0.03, -0.01), aneis=2)

# Bigodes de brasa: saem do canto do focinho, abrem para os lados e para trás e enrolam para cima na ponta.
for s_, lado in ((1, "L"), (-1, "R")):
    bg = peca(f"Bigode.{lado}", "bigode", rigido("Head"))
    pts = [(0.058, -0.83, 1.615), (0.13, -0.79, 1.56), (0.23, -0.74, 1.52), (0.33, -0.68, 1.51), (0.41, -0.62, 1.53),
           (0.45, -0.57, 1.58), (0.45, -0.54, 1.64), (0.42, -0.53, 1.685)]
    pts = [V((s_ * x, y, z)) for x, y, z in pts]
    aneis, fases = [], []
    for i, q in enumerate(pts):
        d = (pts[min(len(pts) - 1, i + 1)] - pts[max(0, i - 1)]).normalized()
        r = 0.013 * (1 - 0.6 * i / (len(pts) - 1))
        aneis.append(geo.anel(q, d, (0, 0, 1), r, r, 4, 0.0))
        fases.append(0.0)
    geo.loft(bg, aneis, fases, polo_ini=pts[0] - V((s_ * 0.01, -0.01, 0)), polo_fim=pts[-1] + (pts[-1] - pts[-2]) * 0.3)

# =====================================================================================================================
# 3. Chamas: crista na testa, crina da nuca ao meio das costas, babados nas bochechas
# =====================================================================================================================
fogo = peca("Fogo", "chama", rigido("Head"))
fogo_m = peca("FogoMiolo", "chama_clara", rigido("Head"))
# Crista na testa entre os chifres: três línguas subindo.
for dx, alt, larg, cv in ((0.0, 0.22, 0.10, (0, 0.03, 0)), (0.035, 0.15, 0.07, (0.03, 0.02, 0)),
                          (-0.035, 0.15, 0.07, (-0.03, 0.02, 0))):
    b0 = V((dx, -0.60, 1.76))
    labareda(fogo, fogo_m, b0, b0 + V((dx * 0.5, 0.06, alt)), (0, -1, 0.15), larg, curva=cv)
# Babados nas bochechas (orelhas de chama), para trás e para fora.
for s_ in (1, -1):
    for dz, comp, larg in ((0.02, 0.17, 0.08), (-0.04, 0.13, 0.065)):
        b0 = V((s_ * 0.135, -0.56, 1.66 + dz))
        labareda(fogo, fogo_m, b0, b0 + V((s_ * 0.10, 0.11, 0.03 + dz)) * (comp / 0.15), (s_ * 0.2, -0.3, 1), larg,
                 curva=(0, 0.02, 0.03))

# Crina: línguas no dorso (lado de fora do S), da nuca ao meio das costas, cada vez menores; presas por peso ao osso
# do ponto de base (congelado).
crina = []
for i in range(12):
    s_c = 0.06 + i * 0.075
    p, tg, ve, la, rl, rd = amostra(s_c)
    q = p - ve * rd * 0.85
    fora = (-ve * 0.8 + V((0, 0, 0.45))).normalized()  # para fora (dorso) e para cima, como fogo
    comp = 0.26 - 0.012 * i
    larg = 0.13 - 0.004 * i
    w = congelar(pesos_corpo, q)
    pf_ = peca(f"Crina{i}", "chama", w)
    pm_ = peca(f"CrinaMiolo{i}", "chama_clara", w)
    labareda(pf_, pm_, q, q + fora * comp, la, larg, curva=tg * 0.05, miolo=i < 9)
# Listra acesa no dorso do pescoço até os ombros (vista de costas do conceito), sob a crina.
listra = []
for i in range(14):
    s_c = 0.03 + i * 0.05
    p, tg, ve, la, rl, rd = amostra(s_c)
    hit = bvh_corpo.ray_cast(p - ve * 0.5, ve, 1.0)
    if hit[0] is not None:
        listra.append((hit[0], -ve))
lst = peca("Listra", "lava", pesos_corpo)
geo.fita(lst, listra, [0.07 + 0.06 * math.sin(math.pi * min(1, i / 9)) for i in range(len(listra))], espessura=0.016,
         saliencia=0.004)
lst2 = peca("ListraMiolo", "chama_clara", pesos_corpo)
geo.fita(lst2, listra[:11], [0.025 + 0.025 * math.sin(math.pi * i / 10) for i in range(len(listra[:11]))],
         espessura=0.016, saliencia=0.012)
# Fileira menor no dorso da cauda (lado de fora da curva), até antes do U.
for i in range(5):
    s_c = 1.10 + i * 0.13
    p, tg, ve, la, rl, rd = amostra(s_c)
    q = p - ve * rd * 0.85
    fora = (-ve * 0.8 + V((0, 0, 0.5))).normalized()
    w = congelar(pesos_corpo, q)
    pf_ = peca(f"CristaCauda{i}", "chama", w)
    pm_ = peca(f"CristaCaudaMiolo{i}", "chama_clara", w)
    labareda(pf_, pm_, q, q + fora * (0.15 - 0.015 * i), la, 0.08 - 0.006 * i, curva=tg * 0.03, miolo=i < 3)

# Leque de fogo da ponta da cauda: línguas abrindo para trás, para fora (+X) e para cima.
ponta = B["Tail9"][1]
eixo_cauda = ((B["Tail9"][1] - B["Tail9"][0]).normalized() + V((0.15, -0.05, 0.25))).normalized()
plano = eixo_cauda.cross(V((0, 0, 1))).normalized()  # normal do leque
cima_leque = plano.cross(eixo_cauda).normalized()
if cima_leque.z < 0:
    cima_leque = -cima_leque
# Tufo de fogo: línguas que nascem nos últimos ~0,25 m da cauda e seguem a direção dela, abrindo em leque e subindo
# (como no conceito: chama comprida para fora, para trás e para cima). Cada uma presa ao osso do ponto de base.
FOGO_CAUDA = ((0.00, 2, 0.66, 0.19), (0.03, 20, 0.60, 0.18), (0.04, -15, 0.52, 0.16), (0.09, 36, 0.50, 0.15),
              (0.10, -30, 0.40, 0.13), (0.15, 50, 0.38, 0.12), (0.17, -44, 0.28, 0.11), (0.22, 64, 0.28, 0.10))
for k, (atras, ang, comp, larg) in enumerate(FOGO_CAUDA):
    p, tg, ve, la, rl, rd = amostra(S_TOTAL - 0.02 - atras)
    a = math.radians(ang)
    d = (eixo_cauda * math.cos(a) + cima_leque * math.sin(a)).normalized()
    w = congelar(pesos_corpo, p)
    pf_ = peca(f"FogoCauda{k}", "chama", w)
    pm_ = peca(f"FogoCaudaMiolo{k}", "chama_clara", w)
    labareda(pf_, pm_, p - d * 0.04, p + d * comp, plano, larg, curva=cima_leque * 0.08, espessura=0.035,
             miolo=k < 6)


# =====================================================================================================================
# 4. Asas: braço escuro com garra, rêmiges, coberteiras (frente e verso) e penas pequenas do braço
# =====================================================================================================================


def frente_de(d, borda):
    """Normal da lâmina no plano da asa (eixo d, borda de ataque), virada para a frente (-Y)."""
    n = d.cross(borda).normalized()
    return n if n.y < 0 else -n


def borda_em(pts, t):
    """Ponto e tangente na polilinha pts no parâmetro t (0..1, pelo comprimento)."""
    comp = [0.0]
    for i in range(1, len(pts)):
        comp.append(comp[-1] + (pts[i] - pts[i - 1]).length)
    alvo = t * comp[-1]
    for i in range(1, len(pts)):
        if comp[i] >= alvo:
            k = (alvo - comp[i - 1]) / max(1e-9, comp[i] - comp[i - 1])
            return pts[i - 1].lerp(pts[i], k), (pts[i] - pts[i - 1]).normalized()
    return pts[-1], (pts[-1] - pts[-2]).normalized()


def braco_tubo(p, pts, raios, lados=7):
    aneis, fases = [], []
    for i, q in enumerate(pts):
        d = (pts[min(len(pts) - 1, i + 1)] - pts[max(0, i - 1)]).normalized()
        aneis.append(geo.anel(q, d, (0, 0, 1), raios[i], raios[i] * 0.85, lados, 0.5 * (i % 2)))
        fases.append(0.5 * (i % 2))
    geo.loft(p, aneis, fases, polo_ini=pts[0] - (pts[1] - pts[0]).normalized() * raios[0] * 0.5,
             polo_fim=pts[-1] + (pts[-1] - pts[-2]).normalized() * raios[-1] * 0.8)


def asa(lado, borda, tb, pontas, camadas, pesos_base, pesos_vert, prefixo, empilha=0.003):
    """Penas da borda de ataque `borda` (polilinha; base da pena i no parâmetro tb[i]) até `pontas` (da ponta da asa
    para dentro). camadas: (nome, fração do comprimento, fração da largura, deslocamento na normal, de, até). Cada pena
    é uma peça rígida com os pesos da borda na base dela (pesos_base), ajustados por vértice em pesos_vert(q, w)."""
    n_p = len(pontas)
    for camada, frac, flarg, desl, i0, i1, *passo in camadas:
        for i in range(i0, min(i1, n_p), passo[0] if passo else 1):
            b0, tang = borda_em(borda, tb[i])
            d = pontas[i] - b0
            comp = d.length
            dn = d.normalized()
            n = frente_de(dn, tang)
            off = n * (desl + empilha * (n_p - i))
            b = b0 + off - dn * (0.09 if camada == "miuda" else 0.03)
            tip = b0 + d * frac + off
            larg = max(0.07, min(0.17, comp * 0.25)) * flarg
            wb = pesos_base(b0) if pesos_base else None
            p = peca(f"{prefixo}{camada.capitalize()}{i}.{lado}", "pena",
                     lambda q, _w=wb, _f=pesos_vert: _f(q, _w))
            lamina(p, b, tip, n, larg, 0.022, papel_camada(camada), curva=-tang * comp * 0.06 * frac)


ASAS = []
for s_, lado in ((1, "L"), (-1, "R")):
    def m(x, y, z):
        return V((s_ * x, y, z))

    om, cot, pul = B[f"UpperArm.{lado}"][0], B[f"Forearm.{lado}"][0], B[f"Hand.{lado}"][0]
    mao = B[f"Hand.{lado}"][1]
    # --- Asa de cima ---
    braco = peca(f"Braco.{lado}", "braco", pesos_braco(lado))
    cot_e = cot + m(0.0, 0.02, 0.06)    # cotovelo e pulso erguidos (a malha segue os ossos, só fica acima deles)
    pul_e = pul + m(-0.02, 0.04, 0.14)
    fim_e = pul + m(0.20, 0.13, 0.25)
    braco_tubo(braco, [m(0.05, -0.29, 1.23), om + V((0, 0, 0.01)), om.lerp(cot_e, 0.5), cot_e, cot_e.lerp(pul_e, 0.5),
                       pul_e], [0.085, 0.08, 0.068, 0.052, 0.036, 0.028])
    garra = peca(f"GarraAsa.{lado}", "garra", rigido(f"Forearm.{lado}"))
    geo.cone(garra, cot_e + V((0, 0, 0.03)), cot_e + m(0.03, -0.05, 0.17), 0.035, lados=5, ref=(0, -1, 0),
             curva=m(-0.02, 0.02, 0.02), aneis=2)
    borda = [om + m(0.02, 0.02, 0.0), cot_e + V((0, 0.02, 0)), pul_e + V((0, 0.02, 0)), fim_e]
    # Pontas medidas na frente do conceito (x, z); y varre para trás (no conceito a asa aparece larga também de lado).
    pontas = [m(x, 0.55 - 0.04 * i, z) for i, (x, z) in enumerate((
        (1.41, 2.03), (1.45, 2.02), (1.49, 1.85), (1.48, 1.68), (1.42, 1.50), (1.32, 1.33), (1.19, 1.17), (1.04, 1.04),
        (0.88, 0.95), (0.72, 0.89), (0.56, 0.87), (0.41, 0.90)))]
    def pv_cima(q, w):
        # Pesos do braço na base da pena; perto do corpo, mistura com o peito (as pontas internas não entram no
        # corpo quando a asa bate).
        k = 0.75 * (1 - smooth(0.25, 0.55, abs(q.x)))
        return mistura_pesos(w, {"Chest": 1.0}, k) if k > 0 else w

    TB = [1.0, 0.965, 0.90, 0.82, 0.75, 0.66, 0.57, 0.48, 0.38, 0.28, 0.18, 0.08]
    asa(lado, borda, TB, pontas, [("pena", 1.0, 1.0, 0.0, 1, 12), ("coberta", 0.52, 1.05, 0.028, 1, 12),
                                  ("miuda", 0.2, 1.0, 0.05, 2, 12), ("verso", 0.48, 1.4, -0.03, 1, 12, 2)],
        pesos_braco(lado), pv_cima, "AsaCima")

    # --- Asa de baixo (presa à bacia; um quarto do bater da asa de cima) ---
    raiz = m(0.10, 0.06, 0.76)
    mao_b = m(0.60, 0.12, 0.82)
    braco_b = peca(f"BracoBaixo.{lado}", "braco", None)
    braco_tubo(braco_b, [m(0.02, 0.04, 0.75), raiz, raiz.lerp(mao_b, 0.5), mao_b], [0.065, 0.06, 0.05, 0.042])
    garras_b = peca(f"GarraBaixo.{lado}", "garra", None)
    for dz, dy in ((0.05, -0.05), (0.0, -0.08), (-0.05, -0.05)):
        geo.cone(garras_b, mao_b + m(0.01, -0.01, dz * 0.4), mao_b + m(0.10, dy, dz), 0.018, lados=4, ref=(0, 0, 1),
                 curva=m(0.0, 0.0, -0.02), aneis=2)
    geo.cone(garras_b, mao_b + V((0, 0, 0.02)), mao_b + m(0.0, -0.03, 0.12), 0.024, lados=5, ref=(0, -1, 0), aneis=2)
    borda_b = [raiz + m(0.02, 0.02, 0), mao_b + V((0, 0.02, 0)), mao_b + m(0.20, 0.06, -0.01)]
    pontas_b = [m(x, 0.42 - 0.035 * i, z) for i, (x, z) in enumerate((
        (1.16, 0.70), (1.10, 0.62), (1.01, 0.56), (0.90, 0.53), (0.78, 0.52), (0.66, 0.54), (0.54, 0.58), (0.43, 0.64)))]
    w_raiz = pesos_corpo(raiz)

    def pv_baixo(q, _pb, _lado=lado, _w=w_raiz):
        k = 0.25 * smooth(0.25, 1.0, abs(q.x))
        return mistura_pesos(_w, {f"UpperArm.{_lado}": 1.0}, k) if k > 0 else dict(_w)

    braco_b.pesos = lambda q, _f=pv_baixo: _f(q, None)
    garras_b.pesos = lambda q, _f=pv_baixo, _m=mao_b: _f(_m, None)
    asa(lado, borda_b, [1.0, 0.9, 0.78, 0.66, 0.54, 0.42, 0.30, 0.18], pontas_b, [("pena", 1.0, 0.9, 0.0, 0, 8), ("coberta", 0.5, 0.95, 0.026, 0, 8),
                                      ("miuda", 0.2, 0.9, 0.046, 1, 8), ("verso", 0.46, 1.3, -0.028, 0, 8, 2)],
        None, pv_baixo, "AsaBaixo")

# =====================================================================================================================
# 5. Rachaduras de lava nos flancos (andando sobre a superfície do corpo)
# =====================================================================================================================
fissuras = peca("Fissuras", "lava", pesos_corpo)
rnd = random.Random(5)


def larguras(n, maxi):
    if n <= 1:
        return [maxi]
    return [max(0.006, maxi * math.sin(math.pi * (0.12 + 0.76 * i / (n - 1)))) for i in range(n)]


for i in range(22):
    s_c = 0.15 + (S_TOTAL - 0.45) * (i + 0.5) / 22
    p, tg, ve, la, rl, rd = amostra(s_c)
    lado_s = 1 if i % 2 else -1
    ang = rnd.uniform(1.25, 2.2)  # flanco, entre o lado e o dorso
    q0 = p + ve * (math.cos(ang) * rd) + la * (lado_s * math.sin(ang) * rl)
    d0 = (tg * rnd.uniform(-1, 1) + ve * rnd.uniform(-0.6, 0.6)).normalized()
    passo = max(0.025, rl * 0.32)
    cam = geo.andar_superficie(bvh_corpo, q0, d0, rnd.randint(3, 4), passo * 1.2, 0.8, rnd)
    if len(cam) >= 2:
        geo.fita(fissuras, cam, larguras(len(cam), max(0.012, rl * 0.16)), espessura=0.012, saliencia=0.003)

# =====================================================================================================================
# Junta tudo numa malha, acerta as normais, pinta e liga ao esqueleto
# =====================================================================================================================
LOW = bpy.data.collections["LOW"]
for ob in list(LOW.objects):
    bpy.data.objects.remove(ob)
for me in list(bpy.data.meshes):
    if me.users == 0:
        bpy.data.meshes.remove(me)

ESC_CAB = 1.14
H0 = V((0, -0.50, 1.62))
for p in PECAS:
    if p.nome.split(".")[0] in ("Cabeca", "Olho", "Narina", "Boca", "Dentes", "Chifre", "Chifre2", "Chifre3", "Bigode",
                                "Fogo", "FogoMiolo"):
        p.v = [H0 + (q - H0) * ESC_CAB for q in p.v]

verts, faces, papeis, pesos, nome_peca = [], [], [], [], []
for p in PECAS:
    if not p.f:
        continue
    base = len(verts)
    verts += [tuple(q) for q in p.v]
    faces += [[base + i for i in f] for f in p.f]
    papeis += p.papeis
    pesos += [p.pesos(q) for q in p.v]
    nome_peca += [p.nome] * len(p.f)
me = bpy.data.meshes.new("Cinzalar")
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

mat = bpy.data.materials.get("Cinzalar") or bpy.data.materials.new("Cinzalar")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

ob = bpy.data.objects.new("Cinzalar", me)
LOW.objects.link(ob)
ob["pecas"] = ",".join(p.nome for p in PECAS)
grupos = {o: ob.vertex_groups.new(name=o) for o in OSSOS}
for vi, w in enumerate(pesos):
    top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
    soma = sum(x for _o, x in top)
    for o, x in top:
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
