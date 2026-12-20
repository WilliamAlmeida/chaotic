"""Aerisca v2, passo 1: modela a ave de rapina por código em volta do esqueleto ATUAL (ave) e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto + 18 clipes do aerisca.glb do jogo, sem a malha antiga). Reexecutável:
apaga e refaz a malha "Aerisca" da coleção LOW.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala: meia-envergadura do conceito
(~550 px) = ~1,6 m (a ponta da mão do esqueleto está a 1,35 m e as rêmiges passam dela), ~0,0029 m/px.

Pose: o repouso do esqueleto é o planeio (corpo inclinado, asas abertas quase na horizontal, pernas recolhidas). O
clipe "parado" (o que o jogo mais mostra) ergue o corpo uns 22°, pendura cauda e pernas e bate as asas: é nele que
a ave fica como na folha do conceito. Por isso a corda da asa (bordo de fuga) cai para trás E para baixo (~30° no
repouso, ~55° no parado): de frente aparece a face de baixo da asa (creme com a faixa escura) e de costas a de cima
(dourada), como no conceito, sem a asa virar uma linha de frente.

Peças (sólidos fechados; penas são lâminas com espessura):
  corpo em loft liso (peito creme com pintas, flancos e dorso dourados); cabeça de falcão (coroa dourada,
  sobrancelha creme, faixa escura atrás do olho e "bigode", bochecha e garganta creme), olhos âmbar, sobrancelha
  brava, cera amarela e bico cinza em gancho; crista de 7 penas em leque + 3 na nuca (base dourada, meio marrom,
  ponta azul-tempestade); asas em fileiras de penas sobrepostas (coberteiras pequenas, coberteiras médias com a
  ponta escura = faixa marrom, grandes coberteiras laranja, secundárias com ponta marrom e 7 primárias em dedos com
  ponta azul); cauda em leque de 7 penas com ponta azul e duas flâmulas compridas; calças de penas nas coxas,
  tarsos com escamas, 3 dedos para a frente + 1 para trás com garras escuras.
Cor: cor de vértice (sem textura). Alfa = 1 - brilho (toon.gdshader): só as pontas azuis e os olhos brilham.
"""
import math
import os
import sys

import bpy  # noqa: I001
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import geo  # noqa: E402
from geo import Peca, rigido, congelar  # noqa: E402

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
arm = bpy.data.objects["Esqueleto"]
OSSOS = [b.name for b in arm.data.bones]
B = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
V = Vector

# --- Paleta (sRGB), medida no conceito e escurecida/saturada para o toon do jogo (que clareia tons claros) ---------
CREME = (0.90, 0.83, 0.66)          # peito, garganta
CREME_ASA = (0.85, 0.76, 0.59)      # face de baixo das coberteiras
CREME_CLARO = (0.94, 0.88, 0.72)    # sobrancelha, bochecha
DOURADO = (0.80, 0.55, 0.26)        # dorso, coroa, face de cima da asa
DOURADO_CLARO = (0.85, 0.63, 0.34)
DOURADO_ESCURO = (0.64, 0.42, 0.20)
TAN = (0.74, 0.55, 0.33)            # flancos de baixo, coxas
MARROM = (0.36, 0.25, 0.19)         # faixa escura das asas
MARROM_FUNDO = (0.24, 0.16, 0.12)   # faixa do olho, garras
AZUL = (0.36, 0.60, 0.94)           # pontas de tempestade
AZUL_CLARO = (0.55, 0.76, 0.98)
AMBAR = (0.78, 0.42, 0.10)
PUPILA = (0.10, 0.06, 0.05)
CERA = (0.92, 0.70, 0.10)
BICO = (0.40, 0.40, 0.45)
BICO_CLARO = (0.55, 0.56, 0.62)
BICO_PONTA = (0.17, 0.16, 0.19)
TARSO = (0.80, 0.65, 0.38)
TARSO_ESC = (0.62, 0.48, 0.27)


def F(rgb, brilho=0.0, liso=False):
    """Papel fixo de face: (cor sRGB, brilho, sombreamento liso?)."""
    return (tuple(rgb), brilho, liso)


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def escurecer(rgb, k=0.75):
    return tuple(x * k for x in rgb)


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def _hash_i(i):
    s = math.sin(i * 91.345 + 7.13) * 43758.5453
    return s - math.floor(s)


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


# --- Pesos ------------------------------------------------------------------------------------------------------------
def pesos_polilinha(ancoras):
    """Pesos por projeção numa polilinha de âncoras [(ponto, osso)]: entre duas âncoras, mistura linear dos ossos."""
    pts = [V(a) for a, _ in ancoras]
    ossos = [o for _, o in ancoras]

    def f(q):
        melhor = None
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            ab = b - a
            t = max(0.0, min(1.0, (q - a).dot(ab) / max(ab.length_squared, 1e-9)))
            d = (a + ab * t - q).length
            if melhor is None or d < melhor[0]:
                melhor = (d, i, t)
        _d, i, t = melhor
        w = {}
        w[ossos[i]] = w.get(ossos[i], 0.0) + 1 - t
        w[ossos[i + 1]] = w.get(ossos[i + 1], 0.0) + t
        return {o: x for o, x in w.items() if x > 1e-4}
    return f


def meio(osso):
    h, t = B[osso]
    return (h + t) * 0.5


pesos_corpo = pesos_polilinha([(meio("Tail1") + V((0, 0.03, 0)), "Tail1"), (meio("Hips"), "Hips"), (meio("Spine"), "Spine"),
                               (meio("Chest"), "Chest"), (meio("Neck"), "Neck"), (meio("Head"), "Head")])
_cauda = [(B["Tail1"][0], "Tail1")] + [(B[f"Tail{i}"][0], f"Tail{i}") for i in range(2, 6)] + [(B["Tail5"][1], "Tail5"),
                                                                                          (B["Tail5"][1] + V((0, 2, -0.3)), "Tail5")]
pesos_cauda = pesos_polilinha([(B["Tail1"][0] + V((0, -0.08, 0.02)), "Hips")] + _cauda)


# --- Construtores ------------------------------------------------------------------------------------------------------
def perfil_redonda(t):
    if t <= 0.72:
        return 0.72 + 0.28 * (t / 0.72)
    return max(0.16, math.sqrt(max(0.0, 1 - ((t - 0.72) / 0.28) ** 2)))


def perfil_ponta(t):
    if t <= 0.55:
        return 0.62 + 0.38 * math.sin(math.pi * 0.5 * t / 0.55)
    return max(0.07, 1 - ((t - 0.55) / 0.45) ** 1.5)


def perfil_pluma(t):
    return max(0.10, (1 - t) ** 0.7 * (0.75 + 0.25 * math.sin(math.pi * min(1.0, t / 0.4) * 0.5)))


def perfil_flamula(t):
    if t < 0.74:
        return 0.55 - 0.1 * t
    if t < 0.88:
        return 0.48 + 0.52 * (t - 0.74) / 0.14
    return max(0.06, 1 - (t - 0.88) / 0.12)


PERFIS = {
    "redonda": (perfil_redonda, [0.0, 0.40, 0.72, 0.88, 1.0]),
    "ponta": (perfil_ponta, [0.0, 0.3, 0.55, 0.78, 1.0]),
    "pluma": (perfil_pluma, [0.0, 0.3, 0.6, 0.85, 1.0]),
    "flamula": (perfil_flamula, [0.0, 0.25, 0.5, 0.74, 0.82, 0.88, 0.95, 1.0]),
}


def pena(p, raiz, direcao, normal, comp, larg, h0, h1, bandas, perfil="redonda", curva=0.0, torcao=0.0):
    """Lâmina de pena (sólido fechado): raiz -> raiz + direcao*comp, largura `larg` (perfil), espessura h0 -> h1 na
    direção `normal` (que aponta para o DORSO). `bandas` = [(t_fim, cor_dorso, cor_ventre, brilho)]. `curva` dobra a
    pena para o ventre (fração do comprimento); `torcao` gira a lâmina em volta do eixo (rad) para as penas vizinhas
    se sobreporem como telhas."""
    d = V(direcao).normalized()
    n = V(normal) - d * V(normal).dot(d)
    n.normalize()
    lat = d.cross(n).normalized()
    if torcao:
        n, lat = (n * math.cos(torcao) + lat * math.sin(torcao)), (lat * math.cos(torcao) - n * math.sin(torcao))
    f, estacoes = PERFIS[perfil]
    ts = sorted(set([round(t, 4) for t in estacoes] + [round(b[0], 4) for b in bandas if 0 < b[0] < 1]))
    aneis = []
    for t in ts:
        w = larg * f(t) * 0.5
        h = (h0 + (h1 - h0) * t) * 0.5
        c = V(raiz) + d * (comp * t) - n * (curva * comp * t * t)
        aneis.append([p.vert(c + lat * w + n * h), p.vert(c - lat * w + n * h), p.vert(c - lat * w - n * h),
                      p.vert(c + lat * w - n * h)])

    def banda(t):
        for b in bandas:
            if t <= b[0] + 1e-6:
                return b
        return bandas[-1]
    for i in range(len(ts) - 1):
        _t, dorso, ventre, br = banda((ts[i] + ts[i + 1]) * 0.5)
        a, b = aneis[i], aneis[i + 1]
        p.face([a[0], a[1], b[1], b[0]], F(dorso, br))
        p.face([a[3], b[3], b[2], a[2]], F(ventre, br))
        borda = F(escurecer(mistura(dorso, ventre, 0.5), 0.95), br)
        p.face([a[1], a[2], b[2], b[1]], borda)
        p.face([a[0], b[0], b[3], a[3]], borda)
    _t, dorso, ventre, br = banda(0.0)
    p.face(aneis[0], F(ventre, br))
    _t, dorso, ventre, br = banda(1.0)
    p.face(list(reversed(aneis[-1])), F(ventre, br))


def loft_estacoes(p, estacoes, n, papel=None, polos=True):
    """estacoes = [(centro, eixo, ref, r_ref, r_lado, r_ref_oposto)]: elipses (meia-elipse diferente do lado oposto a
    ref). Fecha as pontas com polos um pouco além das estações extremas."""
    aneis = [geo.anel(c, e, r, ra, rl, n, 0.0, ry_tras=rt) for c, e, r, ra, rl, rt in estacoes]
    pi = po = None
    if polos:
        c0, e0 = V(estacoes[0][0]), V(estacoes[0][1]).normalized()
        c1, e1 = V(estacoes[-1][0]), V(estacoes[-1][1]).normalized()
        pi = c0 - e0 * min(estacoes[0][3], estacoes[0][4]) * 0.5
        po = c1 + e1 * min(estacoes[-1][3], estacoes[-1][4]) * 0.5
    geo.loft(p, aneis, [0.0] * len(aneis), polo_ini=pi, polo_fim=po, papel=papel)


def tubo(p, pontos, raios, n=8, ref=(0, 0, 1), papel=None):
    """Tubo por uma polilinha com raio por ponto (fechado nas pontas)."""
    pts = [V(q) for q in pontos]
    est = []
    for i, q in enumerate(pts):
        a = pts[max(0, i - 1)]
        b = pts[min(len(pts) - 1, i + 1)]
        est.append((q, b - a, ref, raios[i], raios[i], None))
    loft_estacoes(p, est, n, papel)


def elipsoide(p, centro, eixo, ref, r_eixo, r_ref, r_lado, n=12, m=7, papel=None):
    c, e = V(centro), V(eixo).normalized()
    est = []
    for k in range(1, m):
        a = math.pi * k / m
        z = -math.cos(a)
        s = math.sin(a)
        est.append((c + e * (z * r_eixo), e, ref, r_ref * s, r_lado * s, None))
    aneis = [geo.anel(q, ee, r, ra, rl, n) for q, ee, r, ra, rl, _ in est]
    geo.loft(p, aneis, [0.0] * len(aneis), polo_ini=c - e * r_eixo, polo_fim=c + e * r_eixo, papel=papel)


# =====================================================================================================================
# 1. Corpo: loft liso ao longo da espinha (da base da cauda até o pescoço), peito fundo e redondo
# =====================================================================================================================
def cor_corpo(n, c):
    eixo = V((0, -0.86, 0.50))
    ventre = V((0, -0.50, -0.86))
    v = n.dot(ventre)
    h = _hash(V((round(c.x * 22), round(c.y * 22), round(c.z * 22))))
    if c.y < -0.30 and n.dot(eixo) > -0.2 and v > -0.35:
        return F(CREME, 0, True)  # garganta
    if v > 0.25 and abs(n.x) < 0.80:
        # Peito creme; pintas em gota nos lados de baixo.
        return F(CREME if v > 0.55 or c.y < -0.05 else mistura(CREME, TAN, 0.35), 0, True)
    if v > -0.15:
        return F(TAN, 0, True)  # flancos
    return F(DOURADO, 0, True)  # dorso


CORPO = [  # (y, z do centro, meia-largura, raio dorso, raio ventre)
    (0.50, 0.555, 0.050, 0.045, 0.045),
    (0.43, 0.575, 0.095, 0.075, 0.085),
    (0.34, 0.600, 0.135, 0.105, 0.125),
    (0.23, 0.635, 0.165, 0.125, 0.165),
    (0.11, 0.680, 0.195, 0.140, 0.200),
    (-0.01, 0.735, 0.212, 0.148, 0.222),
    (-0.12, 0.790, 0.218, 0.148, 0.222),
    (-0.22, 0.850, 0.205, 0.138, 0.205),
    (-0.30, 0.905, 0.178, 0.122, 0.172),
    (-0.37, 0.960, 0.148, 0.110, 0.140),
    (-0.43, 1.010, 0.128, 0.102, 0.122),
    (-0.48, 1.050, 0.112, 0.094, 0.108),
]
corpo = peca("Corpo", cor_corpo, pesos_corpo)
est = []
for i, (y, z, rx, rd, rv) in enumerate(CORPO):
    a = V((0, CORPO[max(0, i - 1)][0], CORPO[max(0, i - 1)][1]))
    b = V((0, CORPO[min(len(CORPO) - 1, i + 1)][0], CORPO[min(len(CORPO) - 1, i + 1)][1]))
    eixo = (b - a).normalized()  # aponta para a cabeça
    ventre = V((0, 0, -1)) - eixo * eixo.z * -1
    ventre = (V((0, 0, -1)) - eixo * V((0, 0, -1)).dot(eixo)).normalized()
    est.append(((0, y, z), eixo, ventre, rv, rx, rd))
loft_estacoes(corpo, est, 18, papel=cor_corpo)

# =====================================================================================================================
# 2. Cabeça de falcão
# =====================================================================================================================
HC = V((0, -0.548, 1.128))


def cor_cabeca(n, c):
    ax = abs(c.x)
    if c.z > 1.150 + 0.014 and c.z < 1.150 + 0.042 and ax > 0.045 and c.y < -0.47 and n.z < 0.75:
        return F(CREME_CLARO, 0, True)  # sobrancelha clara
    if n.z > 0.50 or (c.y > -0.50 and c.z > 1.10):
        return F(DOURADO if _hash(c) > 0.2 else DOURADO_CLARO, 0, True)  # coroa e nuca
    if c.z < 1.135:
        return F(CREME_CLARO if c.y < -0.52 else CREME, 0, True)  # bochecha e garganta
    return F(DOURADO_CLARO, 0, True)


INICIO_CABECA = len(PECAS)
cabeca = peca("Cabeca", cor_cabeca, rigido("Head"))
CAB = [  # (y, dz do centro, meia-largura, meia-altura em cima, meia-altura embaixo)
    (-0.425, 0.000, 0.055, 0.050, 0.050),
    (-0.445, 0.004, 0.085, 0.080, 0.085),
    (-0.475, 0.006, 0.102, 0.098, 0.100),
    (-0.510, 0.006, 0.110, 0.104, 0.106),
    (-0.550, 0.004, 0.110, 0.104, 0.104),
    (-0.590, 0.000, 0.104, 0.096, 0.096),
    (-0.625, -0.006, 0.090, 0.082, 0.084),
    (-0.652, -0.010, 0.068, 0.062, 0.066),
    (-0.668, -0.012, 0.040, 0.040, 0.042),
]
est = [((0, y, HC.z + dz), (0, -1, 0), (0, 0, 1), cima, larg, baixo) for y, dz, larg, cima, baixo in CAB]
loft_estacoes(cabeca, est, 16, papel=cor_cabeca)
bvh_cab = cabeca.bvh()

# Faixa escura atrás do olho e "bigode" (fitas projetadas na superfície de cada lado).
faixa = peca("FaixaOlho", F(MARROM_FUNDO, 0, True), rigido("Head"))
for de, s in (("+X", 1), ("-X", -1)):
    for linha, larg in (([(-0.612, 1.150), (-0.575, 1.152), (-0.535, 1.146), (-0.495, 1.132), (-0.468, 1.115)], 0.030),
                        ([(-0.618, 1.140), (-0.606, 1.110), (-0.588, 1.084), (-0.566, 1.066)], 0.030)):
        am = geo.projetar(bvh_cab, geo.densificar(linha, 0.012), de, None)
        geo.veio(faixa, am, largura=larg, espessura=0.006, saliencia=0.0015, papel=F(MARROM_FUNDO, 0, True))

# Olhos âmbar com pupila, na frente-lado do rosto, e a sobrancelha brava por cima.
for s in (1, -1):
    fora = V((s * 0.62, -0.78, 0.06)).normalized()
    alvo = V((s * 0.0, -0.56, 1.152))
    hit = bvh_cab.ray_cast(alvo + fora * 0.5, -fora, 1.0)[0]
    olho = peca(f"Olho.{'L' if s > 0 else 'R'}", F(AMBAR, 0.15, True), rigido("Head"))
    elipsoide(olho, hit - fora * 0.006, fora, (0, 0, 1), 0.020, 0.026, 0.026, n=10, m=5)
    pup = peca(f"Pupila.{'L' if s > 0 else 'R'}", F(PUPILA, 0, True), rigido("Head"))
    elipsoide(pup, hit + fora * 0.012, fora, (0, 0, 1), 0.006, 0.012, 0.011, n=8, m=4)
    brilho = peca(f"BrilhoOlho.{'L' if s > 0 else 'R'}", F((1, 1, 1), 0.5, True), rigido("Head"))
    elipsoide(brilho, hit + fora * 0.017 + V((0, 0, 0.008)) + V((s * 0.004, 0, 0)), fora, (0, 0, 1), 0.003, 0.005, 0.005,
              n=6, m=3)

    def cor_sobr(n, c):
        return F(DOURADO if n.z > 0.2 else MARROM_FUNDO, 0, False)
    sob = peca(f"Sobrancelha.{'L' if s > 0 else 'R'}", cor_sobr, rigido("Head"))
    geo.prisma(sob, (s * 0.022, -0.668, 1.168), (s * 0.112, -0.575, 1.186), [(0.15, 0.022), (0.55, 0.026), (0.9, 0.014)],
               lados=4, ref=(0, -0.3, 1), papel=cor_sobr, achatar=0.55, anti=False)

# Cera amarela e bico cinza em gancho.
cera = peca("Cera", F(CERA, 0.0, True), rigido("Head"))
loft_estacoes(cera, [((0, -0.622, 1.118), (0, -1, 0), (0, 0, 1), 0.050, 0.052, 0.045),
                     ((0, -0.652, 1.116), (0, -1, -0.05), (0, 0, 1), 0.050, 0.050, 0.044),
                     ((0, -0.676, 1.114), (0, -1, -0.1), (0, 0, 1), 0.043, 0.040, 0.038)], 12)


def cor_bico(n, c):
    if c.y < -0.745 and c.z < 1.08:
        return F(BICO_PONTA, 0, True)
    return F(BICO_CLARO if n.z > 0.45 else BICO, 0, True)


bico = peca("Bico", cor_bico, rigido("Head"))
BICO_EST = [  # (y, z, meia-largura, meia-altura em cima, embaixo)
    (-0.660, 1.112, 0.036, 0.040, 0.034),
    (-0.700, 1.108, 0.030, 0.036, 0.028),
    (-0.735, 1.098, 0.022, 0.030, 0.020),
    (-0.762, 1.080, 0.015, 0.022, 0.013),
    (-0.776, 1.058, 0.010, 0.014, 0.009),
]
est = []
for i, (y, z, lg, ci, ba) in enumerate(BICO_EST):
    a = BICO_EST[max(0, i - 1)]
    b = BICO_EST[min(len(BICO_EST) - 1, i + 1)]
    eixo = V((0, b[0] - a[0], b[1] - a[1])).normalized()
    cima = (V((0, 0, 1)) - eixo * eixo.z).normalized()
    est.append(((0, y, z), eixo, cima, ci, lg, ba))
aneis = [geo.anel(q, e, r, ra, rl, 10, 0.0, ry_tras=rt) for q, e, r, ra, rl, rt in est]
geo.loft(bico, aneis, [0.0] * len(aneis), polo_ini=(0, -0.645, 1.112), polo_fim=(0, -0.772, 1.030))

# Crista: 7 penas em leque no alto da cabeça + 3 na nuca, varridas para trás.
BANDAS_CRISTA = [(0.45, DOURADO, DOURADO_CLARO, 0.0), (0.72, MARROM, MARROM, 0.0), (1.0, AZUL, AZUL, 0.25)]
crista = peca("Crista", F(DOURADO), rigido("Head"))
for i, (ang, comp) in enumerate(((-62, 0.14), (-42, 0.20), (-21, 0.25), (0, 0.28), (21, 0.25), (42, 0.20), (62, 0.14))):
    a = math.radians(ang)
    raiz = V((0.065 * math.sin(a), -0.555 + 0.02 * abs(math.sin(a)), 1.205 - 0.03 * abs(math.sin(a))))
    d = V((math.sin(a) * 0.72, 0.80, 0.55 * math.cos(a) + 0.10)).normalized()
    nrm = V((0, -1, 0.35))
    pena(crista, raiz, d, nrm, comp, 0.050, 0.022, 0.008, BANDAS_CRISTA, "pluma", curva=-0.10)
for ang, comp in ((-25, 0.20), (0, 0.24), (25, 0.20)):
    a = math.radians(ang)
    raiz = V((0.05 * math.sin(a), -0.47, 1.17))
    d = V((math.sin(a) * 0.5, 0.82, 0.45)).normalized()
    pena(crista, raiz, d, V((0, -0.5, 1)), comp, 0.045, 0.020, 0.007, BANDAS_CRISTA, "pluma", curva=-0.08)

# Cabeça maior que a do esqueleto antigo (no conceito ela tem ~70% da largura do peito): escala em volta de HC.
ESCALA_CABECA = 1.13
for p in PECAS[INICIO_CABECA:]:
    p.v = [HC + (q - HC) * ESCALA_CABECA for q in p.v]

# Pintas em gota nos lados de baixo do peito (gotas achatadas sobre a superfície).
bvh_corpo = corpo.bvh()
pintas = peca("Pintas", F(mistura(MARROM, TAN, 0.2), 0, True), pesos_corpo)
for x, z, r in ((0.07, 0.80, 0.016), (-0.08, 0.79, 0.015), (0.12, 0.74, 0.014), (-0.125, 0.73, 0.015),
                (0.05, 0.71, 0.015), (-0.04, 0.69, 0.014), (0.10, 0.66, 0.016), (-0.11, 0.655, 0.015),
                (0.15, 0.80, 0.013), (-0.155, 0.81, 0.013), (0.0, 0.645, 0.013)):
    hit = bvh_corpo.ray_cast(V((x * 1.1, -2.0, z)), V((0, 1, 0)), 5.0)
    if hit[0] is None:
        continue
    nrm = hit[1] if hit[1].y < 0 else -hit[1]
    elipsoide(pintas, hit[0] + nrm * 0.001, V((0, 0, 1)) - nrm * nrm.z, nrm, r * 1.6, 0.004, r, n=6, m=3)

# Manto: penas pequenas em escama no dorso, entre as asas (desencontradas, de tamanhos diferentes).
manto = peca("Manto", F(DOURADO), pesos_corpo)
for i, (x, y, comp) in enumerate(((0.0, -0.30, 0.10), (0.075, -0.27, 0.09), (-0.075, -0.27, 0.09), (0.04, -0.20, 0.11),
                                  (-0.04, -0.20, 0.11), (0.115, -0.17, 0.09), (-0.115, -0.17, 0.09), (0.0, -0.12, 0.12),
                                  (0.075, -0.09, 0.11), (-0.075, -0.09, 0.11), (0.035, -0.01, 0.12), (-0.035, -0.01, 0.12),
                                  (0.12, 0.01, 0.10), (-0.12, 0.01, 0.10), (0.0, 0.08, 0.12), (0.08, 0.10, 0.10),
                                  (-0.08, 0.10, 0.10))):
    hit = bvh_corpo.ray_cast(V((x, y, 2.0)), V((0, 0, -1)), 5.0)
    if hit[0] is None:
        continue
    nrm = hit[1] if hit[1].z > 0 else -hit[1]
    d = V((x * 0.6, 0.86, -0.5))
    d = (d - nrm * d.dot(nrm)).normalized()
    raiz = hit[0] - d * 0.01 - nrm * 0.004
    j = _hash_i(i * 13)
    pena(manto, raiz, d, nrm, comp * (0.9 + 0.2 * j), 0.085 * (0.9 + 0.2 * j), 0.016, 0.006,
         [(0.65, DOURADO, DOURADO, 0.0), (1.0, DOURADO_CLARO if i % 3 else DOURADO_ESCURO, DOURADO, 0.0)], "redonda",
         curva=0.04)

# =====================================================================================================================
# 3. Asas: fileiras de penas sobrepostas ao longo dos ossos do braço
# =====================================================================================================================
BANDAS = {
    # (t_fim, cor do dorso (vista de costas), cor do ventre (vista de frente), brilho)
    "pequenas": [(1.0, DOURADO, CREME_ASA, 0.0)],
    "medias": [(0.40, DOURADO_ESCURO, CREME_ASA, 0.0), (0.86, MARROM, MARROM, 0.0),
               (1.0, mistura(CREME_ASA, DOURADO_CLARO, 0.4), MARROM, 0.0)],
    "grandes": [(0.62, DOURADO, mistura(DOURADO, TAN, 0.5), 0.0), (1.0, DOURADO_CLARO, CREME_ASA, 0.0)],
    "secundarias": [(0.58, DOURADO, CREME_ASA, 0.0), (0.80, DOURADO_ESCURO, mistura(TAN, MARROM, 0.35), 0.0),
                    (1.0, MARROM, MARROM, 0.0)],
    "cob_primarias": [(0.60, DOURADO, CREME_ASA, 0.0), (1.0, MARROM, MARROM, 0.0)],
    "primarias": [(0.38, DOURADO, mistura(CREME_ASA, TAN, 0.4), 0.0), (0.74, MARROM, MARROM, 0.0),
                  (0.80, mistura(MARROM, AZUL, 0.5), mistura(MARROM, AZUL, 0.5), 0.1), (1.0, AZUL, AZUL_CLARO, 0.25)],
}


def espessura_asa(d, u):
    """Espessura da asa a uma distância d do bordo de ataque (a fileira de cima é sempre mais grossa que a de baixo
    no mesmo ponto, então as pontas de cada fileira cobrem a raiz da seguinte dos dois lados)."""
    return max(0.006, (0.050 - 0.075 * d) * (1.0 - 0.45 * u))


for lado, s in (("L", 1.0), ("R", -1.0)):
    ua, fa, ha = f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}"
    A0, A1 = B[ua]
    A2 = B[fa][1]
    A3 = B[ha][1]
    E1, E2, E3 = (A1 - A0).normalized(), (A2 - A1).normalized(), (A3 - A2).normalized()
    pesos_braco = pesos_polilinha([(A0 - E1 * 0.10, "Chest"), (A0 + E1 * 0.04, ua), (A1 - E1 * 0.06, ua),
                                   (A1 + E2 * 0.06, fa), (A2 - E2 * 0.05, fa), (A2 + E3 * 0.05, ha), (A3, ha)])
    L01, L12, L23 = (A1 - A0).length, (A2 - A1).length, (A3 - A2).length

    def ponto_interno(u):
        """u = 0 no ombro, 1 no pulso: ponto do bordo de ataque e tangente suavizada."""
        arco = u * (L01 + L12)
        if arco <= L01:
            q = A0 + E1 * arco
        else:
            q = A1 + E2 * (arco - L01)
        k = max(0.0, min(1.0, (arco - (L01 - 0.12)) / 0.24))
        return q, (E1 * (1 - k) + E2 * k).normalized()

    def quadro(E, u):
        caida = math.radians(32 - 8 * u)
        C = V((0, math.cos(caida), -math.sin(caida)))
        C = (C - E * C.dot(E)).normalized()
        N = (E.cross(C) * s).normalized()
        return C, N

    # Bordo de ataque: tubo achatado ao longo do braço (coberteiras marginais), dourado em cima e tan embaixo.
    def cor_bordo(n, c, _s=s):
        return F(DOURADO if n.z > 0.0 else mistura(TAN, CREME_ASA, 0.3), 0, True)
    bordo = peca(f"BordoAsa.{lado}", cor_bordo, pesos_braco)
    est = []
    PONTOS = [(-0.12, 0.070, 0.042), (0.0, 0.066, 0.040), (0.2, 0.060, 0.036), (0.45, 0.054, 0.032), (0.7, 0.048, 0.028),
              (0.9, 0.042, 0.025), (1.0, 0.040, 0.024)]
    for u, rc, rn in PONTOS:
        q, E = ponto_interno(max(0.0, u))
        if u < 0:
            q = A0 + E1 * (u * (L01 + L12))
        C, N = quadro(E, max(0.0, u))
        est.append((q + C * 0.022, E, C, rc, rn, rc * 0.7))
    for v, rc, rn in ((0.35, 0.034, 0.020), (0.7, 0.026, 0.016), (0.95, 0.018, 0.012)):
        q = A2.lerp(A3, v)
        C, N = quadro(E3, 1.0)
        est.append((q + C * 0.016, E3, C, rc, rn, rc * 0.7))
    loft_estacoes(bordo, est, 10, papel=cor_bordo)

    # Fileiras da parte interna (ombro -> pulso).
    FILEIRAS = [  # (nome, deslocamento na corda, comprimento, largura, quantidade, perfil, curva)
        ("pequenas", 0.035, 0.145, 0.074, 13, "redonda", 0.0),
        ("medias", 0.135, 0.150, 0.080, 12, "redonda", 0.02),
        ("grandes", 0.235, 0.160, 0.085, 12, "redonda", 0.03),
        ("secundarias", 0.315, 0.300, 0.090, 12, "redonda", 0.05),
    ]
    for r, (nome, desl, comp, larg, qtd, perfil, curva) in enumerate(FILEIRAS):
        p = None
        for k in range(qtd):
            j = _hash_i(k * 7 + r * 31 + (0 if s > 0 else 3))
            u = (k + 0.25 + 0.5 * j) / qtd * 1.06 - 0.02
            q, E = ponto_interno(max(0.0, min(1.0, u)))
            C, N = quadro(E, max(0.0, min(1.0, u)))
            enc = 1.0 - 0.12 * max(0.0, u)  # a corda encurta um pouco para o pulso
            raiz = q + C * (desl * enc) + N * (0.0016 if k % 2 else -0.0016)
            dirc = (C + E * (0.10 + 0.25 * u)).normalized()
            cmp = comp * enc * (0.93 + 0.14 * j)
            h0 = espessura_asa(desl * enc, u) + 0.004 * (3 - r)
            h1 = espessura_asa((desl + comp) * enc, u) + 0.004 * (3 - r)
            pf = congelar(pesos_braco, raiz)
            pp = peca(f"Asa_{nome}{k}.{lado}", F(DOURADO), pf)
            pena(pp, raiz, dirc, N, cmp, larg * (0.9 + 0.2 * j) * (1.0 - 0.15 * u), h0, h1, BANDAS[nome], perfil,
                 curva=curva, torcao=0.05 * s)

    # Mão: coberteiras das primárias e as 7 primárias em leque ("dedos").
    C3, N3 = quadro(E3, 1.0)
    for k in range(6):
        v = (k + 0.4) / 6
        raiz = A2.lerp(A3, v * 0.9) + C3 * 0.02 + N3 * (0.0016 if k % 2 else -0.0016)
        phi = math.radians(70 - 50 * v)
        dirc = (E3 * math.cos(phi) + C3 * math.sin(phi)).normalized()
        pp = peca(f"CobPrimaria{k}.{lado}", F(DOURADO), congelar(pesos_braco, raiz))
        pena(pp, raiz, dirc, N3, 0.20 - 0.05 * v, 0.075, 0.032, 0.018, BANDAS["cob_primarias"], "redonda", curva=0.02)
    PRIMARIAS = [(0.02, 76, 0.52), (0.18, 64, 0.62), (0.34, 52, 0.69), (0.50, 40, 0.72), (0.66, 28, 0.70),
                 (0.82, 17, 0.64), (0.97, 7, 0.55)]
    for k, (v, ang, comp) in enumerate(PRIMARIAS):
        raiz = A2.lerp(A3, v) + C3 * 0.015 + N3 * (0.002 if k % 2 else -0.002)
        phi = math.radians(ang)
        dirc = (E3 * math.cos(phi) + C3 * math.sin(phi) + N3 * 0.04).normalized()
        pp = peca(f"Primaria{k}.{lado}", F(DOURADO), congelar(pesos_braco, raiz))
        pena(pp, raiz, dirc, N3, comp, 0.078, 0.016, 0.006, BANDAS["primarias"], "ponta", curva=0.03, torcao=0.08 * s)

# =====================================================================================================================
# 4. Cauda: leque de 7 penas e duas flâmulas compridas (pesos ao longo da cadeia Tail1..Tail5)
# =====================================================================================================================
T0 = B["Tail1"][0] + V((0, 0.02, 0.0))
TD = (B["Tail5"][1] - B["Tail1"][0]).normalized()
TL = V((1, 0, 0))
TN = TL.cross(TD).normalized()
if TN.z < 0:
    TN = -TN
BANDAS_CAUDA = [(0.55, DOURADO, TAN, 0.0), (0.80, MARROM, MARROM, 0.0), (1.0, AZUL, AZUL_CLARO, 0.25)]
for k, ang in enumerate((-42, -28, -14, 0, 14, 28, 42)):
    a = math.radians(ang)
    dirc = (TD * math.cos(a) + TL * math.sin(a)).normalized()
    raiz = T0 + TL * (0.04 * math.sin(a)) + TN * (0.002 * (k % 2) - 0.004 * abs(math.sin(a)))
    pp = peca(f"Cauda{k}", F(DOURADO), pesos_cauda)
    pena(pp, raiz, dirc, TN, 0.44 - 0.07 * abs(math.sin(a)) ** 1.2, 0.085, 0.020, 0.008, BANDAS_CAUDA, "redonda",
         curva=0.04)
BANDAS_FLAMULA = [(0.70, DOURADO, TAN, 0.0), (0.82, MARROM, MARROM, 0.0), (1.0, AZUL, AZUL_CLARO, 0.25)]
for k, ang in enumerate((-15, 15)):
    a = math.radians(ang)
    dirc = (TD * math.cos(a) + TL * math.sin(a) - TN * 0.08).normalized()
    raiz = T0 + TL * (0.03 * math.sin(a) / abs(math.sin(a))) + TN * 0.006
    pp = peca(f"Flamula{k}", F(DOURADO), pesos_cauda)
    pena(pp, raiz, dirc, TN, 1.02, 0.075, 0.014, 0.008, BANDAS_FLAMULA, "flamula", curva=0.05)

# =====================================================================================================================
# 5. Pernas: calças de penas, tarso com escamas, dedos e garras
# =====================================================================================================================
for lado, s in (("L", 1.0), ("R", -1.0)):
    th, sh, ft, to = f"Thigh.{lado}", f"Shin.{lado}", f"Foot.{lado}", f"Toe.{lado}"
    quadril, joelho = B[th]
    tornozelo = B[sh][1]
    pe_fim = B[ft][1]
    dedo_fim = B[to][1]

    def pesos_coxa(q, _th=th, _q=quadril):
        k = max(0.0, min(1.0, (q.z - (_q.z - 0.03)) / 0.08))
        return {"Hips": k, _th: 1 - k} if 0 < k < 1 else ({"Hips": 1.0} if k >= 1 else {_th: 1.0})

    def cor_coxa(n, c):
        return F(mistura(TAN, DOURADO_ESCURO, 0.3), 0, True)
    coxa = peca(f"Coxa.{lado}", cor_coxa, pesos_coxa)
    eixo = (joelho - quadril).normalized()
    elipsoide(coxa, quadril.lerp(joelho, 0.45) + V((s * -0.01, 0.0, 0.01)), eixo, (0, -1, 0), 0.12, 0.085, 0.078, n=12, m=7)
    # Franja de penas na barra da calça.
    for i, ang in enumerate((-50, -15, 20, 55)):
        a = math.radians(ang)
        lat = V((s * math.cos(a), -math.sin(a), 0))
        raiz = joelho + lat * 0.045 + V((0, 0.0, 0.03))
        pp = peca(f"FranjaCoxa{i}.{lado}", F(TAN), rigido(th))
        pena(pp, raiz, (lat * 0.4 + V((0, 0.25, -1))).normalized(), lat, 0.07, 0.05, 0.012, 0.006,
             [(1.0, TAN, TAN, 0.0)], "redonda")

    def cor_tarso(n, c, _j=joelho, _t=tornozelo):
        t = (c - _j).dot(_t - _j) / (_t - _j).length_squared
        return F(TARSO if int(t * 7) % 2 == 0 else TARSO_ESC, 0, False)
    tarso = peca(f"Tarso.{lado}", cor_tarso, rigido(sh))
    tubo(tarso, [joelho.lerp(tornozelo, t) for t in (0.0, 0.3, 0.6, 0.9, 1.0)], [0.030, 0.028, 0.026, 0.025, 0.024],
         n=8, ref=(0, 0, 1), papel=cor_tarso)
    bola = peca(f"Calcanhar.{lado}", F(TARSO_ESC, 0, True), rigido(ft))
    elipsoide(bola, tornozelo, (pe_fim - tornozelo), (0, 0, 1), 0.035, 0.030, 0.034, n=8, m=5)
    # Dedos: 3 para a frente (Foot -> Toe) e 1 para trás; garras escuras curvadas para a "palma" (-Z no repouso,
    # que vira a frente quando o parado pendura o pé).
    f_dir = (dedo_fim - tornozelo).normalized()
    palma = (V((0, 0, -1)) - f_dir * f_dir.z * -1)
    palma = (V((0, 0, -1)) - f_dir * V((0, 0, -1)).dot(f_dir)).normalized()
    lat = f_dir.cross(palma).normalized()
    for i, ang in enumerate((-24, 0, 24)):
        a = math.radians(ang)
        d = (f_dir * math.cos(a) + lat * math.sin(a)).normalized()
        p0 = tornozelo + d * 0.015
        p1 = p0 + d * 0.085
        p2 = p1 + (d + palma * 0.25).normalized() * 0.065
        dd = peca(f"Dedo{i}.{lado}", F(TARSO, 0, False), rigido(ft))
        geo.prisma(dd, p0, p1 + d * 0.012, [(0.1, 0.019), (0.5, 0.018), (0.9, 0.019)], lados=6, ref=palma, anti=False,
                   papel=F(TARSO))
        dd2 = peca(f"DedoPonta{i}.{lado}", F(TARSO_ESC, 0, False), rigido(to))
        geo.prisma(dd2, p1 - d * 0.008, p2 + d * 0.01, [(0.1, 0.018), (0.5, 0.017), (0.9, 0.016)], lados=6, ref=palma,
                   anti=False, papel=F(TARSO_ESC))
        g = peca(f"Garra{i}.{lado}", F(MARROM_FUNDO, 0, False), rigido(to))
        d2 = (d + palma * 0.25).normalized()
        geo.prisma(g, p2, p2 + d2 * 0.035 + palma * 0.035, [(0.15, 0.014), (0.55, 0.010)], lados=5, ref=palma, anti=False,
                   papel=F(MARROM_FUNDO))
    d = (-f_dir * 0.7 + palma * 0.7).normalized()
    p1 = tornozelo + d * 0.06
    dd = peca(f"DedoTras.{lado}", F(TARSO, 0, False), rigido(ft))
    geo.prisma(dd, tornozelo, p1, [(0.2, 0.018), (0.8, 0.016)], lados=6, ref=palma, anti=False, papel=F(TARSO))
    g = peca(f"GarraTras.{lado}", F(MARROM_FUNDO, 0, False), rigido(ft))
    geo.prisma(g, p1, p1 + d * 0.025 + f_dir * 0.03, [(0.15, 0.013), (0.55, 0.009)], lados=5, ref=palma, anti=False,
               papel=F(MARROM_FUNDO))

# =====================================================================================================================
# Junta tudo numa malha, acerta as normais, pinta e liga ao esqueleto
# =====================================================================================================================
LOW = bpy.data.collections["LOW"]
for ob in list(LOW.objects):
    bpy.data.objects.remove(ob)
for me in list(bpy.data.meshes):
    if me.users == 0:
        bpy.data.meshes.remove(me)

verts, faces, papeis, pesos = [], [], [], []
for p in PECAS:
    base = len(verts)
    verts += [tuple(q) for q in p.v]
    faces += [[base + i for i in f] for f in p.f]
    papeis += p.papeis
    pesos += [p.pesos(q) for q in p.v]
me = bpy.data.meshes.new("Aerisca")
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

mat = bpy.data.materials.get("Aerisca") or bpy.data.materials.new("Aerisca")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

corpo_ob = bpy.data.objects.new("Aerisca", me)
LOW.objects.link(corpo_ob)
grupos = {o: corpo_ob.vertex_groups.new(name=o) for o in OSSOS}
for vi, w in enumerate(pesos):
    soma = sum(w.values())
    for o, x in w.items():
        grupos[o].add([vi], x / soma, "REPLACE")
corpo_ob.parent = arm
mod = corpo_ob.modifiers.new("Armature", "ARMATURE")
mod.object = arm

tris = sum(len(p.vertices) - 2 for p in me.polygons)
print(f"peças: {len(PECAS)}  vértices: {len(me.vertices)}  faces: {len(me.polygons)}  triângulos: {tris}")
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
