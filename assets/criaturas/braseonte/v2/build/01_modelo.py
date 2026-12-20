"""Braseonte v2, passo 1: modela o gorila de rocha vulcânica por código em volta do esqueleto ATUAL e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto "gorila" + 18 clipes do braseonte.glb do jogo, sem a malha antiga).
Reexecutável: apaga e refaz a malha "Braseonte" da coleção LOW.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala medida na frente: olhos a
~610 px do chão = cabeça do esqueleto (z ~1,5) -> ~0,0024 m/px. Daí: ombreiras de z ~1,1 a ~1,7 e ~0,42 m de largura,
manoplas de z ~0,42 a ~1,0 e ~0,5 m de largura, punhos de ~0,45 m, topo do vulcão mais alto em z ~2,27.

Como é feito:
  * Corpo (tronco, pescoço, cabeça, braços, pernas e pés) = metaball de elipsoides "esculpidos" (peitorais, trapézio,
    bíceps, glúteos, panturrilhas, sobrancelha, focinho; órbitas cavadas com elementos negativos), convertido em malha
    e decimado (colapso com triangulação) para o visual low-poly facetado do conceito. Pesos: osso mais próximo
    (distância ao segmento dividida pela grossura do osso) misturado só com o pai e os filhos dele.
  * Peças facetadas (geo.py): punhos fechados com quatro dedos dobrados, tachas pretas nos nós e chamas no dorso da mão
    (Hand); manoplas ocas de basalto com faixas de ouro e placas hexagonais (Forearm); ombreiras hexagonais com borda
    e anel de ouro e três espinhos laranja (presas à mistura de pesos do ombro); joelheiras hexagonais (Shin);
    três vulcões com cratera acesa e lava escorrendo (Chest); manto de cinza clara em volta das bases (metaball
    achatado, pesos do tronco); placas hexagonais escuras e pedrinhas nas costas; olhos acesos, chifres, presas,
    narinas e boca (Head).
  * Fissuras de magma: fitas sobre a superfície do corpo, umas desenhadas (gola dos peitorais, estrela do esterno,
    favos do abdome, espinha das costas, testa) e outras em raio sorteadas com semente fixa (braços, coxas, ombros).
Cor: só cor de vértice (sem textura), por papel de face com variação por faceta (claros em cima, escuros embaixo).
Alfa = 1 - brilho (toon.gdshader). Laranjas saturados e escuros de propósito: no jogo o brilho (x1,8) clareia muito.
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
from geo import Peca, rigido, congelar  # noqa: E402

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
ROCHA_CLARA = (0.60, 0.26, 0.17)
ROCHA = (0.50, 0.20, 0.13)
ROCHA_MEIO = (0.42, 0.16, 0.11)
ROCHA_ESCURA = (0.32, 0.12, 0.09)
ROCHA_FUNDO = (0.22, 0.09, 0.07)
ROSTO_CLARO = (0.42, 0.30, 0.27)
ROSTO = (0.34, 0.24, 0.22)
ROSTO_ESCURO = (0.24, 0.17, 0.16)
PEITO_CLARO = (0.40, 0.27, 0.24)
PEITO = (0.32, 0.21, 0.19)
PEITO_ESCURO = (0.23, 0.15, 0.14)
PELE_MAO = (0.36, 0.21, 0.18)
PELE_MAO_ESCURA = (0.25, 0.14, 0.12)
BASALTO_CLARO = (0.34, 0.32, 0.34)
BASALTO = (0.25, 0.24, 0.26)
BASALTO_ESCURO = (0.17, 0.16, 0.18)
BASALTO_FUNDO = (0.10, 0.09, 0.10)
OURO = (0.90, 0.58, 0.10)
OURO_CLARO = (0.98, 0.74, 0.20)
OURO_ESCURO = (0.66, 0.36, 0.06)
MAGMA = (0.95, 0.30, 0.02)       # saturado e escuro: no jogo o brilho clareia até o laranja do conceito
MAGMA_CLARO = (1.00, 0.50, 0.05)
CHAMA = (0.98, 0.36, 0.03)
CHAMA_CLARA = (1.00, 0.62, 0.10)
ESPINHO = (0.95, 0.42, 0.04)
ESPINHO_CLARO = (1.00, 0.62, 0.12)
VULCAO_CLARO = (0.38, 0.34, 0.34)
VULCAO = (0.29, 0.26, 0.27)
VULCAO_ESCURO = (0.20, 0.18, 0.19)
CINZA_CLARA = (0.66, 0.62, 0.56)
CINZA = (0.56, 0.52, 0.47)
CINZA_ESCURA = (0.42, 0.38, 0.35)
PEDRINHA = (0.50, 0.48, 0.49)
CHIFRE = (0.14, 0.13, 0.15)
PRESA = (0.80, 0.72, 0.56)
PRETO = (0.05, 0.04, 0.04)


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
    if papel == "rocha":
        # Claros em cima (e no alto do corpo), escuros embaixo e nas faces viradas para o chão.
        v = 0.62 * n.z + 0.30 * (c.z - 0.95) + (h - 0.5) * 0.30
        return _tom(v, ((-0.42, ROCHA_FUNDO), (-0.16, ROCHA_ESCURA), (0.06, ROCHA_MEIO), (0.30, ROCHA),
                        (9, ROCHA_CLARA))), 0.0
    if papel == "rosto":
        v = 0.5 * n.z - 0.2 * n.y + (h - 0.5) * 0.4
        return _tom(v, ((-0.15, ROSTO_ESCURO), (0.2, ROSTO), (9, ROSTO_CLARO))), 0.0
    if papel == "peito":
        v = 0.55 * n.z + (h - 0.5) * 0.45
        return _tom(v, ((-0.25, PEITO_ESCURO), (0.12, PEITO), (9, PEITO_CLARO))), 0.0
    if papel == "pe":
        return (PELE_MAO if n.z > -0.2 and h > 0.3 else PELE_MAO_ESCURA), 0.0
    if papel == "mao":
        return (PELE_MAO if (n.z > 0.0 or h > 0.6) else PELE_MAO_ESCURA), 0.0
    if papel in ("basalto", "placa"):
        v = 0.5 * n.z + (h - 0.5) * 0.6
        return _tom(v, ((-0.25, BASALTO_ESCURO), (0.1, BASALTO), (9, BASALTO_CLARO))), 0.0
    if papel == "basalto_fundo":
        return BASALTO_FUNDO, 0.0
    if papel == "ouro":
        v = 0.6 * n.z + (h - 0.5) * 0.4
        return _tom(v, ((-0.3, OURO_ESCURO), (0.25, OURO), (9, OURO_CLARO))), 0.10
    if papel == "magma":
        return (MAGMA_CLARO if h < 0.35 else MAGMA), 0.55
    if papel == "cratera":
        return MAGMA_CLARO, 0.75
    if papel == "lava":
        return (MAGMA_CLARO if h < 0.3 else MAGMA), 0.55
    if papel == "brasa":  # dorso da mão em brasa
        return (CHAMA_CLARA if h < 0.4 else CHAMA), 0.45
    if papel == "chama":
        return CHAMA, 0.5
    if papel == "chama_clara":
        return CHAMA_CLARA, 0.45
    if papel == "espinho":
        return (ESPINHO_CLARO if (n.x * c.x > 0) == (h < 0.5) else ESPINHO), 0.25
    if papel == "vulcao":
        v = 0.45 * n.z + (h - 0.5) * 0.7
        return _tom(v, ((-0.18, VULCAO_ESCURO), (0.15, VULCAO), (9, VULCAO_CLARO))), 0.0
    if papel == "cinza":
        if h < 0.12:
            return CINZA_ESCURA, 0.0  # pintas escuras na crosta
        v = 0.5 * n.z + (h - 0.5) * 0.5
        return _tom(v, ((0.05, CINZA), (9, CINZA_CLARA))), 0.0
    if papel == "pedrinha":
        return (PEDRINHA if n.z > -0.1 else BASALTO), 0.0
    if papel == "olho":
        return MAGMA_CLARO, 1.0
    if papel == "chifre":
        return (CHIFRE if h < 0.6 else BASALTO_ESCURO), 0.0
    if papel == "presa":
        return PRESA, 0.0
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
RAIO_OSSO = {"Hips": 0.36, "Spine": 0.40, "Chest": 0.42, "Neck": 0.22, "Head": 0.22, "UpperArm": 0.19,
             "Forearm": 0.17, "Hand": 0.17, "Thigh": 0.19, "Shin": 0.15, "Foot": 0.12, "Toe": 0.10}
MARGEM = 0.5
TRONCO = ("Hips", "Spine", "Chest", "Neck")


def dist_seg(q, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (q - a).dot(ab) / ab.length_squared))
    return (q - (a + ab * t)).length


def pesos_corpo(q, permitidos=None):
    dn = {o: dist_seg(q, *B[o]) / RAIO_OSSO[o.split(".")[0]] for o in (permitidos or OSSOS)}
    b0 = min(dn, key=dn.get)
    viz = [b0] + ([PAI[b0]] if PAI[b0] else []) + FILHOS[b0]
    w = {}
    for o in viz:
        if o in dn and dn[o] - dn[b0] < MARGEM:
            w[o] = (1 - (dn[o] - dn[b0]) / MARGEM) ** 2
    top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
    soma = sum(x for _o, x in top)
    return {o: x / soma for o, x in top}


def pesos_tronco(q):
    return pesos_corpo(q, TRONCO)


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
        mod.ratio = min(1.0, tris_alvo / max(1, len(me.polygons)))
        mod.use_collapse_triangulate = True
        mod.use_symmetry = True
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


H0 = V((0, -0.62, 1.47))
ESC_CAB = 1.12


def hc(x, y, z):
    return H0 + (V((x, y, z)) - H0) * ESC_CAB


def hs(*semi):
    return tuple(x * ESC_CAB for x in semi)


# =====================================================================================================================
# 1. Corpo (metaball esculpido)
# =====================================================================================================================
M = Massa(3.0)
# Tronco: bacia, glúteos, barriga, lombo, caixa torácica, peito sob a cabeça, peitorais, corcova/trapézio, pescoço.
M.elip((0, 0.50, 0.93), (0.34, 0.25, 0.23))
for s in (1, -1):
    M.elip((s * 0.17, 0.62, 0.90), (0.18, 0.16, 0.20))
M.elip((0, 0.12, 0.98), (0.38, 0.30, 0.27))
M.elip((0, 0.30, 1.17), (0.38, 0.28, 0.24))
M.elip((0, -0.14, 1.30), (0.45, 0.40, 0.34))
M.elip((0, -0.40, 1.18), (0.38, 0.22, 0.26))
for s in (1, -1):
    M.elip((s * 0.19, -0.56, 1.21), (0.20, 0.10, 0.15), eixo_x=(s * 1, 0, -0.25))
M.elip((0, -0.20, 1.56), (0.42, 0.32, 0.19))
for s in (1, -1):
    M.elip((s * 0.22, -0.40, 1.58), (0.20, 0.15, 0.13))
M.bola((0, -0.50, 1.47), 0.17)
# Braços: deltoide, braço com bíceps, antebraço fino (fica dentro da manopla).
for s in (1, -1):
    M.bola((s * 0.63, -0.36, 1.47), 0.21)
    M.capsula((s * 0.66, -0.38, 1.40), (s * 0.79, -0.51, 0.98), 0.165)
    M.elip((s * 0.70, -0.52, 1.18), (0.12, 0.10, 0.17))
    M.capsula((s * 0.80, -0.53, 0.90), (s * 0.80, -0.69, 0.48), 0.13)
# Pernas: coxa com quadríceps, panturrilha, pé chato com calcanhar e dedos.
for s in (1, -1):
    M.capsula((s * 0.30, 0.42, 0.92), (s * 0.37, 0.27, 0.56), 0.185)
    M.elip((s * 0.38, 0.30, 0.74), (0.14, 0.13, 0.18))
    M.capsula((s * 0.37, 0.27, 0.53), (s * 0.38, 0.38, 0.22), 0.14)
    M.elip((s * 0.38, 0.40, 0.40), (0.12, 0.11, 0.14))
    M.elip((s * 0.38, 0.30, 0.075), (0.14, 0.21, 0.075))
    M.bola((s * 0.38, 0.44, 0.10), 0.10)
    for dx in (-0.10, -0.035, 0.035, 0.10):
        M.bola((s * 0.38 + dx, 0.10, 0.05), 0.045, rig=4.0)
# Cabeça: crânio com crista, sobrancelha em V (bravo), bochechas, focinho, nariz, queixo, orelhas; órbitas cavadas.
# Tudo da cabeça passa por hc()/hs(): escala ESC_CAB em volta de H0 (cabeça grande como a do conceito).
M.elip(hc(0, -0.66, 1.56), hs(0.18, 0.17, 0.17))
M.elip(hc(0, -0.62, 1.69), hs(0.09, 0.12, 0.08))
for s in (1, -1):
    M.elip(hc(s * 0.09, -0.81, 1.60), hs(0.11, 0.06, 0.045), eixo_x=(s * 1, -0.1, 0.30), rig=4.0)
    M.elip(hc(s * 0.20, -0.66, 1.53), hs(0.035, 0.05, 0.06), rig=4.0)
M.elip(hc(0, -0.79, 1.47), hs(0.17, 0.10, 0.12))
M.elip(hc(0, -0.88, 1.40), hs(0.13, 0.09, 0.085))
M.elip(hc(0, -0.93, 1.47), hs(0.075, 0.04, 0.05), rig=4.0)
M.elip(hc(0, -0.81, 1.32), hs(0.14, 0.10, 0.07))
for s in (1, -1):
    M.bola(hc(s * 0.085, -0.86, 1.535), 0.045 * ESC_CAB, neg=True, rig=4.0)

v_corpo, f_corpo = M.malha("CorpoMeta", 0.022, 3300)
corpo = peca("Corpo", "rocha", pesos_corpo)
corpo.v = list(v_corpo)
corpo.f = [list(f) for f in f_corpo]
bvh_corpo = BVHTree.FromPolygons([tuple(q) for q in corpo.v], corpo.f)


# Papel de cada face do corpo pela região (osso dominante) e pela posição.
def _centro_normal(vs, f):
    a, b, c = (vs[i] for i in f[:3])
    return (a + b + c) / 3, (b - a).cross(c - a).normalized()


DOM = []
for f in corpo.f:
    c, n = _centro_normal(corpo.v, f)
    o = osso_dominante(pesos_corpo(c))
    DOM.append(o)
    base = o.split(".")[0]
    if base == "Head" and c.y < hc(0, -0.76, 0).y and c.z < hc(0, 0, 1.585).z:
        papel = "rosto"
    elif base in ("Chest", "Spine", "Neck") and c.y < -0.42 and abs(c.x) < 0.40 and 1.02 < c.z < 1.42:
        papel = "peito"
    elif base in ("Foot", "Toe"):
        papel = "pe"
    else:
        papel = "rocha"
    corpo.papeis.append(papel)


def bvh_regiao(bases):
    fs = [f for f, o in zip(corpo.f, DOM) if o.split(".")[0] in bases]
    return BVHTree.FromPolygons([tuple(q) for q in corpo.v], fs)


bvh_tronco = bvh_regiao(("Hips", "Spine", "Chest", "Neck"))
bvh_cabeca = bvh_regiao(("Head",))

# =====================================================================================================================
# 2. Fissuras de magma (desenhadas + em raio sorteadas)
# =====================================================================================================================
fissuras = peca("Fissuras", "magma", pesos_corpo)
LARG = 0.026


def larguras(n, maxi=LARG):
    if n <= 1:
        return [maxi]
    return [max(0.006, maxi * math.sin(math.pi * (0.12 + 0.76 * i / (n - 1)))) for i in range(n)]


def desenhar(bvh, linhas, direcao, larg=LARG, passo=0.03):
    for linha in linhas:
        am = geo.projetar_dir(bvh, geo.densificar(linha, passo), direcao)
        if len(am) >= 2:
            geo.fita(fissuras, am, [larg * (0.55 if i in (0, len(am) - 1) else 1.0) for i in range(len(am))],
                     espessura=0.014, saliencia=0.003)


# Abdome visto de frente: estrela do esterno, risco sob os peitorais e favos.
EST = (0.0, 1.03)
FRENTE = [
    [(-0.36, 1.10), (-0.24, 1.04), (-0.11, 1.03), EST],
    [(0.36, 1.10), (0.24, 1.04), (0.11, 1.03), EST],
    [EST, (0.0, 1.13)],
    [EST, (-0.10, 0.96), (-0.09, 0.85), (0.0, 0.81), (0.09, 0.85), (0.10, 0.96), EST],
    [(-0.10, 0.96), (-0.23, 0.95), (-0.31, 0.87)],
    [(0.10, 0.96), (0.23, 0.95), (0.31, 0.87)],
    [(-0.09, 0.85), (-0.20, 0.79)],
    [(0.09, 0.85), (0.20, 0.79)],
    [(0.0, 0.81), (0.0, 0.74)],
    # X nos peitorais
    [(-0.30, 1.27), (-0.22, 1.20), (-0.13, 1.22)], [(-0.22, 1.20), (-0.20, 1.12)],
    [(0.30, 1.27), (0.22, 1.20), (0.13, 1.22)], [(0.22, 1.20), (0.20, 1.12)],
]
desenhar(bvh_tronco, FRENTE, (0, 1, 0))
# Testa: Y pequeno.
desenhar(bvh_cabeca, [[(0.0, 1.645), (0.0, 1.71)], [(0.0, 1.71), (-0.04, 1.755)], [(0.0, 1.71), (0.04, 1.755)]],
         (0, 1, 0), larg=0.018, passo=0.02)
# Costas (vista de trás e de cima): espinha que desce dos vulcões, ramos e o losango aceso.
DIR_COSTAS = (0, -0.75, -0.66)
COSTAS = [
    [(0.0, 0.84), (0.02, 0.74), (-0.02, 0.66), (0.0, 0.57)],
    [(0.0, 0.57), (0.0, 0.47), (0.03, 0.36), (-0.01, 0.26), (0.02, 0.14), (0.0, 0.02), (-0.02, -0.10)],
    [(0.0, 0.47), (-0.06, 0.44), (-0.12, 0.45), (-0.20, 0.42), (-0.26, 0.34)],
    [(0.0, 0.47), (0.06, 0.44), (0.12, 0.45), (0.20, 0.42), (0.26, 0.34)],
    [(0.01, 0.26), (-0.08, 0.20), (-0.10, 0.10), (-0.16, 0.02)],
    [(0.02, 0.26), (0.09, 0.20), (0.11, 0.10), (0.16, 0.02)],
    [(0.24, 0.84), (0.27, 0.72), (0.31, 0.62), (0.36, 0.52)],
    [(-0.24, 0.84), (-0.27, 0.72), (-0.31, 0.62), (-0.36, 0.52)],
]
desenhar(bvh_tronco, COSTAS, DIR_COSTAS)

rnd = random.Random(7)


def raio_aleatorio(bvh, pontos, passos=(4, 6), passo=0.055, largura=0.03, ramo=0.6):
    for q0, d0 in pontos:
        k = rnd.randint(*passos)
        cam = geo.andar_superficie(bvh, q0, d0, k, passo, 0.75, rnd)
        if len(cam) < 2:
            continue
        geo.fita(fissuras, cam, larguras(len(cam), largura), espessura=0.014, saliencia=0.003)
        if rnd.random() < ramo and len(cam) >= 3:
            meio = cam[len(cam) // 2]
            d = (cam[-1][0] - cam[0][0]).cross(meio[1])
            if rnd.random() < 0.5:
                d = -d
            cam2 = geo.andar_superficie(bvh, meio[0], d, 2, passo * 0.8, 0.6, rnd)
            if len(cam2) >= 2:
                geo.fita(fissuras, cam2, larguras(len(cam2), largura * 0.7), espessura=0.014, saliencia=0.003)


for s in (1, -1):
    raio_aleatorio(bvh_corpo, [
        (V((s * 0.86, -0.40, 1.25)), V((0, 0.2, -1))),
        (V((s * 0.74, -0.62, 1.12)), V((0, -0.3, -1))),
        (V((s * 0.62, -0.30, 1.05)), V((0, 0.4, -1))),
        (V((s * 0.84, -0.48, 1.02)), V((0, 0, -1))),
        (V((s * 0.38, -0.50, 1.40)), V((s, 0, 0.3))),      # ombro/trapézio na frente
        (V((s * 0.45, 0.00, 1.45)), V((0, 1, -0.5))),       # flanco alto
        (V((s * 0.47, 0.30, 0.78)), V((0, -0.3, -1))),      # coxa por fora
        (V((s * 0.38, 0.14, 0.76)), V((0, 0, -1))),         # coxa na frente
        (V((s * 0.30, 0.62, 0.76)), V((0, 0, -1))),         # glúteo/trás da coxa
        (V((s * 0.47, 0.42, 0.36)), V((0, 0.2, -1))),       # panturrilha
        (V((s * 0.40, 0.20, 1.02)), V((0, -0.5, 0.6))),     # flanco da barriga
    ])

# =====================================================================================================================
# 3. Cabeça: olhos acesos, chifres, presas, narinas e boca
# =====================================================================================================================
for s, lado in ((1, "L"), (-1, "R")):
    olho = peca(f"Olho.{lado}", "olho", rigido("Head"))
    geo.losango(olho, hc(s * 0.088, -0.858, 1.532), (0, -1, 0.05), (s * -0.25, 0, 1), *hs(0.040, 0.020, 0.018, 0.02))
    chifre = peca(f"Chifre.{lado}", "chifre", rigido("Head"))
    geo.cone(chifre, hc(s * 0.115, -0.69, 1.69), hc(s * 0.21, -0.70, 1.86), 0.05, lados=6, ref=(0, -1, 0),
             curva=(s * -0.035, 0.0, 0.035), aneis=3)
    presa = peca(f"Presa.{lado}", "presa", rigido("Head"))
    geo.cone(presa, hc(s * 0.075, -0.925, 1.33), hc(s * 0.085, -0.95, 1.42), 0.025, lados=5, ref=(0, -1, 0), aneis=2)
    narina = peca(f"Narina.{lado}", "preto", rigido("Head"))
    geo.losango(narina, hc(s * 0.032, -0.965, 1.455), (0, -1, -0.3), (0, 0, 1), *hs(0.022, 0.012, 0.01, 0.02))
boca = peca("Boca", "preto", rigido("Head"))
geo.losango(boca, hc(0, -0.955, 1.365), (0, -1, 0), (0, 0, 1), *hs(0.085, 0.008, 0.012, 0.03))

# =====================================================================================================================
# 4. Ombreiras hexagonais (borda e anel de ouro, centro de basalto) com três espinhos
# =====================================================================================================================
PERFIL_OMBREIRA = [(0.0, -0.08), (0.27, -0.08), (0.30, 0.02), (0.295, 0.05), (0.265, 0.065), (0.215, 0.12),
                   (0.195, 0.13), (0.175, 0.15), (0.155, 0.15), (0.09, 0.21), (0.0, 0.225)]
PAPEIS_OMBREIRA = ["basalto_fundo", "basalto", "ouro", "ouro", "basalto", "basalto", "ouro", "ouro", "placa", "placa"]
for s, lado in ((1, "L"), (-1, "R")):
    centro = V((s * 0.72, -0.36, 1.50))
    eixo = V((s * 0.80, -0.08, 0.62)).normalized()
    w = congelar(pesos_corpo, centro)
    omb = peca(f"Ombreira.{lado}", "basalto", w)
    geo.torno(omb, centro, eixo, (0, 0, 1), PERFIL_OMBREIRA, n=6, papeis=PAPEIS_OMBREIRA, fase=0.5)
    esp = peca(f"Espinhos.{lado}", "espinho", w)
    # Topo da ombreira: grande no meio (para cima e para fora), dois menores nos lados.
    cima = (V((0, 0, 1)) - eixo * eixo.z).normalized()
    for desvio_y, comp, raio, abre in ((0.0, 0.30, 0.07, 0.35), (-0.17, 0.17, 0.045, 0.25), (0.17, 0.17, 0.045, 0.25)):
        b = centro + eixo * 0.10 + cima * 0.20 + V((0, desvio_y, 0))
        d = (cima + eixo * abre).normalized()
        geo.cone(esp, b, b + d * comp, raio, lados=6, ref=(0, -1, 0), aneis=2)

# =====================================================================================================================
# 5. Manoplas ocas de basalto (faixas de ouro em cima e embaixo, duas placas hexagonais) e joelheiras
# =====================================================================================================================
PERFIL_MANOPLA = [(0.14, 0.04), (0.19, 0.04), (0.235, 0.06), (0.235, 0.115), (0.215, 0.125), (0.228, 0.22),
                  (0.236, 0.36), (0.222, 0.415), (0.245, 0.425), (0.245, 0.49), (0.20, 0.51), (0.14, 0.51)]
PAPEIS_MANOPLA = ["basalto_fundo", "ouro", "ouro", "ouro", "basalto", "basalto", "basalto", "ouro", "ouro", "ouro",
                  "basalto_fundo", "basalto_fundo"]
PERFIL_PLACA = [(0.0, -0.04), (0.12, -0.04), (0.13, 0.01), (0.12, 0.035), (0.10, 0.04), (0.06, 0.07), (0.0, 0.075)]
PAPEIS_PLACA = ["basalto_fundo", "ouro", "ouro", "ouro", "placa", "placa"]


def anel_eixo(p, a, b, ref, perfil, n, papeis, achatar=1.0):
    """Anel oco (sólido fechado) em volta do eixo a->b: perfil fechado [(r, h)] varrido em n lados."""
    a, b = V(a), V(b)
    eixo_n, r_dir, s_dir = geo.base_eixo(b - a, ref)
    esc = 1 / math.cos(math.pi / n)
    aneis = []
    for k in range(n):
        ang = 2 * math.pi * (k + 0.5) / n
        d = r_dir * math.cos(ang) + s_dir * math.sin(ang) * achatar
        aneis.append([p.vert(a + eixo_n * h + d * (r * esc)) for r, h in perfil])
    m = len(perfil)
    for k in range(n):
        x, y = aneis[k], aneis[(k + 1) % n]
        for j in range(m):
            j2 = (j + 1) % m
            p.face([x[j], x[j2], y[j2], y[j]], papeis[j])


for s, lado in ((1, "L"), (-1, "R")):
    cot, pul = B[f"Forearm.{lado}"]
    man = peca(f"Manopla.{lado}", "basalto", rigido(f"Forearm.{lado}"))
    anel_eixo(man, cot, pul, (s, 0, 0), PERFIL_MANOPLA, 8, PAPEIS_MANOPLA, achatar=0.92)
    eixo_f = (pul - cot).normalized()
    for t, direcao in ((0.52, V((s * 0.35, -1, 0))), (0.50, V((s * 1, -0.15, 0)))):
        d = (direcao - eixo_f * direcao.dot(eixo_f)).normalized()
        c = cot.lerp(pul, t) + d * 0.225
        geo.torno(man, c, d, eixo_f, PERFIL_PLACA, n=6, papeis=PAPEIS_PLACA, fase=0.0, achatar=1.35)
    # Fissuras nas placas da manopla.
    bvh_man = man.bvh()
    raio_aleatorio(bvh_man, [(cot.lerp(pul, 0.30) + V((s * 0.05, -0.30, 0)), V((0, 0, -1))),
                             (cot.lerp(pul, 0.40) + V((s * 0.30, 0.10, 0)), V((0, -0.3, -1)))], passos=(2, 3),
                   passo=0.05, largura=0.02, ramo=0.0)
    # Joelheira.
    joelho = B[f"Shin.{lado}"][0]
    jo = peca(f"Joelheira.{lado}", "basalto", rigido(f"Shin.{lado}"))
    geo.torno(jo, joelho + V((0, -0.155, 0.0)), (0, -1, 0.12), (0, 0, 1),
              [(0.0, -0.05), (0.11, -0.05), (0.125, 0.0), (0.115, 0.03), (0.095, 0.035), (0.05, 0.07), (0.0, 0.075)],
              n=6, papeis=PAPEIS_PLACA, fase=0.0)

# =====================================================================================================================
# 6. Punhos fechados (apoiados nos nós): dorso em brasa com chamas, tachas pretas, quatro dedos dobrados e polegar
# =====================================================================================================================
for s, lado in ((1, "L"), (-1, "R")):
    pul, ponta = B[f"Hand.{lado}"]
    e = (ponta - pul).normalized()                      # para a frente e para baixo
    lat = V((s, 0, 0))
    f = e.cross(lat).normalized()                        # dorso da mão (para a frente e para cima)
    if f.y > 0:
        f = -f
    H = rigido(f"Hand.{lado}")
    mao = peca(f"Mao.{lado}", "mao", H)
    aneis, fases = [], []
    for i, (t, rx, ry) in enumerate(((0.0, 0.15, 0.10), (0.12, 0.19, 0.115), (0.24, 0.215, 0.125), (0.31, 0.205,
                                                                                                     0.11))):
        fz = 0.5 * (i % 2)
        aneis.append(geo.anel(pul + e * t, e, lat, rx, ry, 8, fz))
        fases.append(fz)
    geo.loft(mao, aneis, fases, polo_ini=pul - e * 0.04, polo_fim=pul + e * 0.34)
    # Dorso em brasa: faces do dorso pintadas pela normal (papel trocado depois).
    for i, fc in enumerate(mao.f):
        c, n = _centro_normal(mao.v, fc)
        if n.dot(f) > 0.45 and (c - pul).dot(e) < 0.27:
            mao.papeis[i] = "brasa"
    dedos = peca(f"Dedos.{lado}", "mao", H)
    tachas = peca(f"Tachas.{lado}", "preto", H)
    for j, off in enumerate((-0.15, -0.05, 0.05, 0.15)):
        K = pul + e * 0.29 + lat * off + f * 0.02
        r = 0.052 if abs(off) < 0.1 else 0.047
        p1 = K + e * 0.10
        p2 = p1 + (e * 0.25 - f * 0.97).normalized() * 0.10
        p3 = p2 + (-e * 0.75 - f * 0.66).normalized() * 0.07
        geo.prisma(dedos, K - e * 0.03, p1 + e * 0.02, [(0.2, r), (0.8, r)], lados=6, ref=lat, anti=False)
        geo.prisma(dedos, p1 - e * 0.01, p2, [(0.25, r * 0.95), (0.8, r * 0.9)], lados=6, ref=lat, anti=False)
        geo.prisma(dedos, p2 - (p2 - p1).normalized() * 0.01, p3, [(0.3, r * 0.85), (0.8, r * 0.7)], lados=6,
                   ref=lat, anti=False)
        # Tacha preta (quadrada) no nó.
        geo.prisma(tachas, K + f * 0.07, K + f * 0.135, [(0.0, 0.040), (1.0, 0.036)], lados=4, ref=lat, anti=False)
    # Polegar do lado de dentro.
    b0 = pul + e * 0.12 - lat * 0.18 + f * -0.02
    p1 = b0 + (e - lat * 0.4).normalized() * 0.10
    p2 = p1 + (e * 0.5 + lat * 0.8).normalized() * 0.07
    geo.prisma(dedos, b0, p1, [(0.2, 0.05), (0.8, 0.048)], lados=6, ref=f, anti=False)
    geo.prisma(dedos, p1, p2, [(0.2, 0.046), (0.8, 0.04)], lados=6, ref=f, anti=False)
    # Chamas no dorso e no pulso, subindo (cobrem a junta com a manopla).
    chamas = peca(f"Chamas.{lado}", "chama", H)
    chamas_c = peca(f"ChamasClaras.{lado}", "chama_clara", H)
    for j, (off, t, alt) in enumerate(((-0.16, 0.10, 0.17), (-0.08, 0.04, 0.22), (0.0, 0.08, 0.19), (0.08, 0.03, 0.23),
                                       (0.16, 0.10, 0.16), (-0.12, 0.19, 0.12), (0.04, 0.18, 0.13), (0.14, 0.20, 0.11))):
        base = pul + e * t + lat * off + f * 0.09
        d = (V((0, 0, 1)) + f * 0.25 + lat * (off * 0.6)).normalized()
        geo.cristal(chamas, base, base + d * alt, 0.045, lados=4, meio=0.25, ref=lat, achatar=0.55)
        if j < 5:
            geo.cristal(chamas_c, base + f * 0.02, base + f * 0.02 + d * alt * 0.55, 0.028, lados=4, meio=0.3, ref=lat,
                        achatar=0.55)
    # Anel de brasa em volta do pulso, logo abaixo da manopla.
    for k in range(7):
        ang = 2 * math.pi * k / 7
        d_r = (lat * math.cos(ang) + f * math.sin(ang))
        base = pul + e * 0.02 + d_r * 0.15
        geo.cristal(chamas, base, base + (V((0, 0, 1)) + d_r * 0.35).normalized() * 0.12, 0.04, lados=4, meio=0.3,
                    ref=d_r, achatar=0.5)

# =====================================================================================================================
# 7. Vulcões nas costas (cratera acesa e lava escorrendo) e manto de cinza
# =====================================================================================================================
rv = random.Random(11)


def vulcao(nome, base, topo, r_base, r_topo, n=7):
    p = peca(nome, "vulcao", rigido("Chest"))
    base, topo = V(base), V(topo)
    eixo = topo - base
    aneis, fases = [], []
    for i, (t, r) in enumerate(((0.0, r_base), (0.22, r_base * 0.80), (0.55, (r_base + r_topo) * 0.55),
                                (0.85, r_topo * 1.12), (1.0, r_topo))):
        fz = 0.5 * (i % 2)
        anel = geo.anel(base + eixo * t, eixo, (1, 0, 0), r, r, n, fz)
        c = base + eixo * t
        anel = [c + (q - c) * (0.86 + 0.28 * rv.random()) for q in anel]
        aneis.append(anel)
        fases.append(fz)
    ids = geo.loft(p, aneis, fases, polo_ini=base - eixo.normalized() * 0.05)
    # Borda e cratera: anel de dentro rebaixado e fundo aceso.
    topo_ids = ids[-1]
    dentro = [p.vert(topo + (p.v[i] - topo) * 0.62 - eixo.normalized() * 0.03) for i in topo_ids]
    fundo = p.vert(topo - eixo.normalized() * 0.07)
    for k in range(n):
        k2 = (k + 1) % n
        p.face([topo_ids[k], topo_ids[k2], dentro[k2], dentro[k]], "vulcao")
        p.face([dentro[k], dentro[k2], fundo], "cratera")
    # Lava descendo da borda (para a frente e para trás).
    bvh_v = p.bvh()
    lava = peca(nome + "Lava", "lava", rigido("Chest"))
    for ang in (rv.uniform(-0.6, 0.6), math.pi + rv.uniform(-0.5, 0.5), rv.uniform(1.2, 2.0) * (1 if rv.random() < .5
                                                                                                 else -1)):
        d = V((math.sin(ang), -math.cos(ang), 0))
        q0 = topo + d * r_topo * 1.05 - eixo.normalized() * 0.01
        cam = geo.andar_superficie(bvh_v, q0, -eixo, 7, (eixo.length * 0.9) / 7, 0.45, rv)
        geo.fita(lava, cam, [0.03 if i < 2 else max(0.008, 0.03 * (1 - (i - 1) / len(cam))) for i in range(len(cam))],
                 espessura=0.014, saliencia=0.003)
    return p


VULCOES = [("VulcaoL", (0.21, -0.12, 1.58), (0.26, -0.10, 2.27), 0.21, 0.085),
           ("VulcaoR", (-0.23, -0.04, 1.56), (-0.29, -0.01, 2.07), 0.19, 0.08),
           ("VulcaoC", (0.0, 0.18, 1.48), (0.0, 0.28, 1.96), 0.18, 0.095)]
for v in VULCOES:
    vulcao(*v)

# Manto de cinza: placas achatadas assentadas na corcova, em volta das bases (metaball próprio).
CINZAS = []
for x, y, rx, ry in ((0.0, -0.32, 0.20, 0.14), (0.20, -0.30, 0.17, 0.15), (-0.20, -0.30, 0.17, 0.15),
                     (0.36, -0.32, 0.14, 0.13), (-0.36, -0.32, 0.14, 0.13), (0.0, -0.10, 0.18, 0.14),
                     (0.30, -0.08, 0.15, 0.15), (-0.30, -0.08, 0.15, 0.15), (0.12, 0.10, 0.17, 0.14),
                     (-0.14, 0.12, 0.16, 0.13), (0.0, 0.28, 0.14, 0.10)):
    hit = bvh_tronco.ray_cast(V((x, y, 3.0)), V((0, 0, -1)), 5.0)
    if hit[0] is None:
        continue
    n = hit[1] if hit[1].z > 0 else -hit[1]
    CINZAS.append((hit[0] + n * 0.03, n, rx * 1.1, ry * 1.1))
MC = Massa(3.0)
for q, n, rx, ry in CINZAS:
    eixo_x = V((1, 0, 0)) - n * n.x
    MC.elip(q, (rx, ry, 0.08), eixo_x=eixo_x)
v_c, f_c = MC.malha("CinzaMeta", 0.02, 700)
cinza = peca("Cinza", "cinza", pesos_tronco)
cinza.v = list(v_c)
cinza.f = [list(f) for f in f_c]
cinza.papeis = ["cinza"] * len(cinza.f)

# =====================================================================================================================
# 8. Costas: placas hexagonais escuras e pedrinhas
# =====================================================================================================================
PLACAS_COSTAS = [(0.15, 0.70, 0.10), (-0.15, 0.70, 0.10), (0.19, 0.53, 0.095), (-0.19, 0.53, 0.095),
                 (0.10, 0.38, 0.08), (-0.10, 0.38, 0.08)]
for i, (a, b, r) in enumerate(PLACAS_COSTAS):
    am = geo.projetar_dir(bvh_tronco, [(a, b)], DIR_COSTAS)
    if not am:
        continue
    q, n = am[0]
    pl = peca(f"PlacaCostas{i}", "placa", congelar(pesos_corpo, q))
    geo.torno(pl, q - n * 0.02, n, (0, 0, 1), [(0.0, -0.02), (r, -0.02), (r * 1.04, 0.02), (r * 0.7, 0.055),
                                                (0.0, 0.065)], n=6, papeis=["basalto_fundo", "placa", "placa",
                                                                            "placa"], fase=0.0)
am = geo.projetar_dir(bvh_tronco, [(0.0, 0.57)], DIR_COSTAS)
if am:
    q, n = am[0]
    los = peca("LosangoCostas", "magma", congelar(pesos_corpo, q))
    geo.losango(los, q, n, (0, 1, 0.3), 0.05, 0.085, 0.03, 0.02)
for i, (a, b) in enumerate(((0.30, 0.55), (0.34, 0.46), (-0.31, 0.53), (-0.36, 0.44), (0.40, 0.36))):
    am = geo.projetar_dir(bvh_tronco, [(a, b)], DIR_COSTAS)
    if am:
        q, n = am[0]
        pd = peca(f"Pedrinha{i}", "pedrinha", congelar(pesos_corpo, q))
        geo.cristal(pd, q - n * 0.02, q + n * 0.035, 0.03, lados=4, meio=0.5, ref=(0, 0, 1), achatar=0.7, giro=0.5)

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
me = bpy.data.meshes.new("Braseonte")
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

mat = bpy.data.materials.get("Braseonte") or bpy.data.materials.new("Braseonte")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

ob = bpy.data.objects.new("Braseonte", me)
LOW.objects.link(ob)
ob["pecas"] = ",".join(p.nome for p in PECAS)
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
