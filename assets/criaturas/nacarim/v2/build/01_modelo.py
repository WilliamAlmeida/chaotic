"""Nacarim v2, passo 1: modela a sacerdotisa-água-viva por código em volta do esqueleto ATUAL e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto místico + 18 clipes do nacarim.glb do jogo, sem a malha antiga).
Reexecutável: apaga e refaz a malha "Nacarim" da coleção LOW.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). O esqueleto manda nos braços (ombro z 1,52,
ponta da mão z 0,90) e no pescoço (Neck 1,58-1,70, Head 1,70-1,79); o resto foi medido no conceito e encaixado nisso:
rosto (olhos z 1,79, queixo 1,69), sino da água-viva (borda 1,82-1,86, topo 2,00), concha em leque atrás (topo ~2,17),
pérola na frente do peito (z 1,45, a 0,2 m do eixo), cintura 1,27, pontas da saia ~1,0 e tentáculos até z 0,17-0,42
(o conceito tem tentáculos mais longos; foram encurtados para caber na faixa da criatura em jogo).

Peças (todas sólidos fechados, facetadas, sombreamento chapado):
  sino de água-viva (domo + babado de borda recortada) com 10 pintas acesas; véu/capuz em lâmina que desce do sino até
  o meio das costas, abrindo dos dois lados do rosto; cabelo azul-água por baixo; concha de vieira em leque (nervuras
  onduladas, borda recortada) atrás da cabeça e dos ombros, presa ao Chest; rosto pequeno com olhos ciano acesos;
  gola alta azul-petróleo em V com um broche de pérola; tronco esguio; faixa de véu nos ombros; pérola grande flutuando
  na frente do peito; braços finos, mãos de dedos longos e mangas de membrana pendendo dos antebraços; saia de 8 pétalas
  pontudas; 9 tentáculos em fita (azul-água, rosa, lavanda) presos à cadeia Hips/Tail1..Tail5.
Cor: só cor de vértice (sem textura), nácar iridescente por faceta (branco perolado, rosa, lavanda, azul-céu), claros
em cima e mais fundos embaixo e nas faces viradas para baixo. Alfa = 1 - brilho (toon.gdshader).
"""
import math
import os
import sys

import bpy  # noqa: I001
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import geo  # noqa: E402
from geo import Peca, rigido, mistura_pesos, congelar  # noqa: E402

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
arm = bpy.data.objects["Esqueleto"]
OSSOS = [b.name for b in arm.data.bones]
B = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
V = Vector

# --- Paleta (sRGB) ------------------------------------------------------------------------------------------------
PEROLA = (0.96, 0.96, 0.99)
PEROLA_AZUL = (0.88, 0.94, 1.00)
ROSA = (0.97, 0.82, 0.91)
LAVANDA = (0.84, 0.79, 0.97)
AZUL_CEU = (0.74, 0.88, 0.99)
CREME = (0.98, 0.95, 0.88)
LAVANDA_SOMBRA = (0.62, 0.58, 0.84)
AGUA = (0.52, 0.88, 0.92)
AGUA_CLARA = (0.70, 0.94, 0.96)
AGUA_FUNDA = (0.32, 0.66, 0.78)
PETROLEO = (0.09, 0.34, 0.42)
PETROLEO_ESCURO = (0.05, 0.21, 0.27)
PELE = (0.93, 0.95, 0.99)
PELE_SOMBRA = (0.78, 0.85, 0.95)
CIANO = (0.24, 0.86, 1.00)
CIANO_BRANCO = (0.84, 1.00, 1.00)
TENT = {  # cor clara, cor funda (pontas)
    "agua": ((0.56, 0.90, 0.93), (0.30, 0.68, 0.80)),
    "rosa": ((0.95, 0.72, 0.86), (0.76, 0.52, 0.76)),
    "lavanda": ((0.78, 0.70, 0.95), (0.55, 0.48, 0.82)),
    "azul": ((0.66, 0.82, 0.98), (0.38, 0.56, 0.86)),
}


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def _mix(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(x * (1 - k) + y * k for x, y in zip(a, b))


def nacar(h, n):
    """Nácar iridescente: maioria branco perolado, com facetas rosa, lavanda e azul-céu; virado para baixo, lavanda."""
    if n.z < -0.55:
        return LAVANDA_SOMBRA if h < 0.5 else LAVANDA
    if h < 0.34:
        return PEROLA
    if h < 0.52:
        return ROSA
    if h < 0.70:
        return LAVANDA
    if h < 0.88:
        return AZUL_CEU
    return CREME if n.z > 0 else PEROLA_AZUL


H_CONCHA = V((0.0, 0.25, 1.50))  # dobradiça da concha
CORES_NERVURA = [PEROLA, ROSA, PEROLA_AZUL, LAVANDA, CREME, AZUL_CEU]


def cor_do_papel(papel, n, c):
    """(rgb sRGB, brilho) da face pelo papel, pela normal n e pelo centro c."""
    h = _hash(c)
    if papel in ("nacar", "sino"):
        return nacar(h, n), 0.0
    if papel == "concha":
        d = c - H_CONCHA
        ang = math.degrees(math.atan2(d.x, max(1e-4, d.z)))
        faixa = int((ang + 80) / (160 / 12))
        base = CORES_NERVURA[faixa % len(CORES_NERVURA)]
        base = _mix(base, PEROLA, 0.35 * h)  # variação suave por faceta dentro da nervura
        if n.y > 0.3 and d.length < 0.3:  # face de trás, perto da dobradiça: mais funda
            base = _mix(base, LAVANDA_SOMBRA, 0.45)
        return base, 0.0
    if papel == "veu":
        # Lado de fora claro (azul-perolado, com facetas lavanda e rosa); lado de dentro (virado para o corpo) mais fundo.
        radial = V((c.x, c.y - 0.03, 0))
        fora = n.x * radial.x + n.y * radial.y > 0
        if fora:
            base = PEROLA_AZUL if h < 0.4 else (AZUL_CEU if h < 0.65 else (LAVANDA if h < 0.82 else (ROSA if h < 0.92 else PEROLA)))
            return _mix(base, AGUA_CLARA, max(0.0, (1.70 - c.z) * 1.2)), 0.0
        return ((0.40, 0.74, 0.84) if h < 0.6 else (0.50, 0.70, 0.88)), 0.0
    if papel == "cabelo":
        if n.z < -0.4:
            return AGUA_FUNDA, 0.0
        return (AGUA if h < 0.55 else (0.40, 0.80, 0.86)), 0.0
    if papel == "pele":
        if n.z < -0.5:
            return PELE_SOMBRA, 0.0
        return (PELE if h < 0.7 else (0.90, 0.92, 0.99)), 0.0
    if papel == "tronco":
        if n.z < -0.5:
            return LAVANDA_SOMBRA, 0.0
        base = PEROLA_AZUL if h < 0.45 else (AZUL_CEU if h < 0.65 else (PEROLA if h < 0.82 else (LAVANDA if h < 0.92 else ROSA)))
        return base, 0.0
    if papel == "braco":
        base = AGUA_CLARA if h < 0.45 else (AZUL_CEU if h < 0.75 else (0.60, 0.86, 0.95))
        return (_mix(base, AGUA_FUNDA, 0.35) if n.z < -0.4 else base), 0.0
    if papel == "manga":
        base = AGUA if h < 0.5 else (AGUA_CLARA if h < 0.8 else (0.58, 0.82, 0.96))
        return _mix(base, AGUA_FUNDA, max(0.0, (1.10 - c.z) * 1.1)), 0.08
    if papel == "gola":
        return (PETROLEO if (h < 0.6 and n.z > -0.3) else PETROLEO_ESCURO), 0.0
    if papel == "moldura":
        return PETROLEO_ESCURO, 0.0
    if papel == "olho":
        return CIANO_BRANCO, 1.0
    if papel == "iris":
        return CIANO, 0.9
    if papel == "boca":
        return (0.80, 0.62, 0.78), 0.0
    if papel == "pinta":
        return (CIANO if n.z < 0.6 else CIANO_BRANCO), 0.9
    if papel == "perola":
        return (PEROLA if h < 0.35 else (ROSA if h < 0.55 else (LAVANDA if h < 0.75 else AZUL_CEU))), 0.25
    if papel.startswith("tent_"):
        claro, fundo = TENT[papel[5:]]
        k = max(0.0, min(1.0, (1.05 - c.z) / 0.8))
        base = _mix(claro, fundo, k * 0.85)
        if h > 0.75:
            base = _mix(base, PEROLA, 0.35)
        return base, 0.0
    raise ValueError(papel)


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def interp_chaves(chaves, v):
    """Interpola tuplas (v, a, b, ...) por v (suave entre chaves)."""
    for (v0, *a), (v1, *b) in zip(chaves, chaves[1:]):
        if v <= v1 + 1e-9:
            k = suave((v - v0) / (v1 - v0))
            return [x * (1 - k) + y * k for x, y in zip(a, b)]
    return list(chaves[-1][1:])


# --- Pesos por região -----------------------------------------------------------------------------------------------
def pesos_tronco(q):
    """Hips embaixo, Spine no abdome, Chest no peito."""
    if q.z < 1.25:
        return mistura_pesos({"Hips": 1.0}, {"Spine": 1.0}, (q.z - 1.17) / 0.08)
    return mistura_pesos({"Spine": 1.0}, {"Chest": 1.0}, (q.z - 1.34) / 0.12)


def pesos_pescoco(q):
    if q.z < 1.66:
        return mistura_pesos({"Chest": 1.0}, {"Neck": 1.0}, (q.z - 1.60) / 0.06)
    return mistura_pesos({"Neck": 1.0}, {"Head": 1.0}, (q.z - 1.69) / 0.04)


CAUDA = [(1.00, "Hips"), (0.84, "Tail1"), (0.72, "Tail2"), (0.605, "Tail3"), (0.505, "Tail4"), (0.415, "Tail5")]


def pesos_cauda(q):
    """Tentáculos: Hips em cima e a cadeia Tail1..Tail5 pela altura (mistura linear entre ossos vizinhos)."""
    z = q.z
    if z >= CAUDA[0][0]:
        return {"Hips": 1.0}
    for (z0, o0), (z1, o1) in zip(CAUDA, CAUDA[1:]):
        if z >= z1:
            return mistura_pesos({o0: 1.0}, {o1: 1.0}, (z0 - z) / (z0 - z1))
    return {"Tail5": 1.0}


def pesos_saia(q):
    if q.z >= 1.20:
        return mistura_pesos({"Hips": 1.0}, {"Spine": 0.6, "Hips": 0.4}, (q.z - 1.20) / 0.08)
    return {"Hips": 1.0}


def pesos_veu(q):
    """Véu: em cima segue a cabeça; do pescoço para baixo, o peito."""
    return mistura_pesos({"Head": 1.0}, {"Chest": 1.0}, (1.80 - q.z) / 0.16)


def anel_xy(cx, cy, z, hw, df, db, n, fase=0.0):
    """Anel horizontal de n pontos (ângulo 0 na frente, -Y), meia-largura hw, prof. da frente df e das costas db."""
    pts = []
    for k in range(n):
        a = 2 * math.pi * (k + fase) / n
        s, c = math.sin(a), math.cos(a)
        pts.append(V((cx + s * hw, cy - c * (df if c >= 0 else db), z)))
    return pts


def loft_secoes(p, secoes, n, polo_ini, polo_fim, anti=True):
    aneis, fases = [], []
    for i, (z, hw, df, db, cy) in enumerate(secoes):
        f = 0.5 * (i % 2) if anti else 0.0
        aneis.append(anel_xy(0.0, cy, z, hw, df, db, n, f))
        fases.append(f)
    geo.loft(p, aneis, fases, polo_ini=polo_ini, polo_fim=polo_fim)


# =====================================================================================================================
# 1. Tronco esguio, pescoço/gola alta em V e pérolas
# =====================================================================================================================
TRONCO = [  # (z, meia-largura, prof. frente, prof. costas, y do centro)
    (1.17, 0.082, 0.064, 0.068, 0.010),
    (1.22, 0.090, 0.068, 0.072, 0.010),
    (1.275, 0.078, 0.060, 0.064, 0.005),
    (1.34, 0.088, 0.066, 0.068, 0.000),
    (1.41, 0.106, 0.080, 0.072, -0.005),
    (1.465, 0.120, 0.094, 0.078, -0.008),
    (1.515, 0.146, 0.086, 0.080, -0.004),
    (1.560, 0.162, 0.072, 0.074, 0.000),
    (1.598, 0.118, 0.056, 0.060, 0.000),
    (1.622, 0.056, 0.042, 0.046, 0.000),
]
tronco = peca("Tronco", "tronco", pesos_tronco)
loft_secoes(tronco, TRONCO, 12, (0, 0.01, 1.14), (0, 0.0, 1.638))

# Gola alta azul-petróleo: base larga com a ponta do V descendo sobre o peito; sobe justa até o queixo.
gola = peca("Gola", "gola", pesos_pescoco)
N_GOLA = 10
aneis = []
for i, (z, hw, df, db, cy) in enumerate([(1.592, 0.076, 0.064, 0.064, 0.0), (1.640, 0.050, 0.048, 0.050, -0.004),
                                         (1.700, 0.040, 0.040, 0.042, -0.012), (1.742, 0.034, 0.034, 0.036, -0.02)]):
    a = anel_xy(0.0, cy, z, hw, df, db, N_GOLA)
    if i == 0:  # V na frente: ponto da frente desce até o broche, vizinhos descem menos
        a[0] = V((0.0, -0.098, 1.530))
        a[1] = V((0.046, -0.080, 1.566)); a[-1] = V((-0.046, -0.080, 1.566))
    aneis.append(a)
geo.loft(gola, aneis, [0.0] * 4, polo_ini=(0, 0.0, 1.575), polo_fim=(0, -0.02, 1.752))

broche = peca("Broche", "perola", congelar(pesos_tronco, (0, -0.1, 1.53)))
geo.esfera(broche, (0, -0.108, 1.536), 0.017, n=8, m=5)

PEROLA_C = V((0.0, -0.205, 1.450))
perola = peca("Perola", "perola", rigido("Chest"))
geo.esfera(perola, PEROLA_C, 0.060, n=12, m=8)

# Faixa de véu nos ombros: tubo achatado em volta do peito, caindo um pouco na frente; as pontas seguem os braços.
def pesos_faixa(q):
    lado = "UpperArm.L" if q.x > 0 else "UpperArm.R"
    return mistura_pesos({"Chest": 1.0}, {lado: 1.0}, (abs(q.x) - 0.15) / 0.07)


faixa = peca("FaixaOmbros", "veu", pesos_faixa)
pts, raios = [], []
for k in range(28):
    a = 2 * math.pi * k / 28
    s, c = math.sin(a), math.cos(a)
    z = 1.548 - 0.030 * max(0.0, c) ** 1.5 + 0.008 * abs(s)
    pts.append(V((s * 0.214, -c * (0.094 if c >= 0 else 0.094), z)))
    raios.append(0.022 if c > -0.2 else 0.017)
geo.tubo_caminho(faixa, pts, raios, lados=6, ref=(0, 0, 1), achatar=0.50, fechado=True)

# =====================================================================================================================
# 2. Cabeça (rosto pequeno), olhos acesos, cabelo
# =====================================================================================================================
CABECA = [
    (1.705, 0.030, 0.028, 0.030, -0.058),
    (1.735, 0.052, 0.050, 0.055, -0.048),
    (1.770, 0.068, 0.070, 0.074, -0.038),
    (1.805, 0.076, 0.075, 0.082, -0.033),
    (1.845, 0.075, 0.068, 0.080, -0.030),
    (1.880, 0.060, 0.050, 0.064, -0.028),
]
cabeca = peca("Cabeca", "pele", rigido("Head"))
loft_secoes(cabeca, CABECA, 10, (0, -0.066, 1.686), (0, -0.028, 1.905))
bvh_cab = cabeca.bvh()

for s in (1, -1):
    hit, nrm = geo.projetar(bvh_cab, [(s * 0.034, 1.790)], "-Y", None)[0]
    cima = (V((0, 0, 1)) - nrm * nrm.z).normalized()
    mold = peca(f"MolduraOlho{s}", "moldura", rigido("Head"))
    geo.losango(mold, hit + nrm * 0.000, nrm, cima, 0.024, 0.012, 0.006, 0.010)
    olho = peca(f"Olho{s}", "olho", rigido("Head"))
    geo.losango(olho, hit + nrm * 0.003, nrm, cima, 0.019, 0.0085, 0.006, 0.008)
    iris = peca(f"Iris{s}", "iris", rigido("Head"))
    geo.losango(iris, hit + nrm * 0.0055, nrm, cima, 0.008, 0.0075, 0.005, 0.006)
hit, nrm = geo.projetar(bvh_cab, [(0.0, 1.728)], "-Y", None)[0]
boca = peca("Boca", "boca", rigido("Head"))
geo.losango(boca, hit, nrm, (V((0, 0, 1)) - nrm * nrm.z).normalized(), 0.011, 0.0025, 0.003, 0.004)

# Mechas azul-água caindo dos lados do rosto (por baixo do sino).
mechas = peca("Mechas", "cabelo", rigido("Head"))
for s in (1, -1):
    for x0, y0, x1, y1, z1, r in ((0.068, -0.082, 0.080, -0.090, 1.715, 0.024), (0.084, -0.050, 0.098, -0.045, 1.690, 0.028)):
        geo.cristal(mechas, (s * x0, y0, 1.855), (s * x1, y1, z1), r, lados=4, meio=0.35, ref=(s, -0.4, 0), achatar=0.45)

# Cabelo de trás: lâmina em arco que cai da nuca até o pescoço (preenche o vão entre o rosto e o véu).
CABELO = [(0.0, 1.865, 0.100, 0.100, -0.030, 128), (0.5, 1.745, 0.112, 0.098, -0.006, 116),
          (1.0, 1.630, 0.128, 0.098, 0.018, 104)]
cabelo = peca("Cabelo", "cabelo", lambda q: mistura_pesos({"Head": 1.0}, {"Neck": 1.0}, (1.76 - q.z) / 0.10))
grade = []
for i in range(5):
    v = i / 4
    z, rx, ry, yc, fmax = interp_chaves(CABELO, v)
    linha = []
    for j in range(13):
        f = math.radians(-fmax + 2 * fmax * j / 12)
        zz = z - (0.018 * abs(math.cos(f * 4)) if i == 4 else 0.0)
        linha.append(V((rx * math.sin(f), yc + ry * math.cos(f), zz)))
    grade.append(linha)
geo.lamina(cabelo, grade, 0.012)

# =====================================================================================================================
# 3. Sino de água-viva com babado recortado e pintas acesas; véu/capuz
# =====================================================================================================================
SINO_C = (0.0, -0.022)
N_SINO = 24


def anel_sino(z, r, onda_r=0.0, onda_z=0.0):
    pts = []
    for k in range(N_SINO):
        a = 2 * math.pi * k / N_SINO
        w = math.cos(12 * a)  # 12 ondas na borda
        rr = r * (1 + onda_r * w)
        pts.append(V((SINO_C[0] + math.sin(a) * rr, SINO_C[1] - math.cos(a) * rr * 0.96, z + onda_z * w)))
    return pts


sino = peca("Sino", "sino", rigido("Head"))
SINO = [anel_sino(2.050, 0.085), anel_sino(2.018, 0.160), anel_sino(1.966, 0.222), anel_sino(1.906, 0.260),
        anel_sino(1.862, 0.278, 0.025, 0.006),     # borda do domo, recortada
        anel_sino(1.846, 0.268),                   # dobra por baixo da borda
        anel_sino(1.846, 0.256),                   # topo do babado (recolhido)
        anel_sino(1.818, 0.272, 0.035, 0.012),     # borda do babado, recortada
        anel_sino(1.826, 0.236), anel_sino(1.848, 0.190)]
geo.loft(sino, SINO, [0.0] * len(SINO), polo_ini=(SINO_C[0], SINO_C[1], 2.062), polo_fim=(SINO_C[0], SINO_C[1], 1.872))

pintas = peca("Pintas", "pinta", rigido("Head"))
bvh_sino = sino.bvh()
for k in range(10):
    a = 2 * math.pi * k / 10
    d = V((math.sin(a), -math.cos(a) * 0.96, 0)).normalized()
    origem = V((SINO_C[0], SINO_C[1], 1.935)) + d * 0.6
    hit = bvh_sino.ray_cast(origem, -d, 1.0)
    if hit[0] is None:
        continue
    q, nrm = hit[0], hit[1]
    if nrm.dot(d) < 0:
        nrm = -nrm
    cima = (V((0, 0, 1)) - nrm * nrm.z).normalized()
    geo.losango(pintas, q + nrm * 0.004, nrm, cima, 0.016, 0.016, 0.014, 0.008)

# Véu/capuz: lâmina que sai de dentro do sino, cai rente aos lados do rosto e abre como capa até o meio das costas,
# por trás dos braços (as bordas da frente ficam atrás do ombro). Barra recortada em ondas e pregas suaves.
VEU = [  # (v, z, rx, ry, y do centro, ângulo máx. a partir das costas em graus)
    (0.00, 1.852, 0.200, 0.198, -0.025, 128),
    (0.25, 1.742, 0.218, 0.186, -0.004, 118),
    (0.50, 1.622, 0.292, 0.172, 0.032, 100),
    (0.75, 1.505, 0.375, 0.178, 0.058, 88),
    (1.00, 1.405, 0.440, 0.192, 0.076, 82),
]
veu = peca("Veu", "veu", pesos_veu)
R_VEU, C_VEU = 8, 29
grade = []
for i in range(R_VEU):
    v = i / (R_VEU - 1)
    z, rx, ry, yc, fmax = interp_chaves(VEU, v)
    linha = []
    for j in range(C_VEU):
        u = -1 + 2 * j / (C_VEU - 1)
        f = math.radians(fmax * u)
        prega = 1 + 0.035 * v * math.cos(f * 9)
        zz = z
        if i == R_VEU - 1:
            zz += 0.035 * math.cos(f * 5.0) - 0.01
        linha.append(V((rx * prega * math.sin(f), yc + ry * prega * math.cos(f), zz)))
    grade.append(linha)
geo.lamina(veu, grade, lambda i, j: 0.014 - 0.004 * i / (R_VEU - 1))

# =====================================================================================================================
# 4. Concha de vieira em leque atrás da cabeça e dos ombros (presa ao Chest)
# =====================================================================================================================
CIMA_C = V((0.0, math.sin(math.radians(10)), math.cos(math.radians(10))))  # inclinada 10° para trás
FRENTE_C = V((1, 0, 0)).cross(CIMA_C).normalized()  # aponta para a frente (-Y)
N_NERV = 12
C_CONCHA, R_CONCHA = 3 * N_NERV + 1, 7
concha = peca("Concha", "concha", rigido("Chest"))
grade = []
for i in range(R_CONCHA):
    rho = 0.10 + 0.90 * i / (R_CONCHA - 1)
    linha = []
    for j in range(C_CONCHA):
        u = -1 + 2 * j / (C_CONCHA - 1)
        alfa = math.radians(80 * u)
        R = 0.68 - 0.26 * abs(u) ** 2
        fase = 2 * math.pi * j / 3
        if i == R_CONCHA - 1:
            R *= 1 + 0.035 * max(0.0, math.cos(fase))  # borda recortada (um arco por nervura)
        nerv = 0.020 * rho * math.cos(fase)          # nervuras onduladas
        bojo = -0.10 * math.sin(math.pi * min(1.0, rho * 1.05)) * (1 - 0.4 * abs(u))  # côncava na frente
        q = H_CONCHA + (V((math.sin(alfa), 0, 0)) + CIMA_C * math.cos(alfa)) * (rho * R) + FRENTE_C * (bojo + nerv)
        linha.append(q)
    grade.append(linha)
geo.lamina(concha, grade, lambda i, j: 0.018 + 0.016 * math.sin(math.pi * (0.10 + 0.90 * i / (R_CONCHA - 1))) ** 1.5)
# "Orelhas" da dobradiça (placa larga na base do leque, como na vista de costas).
orelha = peca("OrelhaConcha", "concha", rigido("Chest"))
grade = [[H_CONCHA + V((x, 0.012, dz)) - FRENTE_C * 0.01 for x in (-0.13, -0.045, 0.045, 0.13)]
         for dz in (-0.045, 0.02)]
geo.lamina(orelha, grade, 0.024)

# =====================================================================================================================
# 5. Saia de 8 pétalas pontudas (casca fechada: lado de fora e de dentro)
# =====================================================================================================================
N_SAIA = 16


def ponta_z(k):
    """Altura da ponta da pétala k (0 = frente): a da frente desce mais."""
    a = abs(((360 * k / N_SAIA + 180) % 360) - 180)
    return 0.985 + 0.035 * math.sin(math.radians(min(a, 90))) + (0.012 if (k // 2) % 2 else 0.0)


def anel_saia(z, hw, df, db, esc=1.0, ziguezague=False, dz=0.0):
    pts = anel_xy(0.0, 0.008, z + dz, hw * esc, df * esc, db * esc, N_SAIA)
    if ziguezague:
        for k in range(N_SAIA):
            if k % 2 == 0:
                d = pts[k] - V((0, 0.008, pts[k].z))
                pts[k] = V((0, 0.008, ponta_z(k) + dz)) + d * 1.18
            else:
                pts[k] = V((pts[k].x, pts[k].y, 1.135 + dz))
    return pts


saia = peca("Saia", "nacar", pesos_saia)
fora = [anel_saia(1.300, 0.094, 0.074, 0.076), anel_saia(1.215, 0.136, 0.110, 0.114),
        anel_saia(1.150, 0.162, 0.132, 0.136, ziguezague=True)]
fora[0][0] = V((0.0, -0.074, 1.272))  # V na frente do cós
dentro = [anel_saia(1.150, 0.162, 0.132, 0.136, esc=0.90, ziguezague=True, dz=0.012),
          anel_saia(1.215, 0.136, 0.110, 0.114, esc=0.84), anel_saia(1.292, 0.094, 0.074, 0.076, esc=0.9)]
geo.loft_ciclico(saia, fora + dentro)

# =====================================================================================================================
# 6. Tentáculos em fita (9), presos à cadeia de baixo
# =====================================================================================================================
TENTACULOS = [  # (ângulo em graus, 0 = frente; z da ponta; abertura; cor; fase da ondulação)
    (0, 0.30, 0.10, "agua", 0.0), (40, 0.22, 0.17, "rosa", 1.3), (80, 0.38, 0.20, "lavanda", 2.1),
    (120, 0.26, 0.16, "agua", 0.7), (160, 0.34, 0.12, "azul", 2.8), (200, 0.20, 0.13, "rosa", 1.9),
    (240, 0.30, 0.17, "agua", 0.4), (280, 0.42, 0.20, "lavanda", 2.5), (320, 0.17, 0.16, "agua", 1.1),
]
for i, (ang, z_ponta, abre, cor, fase) in enumerate(TENTACULOS):
    a = math.radians(ang)
    rad = V((math.sin(a), -math.cos(a), 0))
    tang = V((math.cos(a), math.sin(a), 0))
    p = peca(f"Tentaculo{i}", f"tent_{cor}", pesos_cauda)
    z0 = 1.13
    pts, raios = [], []
    N = 10
    for k in range(N):
        t = k / (N - 1)
        z = z0 + (z_ponta - z0) * t
        r = 0.075 + abre * t ** 1.3
        lado = 0.035 * math.sin(2 * math.pi * t * 1.2 + fase) * t
        pts.append(V((0, 0.02, z)) + rad * r + tang * lado)
        raios.append(0.034 * (1 - t) ** 0.9 + 0.004)
    geo.tubo_caminho(p, pts, raios, lados=6, ref=tang, achatar=0.42)

# =====================================================================================================================
# 7. Braços finos, mãos de dedos longos e mangas de membrana
# =====================================================================================================================
for lado, s in (("L", 1.0), ("R", -1.0)):
    ua, fa, ha = f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}"
    ombro, cot = B[ua]
    _c, pul = B[fa]
    _p, ponta_mao = B[ha]
    d_braco = (cot - ombro).normalized()
    braco = peca(f"Braco.{lado}", "braco", rigido(ua))
    geo.prisma(braco, ombro - d_braco * 0.035, cot + d_braco * 0.012, [(0.12, 0.040), (0.5, 0.034), (0.9, 0.029)],
               lados=8, ref=(0, -1, 0), anti=True)
    d_ante = (pul - cot).normalized()
    ante = peca(f"Antebraco.{lado}", "braco", rigido(fa))
    geo.prisma(ante, cot - d_ante * 0.02, pul + d_ante * 0.015, [(0.1, 0.028), (0.45, 0.029), (0.9, 0.021)], lados=8,
               ref=(0, -1, 0), anti=True)

    # Mão: palma achatada no plano de frente e quatro dedos longos abertos; polegar para dentro.
    eixo = (ponta_mao - pul).normalized()
    lat = V((s, 0, 0)) - eixo * eixo.dot(V((s, 0, 0)))
    lat.normalize()
    L = (ponta_mao - pul).length
    mao = peca(f"Mao.{lado}", "pele", rigido(ha))
    geo.prisma(mao, pul - eixo * 0.005, pul + eixo * (0.42 * L), [(0.25, 0.026), (0.75, 0.031)], lados=6, ref=lat,
               achatar=0.42, anti=False)
    dedos = peca(f"Dedos.{lado}", "pele", rigido(ha))
    normal_palma = eixo.cross(lat).normalized()
    for desvio, comp in ((-0.020, 0.44), (-0.007, 0.52), (0.007, 0.50), (0.020, 0.42)):
        b0 = pul + eixo * (0.36 * L) + lat * desvio
        dirf = (eixo + lat * desvio * 4.0).normalized()
        p1 = b0 + dirf * (comp * L * 0.5)
        p2 = p1 + (dirf + normal_palma * 0.15).normalized() * (comp * L * 0.5)
        geo.cristal(dedos, b0, p1 + dirf * 0.004, 0.0085, lados=4, meio=0.5, ref=lat)
        geo.cristal(dedos, p1 - dirf * 0.004, p2, 0.0075, lados=4, meio=0.3, ref=lat)
    b0 = pul + eixo * (0.16 * L) - lat * 0.022
    dirp = (eixo * 0.7 - lat * 0.6).normalized()
    geo.cristal(dedos, b0, b0 + dirp * 0.065, 0.009, lados=4, meio=0.35, ref=lat)

    # Manga de membrana: placa pendurada do antebraço (por trás e para fora dele), comprida, com a ponta em ângulo
    # (o lado de fora desce mais). Rígida no antebraço.
    tras = V((0, 1, 0))
    topo_in = cot + d_ante * 0.03 + tras * 0.018 + V((s * 0.012, 0, 0))
    linhas = []
    for i in range(7):
        t = i / 6
        desce_in = 0.40 * t
        desce_out = 0.56 * t
        larg = 0.035 + 0.10 * t ** 0.8
        p_in = topo_in + V((s * 0.025 * t, 0.012 * t, -desce_in))
        p_out = topo_in + V((s * larg, 0.025 * t, -desce_out))
        linha = []
        for j in range(3):
            w = j / 2
            q = p_in.lerp(p_out, w) + V((0, 0.012 * math.sin(math.pi * w) * t, 0))  # leve curva
            linha.append(q)
        linhas.append(linha)
    manga = peca(f"Manga.{lado}", "manga", rigido(fa))
    geo.lamina(manga, linhas, 0.010)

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
me = bpy.data.meshes.new("Nacarim")
me.from_pydata(verts, [], faces)
me.update()
assert len(me.polygons) == len(faces)

bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
bm.to_mesh(me)
bm.free()
me.update()


def tom_global(rgb, n, c):
    """Contraste de valores: mais claro em cima, mais fundo embaixo e nas faces viradas para baixo."""
    k = 0.80 + 0.20 * max(0.0, min(1.0, (c.z - 0.25) / 1.45))
    if n.z < -0.6:
        k *= 0.88
    return tuple(x * k for x in rgb)


cor = me.color_attributes.new("Cor", "FLOAT_COLOR", "CORNER")
for poli in me.polygons:
    rgb, brilho = cor_do_papel(papeis[poli.index], poli.normal, poli.center)
    if brilho < 0.5:
        rgb = tom_global(rgb, poli.normal, poli.center)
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

mat = bpy.data.materials.get("Nacarim") or bpy.data.materials.new("Nacarim")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

corpo = bpy.data.objects.new("Nacarim", me)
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
