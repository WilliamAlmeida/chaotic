"""Fumarel (v2, Blender): felino caçador de cinza modelado em volta do esqueleto do GLB atual.

Uso: python 03_modelo.py -- <master.blend>
Reexecutável: refaz as coleções PECAS (peças separadas) e LOW (malha única "Fumarel" vinculada ao "Esqueleto").
Referência: ref/conceito_gemini.jpeg (frente / lado voltado à esquerda / costas). Os ossos são fixos (as animações do
jogo dependem deles), então as proporções seguem o esqueleto e a forma segue o desenho: peito fundo, cintura
recolhida, ancas fortes, cabeça felina afiada de mandíbula forte, juba de fumaça em fiapos que escorrem para trás,
chifres de obsidiana junto das orelhas, placas de obsidiana na espinha, listras de carvão com rachaduras de lava,
fiapos nas patas e a cauda com chama na ponta. "# inferido" = o desenho não mostra.

Peças separadas de propósito (sólidos fechados, encaixados 1-3 cm): pernas (entram no tronco), orelhas, chifres,
olhos, nariz, presas, garras, placas, fiapos de fumaça, chama da cauda. Tronco + pescoço + cabeça são um loft só.
"""
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.normpath(os.path.join(AQUI, "..", "..", "_comum")))
import pecas as P  # noqa: E402
from pecas import Construtor, linear, mistura  # noqa: E402

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
NOME = "Fumarel"

# --- Paleta (sRGB): leopardo-das-neves de cinza, carvão e brasa ---------------------------------------------------
CINZA = (0.60, 0.59, 0.64)
CINZA_ESCURO = (0.44, 0.43, 0.49)
CLARO = (0.84, 0.83, 0.86)
CARVAO = (0.15, 0.14, 0.18)
OBSIDIANA = (0.11, 0.09, 0.13)
OBSIDIANA_BRILHO = (0.30, 0.26, 0.36)
BRASA = (1.00, 0.50, 0.12)
BRASA_CLARA = (1.00, 0.82, 0.34)
BRASA_ESCURA = (0.80, 0.26, 0.08)
FUMACA = (0.56, 0.55, 0.61)
FUMACA_CLARA = (0.80, 0.79, 0.84)
OSSO = (0.95, 0.91, 0.82)
NARIZ = (0.30, 0.18, 0.20)
PRETO = (0.05, 0.04, 0.06)


def limpar(nome):
    col = bpy.data.collections[nome]
    for ob in list(col.objects):
        me = ob.data if ob.type == "MESH" else None
        bpy.data.objects.remove(ob)
        if me is not None and me.users == 0:
            bpy.data.meshes.remove(me)
    return col


PECAS = limpar("PECAS")
LOW = limpar("LOW")
arm = bpy.data.objects["Esqueleto"]
OSSO_POS = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
objetos = []
sorteio = random.Random(5)


def guardar(c, uv="corte"):
    ob = c.objeto(PECAS)
    ob["uv"] = uv
    objetos.append(ob)
    return ob


def curva(pts, n):
    """Catmull-Rom pelos pontos de controle, com n pontos."""
    pts = [Vector(p) for p in pts]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    saida = []
    for i in range(n):
        u = i / (n - 1) * (len(pts) - 1)
        k = min(int(u), len(pts) - 2)
        t = u - k
        p0, p1, p2, p3 = ext[k], ext[k + 1], ext[k + 2], ext[k + 3]
        saida.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                            + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    return saida


def reamostrar(tabela, n):
    saida = []
    for i in range(n):
        u = i / (n - 1) * (len(tabela) - 1)
        k = min(int(u), len(tabela) - 2)
        t = u - k
        saida.append(tabela[k] * (1 - t) + tabela[k + 1] * t)
    return saida


PERFIL_CHAMA = [0.78, 1.0, 0.97, 0.85, 0.66, 0.44, 0.22, 0.0]
PERFIL_FIAPO = [0.45, 0.80, 1.0, 0.90, 0.70, 0.50, 0.32, 0.18, 0.08, 0.0]  # fumaça: cresce e afina num fio


def listra(p):
    """Listras de leopardo-das-neves: bandas que descem pelos flancos (0 fora, 1 no meio)."""
    v = math.sin(p.y * 10.5 + 1.2 * math.sin(p.z * 6.0) + 0.6 * math.sin(p.x * 9.0))
    return max(0.0, (v - 0.45) / 0.55)


def racha(p):
    """Rachaduras de lava dentro de algumas listras (flancos e ombros)."""
    return math.sin(p.y * 4.1 + p.z * 3.0 + 1.7) > 0.55 and abs(p.x) > 0.08


# =====================================================================================================================
# 1. Tronco + pescoço + cabeça: um loft só ao longo da espinha (ossos Hips -> Head)
# =====================================================================================================================
# (y, z do eixo, meia-largura a, meia-altura b, deslocamento do centro dz). Peito fundo (dz negativo), cintura
# recolhida (dz positivo e menor), ancas fortes. Cabeça: crânio largo, focinho que afina até o nariz.
ESPINHA = [
    # Medidas da folha (0,0042 m/px, chão na linha 575): topo do peito z 1,16 e fundo 0,46 (centro 0,82 = altura da
    # junta do ombro); cintura com topo 1,07 e barriga 0,61; anca com topo 1,04. A espinha (ossos, z ~0,98) fica na
    # parte de cima do corpo, como num gato de verdade: daí os dz negativos.
    (1.000, 0.975, 0.120, 0.150, -0.10),
    (0.900, 0.970, 0.205, 0.235, -0.13),
    (0.700, 0.960, 0.250, 0.275, -0.16),   # ancas
    (0.500, 0.955, 0.255, 0.285, -0.17),
    (0.280, 0.965, 0.215, 0.250, -0.13),
    (0.060, 0.980, 0.180, 0.225, -0.10),   # cintura recolhida (barriga sobe)
    (-0.170, 0.985, 0.215, 0.300, -0.13),
    (-0.400, 0.985, 0.250, 0.360, -0.16),  # peito fundo
    (-0.560, 1.030, 0.262, 0.355, -0.17),
    (-0.700, 1.090, 0.245, 0.320, -0.15),  # ombros/cernelha
    (-0.820, 1.140, 0.205, 0.255, -0.10),
    (-0.920, 1.195, 0.175, 0.205, -0.05),  # pescoço grosso, descendo para a cabeça baixa
    (-1.000, 1.240, 0.170, 0.180, -0.02),
    (-1.070, 1.275, 0.178, 0.172, 0.000),  # crânio
    (-1.140, 1.295, 0.186, 0.165, 0.000),
    (-1.200, 1.295, 0.185, 0.155, -0.005),  # olhos (crânio largo de felino)
    (-1.250, 1.278, 0.165, 0.140, -0.015),
    (-1.295, 1.252, 0.130, 0.122, -0.025),  # focinho curto
    (-1.335, 1.228, 0.108, 0.106, -0.030),
    (-1.370, 1.208, 0.090, 0.092, -0.032),
    (-1.400, 1.192, 0.068, 0.074, -0.030),  # nariz
    (-1.420, 1.184, 0.042, 0.050, -0.028),
]
I_CABECA = 12  # a partir deste anel é cabeça (ilha própria no UV, densidade maior)
N_TRONCO = 36


def relevo_cabeca(p, y):
    """Escultura por função do rosto (m para fora). p = ponto no anel; y = posição no eixo."""
    x, z = p.x, p.z
    ax_ = abs(x)
    d = 0.0
    g = lambda dx, dy, dz, sx, sy, sz: math.exp(-(dx / sx) ** 2 - (dy / sy) ** 2 - (dz / sz) ** 2)
    # Órbitas onde os olhos em fenda assentam e a sobrancelha pesada acima (olhar de caçador).
    d -= 0.014 * g(ax_ - 0.085, y + 1.215, z - 1.317, 0.030, 0.030, 0.022)
    d += 0.013 * g(ax_ - 0.075, y + 1.195, z - 1.353, 0.045, 0.030, 0.012)
    # Ponte do nariz (cana) e o plano do focinho.
    d += 0.010 * g(x, y + 1.29, z - 1.315, 0.020, 0.10, 0.025)
    # Almofadas dos bigodes e a mandíbula forte embaixo.
    d += 0.014 * g(ax_ - 0.040, y + 1.37, z - 1.170, 0.028, 0.040, 0.030)
    d += 0.012 * g(ax_ - 0.060, y + 1.27, z - 1.140, 0.040, 0.080, 0.025)
    # Maçãs/tufo da bochecha (largura de felino) e a testa cheia.
    d += 0.016 * g(ax_ - 0.150, y + 1.20, z - 1.245, 0.030, 0.06, 0.040)
    d += 0.006 * g(x, y + 1.13, z - 1.415, 0.07, 0.07, 0.03)
    # Linha da boca: sulco do canto do focinho até a mandíbula.
    d -= 0.006 * g(ax_ - 0.050, y + 1.35, z - 1.147, 0.035, 0.050, 0.008)
    return d


aneis, centros = [], []
for i, (y, z, a, b, dz) in enumerate(ESPINHA):
    c = Vector((0.0, y, z + dz))
    centros.append(c)
pts_eixo = [Vector((0, y, z)) for y, z, *_r in ESPINHA]
tangentes = P.tangentes(centros)
for i, (y, z, a, b, dz) in enumerate(ESPINHA):
    anel = P.anel_eixo(centros[i], -tangentes[i] * -1, Vector((0, 0, -1)), b, a, N_TRONCO)
    if i >= I_CABECA:
        novo = []
        for p in anel:
            radial = (p - centros[i])
            radial = radial.normalized() if radial.length > 1e-6 else Vector((0, 0, 1))
            novo.append(p + radial * relevo_cabeca(p, y))
        anel = novo
    aneis.append(anel)


def cor_tronco(p, n):
    x, y, z = p
    # Cabeça: máscara clara no focinho e no queixo, lágrimas escuras sob os olhos, nariz escuro.
    if y < -1.0:
        if y < -1.395 and z > 1.185 and abs(x) < 0.032:
            return (NARIZ, 0.0)
        if abs(x) > 0.035 and abs(x) < 0.10 and -1.31 < y < -1.20 and 1.215 < z < 1.285:
            return (CARVAO, 0.0)  # lágrima
        if (y < -1.29 and z < 1.235) or z < 1.185:
            return (CLARO, 0.0)
        if z > 1.355 and listra(Vector((x * 2, y * 1.5, z))) > 0.4:
            return (CARVAO, 0.0)
        return (CINZA, 0.0)
    # Corpo: barriga, peito e garganta claros; listras de carvão nos flancos, algumas com racha de lava.
    baixo = z < centros_z(y) - 0.12
    if baixo or (y < -0.35 and z < 1.0 and abs(x) < 0.16):
        return (CLARO, 0.0)
    if listra(Vector(p)) > 0.15:
        if listra(Vector(p)) > 0.75 and racha(Vector(p)):
            return (BRASA, 0.85)
        return (CARVAO, 0.0)
    return (CINZA if z > centros_z(y) - 0.02 else mistura(CINZA, CLARO, 0.35), 0.0)


def centros_z(y):
    for (y0, z0, *_a), (y1, z1, *_b) in zip(ESPINHA, ESPINHA[1:]):
        if y1 <= y <= y0:
            k = (y0 - y) / (y0 - y1)
            return z0 * (1 - k) + z1 * k
    return ESPINHA[-1][1]


c = Construtor("Tronco", P.CADEIA)
ponta_traseira = centros[0] + tangentes[0] * -0.03 * -1 + Vector((0, 0.035, 0))
ponta_nariz = centros[-1] + Vector((0, -0.022, 0))
P.loft(c, aneis, polo_ini=ponta_traseira, polo_fim=ponta_nariz, aneis_corte=(I_CABECA - 1,))
for fi, f in enumerate(c.f):
    centro = sum((c.v[i] for i in f), Vector()) / len(f)
    c.cor_f[fi] = [linear(*cor_tronco(centro, None))] * len(f)
bvh_tronco = BVHTree.FromPolygons([tuple(v) for v in c.v],
                                  [tuple(f[:3]) for f in c.f] + [(f[0], f[2], f[3]) for f in c.f if len(f) == 4])
tronco = guardar(c, uv="corte")


def superficie(origem, direcao):
    acerto = bvh_tronco.ray_cast(Vector(origem), Vector(direcao).normalized(), 3.0)
    return acerto[0]


# =====================================================================================================================
# 2. Pernas: lofts ao longo dos ossos, entrando no tronco por cima (ref: patas grossas, "meias" de carvão)
# =====================================================================================================================
def cor_perna(t_altura, ang, frente):
    # t_altura 0 em cima .. 1 no chão; escurece para as meias de carvão; uma listra ou outra na coxa.
    if t_altura > 0.62:
        return (CARVAO, 0.0)
    if t_altura > 0.48:
        return (mistura(CINZA_ESCURO, CARVAO, (t_altura - 0.48) / 0.14), 0.0)
    if frente and t_altura > 0.2:
        return (mistura(CINZA, CLARO, 0.4), 0.0)
    return (CINZA, 0.0)


PERNAS = {}
for lado, s in (("L", 1.0), ("R", -1.0)):
    O = OSSO_POS
    # Dianteira: do ombro (dentro do peito) ao cotovelo, pulso, pata e dedos.
    ombro, cot, pul = O[f"UpperArm.{lado}"][0], O[f"Forearm.{lado}"][0], O[f"Hand.{lado}"][0]
    dedos = O[f"Hand.{lado}"][1]
    PERNAS[f"PernaD.{lado}"] = ([
        (ombro + Vector((-s * 0.11, -0.02, 0.14)), 0.150, 0.170),
        (ombro + Vector((-s * 0.02, 0.0, 0.03)), 0.165, 0.180),
        (ombro.lerp(cot, 0.5), 0.140, 0.140),
        (cot, 0.110, 0.115),
        (cot.lerp(pul, 0.5), 0.090, 0.092),
        (pul + Vector((0, 0, 0.03)), 0.076, 0.078),
        (pul.lerp(dedos, 0.30) + Vector((0, 0, 0.0)), 0.098, 0.080),   # pata larga
        (pul.lerp(dedos, 0.65) + Vector((0, 0, -0.02)), 0.105, 0.060),
        (dedos + Vector((0, 0.02, -0.01)), 0.078, 0.042),
    ], dedos + Vector((0, -0.015, -0.015)), "UpperArm", ["Chest", f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}"],
        [ombro, cot, pul, dedos])
    # Traseira: anca forte (coxa grossa), joelho à frente, jarrete atrás, pé e dedos.
    quad, joe, jar = O[f"Thigh.{lado}"][0], O[f"Shin.{lado}"][0], O[f"Foot.{lado}"][0]
    pe, ded = O[f"Toe.{lado}"][0], O[f"Toe.{lado}"][1]
    PERNAS[f"PernaT.{lado}"] = ([
        (quad + Vector((-s * 0.10, 0.04, 0.12)), 0.200, 0.230),
        (quad + Vector((-s * 0.02, 0.0, 0.01)), 0.220, 0.250),   # anca forte
        (quad.lerp(joe, 0.5), 0.180, 0.190),
        (joe, 0.125, 0.120),
        (joe.lerp(jar, 0.5), 0.095, 0.092),
        (jar, 0.072, 0.078),
        (jar.lerp(pe, 0.5), 0.066, 0.068),
        (pe + Vector((0, 0, 0.01)), 0.078, 0.064),
        (pe.lerp(ded, 0.5) + Vector((0, 0, -0.015)), 0.100, 0.055),
        (ded + Vector((0, 0.02, -0.005)), 0.076, 0.040),
    ], ded + Vector((0, -0.015, -0.01)), "Thigh", ["Hips", f"Thigh.{lado}", f"Shin.{lado}", f"Foot.{lado}", f"Toe.{lado}"],
        [quad, joe, jar, pe, ded])

N_PERNA = 14
for nome, (estacoes, ponta, _o, _ossos, _juntas) in PERNAS.items():
    s = 1.0 if nome.endswith("L") else -1.0
    pontos = [e[0] for e in estacoes]
    tg = P.tangentes(pontos)
    z_topo, z_chao = pontos[0].z, 0.0
    aneis_p = []
    for (p, rx, rz), t in zip(estacoes, tg):
        # Anel: ângulo 0 para dentro (lado do corpo, onde fica a costura), larguras: lateral rx, frente/trás rz.
        aneis_p.append(P.anel_eixo(p, t, Vector((-s, 0, 0)), rx, rz, N_PERNA))
    c = Construtor(nome, P.BRACO_L if nome.endswith("L") else P.BRACO_R)

    def cor_a(i, k, pontos=pontos):
        if i < 0 or i >= len(pontos):
            return (CARVAO, 0.0)
        t_alt = 1 - (pontos[i].z - z_chao) / (z_topo - z_chao)
        a = 2 * math.pi * k / N_PERNA
        return cor_perna(t_alt, a, False)

    P.loft(c, aneis_p, polo_ini=pontos[0] + Vector((0, 0, 0.04)), polo_fim=ponta, cor_anel=cor_a)
    ob = guardar(c)
    ob["cadeia"] = nome

# Garras: 4 por pata, obsidiana com a ponta em brasa (ref: garras acesas).
for nome, (estacoes, ponta, *_r) in PERNAS.items():
    s = 1.0 if nome.endswith("L") else -1.0
    osso = ("Hand." if nome.startswith("PernaD") else "Toe.") + nome[-1]
    c = Construtor("Garras." + nome[-1] + ("D" if nome.startswith("PernaD") else "T"), P.rigido(osso))
    base = estacoes[-1][0]
    for q, dx in enumerate((-0.042, -0.014, 0.014, 0.042)):
        b0 = base + Vector((dx * 1.5, -0.02, -0.02))
        pts = [b0, b0 + Vector((dx * 0.2, -0.040, -0.010)), b0 + Vector((dx * 0.3, -0.060, -0.032))]
        P.varrer(c, pts, [0.010, 0.007, 0.0], [0.010, 0.007, 0.0], Vector((1, 0, 0)), lados=5,
                 cor=lambda s_, l: (OBSIDIANA, 0.0) if s_ < 0.5 else (BRASA, 0.8))
    guardar(c)

# =====================================================================================================================
# 3. Cauda longa (ossos Tail1..Tail5, que sobem atrás) com anéis de carvão e a chama na ponta
# =====================================================================================================================
cauda_ossos = [OSSO_POS[f"Tail{i}"][0] for i in range(1, 6)] + [OSSO_POS["Tail5"][1]]
eixo_cauda = curva([Vector((0, 0.80, 1.00))] + cauda_ossos, 16)
raios = reamostrar([0.110, 0.095, 0.085, 0.078, 0.070, 0.064, 0.058], 16)
tg = P.tangentes(eixo_cauda)
aneis_c = [P.anel_eixo(p, t, Vector((0, 0, -1)), r, r, 12) for p, t, r in zip(eixo_cauda, tg, raios)]
c = Construtor("Cauda", P.CADEIA)


def cor_cauda(i, k):
    if i < 0:
        return (CINZA, 0.0)
    if i >= 14:
        return (BRASA_ESCURA, 0.6)
    return (CARVAO, 0.0) if i % 3 == 1 else (CINZA, 0.0)


P.loft(c, aneis_c, polo_ini=eixo_cauda[0] - tg[0] * 0.03, polo_fim=eixo_cauda[-1] + tg[-1] * 0.02,
       cor_face=lambda i, k: cor_cauda(i, k))
ob = guardar(c)
ob["cadeia"] = "Cauda"
CAUDA_EIXO = eixo_cauda

# Chama da ponta da cauda (rígida em Tail5): três línguas que sobem e varrem para trás.
c = Construtor("ChamaCauda", P.rigido("Tail5"))
topo = eixo_cauda[-1]
for q, (dx, dy, alt, larg) in enumerate(((0.0, 0.03, 0.42, 0.11), (0.07, 0.07, 0.30, 0.08), (-0.07, 0.06, 0.32, 0.08),
                                         (0.0, -0.06, 0.24, 0.07))):
    ctrl = [topo + Vector((dx * 0.3, dy * 0.2, -0.04)), topo + Vector((dx * 0.8, dy * 0.6, alt * 0.35)),
            topo + Vector((dx * 1.1, dy + 0.04, alt * 0.7)), topo + Vector((dx * 0.6, dy + 0.12, alt))]
    pts = curva(ctrl, 7)
    perf = reamostrar(PERFIL_CHAMA, 7)
    P.varrer(c, pts, [larg * f for f in perf], [larg * 0.55 * f for f in perf], Vector((1, 0, 0)), lados=6,
             cor=lambda s_, l: ((BRASA_ESCURA, 0.4) if s_ < 0.25 else ((BRASA, 0.7) if s_ < 0.6 else
                                                                        ((BRASA_CLARA, 0.9) if s_ < 0.85 else (OSSO, 1.0)))))
guardar(c)

# =====================================================================================================================
# 4. Cabeça: olhos em fenda acesos, presas, orelhas (miolo em brasa), chifres de obsidiana e o tufo de chama na testa
# =====================================================================================================================
c = Construtor("Rosto", P.rigido("Head"))
for s in (1.0, -1.0):
    pts = []
    for t in (0.0, 0.25, 0.5, 0.75, 1.0):
        x = s * (0.060 + 0.055 * t)
        z = 1.305 + 0.022 * t  # canto de fora mais alto (olhar de caçador)
        hit = superficie((x, -2.0, z), (0, 1, 0))
        pts.append(Vector((x, hit.y + 0.003, z)))
    P.varrer(c, pts, [0.0, 0.010, 0.012, 0.008, 0.0], [0.0, 0.005, 0.006, 0.004, 0.0], Vector((0, 0, 1)), lados=6,
             cor=lambda s_, l: ((BRASA_CLARA, 1.0) if 0.3 < s_ < 0.7 else (BRASA, 0.9)), base="nenhuma")
# Presas (ref frente: dois caninos aparecendo sob o lábio).
for s in (1.0, -1.0):
    hit = superficie((s * 0.034, -2.0, 1.138), (0, 1, 0))
    b0 = Vector((s * 0.034, hit.y + 0.012, 1.138))
    P.varrer(c, [b0, b0 + Vector((0, -0.006, -0.035)), b0 + Vector((0, -0.002, -0.062))], [0.012, 0.008, 0.0],
             [0.009, 0.007, 0.0], Vector((1, 0, 0)), lados=5, cor=lambda s_, l: (OSSO, 0.0))
guardar(c)

c = Construtor("Orelhas", P.rigido("Head"))
for s in (1.0, -1.0):
    b0 = Vector((s * 0.122, -1.09, 1.410))
    pts = [b0, b0 + Vector((s * 0.030, 0.020, 0.065)), b0 + Vector((s * 0.040, 0.045, 0.120))]
    P.varrer(c, pts, [0.052, 0.034, 0.0], [0.018, 0.013, 0.0], Vector((0.4, -1, 0)), lados=6,
             cor=lambda s_, l: (BRASA_ESCURA, 0.5) if l < 0 and s_ < 0.7 else ((CARVAO, 0.0) if s_ > 0.6 else (CINZA, 0.0)))
guardar(c)

c = Construtor("Chifres", P.rigido("Head"))
for s in (1.0, -1.0):
    # Varridos para trás junto das orelhas (ref lado), curvos.
    # Curtos e mais em pé: a cabeça sobe no "cantar" e chifre longo entrava nos fiapos do pescoço.
    ctrl = [Vector((s * 0.078, -1.165, 1.405)), Vector((s * 0.098, -1.11, 1.490)), Vector((s * 0.112, -1.04, 1.545)),
            Vector((s * 0.120, -0.98, 1.565))]
    pts = curva(ctrl, 7)
    perf = reamostrar([1.0, 0.85, 0.65, 0.45, 0.25, 0.0], 7)
    P.varrer(c, pts, [0.036 * f for f in perf], [0.028 * f for f in perf], Vector((1, 0, 0)), lados=6,
             cor=lambda s_, l: (BRASA_ESCURA, 0.5) if s_ < 0.12 else ((OBSIDIANA_BRILHO, 0.0) if l > 0 else (OBSIDIANA, 0.0)))
guardar(c)

c = Construtor("Crista", P.rigido("Head"))
topo_cab = superficie((0, -1.15, 3.0), (0, 0, -1))
for q, (dx, dy, alt, larg) in enumerate(((0.0, 0.0, 0.17, 0.050), (0.035, 0.03, 0.12, 0.036), (-0.035, 0.03, 0.12, 0.036))):
    b = topo_cab + Vector((dx, dy, -0.02))
    ctrl = [b, b + Vector((dx * 0.5, 0.02, alt * 0.4)), b + Vector((dx * 0.8, 0.06, alt * 0.8)), b + Vector((dx * 0.6, 0.11, alt))]
    pts = curva(ctrl, 6)
    perf = reamostrar(PERFIL_CHAMA, 6)
    P.varrer(c, pts, [larg * f for f in perf], [larg * 0.5 * f for f in perf], Vector((1, 0, 0)), lados=6,
             cor=lambda s_, l: ((BRASA_ESCURA, 0.5) if s_ < 0.3 else ((BRASA, 0.75) if s_ < 0.7 else (BRASA_CLARA, 0.95))))
guardar(c)

# =====================================================================================================================
# 5. Placas de obsidiana ao longo da espinha (maiores nos ombros), com a borda em brasa
# =====================================================================================================================
PLACAS = [(-0.62, 0.13, "Chest"), (-0.48, 0.11, "Chest"), (-0.34, 0.09, "Spine"),
          (-0.18, 0.08, "Spine"), (-0.02, 0.07, "Spine"), (0.18, 0.07, "Hips"), (0.38, 0.06, "Hips")]
c_por_osso = {}
for y, alt, osso in PLACAS:
    c = c_por_osso.setdefault(osso, Construtor("Placas." + osso, P.rigido(osso)))
    topo = superficie((0, y, 3.0), (0, 0, -1))
    b0 = Vector((0, y + 0.02, topo.z - 0.025))
    pts = [b0, b0 + Vector((0, 0.03, alt * 0.55)), b0 + Vector((0, 0.07, alt))]
    P.varrer(c, pts, [0.05 * alt / 0.1, 0.035 * alt / 0.1, 0.0], [0.016, 0.012, 0.0], Vector((0, 1, 0)), lados=6,
             cor=lambda s_, l: (BRASA_ESCURA, 0.5) if s_ < 0.18 else ((OBSIDIANA_BRILHO, 0.0) if l > 0 else (OBSIDIANA, 0.0)))
# Duas placas grandes nos ombros, abertas para os lados (ref lado: os cristais maiores na cernelha).
c = c_por_osso["Chest"]
for s in (1.0, -1.0):
    topo = superficie((s * 0.14, -0.60, 3.0), (0, 0, -1))
    b0 = topo + Vector((0, 0, -0.025))
    pts = [b0, b0 + Vector((s * 0.05, 0.05, 0.10)), b0 + Vector((s * 0.08, 0.10, 0.19))]
    P.varrer(c, pts, [0.065, 0.045, 0.0], [0.022, 0.015, 0.0], Vector((0, 1, 0)), lados=6,
             cor=lambda s_, l: (BRASA_ESCURA, 0.5) if s_ < 0.18 else ((OBSIDIANA_BRILHO, 0.0) if l > 0 else (OBSIDIANA, 0.0)))
for c in c_por_osso.values():
    guardar(c)

# =====================================================================================================================
# 6. Juba de fumaça: fiapos largos que nascem da pele (raio contra o tronco), escorrem para trás e para cima e
#    enrolam na ponta (ref: fumaça em fiapos, não bolas). Cada grupo é rígido no osso de onde nasce.
# =====================================================================================================================
def fiapo(c, raiz, direc, comp, larg, abre=0.0, enrola=1.0, esp=0.016, n=12, fase=0.0, de_lado=True):
    """Fiapo de fumaça: nasce na pele (raiz), sobe em S para trás (direc = (para trás, para cima)) e enrola na ponta.
    de_lado: a face larga olha para o lado (aparece de perfil); senão olha para a frente (aparece de frente)."""
    tr, up = direc
    s = 1.0 if raiz.x >= 0 else -1.0
    b = raiz
    onda = 0.09 * comp / 0.4
    ctrl = [b,
            b + Vector((s * abre * 0.3 + onda * math.sin(fase), tr * comp * 0.20, up * comp * 0.35)),
            b + Vector((s * abre * 0.6 - onda * math.sin(fase), tr * comp * 0.45, up * comp * 0.70)),
            b + Vector((s * abre * 0.9 + onda * math.sin(fase), tr * comp * 0.80, up * comp * 0.95)),
            b + Vector((s * abre * 1.0, tr * comp * 1.05, up * comp * (0.95 - 0.10 * enrola))),
            b + Vector((s * abre * 0.95, tr * comp * (1.05 - 0.10 * enrola), up * comp * (0.95 - 0.25 * enrola)))]
    pts = curva(ctrl, n)
    perf = reamostrar(PERFIL_FIAPO, n)

    def cor_f(s_, l):
        if s_ < 0.10:
            return (BRASA_ESCURA, 0.35)  # brasa na raiz
        base = mistura(FUMACA, FUMACA_CLARA, s_)
        return (base if l >= 0 else mistura(base, CINZA_ESCURO, 0.35), 0.0)

    # Lateral perpendicular à direção do fiapo (no plano YZ): a face larga olha para o lado sem torcer a seção.
    lat = Vector((0, -up, tr)).normalized() if de_lado else Vector((1, 0, 0))
    P.varrer(c, pts, [larg * f for f in perf], [esp * f for f in perf], lat, lados=6, cor=cor_f)


def raiz_de_cima(x, y, afunda=0.02):
    return superficie((x, y, 3.0), (0, 0, -1)) + Vector((0, 0, -afunda))


def raiz_do_lado(x_sinal, y, z, afunda=0.02):
    hit = superficie((x_sinal * 2.0, y, z), (-x_sinal, 0, 0))
    return hit + Vector((-x_sinal * afunda, 0, 0))


c = Construtor("Juba.Head", P.rigido("Head"))
for x, y, comp, larg, fase, lado_ in ((0.0, -1.12, 0.58, 0.061, 0.0, True), (0.07, -1.07, 0.50, 0.054, 1.0, False),
                                       (-0.07, -1.07, 0.53, 0.054, 2.0, False), (0.04, -1.02, 0.45, 0.050, 3.0, True),
                                       (-0.04, -1.02, 0.47, 0.050, 4.0, True)):
    fiapo(c, raiz_de_cima(x, y), (0.32, 0.95), comp, larg, abre=x * 1.4, fase=fase, de_lado=lado_)
for s in (1.0, -1.0):
    # Tufos das bochechas (ref frente: fumaça em volta do rosto), varrendo para trás, para fora e para cima.
    fiapo(c, raiz_do_lado(s, -1.17, 1.22), (0.55, 0.55), 0.38, 0.050, abre=0.14, fase=s, de_lado=False)
guardar(c)
c = Construtor("Juba.Neck", P.rigido("Neck"))
for x, y, comp, larg, abre, lado_ in ((0.0, -0.96, 0.55, 0.061, 0.0, True), (0.10, -0.94, 0.50, 0.058, 0.12, False),
                                      (-0.10, -0.94, 0.50, 0.058, 0.12, False), (0.05, -0.90, 0.43, 0.050, 0.06, True),
                                      (-0.05, -0.90, 0.45, 0.050, 0.06, True)):
    fiapo(c, raiz_de_cima(x, y), (0.60, 0.80), comp, larg, abre=abre, fase=x * 10 + 0.5, de_lado=lado_)
for s in (1.0, -1.0):
    fiapo(c, raiz_do_lado(s, -0.98, 1.14), (0.55, 0.60), 0.40, 0.054, abre=0.18, fase=2 * s, de_lado=False)
guardar(c)
c = Construtor("Juba.Chest", P.rigido("Chest"))
for x, y, comp, larg, abre, lado_ in ((0.0, -0.80, 0.45, 0.058, 0.0, True), (0.13, -0.78, 0.40, 0.054, 0.16, False),
                                      (-0.13, -0.78, 0.43, 0.054, 0.16, False)):
    fiapo(c, raiz_de_cima(x, y + 0.06), (0.80, 0.55), comp, larg, abre=abre, fase=x * 7 + 1, de_lado=lado_)
for s in (1.0, -1.0):
    fiapo(c, raiz_do_lado(s, -0.74, 1.02), (0.70, 0.55), 0.38, 0.054, abre=0.20, fase=s, de_lado=False)
guardar(c)

# Fiapos nas patas (atrás do pulso e do jarrete), presos ao osso da perna.
for lado, s in (("L", 1.0), ("R", -1.0)):
    for osso, ref in ((f"Forearm.{lado}", OSSO_POS[f"Hand.{lado}"][0]), (f"Shin.{lado}", OSSO_POS[f"Foot.{lado}"][0])):
        c = Construtor("Fiapo." + osso, P.rigido(osso))
        b0 = ref + Vector((s * 0.04, 0.05, 0.07))
        ctrl = [b0, b0 + Vector((s * 0.05, 0.07, 0.05)), b0 + Vector((s * 0.09, 0.15, 0.11)),
                b0 + Vector((s * 0.07, 0.22, 0.13))]
        pts = curva(ctrl, 7)
        perf = reamostrar(PERFIL_FIAPO, 7)
        P.varrer(c, pts, [0.050 * f for f in perf], [0.012 * f for f in perf], Vector((1, 0, 0)), lados=6,
                 cor=lambda s_, l: (BRASA_ESCURA, 0.35) if s_ < 0.12 else
                 (mistura(FUMACA, FUMACA_CLARA, s_) if l >= 0 else mistura(FUMACA, CINZA_ESCURO, 0.3), 0.0))
        guardar(c)

# =====================================================================================================================
# 7. UV por peça (linhas de corte, SLIM), junção, empacotamento (cabeça 2x), pesos
# =====================================================================================================================
def ativar(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def costuras(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    corte = bm.verts.layers.int.get("corte")
    for e in bm.edges:
        a, b = e.verts
        e.seam = (a[corte], b[corte]) in ((1, 1), (1, 2), (2, 1))
    bm.to_mesh(ob.data)
    bm.free()


for ob in objetos:
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.triangulate(bm, faces=list(bm.faces), quad_method="BEAUTY", ngon_method="BEAUTY")
    bm.to_mesh(ob.data)
    bm.free()
    ativar(ob)
    if not ob.data.uv_layers:
        ob.data.uv_layers.new(name="UVMap")
    costuras(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", margin=0.01)
    bpy.ops.object.mode_set(mode="OBJECT")

for indice, ob in enumerate(objetos):
    at = ob.data.attributes.get("peca") or ob.data.attributes.new("peca", "INT", "POINT")
    at.data.foreach_set("value", [indice] * len(ob.data.vertices))
corpo_nomes = [ob.name for ob in objetos]
copias = []
for ob in objetos:
    cp = ob.copy()
    cp.data = ob.data.copy()
    LOW.objects.link(cp)
    copias.append(cp)
bpy.ops.object.select_all(action="DESELECT")
for cp in copias:
    cp.select_set(True)
bpy.context.view_layer.objects.active = copias[0]
bpy.ops.object.join()
corpo = copias[0]
corpo.name = NOME
corpo.data.name = NOME
for o in objetos:
    o.hide_render = True
    o.hide_set(True)

ativar(corpo)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.object.mode_set(mode="OBJECT")
# Mais texel no rosto (cabeça 2x, olhos/presas 2,5x, orelhas e chifres 1,5x).
ESCALA_UV = {"Rosto": 2.5, "Orelhas": 1.5, "Chifres": 1.5}
bm = bmesh.new()
bm.from_mesh(corpo.data)
L_UV = bm.loops.layers.uv.active
L_PECA = bm.verts.layers.int.get("peca")
grupos_uv = {}
y_cabeca = ESPINHA[I_CABECA - 1][0]
for f in bm.faces:
    nome = corpo_nomes[f.verts[0][L_PECA]]
    if nome == "Tronco" and all(v.co.y <= y_cabeca + 1e-4 for v in f.verts):
        grupos_uv.setdefault(("cabeca", 2.0), []).append(f)
    elif nome in ESCALA_UV:
        grupos_uv.setdefault((nome, ESCALA_UV[nome]), []).append(f)
for (_n, fator), faces in grupos_uv.items():
    loops = [l for f in faces for l in f.loops]
    ctr = sum((l[L_UV].uv for l in loops), Vector((0, 0))) / len(loops)
    for l in loops:
        l[L_UV].uv = ctr + (l[L_UV].uv - ctr) * fator
bm.to_mesh(corpo.data)
bm.free()
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
print("empacotar:", bpy.ops.uv.pack_islands(rotate=True, margin=0.004, shape_method="CONCAVE", scale=True))
bpy.ops.object.mode_set(mode="OBJECT")

# --- Pesos ------------------------------------------------------------------------------------------------------------
# Tronco: pela posição y ao longo da espinha (centros dos ossos); cabeça inteira no Head.
CENTROS_Y = [("Hips", 0.50), ("Spine", -0.17), ("Chest", -0.55), ("Neck", -0.86), ("Head", -1.04)]


def pesos_tronco(p):
    y = p.y
    if y >= CENTROS_Y[0][1]:
        return {"Hips": 1.0}
    for (a, ya), (b, yb) in zip(CENTROS_Y, CENTROS_Y[1:]):
        if y >= yb:
            k = (ya - y) / (ya - yb)
            return {a: 1 - k, b: k}
    return {"Head": 1.0}


def pesos_cadeia(p, juntas, ossos, mistura_m=0.06):
    """Cadeia de ossos (perna, cauda): projeta o ponto no polígono das juntas e mistura perto de cada junta.
    ossos[0] é o osso do corpo onde a cadeia nasce (antes da primeira junta)."""
    comp = [0.0]
    for a, b in zip(juntas, juntas[1:]):
        comp.append(comp[-1] + (b - a).length)
    melhor = None
    for i, (a, b) in enumerate(zip(juntas, juntas[1:])):
        ab = b - a
        t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
        dist = (a + ab * t - p).length
        if melhor is None or dist < melhor[0]:
            melhor = (dist, comp[i] + t * ab.length, i, t)
    _d, s, i, t = melhor
    if i == 0 and t <= 0.0:
        s = -(juntas[0] - p).dot((juntas[1] - juntas[0]).normalized())
    # Segmento k vai de comp[k] a comp[k+1] e pertence a ossos[k+1]; antes de 0 é ossos[0].
    for k, ck in enumerate(comp[:-1]):
        if abs(s - ck) < mistura_m:
            w = (s - (ck - mistura_m)) / (2 * mistura_m)
            return {ossos[k]: 1 - w, ossos[k + 1]: w}
    if s < 0:
        return {ossos[0]: 1.0}
    for k in range(len(comp) - 1):
        if s <= comp[k + 1]:
            return {ossos[k + 1]: 1.0}
    return {ossos[-1]: 1.0}


me = corpo.data
grupos = {nome: corpo.vertex_groups.new(name=nome) for nome in [b.name for b in arm.data.bones]}
peca_v = me.attributes["peca"].data
regra = me.attributes["regra"].data
cauda_juntas = cauda_ossos  # cabeças de Tail1..Tail5 e a ponta de Tail5
for v in me.vertices:
    nome = corpo_nomes[peca_v[v.index].value]
    r = regra[v.index].value
    if nome == "Tronco":
        w = pesos_tronco(v.co)
    elif nome == "Cauda":
        w = pesos_cadeia(v.co, cauda_juntas, ["Hips", "Tail1", "Tail2", "Tail3", "Tail4", "Tail5"], 0.05)
    elif nome.startswith("Perna"):
        _e, _p, _o, ossos, juntas = PERNAS[nome]
        w = pesos_cadeia(v.co, juntas, ossos, 0.05)
    elif r >= 10:
        w = {P.OSSOS[r - 10]: 1.0}
    else:
        w = pesos_tronco(v.co)
    for n, peso in w.items():
        if n and peso > 1e-4:
            grupos[n].add([v.index], peso, "REPLACE")
corpo.parent = arm
mod = corpo.modifiers.new("Armature", "ARMATURE")
mod.object = arm
me.color_attributes.active_color = me.color_attributes[P.NOME_COR]
me.color_attributes.render_color_index = me.color_attributes.find(P.NOME_COR)
corpo["pecas"] = ",".join(corpo_nomes)
mat = bpy.data.materials.get(NOME) or bpy.data.materials.new(NOME)
me.materials.clear()
me.materials.append(mat)
tris = sum(len(p.vertices) - 2 for p in me.polygons)
print("peças:", [(o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)) for o in objetos])
print("malha final:", len(me.vertices), "vértices,", tris, "triângulos")
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
