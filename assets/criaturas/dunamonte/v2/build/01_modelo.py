"""Dunamonte v2, passo 1: modela o tatu/anquilossauro de areia por código em volta do esqueleto ATUAL e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto de 19 ossos + 18 clipes do dunamonte.glb do jogo, sem a malha antiga).
Reexecutável: apaga e refaz a malha "Dunamonte" da coleção LOW. O esqueleto não tem cadeia de cauda: a cauda vai
presa ao Hips (nenhum osso criado nem renomeado).

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala medida na frente: olhos a
~685 px do chão = 1,88 m -> ~0,00274 m/px. Daí: ponta do espinho z ~2,5, topo da carapaça ~2,25, olhos ~1,88, gema
~1,40, garras das mãos ~0,40; ombreiras em x ±0,6; pés em x ±0,4.

Peças (sólidos fechados, sombreamento chapado):
  carapaça em domo oca (elipsoide, borda que sobe na frente como um arco em volta da cabeça e desce atrás até a
  cauda), coberta por um mosaico de placas grossas abauladas em anéis desencontrados (sulco escuro entre elas), com
  espinho cônico no topo, espinhos menores na frente, nos lados e atrás, cactos verdes, cristais turquesa acesos e
  filetes de areia escorrendo por cima das placas; tronco em barril com plastrão de placas arredondadas e a gema
  hexagonal acesa no peito; cabeça de tatu/réptil saindo por baixo da aba (focinho, chifrinho, orelhas curtas,
  olhos turquesa acesos, sobrancelhas e boca escuras); ombreiras redondas em cúpula de placas com espinho; braços
  curtos e grossos de placas, mãos com 4 garras grossas creme; pernas curtas de placas, joelheira, pés largos com 3
  garras; cauda curta em anéis (cada anel alarga atrás e cobre o começo do próximo) com espinhos baixos.
Cor: só cor de vértice (sem textura), por canto: arenito em degradê dentro de cada placa (centro creme, borda ocre,
faces viradas para baixo e partes baixas em ferrugem), sulcos marrom-escuros, oco da carapaça quase preto; turquesa
aceso nos olhos, gema e cristais (alfa = 1 - brilho, toon.gdshader).
"""
import math
import os
import sys

import bpy  # noqa: I001
import bmesh
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import geo  # noqa: E402
from geo import Peca, rigido, mistura_pesos, congelar  # noqa: E402

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
arm = bpy.data.objects["Esqueleto"]
OSSOS = [b.name for b in arm.data.bones]
B = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
V = Vector
R = math.radians

# --- Paleta (sRGB) --------------------------------------------------------------------------------------------------
RAMPA_AREIA = [  # (t, cor): ferrugem escura -> ferrugem -> ocre -> ocre claro -> creme de areia
    (0.00, (0.42, 0.22, 0.10)),
    (0.25, (0.64, 0.35, 0.15)),
    (0.50, (0.80, 0.55, 0.27)),
    (0.75, (0.89, 0.71, 0.42)),
    (1.00, (0.97, 0.88, 0.64)),
]
SULCO = (0.36, 0.20, 0.09)
FUNDO = (0.27, 0.15, 0.07)
OCO = (0.16, 0.09, 0.05)
CREME = (0.96, 0.89, 0.70)
TURQUESA = (0.18, 0.86, 0.84)
TURQUESA_CLARO = (0.72, 1.00, 0.96)
VERDE = (0.33, 0.58, 0.22)
VERDE_ESCURO = (0.17, 0.37, 0.14)
ROSA = (0.96, 0.46, 0.58)
AREIA_FILETE = (0.95, 0.84, 0.58)
ESCURO = (0.14, 0.07, 0.04)


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def rampa(t):
    t = max(0.0, min(1.0, t))
    for (t0, c0), (t1, c1) in zip(RAMPA_AREIA, RAMPA_AREIA[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return tuple(a + (b - a) * k for a, b in zip(c0, c1))
    return RAMPA_AREIA[-1][1]


def baixo(q):
    """0 em cima, 1 perto do chão: escurece o que fica embaixo."""
    return max(0.0, min(1.0, (1.05 - q.z) / 0.9))


def cor_canto(papel, n, q, nivel):
    """(rgb sRGB, brilho) de um canto: papel da face, normal da face, posição e nível do vértice na placa."""
    nome = papel[0] if isinstance(papel, tuple) else papel
    if nome == "placa":
        _, semente, desloc = papel
        t = 0.46 + 0.28 * n.z + 0.08 * nivel + (semente - 0.5) * 0.18 + desloc - 0.32 * baixo(q)
        return rampa(t), 0.0
    if nome == "pele":  # miolo do corpo entre as placas: ocre-ferrugem escuro
        return rampa(0.20 + 0.18 * n.z - 0.14 * baixo(q)), 0.0
    if nome == "sulco":
        return SULCO, 0.0
    if nome == "fundo":
        return FUNDO, 0.0
    if nome == "oco":
        return OCO, 0.0
    if nome == "creme":  # espinhos e garras: creme em cima, ocre embaixo
        t = 0.78 + 0.25 * n.z - 0.2 * baixo(q)
        return rampa(t), 0.0
    if nome == "olho":
        return (TURQUESA_CLARO if nivel else TURQUESA), 1.0
    if nome == "gema":
        return (TURQUESA_CLARO if n.z > 0.35 else TURQUESA), 1.0
    if nome == "moldura":
        return CREME, 0.15
    if nome == "cristal":
        return (TURQUESA_CLARO if _hash(q) < 0.35 or n.z > 0.5 else TURQUESA), 0.75
    if nome == "cacto":
        return (VERDE if n.z > -0.2 and _hash(q) < 0.75 else VERDE_ESCURO), 0.0
    if nome == "flor":
        return ROSA, 0.1
    if nome == "filete":
        return AREIA_FILETE, 0.0
    if nome == "escuro":
        return ESCURO, 0.0
    raise ValueError(papel)


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


def ppl(centro_uv_ponto, desloc=0.0):
    """Papel de topo de placa com semente própria (variação de tom por placa)."""
    return ("placa", _hash(V(centro_uv_ponto) * 3.1), desloc)


# --- Pesos por região -----------------------------------------------------------------------------------------------
def pesos_tronco(q):
    """Hips embaixo, Spine no meio, Chest em cima (carapaça e tronco usam o mesmo campo: deformam juntos)."""
    if q.z <= 1.40:
        return mistura_pesos({"Hips": 1.0}, {"Spine": 1.0}, (q.z - 0.95) / 0.25)
    return mistura_pesos({"Spine": 1.0}, {"Chest": 1.0}, (q.z - 1.40) / 0.18)


def junta_superficies(*pecas):
    """BVH de várias peças juntas (para projetar filetes por cima das placas)."""
    vs, fs = [], []
    for p in pecas:
        b = len(vs)
        vs += [tuple(q) for q in p.v]
        fs += [[b + i for i in f] for f in p.f]
    from mathutils.bvhtree import BVHTree
    return BVHTree.FromPolygons(vs, fs)


def normal_numerica(S, centro_eixo):
    """Normal de S(u, v) por diferenças finitas, virada para fora de centro_eixo(q)."""
    def N(u, v):
        e = 1e-3
        a = S(u + e, v) - S(u - e, v)
        b = S(u, v + e) - S(u, v - e)
        n = a.cross(b)
        if n.length < 1e-9:
            n = S(u, v) - centro_eixo(S(u, v))
        n.normalize()
        q = S(u, v)
        if n.dot(q - centro_eixo(q)) < 0:
            n = -n
        return n
    return N


def placas_em_anel(p, S, N, v0, v1, n, fase, gap_u, gap_v, desloc=0.0, u_de=-math.pi, u_ate=math.pi, meios=False,
                   alto=0.05, fundo=0.03, vmax=None, papel_lado="sulco", filtro=None, meio=0.5):
    """Anel de n placas de v0 a v1 (parâmetro u em volta). `fase` 0 ou 0,5 desencontra os anéis (padrão de casco).
    `vmax(u)` corta as placas na borda (carapaça); `filtro(u_c)` pula placas."""
    passo = (u_ate - u_de) / n
    for k in range(n):
        uc = u_de + passo * (k + fase + 0.5)
        if filtro and not filtro(uc):
            continue
        a, b = uc - passo / 2 + gap_u(v0, v1) / 2, uc + passo / 2 - gap_u(v0, v1) / 2
        lo, hi = v0 + gap_v / 2, v1 - gap_v / 2
        if vmax is not None:
            if min(hi, vmax(uc)) - lo < R(7):
                continue
        cont = geo.contorno_chanfrado(a, b, lo, hi, chanfro=0.2 if meios else 0.22, meios=meios)
        if vmax is not None:
            cont = [(u, max(lo + R(2), min(v, vmax(u)))) for u, v in cont]
            hi_c = min(hi, vmax(uc))
        else:
            hi_c = hi
        centro = (uc, (lo + hi_c) / 2)
        geo.placa(p, S, N, cont, centro, alto=alto, fundo=fundo, papel_topo=ppl(S(*centro), desloc),
                  papel_lado=papel_lado, meio=meio if meios else None)


# =====================================================================================================================
# 1. Tronco em barril (miolo) e plastrão de placas com a gema
# =====================================================================================================================
TRONCO = [  # (z, meia-largura, prof. frente, prof. costas, y do centro)
    (0.72, 0.18, 0.15, 0.16, 0.04),
    (0.80, 0.33, 0.26, 0.27, 0.03),
    (0.94, 0.41, 0.35, 0.35, 0.02),
    (1.10, 0.44, 0.40, 0.39, 0.01),
    (1.28, 0.46, 0.43, 0.41, 0.00),
    (1.46, 0.46, 0.43, 0.41, 0.00),
    (1.62, 0.42, 0.37, 0.39, 0.00),
    (1.76, 0.31, 0.26, 0.31, 0.02),
    (1.86, 0.15, 0.13, 0.17, 0.04),
]


def perfil_tronco(z):
    z = max(TRONCO[0][0], min(TRONCO[-1][0], z))
    for a, b in zip(TRONCO, TRONCO[1:]):
        if z <= b[0]:
            k = (z - a[0]) / (b[0] - a[0])
            return tuple(x + (y - x) * k for x, y in zip(a[1:], b[1:]))
    return TRONCO[-1][1:]


def S_tronco(u, z):
    ax, bf, bt, cy = perfil_tronco(z)
    c = math.cos(u)
    return V((math.sin(u) * ax, cy - c * (bf if c >= 0 else bt), z))


N_tronco = normal_numerica(S_tronco, lambda q: V((0, perfil_tronco(q.z)[3], q.z)))
tronco = peca("Tronco", "pele", pesos_tronco)
Z_TRONCO = [0.74, 0.80, 0.88, 0.96, 1.04, 1.12, 1.21, 1.30, 1.39, 1.48, 1.56, 1.64, 1.71, 1.78, 1.83, 1.87]
geo.loft(tronco, [[S_tronco(2 * math.pi * k / 16, z) for k in range(16)] for z in Z_TRONCO], [0.0] * len(Z_TRONCO),
         polo_ini=(0, 0.04, 0.70), polo_fim=(0, 0.04, 1.90))

plastrao = peca("Plastrao", "placa", pesos_tronco)
gap_tronco = lambda v0, v1: 0.035 / 0.45  # noqa: E731


def placa_tronco(u0, u1, z0, z1, desloc=0.0, pp=plastrao, meio=0.5):
    g = gap_tronco(0, 0) / 2
    cont = geo.contorno_chanfrado(R(u0) + g, R(u1) - g, z0 + 0.016, z1 - 0.016)
    c = ((R(u0) + R(u1)) / 2, (z0 + z1) / 2)
    geo.placa(pp, S_tronco, N_tronco, cont, c, alto=0.045, fundo=0.03, papel_topo=ppl(S_tronco(*c), desloc),
              papel_lado="sulco", meio=meio)


for s in (1, -1):
    def esp(a, b, s=s):
        return (a, b) if s > 0 else (-b, -a)
    placa_tronco(*esp(3, 62), 1.53, 1.77, 0.08)        # peitorais
    placa_tronco(*esp(17, 64), 1.28, 1.53, 0.04)       # ao lado da gema
    placa_tronco(*esp(62, 102), 1.10, 1.50, -0.02)     # lado do tronco, sob o braço
    placa_tronco(*esp(20, 60), 1.10, 1.28, 0.0)
    placa_tronco(*esp(16, 52), 0.93, 1.10, -0.06)
    placa_tronco(*esp(102, 150), 1.12, 1.50, -0.04, meio=None)  # flanco atrás do braço
    placa_tronco(*esp(54, 150), 0.93, 1.12, -0.08, meio=None)
placa_tronco(-20, 20, 1.10, 1.28, 0.0)
placa_tronco(-16, 16, 0.93, 1.10, -0.06)
placa_tronco(-17, 17, 1.53, 1.62, 0.05)                 # placa pequena acima da gema
saia = peca("SaiaQuadril", "placa", rigido("Hips"))
for k in range(9):
    u0 = -180 + k * 40 + 20
    placa_tronco(u0, u0 + 40, 0.76, 0.93, -0.12, pp=saia, meio=None)

# Gema hexagonal acesa numa moldura creme.
Z_GEMA = 1.405
y_frente = S_tronco(0.0, Z_GEMA).y
GEMA = V((0, y_frente - 0.03, Z_GEMA))
moldura = peca("MolduraGema", "moldura", congelar(pesos_tronco, GEMA))
S_m, _n = geo.tubo(GEMA + V((0, 0.05, 0)), GEMA + V((0, -0.05, 0)), (0, 0, 1), lambda t: (0.115, 0.115))
geo.tubo_solido(moldura, S_m, 8, [0.0, 1.0], GEMA + V((0, 0.05, 0)), GEMA + V((0, -0.05, 0)))
gema = peca("Gema", "gema", congelar(pesos_tronco, GEMA))
S_g, _n = geo.tubo(GEMA + V((0, -0.02, 0)), GEMA + V((0, -0.065, 0)), (0, 0, 1), lambda t: (0.085 - 0.012 * t,) * 2)
geo.tubo_solido(gema, S_g, 8, [0.0, 1.0], GEMA + V((0, -0.02, 0)), GEMA + V((0, -0.115, 0)))  # pirâmide lapidada

# =====================================================================================================================
# 2. Carapaça em domo: casca oca + mosaico de placas + espinhos, cactos, cristais e filetes de areia
# =====================================================================================================================
C_CASCO = V((0, 0.28, 1.40))
RX, RYF, RYT, RZ = 0.74, 0.75, 0.68, 0.85
ESP = 0.07
S_casco, N_casco = geo.elipsoide(C_CASCO, RX, RYF, RYT, RZ)
S_dentro, _n = geo.elipsoide(C_CASCO, RX - ESP, RYF - ESP, RYT - ESP, RZ - ESP)
# Borda por ângulo em volta (|phi| em graus -> theta máximo): sobe na frente (arco sobre a cabeça), fica acima dos
# ombros nos lados (os braços passam livres) e desce atrás até a raiz da cauda.
BORDA = [(0, 41), (30, 45), (60, 57), (76, 67), (92, 98), (108, 122), (128, 134), (160, 143), (180, 145)]


def tmax(phi):
    a = abs(math.degrees(math.atan2(math.sin(phi), math.cos(phi))))
    for (a0, t0), (a1, t1) in zip(BORDA, BORDA[1:]):
        if a <= a1:
            k = (a - a0) / (a1 - a0)
            k = k * k * (3 - 2 * k)
            return R(t0 + (t1 - t0) * k)
    return R(BORDA[-1][1])


casco = peca("Carapaca", "fundo", pesos_tronco)
geo.cupula(casco, S_casco, S_dentro, 32, 9, tmax, papel_fora="fundo", papel_dentro="oco", papel_borda="sulco")

placas_casco = peca("PlacasCarapaca", "placa", pesos_tronco)
# Tampa do topo (polo): contorno em volta, rumo ao centro só em theta.
cont = [(2 * math.pi * k / 12, R(14)) for k in range(12)]
geo.placa(placas_casco, S_casco, N_casco, cont, (0.0, 0.0), alto=0.06, fundo=0.03, papel_topo=ppl(S_casco(0, 0), 0.1),
          papel_lado="sulco", lerp=lambda a, c, k: (a[0], a[1] * (1 - k)))
GAP = 0.024


def gap_phi(v0, v1):
    return GAP / (RX * max(0.25, math.sin((v0 + v1) / 2)))


vmax_borda = lambda u: tmax(u) - R(2.5)  # noqa: E731
for (t0, t1, n, fase, desl) in ((16, 40, 6, 0.0, 0.08), (40, 65, 8, 0.5, 0.04), (65, 91, 9, 0.5, 0.0),
                                (91, 118, 10, 0.5, -0.03), (118, 146, 10, 0.0, -0.06)):
    meio_passo = math.pi / n  # fase 0: uma placa centrada na frente (phi = 0)
    placas_em_anel(placas_casco, S_casco, N_casco, R(t0), R(t1), n, fase, gap_phi, GAP / RZ, desloc=desl,
                   u_de=-meio_passo, u_ate=2 * math.pi - meio_passo, meios=True, alto=0.06, vmax=vmax_borda)


def ponto_casco(phi_g, th_g, sobe=0.04):
    phi, th = R(phi_g), R(th_g)
    return S_casco(phi, th) + N_casco(phi, th) * sobe, N_casco(phi, th)


espinhos = peca("EspinhosCarapaca", "creme", pesos_tronco)
for (phi_g, th_g, comp, raio, inclina) in ((0, 0, 0.32, 0.105, 0.0), (0, 27, 0.20, 0.072, 0.25), (180, 30, 0.20, 0.072, 0.2),
                                           (72, 53, 0.21, 0.07, 0.35), (-72, 53, 0.21, 0.07, 0.35),
                                           (130, 78, 0.16, 0.06, 0.0), (-130, 78, 0.16, 0.06, 0.0),
                                           (180, 98, 0.15, 0.06, -0.3), (102, 96, 0.12, 0.05, 0.0),
                                           (-102, 96, 0.12, 0.05, 0.0)):
    base, nn = ponto_casco(phi_g, th_g, 0.03)
    d = (nn + V((0, 0, inclina))).normalized()
    geo.cone(espinhos, base, base + d * comp, raio, lados=6, ref=(1, 0, 0) if abs(d.x) < 0.9 else (0, 1, 0))

# Cactos: saguaro (tronco com dois braços) e cactos redondos com flor rosa.
cactos = peca("Cactos", "cacto", pesos_tronco)
flores = peca("Flores", "flor", pesos_tronco)


def saguaro(phi_g, th_g, alt=0.28, r=0.045):
    base, nn = ponto_casco(phi_g, th_g, 0.02)
    up = (nn * 0.35 + V((0, 0, 0.65))).normalized()
    lado = up.cross(V((0, 1, 0))).normalized()
    S, _ = geo.tubo(base, base + up * alt, (1, 0, 0), lambda t: (r, r))
    geo.tubo_solido(cactos, S, 8, [0.0, 0.5, 0.92], base - up * 0.02, base + up * (alt + r * 0.6))
    for sl, h, fora, sobe in ((1, 0.11, 0.075, 0.09), (-1, 0.16, 0.065, 0.07)):
        a = base + up * h
        cot = a + lado * sl * fora
        S1, _ = geo.tubo(a, cot, (0, 0, 1), lambda t: (r * 0.62, r * 0.62))
        geo.tubo_solido(cactos, S1, 6, [0.0, 1.0], a - lado * sl * 0.01, cot + lado * sl * r * 0.5)
        S2, _ = geo.tubo(cot, cot + up * sobe, (1, 0, 0), lambda t: (r * 0.62, r * 0.62))
        geo.tubo_solido(cactos, S2, 6, [0.0, 1.0], cot - up * r * 0.5, cot + up * (sobe + r * 0.5))


def barril(phi_g, th_g, r=0.065, alt=0.11):
    base, nn = ponto_casco(phi_g, th_g, 0.02)
    up = (nn * 0.5 + V((0, 0, 0.5))).normalized()
    S, _ = geo.tubo(base, base + up * alt, (1, 0, 0), lambda t: (r * (0.75 + 0.45 * math.sin(math.pi * t)),) * 2)
    geo.tubo_solido(cactos, S, 8, [0.0, 0.3, 0.65, 0.95], base - up * 0.02, base + up * (alt + 0.012),
                    fase_alterna=False)
    topo = base + up * (alt + 0.01)
    geo.cristal(flores, topo, topo + up * 0.05, 0.03, lados=5, meio=0.35, ref=(1, 0, 0))


saguaro(55, 44)
barril(-62, 40)
barril(148, 72, r=0.055, alt=0.09)
barril(-160, 96, r=0.05, alt=0.08)

# Cristais turquesa presos na carapaça (lado direito da criatura, -X), em cachos.
cristais = peca("Cristais", "cristal", pesos_tronco)


def cacho(phi_g, th_g, tamanhos):
    base, nn = ponto_casco(phi_g, th_g, 0.0)
    t1 = nn.orthogonal().normalized()
    t2 = nn.cross(t1)
    for i, (comp, r) in enumerate(tamanhos):
        a = 2 * math.pi * i / max(1, len(tamanhos)) + 0.6
        incl = 0.0 if i == 0 else 0.55
        d = (nn + (t1 * math.cos(a) + t2 * math.sin(a)) * incl).normalized()
        b = base + (t1 * math.cos(a) + t2 * math.sin(a)) * (0.0 if i == 0 else 0.03)
        geo.prisma(cristais, b - d * 0.03, b + d * comp, [(0.12, r), (0.72, r)], lados=6, ref=t1, anti=False)


cacho(-128, 42, [(0.24, 0.040), (0.17, 0.032), (0.13, 0.028)])
cacho(-96, 64, [(0.17, 0.034), (0.12, 0.026)])
cacho(-46, 46, [(0.13, 0.030), (0.09, 0.024)])
cacho(104, 50, [(0.19, 0.036), (0.13, 0.028), (0.10, 0.024)])

# Filetes de areia escorrendo por cima das placas (costas e lado direito).
bvh_casco = junta_superficies(casco, placas_casco)
filetes = peca("Filetes", "filete", pesos_tronco)
for linha, de in (
        ([(-0.40, 2.00), (-0.38, 1.84), (-0.42, 1.68), (-0.37, 1.50), (-0.41, 1.32), (-0.36, 1.14), (-0.39, 0.98)], "+Y"),
        ([(0.26, 1.92), (0.29, 1.76), (0.25, 1.60), (0.30, 1.42), (0.26, 1.24), (0.29, 1.08)], "+Y"),
        ([(0.44, 1.84), (0.50, 1.66), (0.55, 1.48), (0.60, 1.30), (0.66, 1.12)], "+X")):
    amostras = geo.projetar(bvh_casco, geo.densificar(linha, 0.03), de, None)
    geo.veio(filetes, amostras, largura=0.04, espessura=0.012, saliencia=0.004, papel="filete")

# =====================================================================================================================
# 3. Pescoço e cabeça de tatu/réptil (sai por baixo da aba da carapaça)
# =====================================================================================================================
P0, P1 = V((0, -0.02, 1.72)), V((0, -0.36, 1.87))


def pesos_pescoco(q):
    t = (q - P0).dot(P1 - P0) / (P1 - P0).length_squared
    if t < 0.5:
        return mistura_pesos({"Chest": 1.0}, {"Neck": 1.0}, t / 0.4)
    return mistura_pesos({"Neck": 1.0}, {"Head": 1.0}, (t - 0.6) / 0.3)


pescoco = peca("Pescoco", "pele", pesos_pescoco)
S_p, _n = geo.tubo(P0, P1, (0, 0, 1), lambda t: (0.15 - 0.02 * t, 0.15 - 0.02 * t))
geo.tubo_solido(pescoco, S_p, 10, [0.0, 0.5, 1.0], P0 + V((0, 0.03, -0.02)), P1 + V((0, -0.03, 0)))

CAB_A, CAB_B = V((0, -0.25, 1.90)), V((0, -0.80, 1.72))
PERFIL_CAB = [(0.0, 0.10, 0.12), (0.12, 0.165, 0.20), (0.32, 0.185, 0.23), (0.55, 0.155, 0.19), (0.76, 0.12, 0.13),
              (0.92, 0.08, 0.085), (1.0, 0.05, 0.05)]


def raio_cab(t):
    t = max(0.0, min(1.0, t))
    for a, b in zip(PERFIL_CAB, PERFIL_CAB[1:]):
        if t <= b[0]:
            k = (t - a[0]) / (b[0] - a[0])
            return (a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k)
    return PERFIL_CAB[-1][1:]


S_cab, N_cab = geo.tubo(CAB_A, CAB_B, (0, 0, 1), raio_cab)  # u = 0 em cima
cabeca = peca("Cabeca", ("placa", 0.55, 0.06), rigido("Head"))
geo.tubo_solido(cabeca, S_cab, 12, [0.0, 0.12, 0.32, 0.55, 0.76, 0.92], CAB_A + V((0, 0.03, 0)), CAB_B)
placas_cab = peca("PlacasCabeca", "placa", rigido("Head"))
for (u0, u1, t0, t1, d) in ((-48, 48, 0.10, 0.50, 0.12), (-38, 38, 0.52, 0.86, 0.10), (52, 100, 0.14, 0.44, 0.0),
                            (-100, -52, 0.14, 0.44, 0.0)):
    cont = geo.contorno_chanfrado(R(u0), R(u1), t0, t1)
    c = ((R(u0) + R(u1)) / 2, (t0 + t1) / 2)
    geo.placa(placas_cab, S_cab, N_cab, cont, c, alto=0.03, fundo=0.02, papel_topo=ppl(S_cab(*c), d), papel_lado="sulco")
# Chifrinho no alto do focinho, orelhas curtas pontudas.
chifre = peca("Chifre", "creme", rigido("Head"))
b_ch = S_cab(0.0, 0.47) + N_cab(0.0, 0.47) * 0.02
geo.cone(chifre, b_ch, b_ch + V((0, -0.06, 0.15)), 0.05, lados=6, ref=(1, 0, 0))
orelhas = peca("Orelhas", ("placa", 0.4, 0.0), rigido("Head"))
for s in (1, -1):
    b_or = S_cab(R(s * 62), 0.10)
    geo.cone(orelhas, b_or, b_or + V((s * 0.09, 0.05, 0.13)), 0.065, lados=4, ref=(0, 1, 0), achatar=0.45)
# Olhos turquesa acesos (amêndoa inclinada, canto de dentro mais baixo) em órbita escura; sobrancelhas e boca escuras.
bvh_cab = junta_superficies(cabeca, placas_cab)
olhos = peca("Olhos", "olho", rigido("Head"))
orbitas = peca("Orbitas", "escuro", rigido("Head"))
for s in (1, -1):
    q, nn = geo.projetar(bvh_cab, [(s * 0.115, 1.885)], "-Y", None)[0]
    frente = (nn + V((0, -0.6, 0))).normalized()
    cima = V((-s * 0.30, 0, 1)).normalized()
    geo.losango(orbitas, q + frente * 0.004, frente, cima, 0.068, 0.042, 0.020, 0.03)
    geo.losango(olhos, q + frente * 0.012, frente, cima, 0.055, 0.030, 0.018, 0.02)
    sob = geo.projetar(bvh_cab, geo.densificar([(s * 0.04, 1.925), (s * 0.12, 1.945), (s * 0.19, 1.93)], 0.02), "-Y", None)
    geo.veio(orbitas, sob, largura=0.03, espessura=0.03, saliencia=0.012, papel="escuro")
boca = geo.projetar(bvh_cab, geo.densificar([(-0.12, 1.775), (-0.06, 1.752), (0.0, 1.758), (0.06, 1.752), (0.12, 1.775)],
                                            0.015), "-Y", None)
geo.veio(orbitas, boca, largura=0.014, espessura=0.012, saliencia=0.003, papel="escuro")
for s in (1, -1):
    q, nn = geo.projetar(bvh_cab, [(s * 0.03, 1.775)], "-Y", None)[0]
    geo.losango(orbitas, q, nn, (0, 0, 1), 0.012, 0.008, 0.006, 0.01)

# =====================================================================================================================
# 4. Ombreiras, braços e mãos com garras de escavar
# =====================================================================================================================
def placas_tubo(p, S, N, aneis, gap_m, raio_medio, alto=0.045):
    """aneis: [(t0, t1, n, fase, desloc)] de placas em volta de um tubo."""
    for (t0, t1, n, fase, d) in aneis:
        placas_em_anel(p, S, N, t0, t1, n, fase, lambda a, b: gap_m / raio_medio, 0.03, desloc=d, alto=alto)


for lado, s in (("L", 1.0), ("R", -1.0)):
    ua, fa, ha = f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}"
    ombro, cot = B[ua]
    _c, pul = B[fa]
    _p, ponta_mao = B[ha]

    # Ombreira: cúpula grossa inclinada para fora, coberta de placas, com espinho no alto.
    CP = V((s * 0.60, -0.05, 1.70))
    giro = Matrix.Rotation(R(s * 30), 3, "Y") @ Matrix.Rotation(R(8), 3, "X")
    S0, N0 = geo.elipsoide((0, 0, 0), 0.27, 0.27, 0.25, 0.25)
    S1, _n = geo.elipsoide((0, 0, 0), 0.19, 0.19, 0.17, 0.17)
    S_om = lambda u, v, S0=S0, giro=giro, CP=CP: CP + giro @ S0(u, v)  # noqa: E731
    N_om = lambda u, v, N0=N0, giro=giro: giro @ N0(u, v)  # noqa: E731
    S_om_d = lambda u, v, S1=S1, giro=giro, CP=CP: CP + giro @ S1(u, v)  # noqa: E731
    omb = peca(f"Ombreira.{lado}", "fundo", rigido(ua))
    geo.cupula(omb, S_om, S_om_d, 16, 5, lambda phi: R(100), papel_fora="fundo", papel_dentro="oco", papel_borda="sulco")
    pom = peca(f"PlacasOmbreira.{lado}", "placa", rigido(ua))
    cont = [(2 * math.pi * k / 10, R(36)) for k in range(10)]
    geo.placa(pom, S_om, N_om, cont, (0.0, 0.0), alto=0.05, fundo=0.03, papel_topo=ppl(CP, 0.1), papel_lado="sulco",
              lerp=lambda a, c, k: (a[0], a[1] * (1 - k)))
    placas_em_anel(pom, S_om, N_om, R(36), R(98), 6, 0.0, lambda a, b: 0.03 / 0.25, 0.03 / 0.25, desloc=0.02,
                   alto=0.05)
    esp_om = peca(f"EspinhoOmbreira.{lado}", "creme", rigido(ua))
    b_e = S_om(0, 0) + N_om(0, 0) * 0.03
    geo.cone(esp_om, b_e, b_e + (N_om(0, 0) + V((0, 0, 0.8))).normalized() * 0.20, 0.065, lados=6, ref=(0, 1, 0))
    b_e2 = S_om(R(s * 15), R(62)) + N_om(R(s * 15), R(62)) * 0.04
    geo.cone(esp_om, b_e2, b_e2 + N_om(R(s * 15), R(62)) * 0.09, 0.035, lados=5, ref=(0, 0, 1))

    # Braço: miolo grosso; quase todo escondido pela ombreira.
    eixo_b = (cot - ombro).normalized()
    braco = peca(f"Braco.{lado}", "pele", rigido(ua))
    S_b, N_b = geo.tubo(ombro, cot, (0, -1, 0), lambda t: (0.14, 0.15))
    geo.tubo_solido(braco, S_b, 10, [0.0, 0.5, 1.0], ombro - eixo_b * 0.05, cot + eixo_b * 0.06)
    pb = peca(f"PlacasBraco.{lado}", "placa", rigido(ua))
    placas_tubo(pb, S_b, N_b, [(0.45, 0.98, 4, 0.5, -0.02)], 0.03, 0.15)
    # Cotovelo (bola de miolo) e antebraço grande em bloco de placas, alargando para baixo.
    cotov = peca(f"Cotovelo.{lado}", "pele", rigido(fa))
    S_cv, _n = geo.tubo(cot - eixo_b * 0.10, cot + (pul - cot).normalized() * 0.10, (0, -1, 0),
                        lambda t: (0.145 * math.sin(math.pi * (0.15 + 0.7 * t)),) * 2)
    geo.tubo_solido(cotov, S_cv, 8, [0.0, 0.5, 1.0], cot - eixo_b * 0.15, cot + (pul - cot).normalized() * 0.15)
    raio_ante = lambda t: (0.135 + 0.05 * t, 0.145 + 0.055 * t)  # noqa: E731
    S_a, N_a = geo.tubo(cot, pul, (0, -1, 0), raio_ante)
    ante = peca(f"Antebraco.{lado}", "pele", rigido(fa))
    geo.tubo_solido(ante, S_a, 10, [0.02, 0.5, 0.98], cot + (pul - cot).normalized() * 0.0, pul)
    pa = peca(f"PlacasAntebraco.{lado}", "placa", rigido(fa))
    placas_tubo(pa, S_a, N_a, [(0.03, 0.98, 4, 0.5, 0.02)], 0.035, 0.17, alto=0.06)  # poucas placas grandes

    # Mão: palma larga (miolo + placa nas costas) e 4 garras grossas creme, curvas para a frente; polegar por dentro.
    eixo_m = (ponta_mao - pul).normalized()
    L = (ponta_mao - pul).length
    largura = V((1, 0, 0)) - eixo_m * eixo_m.x
    largura.normalize()
    frente_m = eixo_m.cross(largura).normalized()
    if frente_m.y > 0:
        frente_m = -frente_m
    mao = peca(f"Mao.{lado}", "pele", rigido(ha))
    S_h, N_h = geo.tubo(pul - eixo_m * 0.04, pul + eixo_m * (0.42 * L), largura, lambda t: (0.15, 0.11))
    geo.tubo_solido(mao, S_h, 8, [0.0, 0.55, 1.0], pul - eixo_m * 0.07, pul + eixo_m * (0.46 * L))
    pm = peca(f"PlacaMao.{lado}", "placa", rigido(ha))
    # Placa nas costas da mão (lado de fora: u = 0 aponta para +X; para R, para -X é u = pi).
    uc = 0.0 if s > 0 else math.pi
    cont = geo.contorno_chanfrado(uc - R(70), uc + R(70), 0.15, 0.85)
    geo.placa(pm, S_h, N_h, cont, (uc, 0.5), alto=0.04, fundo=0.03, papel_topo=ppl(pul, -0.02), papel_lado="sulco")
    garras = peca(f"Garras.{lado}", "creme", rigido(ha))
    for desvio in (-0.10, -0.035, 0.035, 0.10):
        b0 = pul + eixo_m * (0.40 * L) + largura * desvio + frente_m * 0.02
        d = (eixo_m + largura * desvio * 1.2).normalized()
        geo.cone(garras, b0, b0 + d * 0.20, 0.045, lados=5, ref=frente_m, achatar=0.8, curva=frente_m * 0.07)
    b0 = pul + eixo_m * (0.2 * L) - largura * s * 0.0 + frente_m * 0.08
    geo.cone(garras, b0, b0 + (eixo_m * 0.6 + frente_m * 0.6).normalized() * 0.12, 0.04, lados=5, ref=largura,
             curva=-frente_m * 0.02)

# =====================================================================================================================
# 5. Pernas curtas de placas, joelheira e pés largos com garras
# =====================================================================================================================
for lado, s in (("L", 1.0), ("R", -1.0)):
    th, sh, ft, to = f"Thigh.{lado}", f"Shin.{lado}", f"Foot.{lado}", f"Toe.{lado}"
    quad, joelho = B[th]
    _j, tornoz = B[sh]
    _t, ponta_pe = B[to]
    topo_coxa = quad + V((0, 0, 0.08))
    S_c, N_c = geo.tubo(topo_coxa, joelho, (0, -1, 0), lambda t: (0.175, 0.185))
    coxa = peca(f"Coxa.{lado}", "pele", rigido(th))
    geo.tubo_solido(coxa, S_c, 10, [0.0, 0.5, 1.0], topo_coxa + V((0, 0, 0.03)), joelho - V((0, 0, 0.06)))
    pc = peca(f"PlacasCoxa.{lado}", "placa", rigido(th))
    placas_tubo(pc, S_c, N_c, [(0.12, 0.92, 4, 0.5, -0.06)], 0.035, 0.18, alto=0.05)

    S_s, N_s = geo.tubo(joelho, tornoz, (0, -1, 0), lambda t: (0.165 + 0.03 * t, 0.175 + 0.03 * t))
    canela = peca(f"Canela.{lado}", "pele", rigido(sh))
    geo.tubo_solido(canela, S_s, 10, [-0.15, 0.5, 1.05], joelho + V((0, 0, 0.08)), tornoz - V((0, 0, 0.05)))
    ps = peca(f"PlacasCanela.{lado}", "placa", rigido(sh))
    placas_tubo(ps, S_s, N_s, [(0.25, 0.98, 4, 0.0, -0.12)], 0.035, 0.19, alto=0.05)
    # Joelheira: placa grande e abaulada na frente do joelho.
    cont = geo.contorno_chanfrado(R(-62), R(62), -0.22, 0.26)
    geo.placa(ps, S_s, N_s, cont, (0.0, 0.02), alto=0.07, fundo=0.04, bojo=1.5, papel_topo=ppl(joelho, -0.04),
              papel_lado="sulco")

    # Pé: bloco largo, sola reta no chão; trás no Foot, frente no Toe.
    def pesos_pe(q, ft=ft, to=to):
        return mistura_pesos({ft: 1.0}, {to: 1.0}, (-0.02 - q.y) / 0.06)

    pe = peca(f"Pe.{lado}", "pele", pesos_pe)
    xa = tornoz.x
    PA, PB = V((xa, 0.20, 0.11)), V((xa, -0.25, 0.09))
    S_pe, N_pe = geo.tubo(PA, PB, (0, 0, 1), lambda t: (0.115 - 0.02 * t, 0.20 + 0.02 * math.sin(math.pi * t)))
    geo.tubo_solido(pe, S_pe, 10, [0.0, 0.2, 0.55, 0.85, 1.0], PA + V((0, 0.05, 0)), PB + V((0, -0.04, 0)))
    pe.v = [V((q.x, q.y, max(q.z, 0.0))) for q in pe.v]
    ppe = peca(f"PlacaPe.{lado}", "placa", pesos_pe)
    for (t0, t1) in ((0.05, 0.50), (0.50, 0.92)):
        cont = geo.contorno_chanfrado(R(-70), R(70), t0 + 0.02, t1 - 0.02)
        geo.placa(ppe, S_pe, N_pe, cont, (0.0, (t0 + t1) / 2), alto=0.04, fundo=0.03,
                  papel_topo=ppl(S_pe(0, t0), -0.1), papel_lado="sulco")
    garras_pe = peca(f"GarrasPe.{lado}", "creme", rigido(to))
    for dx in (-0.12, 0.0, 0.12):
        b0 = V((xa + dx, -0.25, 0.07))
        geo.cone(garras_pe, b0, b0 + V((dx * 0.25, -0.11, -0.02)), 0.05, lados=5, ref=(0, 0, 1), achatar=0.75,
                 curva=V((0, 0, -0.03)))

# =====================================================================================================================
# 6. Cauda curta e grossa em anéis (presa ao Hips: o esqueleto não tem cadeia de cauda)
# =====================================================================================================================
CAUDA = [V((0, 0.26, 0.84)), V((0, 0.42, 0.71)), V((0, 0.58, 0.59)), V((0, 0.73, 0.48)), V((0, 0.87, 0.39)),
         V((0, 0.99, 0.33))]
RAIOS = [0.19, 0.16, 0.13, 0.10, 0.075]
cauda = peca("Cauda", "pele", rigido("Hips"))
aneis_cauda = peca("AneisCauda", "placa", rigido("Hips"))
esp_cauda = peca("EspinhosCauda", "creme", rigido("Hips"))
for i in range(len(RAIOS)):
    a, b = CAUDA[i], CAUDA[i + 1]
    r0 = RAIOS[i]
    r1 = RAIOS[i + 1] if i + 1 < len(RAIOS) else 0.05
    # Miolo contínuo e um anel de placa por segmento: estreito na frente, largo atrás (cobre a raiz do próximo).
    S_k, _n = geo.tubo(a, b, (0, 0, 1), lambda t, r0=r0, r1=r1: ((r0 + (r1 - r0) * t) * 0.85,) * 2)
    geo.tubo_solido(cauda, S_k, 8, [0.0, 1.0], a - (b - a).normalized() * 0.02, b + (b - a).normalized() * 0.02)
    S_r, _n = geo.tubo(a, b + (b - a) * 0.15, (0, 0, 1), lambda t, r0=r0, r1=r1: ((r0 * 0.92 + (r0 * 1.06 - r0 * 0.92) * t),) * 2)
    dsl = 0.0 if i % 2 else -0.08
    geo.tubo_solido(aneis_cauda, S_r, 8, [0.0, 0.55, 1.0], a, b + (b - a) * 0.15, papel=ppl(a, dsl))
    topo = a.lerp(b, 0.6) + V((0, 0, r0 * 1.0))
    geo.cone(esp_cauda, topo, topo + V((0, 0.07, 0.07)), 0.035, lados=4, ref=(1, 0, 0), achatar=0.6)
ponta = CAUDA[-1]
geo.cone(aneis_cauda, ponta - (ponta - CAUDA[-2]).normalized() * 0.04, ponta + (ponta - CAUDA[-2]).normalized() * 0.13,
         0.055, lados=8, ref=(0, 0, 1), papel=ppl(ponta, -0.05))

# =====================================================================================================================
# Junta tudo numa malha, acerta as normais, pinta (por canto) e liga ao esqueleto
# =====================================================================================================================
LOW = bpy.data.collections["LOW"]
for ob in list(LOW.objects):
    bpy.data.objects.remove(ob)
for me in list(bpy.data.meshes):
    if me.users == 0:
        bpy.data.meshes.remove(me)

verts, faces, papeis, pesos, niveis = [], [], [], [], []
for p in PECAS:
    base = len(verts)
    verts += [tuple(q) for q in p.v]
    niveis += p.nivel
    faces += [[base + i for i in f] for f in p.f]
    papeis += [x if x is not None else p.papel for x in p.papeis]
    pesos += [p.pesos(q) for q in p.v]
me = bpy.data.meshes.new("Dunamonte")
me.from_pydata(verts, [], faces)
me.update()
assert len(me.polygons) == len(faces), (len(me.polygons), len(faces))

bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
bm.to_mesh(me)
bm.free()
me.update()

cor = me.color_attributes.new("Cor", "FLOAT_COLOR", "CORNER")
for poli in me.polygons:
    papel = papeis[poli.index]
    for li, vi in zip(poli.loop_indices, poli.vertices):
        rgb, brilho = cor_canto(papel, poli.normal, me.vertices[vi].co, niveis[vi])
        cor.data[li].color = linear(rgb, brilho)
me.color_attributes.active_color = cor
me.color_attributes.render_color_index = me.color_attributes.find("Cor")
for poli in me.polygons:
    poli.use_smooth = False
nome_papel = [x[0] if isinstance(x, tuple) else x for x in papeis]
NOMES_PAPEIS = sorted(set(nome_papel))
papel_at = me.attributes.new("papel", "INT", "FACE")
papel_at.data.foreach_set("value", [NOMES_PAPEIS.index(x) for x in nome_papel])

mat = bpy.data.materials.get("Dunamonte") or bpy.data.materials.new("Dunamonte")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

corpo = bpy.data.objects.new("Dunamonte", me)
LOW.objects.link(corpo)
corpo["pecas"] = ",".join(p.nome for p in PECAS)
grupos = {o: corpo.vertex_groups.new(name=o) for o in OSSOS}
for vi, w in enumerate(pesos):
    soma = sum(w.values())
    for o, x in w.items():
        grupos[o].add([vi], x / soma, "REPLACE")
corpo.parent = arm
mod = corpo.modifiers.new("Armature", "ARMATURE")
mod.object = arm

tris = sum(len(p.vertices) - 2 for p in me.polygons)
print(f"peças: {len(PECAS)}  vértices: {len(me.vertices)}  faces: {len(me.polygons)}  triângulos: {tris}")
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
