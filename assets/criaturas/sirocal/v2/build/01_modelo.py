"""Sirocal v2, passo 1: modela o raptor das dunas por código em volta do esqueleto ATUAL (raptor) e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto "raptor" + 18 clipes do sirocal.glb do jogo, sem a malha antiga).
Reexecutável: apaga e refaz a malha "Sirocal" da coleção LOW.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala medida no lado: chão em
y_px 1150 e ~0,0024 m/px (cauda no z ~1,0 do esqueleto, olho a z ~1,54, ponta do focinho a z ~1,43); a junta do
quadril (x_px ~1240) fica no y 0,10 do osso Hips. Daí: focinho em y ~-1,10, crista até z ~1,85, pontas das penas da
cauda em y ~2,0.

Como é feito:
  * Corpo (tronco, pescoço, cauda e pernas) = metaball de elipsoides (coxa de "drumstick", canela, metatarso,
    calcanhar, peito fundo, cauda afinando) convertido em malha e decimado (colapso) para o facetado do conceito.
    Braços (ombro, braço, antebraço, mão) num metaball à parte, para não grudar no peito. Cabeça num metaball fino à
    parte: crânio, focinho comprido e achatado, maxilar, bochechas, sobrancelhas em cunha (bravo) e órbitas cavadas.
    Pesos: osso mais próximo (distância ao segmento dividida pela grossura do osso), misturado só com pai e filhos.
  * Listras: fitas finas sobre a superfície, em cunha (largas no dorso, afinando para os lados), sorteadas com semente
    fixa e com largura, comprimento e curva irregulares; também no pescoço, atrás do olho, nas coxas e por cima da
    cauda. Escamas escuras no metatarso.
  * Penas (lâminas com espessura): crista em leque (três fileiras, pontas ciano), penas da nuca, babado creme nas
    bochechas, gola na base do pescoço, babado creme no peito, asinhas nos antebraços (duas camadas) e leque lateral
    na ponta da cauda (pontas ciano), mais as de baixo da cauda.
  * Olhos (branco, íris marrom, pupila e brilho), narinas, linha da boca; dedos com garras escuras, três dedos nos pés
    e a garra em foice erguida no dedo de dentro.
Cor: só cor de vértice. Alfa = 1 - brilho (toon.gdshader): só as pontas ciano e o brilho do olho acendem.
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

# --- Paleta (sRGB), medida no conceito; escurecida/saturada de propósito: o toon do jogo clareia claros e laranjas --
DOURADO_CLARO = (0.85, 0.63, 0.29)
DOURADO = (0.79, 0.55, 0.23)
DOURADO_MEIO = (0.72, 0.48, 0.19)
DOURADO_ESCURO = (0.64, 0.42, 0.16)
CREME_CLARO = (0.90, 0.82, 0.60)
CREME = (0.84, 0.75, 0.54)
CREME_ESCURO = (0.70, 0.61, 0.44)   # barriga (bege acinzentado na sombra do conceito)
LISTRA = (0.60, 0.30, 0.16)
LISTRA_ESCURA = (0.50, 0.24, 0.13)
CANELA = (0.70, 0.42, 0.20)         # canelas, pés e mãos (laranja amarronzado)
CANELA_ESCURA = (0.54, 0.30, 0.15)
MASCARA = (0.66, 0.38, 0.18)        # dorso do focinho e sobrancelha
MASCARA_ESCURA = (0.50, 0.27, 0.13)
GARRA = (0.24, 0.16, 0.12)
GARRA_CLARA = (0.38, 0.27, 0.20)
CIANO = (0.20, 0.72, 0.80)
CIANO_CLARO = (0.36, 0.82, 0.88)
OLHO_BRANCO = (0.93, 0.91, 0.84)
IRIS = (0.42, 0.22, 0.10)
PUPILA = (0.07, 0.05, 0.04)
BOCA = (0.30, 0.15, 0.09)


def F(rgb, brilho=0.0, liso=False):
    """Papel fixo de face: (cor sRGB, brilho, sombreamento liso?)."""
    return (tuple(rgb), brilho, liso)


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def escurecer(rgb, k=0.8):
    return tuple(x * k for x in rgb)


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def _tom(v, tons):
    for limite, tom in tons[:-1]:
        if v < limite:
            return tom
    return tons[-1][1]


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


# --- Pesos: osso mais próximo (pela grossura) misturado com o pai e os filhos ---------------------------------------
RAIO_OSSO = {"Hips": 0.20, "Spine": 0.24, "Chest": 0.22, "Neck": 0.10, "Head": 0.13, "UpperArm": 0.06,
             "Forearm": 0.05, "Hand": 0.05, "Thigh": 0.14, "Shin": 0.07, "Foot": 0.05, "Toe": 0.05,
             "Tail1": 0.13, "Tail2": 0.10, "Tail3": 0.075, "Tail4": 0.055, "Tail5": 0.04}
MARGEM = 0.5
BRACOS = [o for o in OSSOS if o.split(".")[0] in ("UpperArm", "Forearm", "Hand")]
SEM_BRACOS = [o for o in OSSOS if o not in BRACOS]


def dist_seg(q, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (q - a).dot(ab) / ab.length_squared))
    return (q - (a + ab * t)).length


def pesos_osso(q, permitidos):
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


def pesos_corpo(q):
    return pesos_osso(q, SEM_BRACOS)


def pesos_braco(q):
    lado = "L" if q.x > 0 else "R"
    return pesos_osso(q, ["Chest", f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}"])


def osso_dominante(w):
    return max(w.items(), key=lambda kv: kv[1])[0]


# --- Metaball -> malha decimada ---------------------------------------------------------------------------------------
def _k(rigidez):
    return math.sqrt(1 - (0.6 / rigidez) ** (1 / 3))


class Massa:
    """Elementos de metaball com tamanhos VISÍVEIS (semi-eixos)."""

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

    def fuso(self, a, b, ra, rb, passos, achatar=1.0, rig=None):
        """Sequência de elipsoides de a até b com raio de ra a rb (membro/cauda afinando). `achatar` = largura/altura."""
        a, b = V(a), V(b)
        d = b - a
        meio = d.length / passos
        for i in range(passos + 1):
            t = i / passos
            r = ra + (rb - ra) * t
            self.elip(a + d * t, (meio * 1.3, r * achatar, r), eixo_x=d, rig=rig)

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


def centro_normal(vs, f):
    a, b, c = (vs[i] for i in f[:3])
    return (a + b + c) / 3, (b - a).cross(c - a).normalized()


# --- Penas: lâmina fechada com espessura, largura por estações e cor por faixas ---------------------------------------
PONTA = [(0.0, 0.40), (0.30, 1.0), (0.66, 0.70), (1.0, 0.05)]       # pena de ponta fina (crista, cauda, braço)
CURTA = [(0.0, 0.55), (0.40, 1.0), (1.0, 0.08)]                       # pena curta (babados, gola, coberteiras)


def pena(p, raiz, direcao, normal, comp, larg, esp, est, bandas, curva=0.0, torcao=0.0):
    """Lâmina de pena: raiz -> raiz + direcao*comp; largura `larg` x fração das estações `est` [(t, w)]; espessura
    `esp` afinando para a ponta, na direção `normal` (lado "de cima"). `bandas` = [(t_fim, cor_cima, cor_baixo,
    brilho)]. `curva` dobra a pena para o lado de baixo; `torcao` gira a lâmina em volta do eixo (rad)."""
    d = V(direcao).normalized()
    n = V(normal) - d * V(normal).dot(d)
    if n.length < 1e-6:
        n = d.orthogonal()
    n.normalize()
    lat = d.cross(n).normalized()
    if torcao:
        n, lat = (n * math.cos(torcao) + lat * math.sin(torcao)), (lat * math.cos(torcao) - n * math.sin(torcao))
    ts = sorted(set([round(t, 4) for t, _w in est] + [round(b[0], 4) for b in bandas if 0 < b[0] < 1]))

    def largura(t):
        for i in range(len(est) - 1):
            (t0, w0), (t1, w1) = est[i], est[i + 1]
            if t <= t1 + 1e-6:
                return w0 + (w1 - w0) * (t - t0) / max(1e-6, t1 - t0)
        return est[-1][1]
    aneis = []
    for t in ts:
        w = larg * largura(t) * 0.5
        h = esp * (1.0 - 0.75 * t) * 0.5
        c = V(raiz) + d * (comp * t) - n * (curva * comp * t * t)
        aneis.append([p.vert(c + lat * w + n * h), p.vert(c - lat * w + n * h), p.vert(c - lat * w - n * h),
                      p.vert(c + lat * w - n * h)])

    def banda(t):
        for b in bandas:
            if t <= b[0] + 1e-6:
                return b
        return bandas[-1]
    for i in range(len(ts) - 1):
        _t, cima, baixo, br = banda((ts[i] + ts[i + 1]) * 0.5)
        a, b = aneis[i], aneis[i + 1]
        p.face([a[0], a[1], b[1], b[0]], F(cima, br))
        p.face([a[3], b[3], b[2], a[2]], F(baixo, br))
        borda = F(escurecer(mistura(cima, baixo, 0.5), 0.9), br)
        p.face([a[1], a[2], b[2], b[1]], borda)
        p.face([a[0], b[0], b[3], a[3]], borda)
    _t, cima, baixo, br = banda(0.0)
    p.face(aneis[0], F(baixo, br))
    _t, cima, baixo, br = banda(1.0)
    p.face(list(reversed(aneis[-1])), F(baixo, br))


def faixas_ciano(base=DOURADO_MEIO, meio=DOURADO_CLARO, t_meio=0.38, t_ciano=0.66):
    return [(t_meio, base, escurecer(base, 0.92), 0.0), (t_ciano, meio, escurecer(meio, 0.9), 0.0),
            (1.0, CIANO, CIANO_CLARO, 0.22)]


def faixas_lisas(base, ponta, t=0.5):
    return [(t, base, escurecer(base, 0.9), 0.0), (1.0, ponta, escurecer(ponta, 0.9), 0.0)]


def elipsoide(p, centro, eixo, ref, r_eixo, r_ref, r_lado, n=10, m=5, papel=None):
    c, e = V(centro), V(eixo).normalized()
    aneis = []
    for k in range(1, m):
        a = math.pi * k / m
        z = -math.cos(a)
        s = math.sin(a)
        aneis.append(geo.anel(c + e * (z * r_eixo), e, ref, r_ref * s, r_lado * s, n))
    geo.loft(p, aneis, [0.0] * len(aneis), polo_ini=c - e * r_eixo, polo_fim=c + e * r_eixo, papel=papel)


# =====================================================================================================================
# 1. Corpo: tronco, pescoço, cauda e pernas (metaball)
# =====================================================================================================================
M = Massa(3.0)
# Tronco: bacia, barriga funda, peito, base do pescoço.
M.elip((0, 0.14, 1.00), (0.16, 0.24, 0.16))
M.elip((0, -0.16, 0.97), (0.185, 0.30, 0.215))
M.elip((0, -0.40, 1.01), (0.165, 0.17, 0.20))
M.elip((0, -0.47, 1.13), (0.14, 0.12, 0.13))
M.elip((0, -0.05, 1.11), (0.15, 0.25, 0.10))          # lombo um pouco mais alto
# Pescoço em S: base grossa, garganta, e o alto que entra na cabeça.
M.capsula((0, -0.50, 1.18), (0, -0.62, 1.36), 0.095)
M.elip((0, -0.60, 1.25), (0.092, 0.11, 0.13))
M.capsula((0, -0.62, 1.36), (0, -0.70, 1.48), 0.072)
# Cauda: afina e sobe um pouco; mais alta que larga.
TAIL = [(0.22, 1.00, 0.135), (0.48, 0.99, 0.11), (0.78, 1.00, 0.08), (1.06, 1.02, 0.06), (1.32, 1.04, 0.045),
        (1.56, 1.06, 0.032), (1.76, 1.08, 0.018)]
for (y0, z0, r0), (y1, z1, r1) in zip(TAIL, TAIL[1:]):
    M.fuso((0, y0, z0), (0, y1, z1), r0, r1, 3, achatar=0.85)


def cauda_z(y):
    for (y0, z0, r0), (y1, z1, r1) in zip(TAIL, TAIL[1:]):
        if y <= y1:
            t = max(0.0, (y - y0) / (y1 - y0))
            return z0 + (z1 - z0) * t, r0 + (r1 - r0) * t
    return TAIL[-1][1], TAIL[-1][2]


# Pernas: coxa de "drumstick", canela com panturrilha, calcanhar, metatarso fino e almofada do pé.
for s in (1, -1):
    quadril, joelho = B["Thigh.L" if s > 0 else "Thigh.R"]
    calc = B["Foot.L" if s > 0 else "Foot.R"][0]
    pe = B["Foot.L" if s > 0 else "Foot.R"][1]
    M.elip((s * 0.17, 0.05, 0.87), (0.095, 0.16, 0.19))
    M.capsula(V((s * 0.175, 0.0, 0.80)), joelho + V((0, -0.01, 0)), 0.072)
    M.fuso(joelho, calc, 0.068, 0.048, 4, achatar=0.85)
    M.elip(joelho.lerp(calc, 0.3) + V((0, 0.02, 0.0)), (0.052, 0.065, 0.10))
    M.bola(calc + V((0, 0.012, 0)), 0.05)
    M.fuso(calc, pe + V((0, 0, 0.01)), 0.042, 0.036, 4, achatar=0.9)
    M.elip(pe + V((0, -0.035, -0.02)), (0.055, 0.08, 0.035))

v_corpo, f_corpo = M.malha("CorpoMeta", 0.018, 3200)


def cor_corpo(n, c):
    w = pesos_corpo(c)
    o = osso_dominante(w)
    base = o.split(".")[0]
    h = _hash(c)
    if base in ("Foot", "Toe"):
        if n.y < -0.25 and int((c.z + 0.013) / 0.034) % 2 == 0:
            return F(CANELA_ESCURA)  # escamas do metatarso
        return F(CANELA if n.z > -0.3 else CANELA_ESCURA)
    if base == "Shin":
        if n.y > 0.35 and c.z < 0.62:
            return F(CREME if n.z > -0.2 else CREME_ESCURO)  # atrás da canela, claro como nas costas do conceito
        k = (0.62 - c.z) / 0.26
        return F(mistura(DOURADO if n.z > -0.1 else DOURADO_MEIO, CANELA, k))
    # Barriga e garganta.
    if base in ("Neck", "Chest", "Head") and n.y < -0.30 and abs(n.x) < 0.80 and c.z > 0.92:
        return F(CREME_CLARO if (n.z > 0.0 or h > 0.6) else CREME)
    if n.z < -0.55:
        return F(CREME_ESCURO)
    if n.z < -0.22 and base not in ("Thigh",):
        return F(CREME if h > 0.35 else CREME_ESCURO)
    if base == "Thigh" and (n.x * c.x < -0.02 or n.z < -0.4):
        return F(DOURADO_ESCURO)  # dentro da coxa
    v = 0.55 * n.z + 0.35 * (c.z - 0.95) + (h - 0.5) * 0.32
    return F(_tom(v, ((-0.28, DOURADO_ESCURO), (-0.02, DOURADO_MEIO), (0.24, DOURADO), (9, DOURADO_CLARO))))


corpo = peca("Corpo", cor_corpo, pesos_corpo)
corpo.v = list(v_corpo)
corpo.f = [list(f) for f in f_corpo]
corpo.papeis = [cor_corpo] * len(corpo.f)
bvh_corpo = corpo.bvh()

# =====================================================================================================================
# 2. Braços (metaball à parte): ombro, braço com bíceps, antebraço, mão larga
# =====================================================================================================================
MB = Massa(3.0)
for s, lado in ((1, "L"), (-1, "R")):
    omb, cot = B[f"UpperArm.{lado}"]
    pul, ponta = B[f"Hand.{lado}"]
    MB.bola(omb + V((-s * 0.01, -0.01, 0.0)), 0.075)
    MB.fuso(omb, cot, 0.06, 0.048, 3)
    MB.elip(omb.lerp(cot, 0.45) + V((s * 0.005, -0.015, 0)), (0.05, 0.045, 0.075))
    MB.fuso(cot, pul, 0.046, 0.036, 3)
    MB.elip(pul.lerp(ponta, 0.35), (0.045, 0.05, 0.045))
v_br, f_br = MB.malha("BracosMeta", 0.012, 900)


def cor_braco(n, c):
    o = osso_dominante(pesos_braco(c)).split(".")[0]
    h = _hash(c)
    if o == "Hand":
        return F(CANELA if n.z > -0.2 or h > 0.5 else CANELA_ESCURA)
    if o == "Forearm":
        return F(mistura(DOURADO, CANELA, 0.45) if n.z > -0.2 else CANELA_ESCURA)
    v = 0.5 * n.z + (h - 0.5) * 0.3
    return F(_tom(v, ((-0.2, DOURADO_MEIO), (0.2, DOURADO), (9, DOURADO_CLARO))))


bracos = peca("Bracos", cor_braco, pesos_braco)
bracos.v = list(v_br)
bracos.f = [list(f) for f in f_br]
bracos.papeis = [cor_braco] * len(bracos.f)

# =====================================================================================================================
# 3. Cabeça (metaball fino): crânio, focinho comprido, maxilar, bochechas, sobrancelhas em cunha, órbitas
# =====================================================================================================================
MH = Massa(3.0)
MH.elip((0, -0.785, 1.535), (0.092, 0.13, 0.085))                      # crânio
MH.elip((0, -0.70, 1.50), (0.078, 0.08, 0.080))                        # nuca
MH.elip((0, -0.875, 1.530), (0.062, 0.07, 0.052))                      # entre os olhos (rosto comprido)
MH.elip((0, -0.955, 1.478), (0.15, 0.044, 0.054), eixo_x=(0, 1, 0.22))  # focinho estreito (desce para a ponta)
MH.elip((0, -0.870, 1.402), (0.15, 0.042, 0.030), eixo_x=(0, 1, 0.12))  # maxilar
MH.elip((0, -0.75, 1.385), (0.060, 0.07, 0.05))                       # garganta sob a mandíbula
for s in (1, -1):
    MH.elip((s * 0.058, -0.755, 1.445), (0.048, 0.075, 0.062))         # bochecha
    MH.bola((s * 0.082, -0.862, 1.545), 0.034, neg=True, rig=4.0)  # órbita
    MH.elip((s * 0.030, -0.99, 1.505), (0.08, 0.016, 0.014), eixo_x=(0, 1, 0.3), rig=4.0)  # quilha do focinho
v_cab, f_cab = MH.malha("CabecaMeta", 0.009, 1000)

Y_OLHO = -0.855


def cor_cabeca(n, c):
    h = _hash(c)
    boca_z = 1.418 + (c.y + 1.09) * 0.04
    if c.z < boca_z - 0.004:
        return F(CREME_CLARO if n.z > -0.4 else CREME)  # mandíbula e lábio de baixo
    if c.z < boca_z + 0.022 and c.y < -0.80 and abs(n.x) > 0.35:
        return F(CREME_CLARO)  # lábio de cima claro
    if c.y > -0.72 and n.z < -0.2:
        return F(CREME)
    # Máscara escura no dorso do focinho e na testa, entre as sobrancelhas.
    if c.y < -0.82 and (n.z > 0.45 or (abs(c.x) < 0.035 and n.y < -0.3)):
        return F(MASCARA if h > 0.25 else MASCARA_ESCURA)
    if abs(c.y - Y_OLHO) < 0.05 and c.z > 1.56 and abs(c.x) > 0.04:
        return F(MASCARA_ESCURA)  # sobrancelha
    v = 0.5 * n.z + (h - 0.5) * 0.35
    return F(_tom(v, ((-0.15, DOURADO_MEIO), (0.25, DOURADO), (9, DOURADO_CLARO))))


cabeca = peca("Cabeca", cor_cabeca, rigido("Head"))
cabeca.v = list(v_cab)
cabeca.f = [list(f) for f in f_cab]
cabeca.papeis = [cor_cabeca] * len(cabeca.f)
bvh_cab = cabeca.bvh()

# Olhos (branco, íris marrom, pupila e brilho), virados para o lado e para a frente.
for s, lado in ((1, "L"), (-1, "R")):
    fora = V((s * 0.64, -0.75, 0.10)).normalized()
    alvo = V((s * 0.068, Y_OLHO - 0.006, 1.545))
    hit = bvh_cab.ray_cast(alvo + fora * 0.4, -fora, 1.0)[0] or alvo
    olho = peca(f"Olho.{lado}", F(OLHO_BRANCO, 0.0, True), rigido("Head"))
    elipsoide(olho, hit - fora * 0.002, fora, (0, 0, 1), 0.017, 0.031, 0.037, n=10, m=5)
    iris = peca(f"Iris.{lado}", F(IRIS, 0.0, True), rigido("Head"))
    elipsoide(iris, hit + fora * 0.011 + V((0, -0.006, 0)), fora, (0, 0, 1), 0.006, 0.023, 0.021, n=8, m=4)
    pup = peca(f"Pupila.{lado}", F(PUPILA, 0.0, True), rigido("Head"))
    elipsoide(pup, hit + fora * 0.015 + V((0, -0.008, 0)), fora, (0, 0, 1), 0.004, 0.014, 0.012, n=8, m=3)
    brilho = peca(f"BrilhoOlho.{lado}", F((1, 1, 1), 0.5, True), rigido("Head"))
    elipsoide(brilho, hit + fora * 0.019 + V((0, -0.014, 0.010)), fora, (0, 0, 1), 0.002, 0.006, 0.006, n=6, m=3)
    # Sobrancelha em cunha (prisma facetado escuro): baixa na frente e por dentro, alta atrás e por fora (bravo).
    def cor_sobr(n, c):
        return F(MASCARA if n.z > 0.35 else MASCARA_ESCURA)
    sob = peca(f"Sobrancelha.{lado}", cor_sobr, rigido("Head"))
    geo.prisma(sob, (s * 0.030, -0.915, 1.572), (s * 0.112, -0.800, 1.598),
               [(0.12, 0.016), (0.5, 0.022), (0.88, 0.013)], lados=4, ref=(0, -0.2, 1), papel=cor_sobr,
               achatar=0.55, anti=False)
    # Narina.
    nar = peca(f"Narina.{lado}", F(BOCA), rigido("Head"))
    q, nn, _i, _d = bvh_cab.ray_cast(V((s * 0.026, -1.4, 1.58)), V((0, 1, -0.35)).normalized(), 1.0)
    if q is not None:
        geo.losango(nar, q, nn, (0, -0.3, 1), 0.012, 0.007, 0.006, 0.01)
    # Linha da boca: do focinho até embaixo do olho, subindo um pouco no fim.
    boca = peca(f"Boca.{lado}", F(BOCA), rigido("Head"))
    linha = [(-1.088, 1.428), (-1.05, 1.418), (-0.98, 1.414), (-0.91, 1.414), (-0.84, 1.420), (-0.79, 1.433),
             (-0.765, 1.448)]
    am = geo.projetar(bvh_cab, geo.densificar(linha, 0.02), "+X" if s > 0 else "-X", None)
    geo.fita(boca, am, [0.008 if i in (0, len(am) - 1) else 0.012 for i in range(len(am))], espessura=0.008,
             saliencia=0.002, papel=F(BOCA))

# Listras atrás do olho (duas, em cunha).
listras_cab = peca("ListrasCabeca", F(LISTRA), rigido("Head"))
for s in (1, -1):
    for linha, larg in (([(-0.80, 1.585), (-0.76, 1.575), (-0.72, 1.545), (-0.69, 1.52)], 0.020),
                        ([(-0.775, 1.53), (-0.74, 1.515), (-0.705, 1.49)], 0.016)):
        am = geo.projetar(bvh_cab, geo.densificar(linha, 0.015), "+X" if s > 0 else "-X", None)
        if len(am) >= 2:
            geo.fita(listras_cab, am, [larg * (1 - 0.8 * i / (len(am) - 1)) + 0.002 for i in range(len(am))],
                     espessura=0.008, saliencia=0.002, papel=F(LISTRA))

# --- Crista: leque de penas em três fileiras, varridas para trás; pontas ciano nas compridas ------------------------
crista = peca("Crista", F(DOURADO), rigido("Head"))


def direcao(elev, abre, s=1):
    e, a = math.radians(elev), math.radians(abre)
    return V((s * math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)))


CRISTA = [  # (x, y, z da raiz, elevação, abertura, comprimento, largura, ciano?)
    (0.0, -0.875, 1.595, 60, 0, 0.14, 0.060, False),
    (0.0, -0.820, 1.615, 46, 0, 0.27, 0.068, True),
    (0.0, -0.760, 1.615, 33, 0, 0.37, 0.072, True),
    (0.0, -0.700, 1.600, 19, 0, 0.40, 0.068, True),
    (0.0, -0.655, 1.575, 6, 0, 0.30, 0.060, False),
    (0.040, -0.830, 1.600, 50, 14, 0.20, 0.058, False),
    (0.045, -0.780, 1.600, 36, 18, 0.30, 0.064, True),
    (0.050, -0.720, 1.590, 22, 22, 0.32, 0.064, False),
    (0.065, -0.760, 1.575, 26, 34, 0.20, 0.058, True),
]
for x, y, z, elev, abre, comp, larg, ciano in CRISTA:
    for s in ((1,) if x == 0 else (1, -1)):
        d = direcao(elev, abre, s)
        nrm = V((0, 0, 1)).cross(d)
        if nrm.length < 1e-4:
            nrm = V((1, 0, 0))
        bandas = faixas_ciano(DOURADO_MEIO, DOURADO_CLARO) if ciano else faixas_lisas(DOURADO_MEIO, DOURADO_CLARO)
        pena(crista, (s * x, y, z), d, nrm, comp, larg, 0.022, PONTA, bandas, curva=-0.06)

# Penas da nuca (descem pela nuca, por cima do pescoço) e babado creme nas bochechas.
nuca = peca("Nuca", F(DOURADO), rigido("Head"))
for x, y, z, elev, abre, comp, ciano in ((0.0, -0.66, 1.53, -8, 0, 0.22, True), (0.04, -0.68, 1.50, -14, 22, 0.20, False),
                                         (0.05, -0.69, 1.46, -22, 38, 0.17, True)):
    for s in ((1,) if x == 0 else (1, -1)):
        d = direcao(elev, abre, s)
        nrm = V((0, 0, 1)) - d * d.z
        pena(nuca, (s * x, y, z), d, nrm, comp, 0.06, 0.02, PONTA,
             faixas_ciano(DOURADO_ESCURO, DOURADO_MEIO) if ciano else faixas_lisas(DOURADO_ESCURO, DOURADO), curva=0.05)
babado = peca("Babado", F(CREME), rigido("Head"))
for s in (1, -1):
    for dz, comp, abre in ((0.03, 0.09, 50), (-0.01, 0.11, 46), (-0.05, 0.09, 38)):
        raiz = V((s * 0.08, -0.735, 1.445 + dz))
        d = direcao(-25 + dz * 250, abre, s)
        pena(babado, raiz, d, V((0, 0, 1)), comp, 0.065, 0.016, CURTA, faixas_lisas(CREME, CREME_CLARO), curva=0.03)

# =====================================================================================================================
# 4. Penas do corpo: gola na base do pescoço, babado creme no peito
# =====================================================================================================================
for s in (1, -1):
    for i, (y, z, elev, abre, comp) in enumerate(((-0.55, 1.29, -22, 62, 0.13), (-0.51, 1.21, -38, 62, 0.15),
                                                  (-0.47, 1.13, -52, 55, 0.13))):
        am = bvh_corpo.ray_cast(V((s * 0.5, y, z)), V((-s, 0, 0)), 1.0)
        if am[0] is None:
            continue
        raiz = am[0] - V((s * 0.01, 0, 0))
        d = direcao(elev, abre, s)
        g = peca(f"Gola{i}.{'L' if s > 0 else 'R'}", F(DOURADO), congelar(pesos_corpo, raiz))
        pena(g, raiz, d, V((0, 0, 1)) - d * d.z, comp, 0.075, 0.018, CURTA,
             faixas_lisas(DOURADO_MEIO, DOURADO_CLARO if i % 2 else DOURADO), curva=0.03)
# Tufo no dorso da base do pescoço (visto de costas).
for i, (x, z, comp) in enumerate(((0.0, 1.30, 0.15), (0.05, 1.27, 0.12), (-0.05, 1.27, 0.12))):
    am = bvh_corpo.ray_cast(V((x, -0.50, 2.0)), V((0, 0, -1)), 3.0)
    if am[0] is None:
        continue
    raiz = am[0] - V((0, 0, 0.01))
    d = V((x * 2, 0.85, 0.35)).normalized()
    t = peca(f"Tufo{i}", F(DOURADO), congelar(pesos_corpo, raiz))
    pena(t, raiz, d, V((0, 0, 1)), comp, 0.065, 0.018, CURTA, faixas_lisas(DOURADO_ESCURO, DOURADO_MEIO), curva=0.04)
# Babado creme do peito: penas curtas apontando para baixo, borda serrilhada (frente e lado do conceito).
for i, (x, z, comp) in enumerate(((0.0, 1.03, 0.13), (0.055, 1.05, 0.12), (-0.055, 1.05, 0.12), (0.10, 1.09, 0.10),
                                  (-0.10, 1.09, 0.10), (0.03, 1.16, 0.09), (-0.03, 1.16, 0.09))):
    am = bvh_corpo.ray_cast(V((x, -1.5, z)), V((0, 1, 0)), 2.0)
    if am[0] is None:
        continue
    nn = am[1] if am[1].y < 0 else -am[1]
    raiz = am[0] + nn * 0.004
    d = (V((x * 0.8, -0.25, -1)) - nn * V((x * 0.8, -0.25, -1)).dot(nn) * 0.6).normalized()
    pc = peca(f"Peito{i}", F(CREME), congelar(pesos_corpo, raiz))
    pena(pc, raiz, d, nn, comp, 0.05, 0.014, CURTA, faixas_lisas(CREME_CLARO, CREME), curva=-0.05)

# =====================================================================================================================
# 5. Braços: asinhas de penas (duas camadas), dedos e garras
# =====================================================================================================================
for s, lado in ((1, "L"), (-1, "R")):
    omb, cot = B[f"UpperArm.{lado}"]
    pul, ponta = B[f"Hand.{lado}"]
    FA = rigido(f"Forearm.{lado}")
    asa = peca(f"PenasBraco.{lado}", F(DOURADO), FA)
    cob = peca(f"CobBraco.{lado}", F(DOURADO), FA)
    # Fileira de baixo (compridas, ponta ciano): leque do horizontal para trás até para baixo.
    for k in range(6):
        u = k / 5
        raiz = cot.lerp(pul, 0.05 + 0.85 * u) + V((s * 0.035, 0.02, 0.0))
        d = V((s * 0.55, 0.85 - 0.55 * u, 0.15 - 0.95 * u)).normalized()
        comp = 0.17 + 0.05 * math.sin(math.pi * u)
        pena(asa, raiz, d, V((0, 0, 1)).cross(d) * -s, comp, 0.055, 0.016, PONTA,
             faixas_ciano(DOURADO_MEIO, DOURADO_CLARO, 0.35, 0.68), curva=0.04, torcao=0.15 * s)
    # Coberteiras (curtas, sem ciano) por cima, na raiz.
    for k in range(4):
        u = (k + 0.5) / 4
        raiz = cot.lerp(pul, 0.05 + 0.8 * u) + V((s * 0.045, 0.0, 0.01))
        d = V((s * 0.6, 0.7 - 0.5 * u, 0.1 - 0.8 * u)).normalized()
        pena(cob, raiz, d, V((0, 0, 1)).cross(d) * -s, 0.10, 0.06, 0.02, CURTA,
             faixas_lisas(DOURADO, DOURADO_CLARO), curva=0.03)
    # Penas curtas na parte de trás do braço (entre ombro e cotovelo).
    for k in range(2):
        raiz = omb.lerp(cot, 0.45 + 0.3 * k) + V((s * 0.04, 0.03, 0))
        d = V((s * 0.5, 0.8, -0.2 - 0.3 * k)).normalized()
        pb = peca(f"PenasOmbro{k}.{lado}", F(DOURADO), rigido(f"UpperArm.{lado}"))
        pena(pb, raiz, d, V((0, 0, 1)).cross(d) * -s, 0.10, 0.055, 0.018, CURTA,
             faixas_lisas(DOURADO_MEIO, DOURADO), curva=0.03)
    # Dedos: três, compridos, pendendo para baixo, com garras escuras curvas.
    e = (ponta - pul).normalized()
    lat = V((1, 0, 0))
    dedos = peca(f"Dedos.{lado}", F(CANELA), rigido(f"Hand.{lado}"))
    garras = peca(f"GarrasMao.{lado}", F(GARRA), rigido(f"Hand.{lado}"))
    for j, off in enumerate((-0.028, 0.0, 0.028)):
        b0 = pul.lerp(ponta, 0.55) + lat * off
        d1 = (e + V((off * 2.5, 0, -0.5))).normalized()
        p1 = b0 + d1 * (0.085 if j != 1 else 0.10)
        d2 = (d1 + V((0, 0.35, -0.9))).normalized()
        p2 = p1 + d2 * 0.06
        geo.prisma(dedos, b0, p1 + d1 * 0.01, [(0.15, 0.019), (0.85, 0.016)], lados=6, ref=lat, anti=False,
                   papel=F(CANELA))
        geo.prisma(dedos, p1 - d1 * 0.008, p2, [(0.2, 0.015), (0.8, 0.013)], lados=6, ref=lat, anti=False,
                   papel=F(CANELA_ESCURA))
        geo.cone(garras, p2 - d2 * 0.008, p2 + (d2 + V((0, 0.5, -0.2))).normalized() * 0.055, 0.013, lados=5,
                 ref=lat, curva=(0, 0.025, 0.0), aneis=3, papel=F(GARRA))

# =====================================================================================================================
# 6. Pés: três dedos para a frente com garras e a garra em foice erguida no dedo de dentro
# =====================================================================================================================
for s, lado in ((1, "L"), (-1, "R")):
    pe0, pe1 = B[f"Foot.{lado}"]
    t0, t1 = B[f"Toe.{lado}"]
    TO = rigido(f"Toe.{lado}")
    FT = rigido(f"Foot.{lado}")
    dedos = peca(f"DedosPe.{lado}", F(CANELA), TO)
    garras = peca(f"GarrasPe.{lado}", F(GARRA), TO)
    raiz0 = pe1 + V((0, -0.03, -0.015))
    for j, (abre, comp, r) in enumerate(((-22, 0.20, 0.026), (0, 0.24, 0.029), (26, 0.18, 0.025))):
        a = math.radians(abre) * s
        d = V((math.sin(a), -math.cos(a), -0.08)).normalized()
        b0 = raiz0 + V((s * 0.015 * (j - 1), 0, 0))
        p1 = b0 + d * comp * 0.55
        p2 = b0 + d * comp + V((0, 0, -0.01))
        geo.prisma(dedos, b0, p1 + d * 0.01, [(0.15, r), (0.85, r * 0.9)], lados=6, ref=(0, 0, 1), anti=False,
                   papel=F(CANELA))
        geo.prisma(dedos, p1 - d * 0.01, p2, [(0.2, r * 0.9), (0.8, r * 0.78)], lados=6, ref=(0, 0, 1), anti=False,
                   papel=F(CANELA_ESCURA))
        geo.cone(garras, p2 - d * 0.012, p2 + d * 0.045 + V((0, 0, -0.03)), r * 0.62, lados=5, ref=(0, 0, 1),
                 curva=(0, 0, -0.012), aneis=3, papel=F(GARRA))
    # Garra em foice: dedo de dentro erguido, garra grande curva para cima e para a frente.
    base = pe1 + V((-s * 0.045, 0.02, 0.01))
    p1 = base + V((-s * 0.012, -0.05, 0.05))
    dedo2 = peca(f"DedoFoice.{lado}", F(CANELA_ESCURA), TO)
    geo.prisma(dedo2, base, p1, [(0.2, 0.024), (0.8, 0.02)], lados=6, ref=(0, 0, 1), anti=False, papel=F(CANELA_ESCURA))
    foice = peca(f"Foice.{lado}", F(GARRA), TO)
    geo.cone(foice, p1 - V((0, -0.01, 0.01)), p1 + V((0, -0.06, 0.07)), 0.022, lados=6, ref=(1, 0, 0),
             curva=(0, -0.055, -0.035), aneis=4, papel=F(GARRA))
    # Dedo de trás (curto) no calcanhar do pé.
    tras = peca(f"DedoTras.{lado}", F(CANELA_ESCURA), FT)
    b0 = pe1 + V((-s * 0.02, 0.03, 0.02))
    geo.prisma(tras, b0, b0 + V((-s * 0.02, 0.05, -0.02)), [(0.2, 0.016), (0.8, 0.012)], lados=5, ref=(0, 0, 1),
               anti=False, papel=F(CANELA_ESCURA))
    geo.cone(garras, b0 + V((-s * 0.02, 0.045, -0.02)), b0 + V((-s * 0.025, 0.08, -0.04)), 0.011, lados=5,
             ref=(0, 0, 1), aneis=2, papel=F(GARRA))

# =====================================================================================================================
# 7. Cauda: leque lateral de penas na ponta (pontas ciano) e penas de baixo
# =====================================================================================================================
for s in (1, -1):
    for k in range(7):
        y = 1.00 + k * 0.115
        zc, r = cauda_z(y)
        raiz = V((s * r * 0.55, y, zc - r * 0.15))
        abre = 62 - 8 * k
        d = direcao(-10 - 2 * k, abre, s)
        comp = 0.17 + 0.03 * k
        pc = peca(f"PenaCauda{k}.{'L' if s > 0 else 'R'}", F(DOURADO), congelar(pesos_corpo, raiz))
        pena(pc, raiz, d, V((0, 0, 1)), comp, 0.07, 0.02, PONTA,
             faixas_ciano(DOURADO_MEIO, DOURADO_CLARO, 0.35, 0.62), curva=0.05, torcao=0.55 * s)
    # Penas de baixo (aparecem de lado, pendendo atrás da cauda).
    for k in range(3):
        y = 1.18 + k * 0.17
        zc, r = cauda_z(y)
        raiz = V((s * r * 0.3, y, zc - r * 0.7))
        d = direcao(-42 + 8 * k, 18, s)
        comp = 0.15 + 0.04 * k
        pc = peca(f"PenaCaudaBaixo{k}.{'L' if s > 0 else 'R'}", F(DOURADO), congelar(pesos_corpo, raiz))
        pena(pc, raiz, d, V((s, 0, 0)), comp, 0.06, 0.018, PONTA,
             faixas_ciano(DOURADO_ESCURO, DOURADO_MEIO, 0.35, 0.66), curva=0.04)
zc, r = cauda_z(1.72)
pc = peca("PenaCaudaPonta", F(DOURADO), congelar(pesos_corpo, V((0, 1.72, zc))))
pena(pc, V((0, 1.70, zc)), V((0, 1, -0.06)), V((0, 0, 1)), 0.34, 0.075, 0.02, PONTA,
     faixas_ciano(DOURADO_MEIO, DOURADO_CLARO, 0.35, 0.62), curva=0.03)

# =====================================================================================================================
# 8. Listras finas e irregulares (fitas em cunha sobre a superfície), sorteadas com semente fixa
# =====================================================================================================================
listras = peca("Listras", F(LISTRA), pesos_corpo)
rnd = random.Random(23)


def andar(bvh, q0, d0, passos, passo, giro, parar_ventre=True):
    cam = geo.andar_superficie(bvh, q0, d0, passos, passo, giro, rnd)
    if parar_ventre:
        corte = len(cam)
        for i, (_q, n) in enumerate(cam):
            if n.z < -0.25:
                corte = i
                break
        cam = cam[:corte]
    return cam


def cunha(cam, larg):
    n = len(cam)
    return [max(0.005, larg * (1 - (i / max(1, n - 1)) ** 0.8) + 0.003) for i in range(n)]


def listra(bvh, q0, d0, passos, passo, larg, giro=0.22, papel=None):
    cam = andar(bvh, q0, d0, passos, passo, giro)
    if len(cam) >= 2:
        geo.fita(listras, cam, cunha(cam, larg), espessura=0.012, saliencia=0.003,
                 papel=papel or (F(LISTRA) if rnd.random() < 0.7 else F(LISTRA_ESCURA)))


def topo(y, x=0.0):
    hit = bvh_corpo.ray_cast(V((x, y, 2.5)), V((0, 0, -1)), 3.0)
    return hit[0]


# Dorso e flancos: do pescoço à base da cauda, dos dois lados, desencontradas.
y = -0.50
while y < 0.34:
    for s in (1, -1):
        yy = y + rnd.uniform(-0.03, 0.03)
        q = topo(yy, s * rnd.uniform(0.0, 0.03))
        if q is None:
            continue
        passos = rnd.randint(3, 6)
        larg = rnd.uniform(0.032, 0.050) * (0.75 if yy > 0.22 else 1.0)
        listra(bvh_corpo, q, V((s, rnd.uniform(0.15, 0.6), -0.3)), passos, rnd.uniform(0.032, 0.042), larg)
        # Às vezes um risco curto no meio do flanco, sem tocar o dorso.
        if rnd.random() < 0.35:
            q2 = bvh_corpo.ray_cast(V((s * 0.6, yy + 0.06, 0.98 + rnd.uniform(-0.05, 0.08))), V((-s, 0, 0)), 1.0)[0]
            if q2 is not None:
                listra(bvh_corpo, q2, V((0, rnd.uniform(0.3, 0.8), -1)), rnd.randint(2, 4), 0.03,
                       rnd.uniform(0.02, 0.03))
    y += rnd.uniform(0.09, 0.12)
# Pescoço: listras que descem pelos lados.
for yy, zz in ((-0.56, 1.32), (-0.60, 1.40), (-0.53, 1.24)):
    for s in (1, -1):
        q = bvh_corpo.ray_cast(V((s * 0.5, yy + rnd.uniform(-0.02, 0.02), zz)), V((-s, 0, 0)), 1.0)[0]
        if q is not None:
            listra(bvh_corpo, q, V((0, 0.5, -1)), rnd.randint(2, 4), 0.03, rnd.uniform(0.022, 0.032))
# Cauda: faixas por cima, afinando para os lados, cada vez menores.
y = 0.40
while y < 1.62:
    zc, r = cauda_z(y)
    for s in (1, -1):
        q = topo(y + rnd.uniform(-0.02, 0.02), s * 0.01)
        if q is None:
            continue
        passos = max(2, int(r / 0.022) + rnd.randint(0, 2))
        listra(bvh_corpo, q, V((s, rnd.uniform(0.2, 0.5), -0.2)), passos, max(0.018, r * 0.45),
               max(0.016, r * 0.42))
    y += rnd.uniform(0.11, 0.15)
# Coxas: três riscos por fora, inclinados.
for s in (1, -1):
    for zz, yy in ((0.98, 0.10), (0.86, 0.12), (0.74, 0.08)):
        q = bvh_corpo.ray_cast(V((s * 0.7, yy + rnd.uniform(-0.03, 0.03), zz)), V((-s, 0, 0)), 1.0)[0]
        if q is not None:
            listra(bvh_corpo, q, V((0, -0.6, -0.4)), rnd.randint(3, 5), 0.03, rnd.uniform(0.024, 0.034))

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
me = bpy.data.meshes.new("Sirocal")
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
    papel = papeis[poli.index]
    if callable(papel):
        papel = papel(poli.normal, poli.center)
    rgb, brilho, liso = papel
    c = linear(rgb, brilho)
    poli.use_smooth = liso
    for li in poli.loop_indices:
        cor.data[li].color = c
me.color_attributes.active_color = cor
me.color_attributes.render_color_index = me.color_attributes.find("Cor")

mat = bpy.data.materials.get("Sirocal") or bpy.data.materials.new("Sirocal")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

ob = bpy.data.objects.new("Sirocal", me)
LOW.objects.link(ob)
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
