"""Miralume v2, passo 1: modela o espírito-miragem por código em volta do esqueleto ATUAL e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto "mistico" + 18 clipes do miralume.glb do jogo, sem a malha antiga).
Reexecutável: apaga e refaz a malha "Miralume" da coleção LOW.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala medida na frente: meia
distância entre os ombros do conceito (~146 px na imagem original) = 0,22 m do esqueleto -> ~0,00151 m/px; ombro do
conceito (y ~510) = z 1,54. Daí: auréola com centro em z ~1,92 e raio ~0,21 (raios até ~0,33), topo da máscara z ~1,86,
olhos z ~1,77, queixo z ~1,67, gema do peito z ~1,48, cinto z ~1,20, ponta do tabardo da frente z ~0,75, fim das
faixas do cachecol z ~0,58, ponta da cauda z ~0,12. Asas: pontas a ~0,6 m do eixo, em leque (z 1,86 / 1,56 / 1,28).

Peças (sólidos fechados, facetados, sombreamento chapado):
  tronco em antiprisma (abdome em placas cor de areia) com peitoral e placa das costas dourados colados por projeção,
  gema turquesa redonda no peito; pescoço; cabeça dourada com máscara marfim colada, olhos turquesa acesos em fenda,
  gema na testa; coroa de lâminas douradas em leque; auréola de sol partida atrás da cabeça (disco facetado, aros
  em segmentos, raios em losango), presa por uma haste; cachecol: gola grossa, capa em V nas costas e duas faixas
  largas que descem até perto da ponta da cauda; ombreiras pontudas; braços finos com braçadeiras e gemas; mãos
  abertas; cinto azul-marinho com gema; tabardo em painéis (frente laranja com moldura dourada, lados e costas
  dourados com borda marinho); cauda de névoa de calor em S com barbatanas pontudas; três asas de cristal por lado.
Cor: só cor de vértice (sem textura). Alfa = 1 - brilho (toon.gdshader): olhos, gemas, ponta da cauda e asas.

Pesos: tronco/cauda por altura no eixo (Hips -> Spine -> Chest; cadeia Tail1..Tail5 embaixo); asas, capa e placas
no tronco; faixas do cachecol do Chest até o Hips e um pouco de Tail1/Tail2 na ponta; auréola e coroa na cabeça.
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

# --- Paleta (sRGB) ---------------------------------------------------------------------------------------------------
OURO_BRANCO = (1.00, 0.92, 0.66)
OURO_CLARO = (0.98, 0.82, 0.46)
OURO = (0.90, 0.66, 0.28)
OURO_MEDIO = (0.76, 0.52, 0.20)
OURO_ESCURO = (0.52, 0.32, 0.11)
OURO_FUNDO = (0.36, 0.21, 0.08)
PELE_CLARA = (0.96, 0.82, 0.56)
PELE = (0.88, 0.69, 0.42)
PELE_SOMBRA = (0.70, 0.50, 0.28)
PELE_FUNDO = (0.52, 0.35, 0.18)
MARFIM = (0.97, 0.94, 0.85)
MARFIM_SOMBRA = (0.84, 0.80, 0.70)
TURQUESA = (0.22, 0.86, 0.84)  # saturado: no jogo o brilho (x1,8) clareia
TURQUESA_CLARA = (0.70, 1.00, 0.96)
FENDA = (0.20, 0.13, 0.10)
LARANJA_CLARO = (1.00, 0.78, 0.50)
LARANJA = (0.96, 0.57, 0.27)
LARANJA_ESCURO = (0.82, 0.39, 0.16)
LARANJA_FUNDO = (0.50, 0.18, 0.07)
AMBAR = (1.00, 0.66, 0.24)
AMARELO_CALOR = (1.00, 0.86, 0.46)
MARINHO = (0.20, 0.29, 0.52)
MARINHO_CLARO = (0.32, 0.43, 0.68)
MARINHO_ESCURO = (0.11, 0.15, 0.30)
GELO_BRANCO = (0.93, 0.98, 1.00)
GELO = (0.76, 0.92, 1.00)
GELO_AZUL = (0.56, 0.80, 0.96)
GELO_LILAS = (0.76, 0.78, 0.98)


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def rampa(v, tons, limites):
    for limite, tom in zip(limites, tons):
        if v < limite:
            return tom
    return tons[-1]


def lapidado(n, c, h, vies=0.0):
    """Valor da faceta: vira para cima (e um pouco para a frente) = claro; para os lados/baixo = escuro; e mais claro
    quanto mais alto no corpo (claros em cima, escuros embaixo)."""
    return 0.70 * n.z - 0.10 * n.y - 0.20 * abs(n.x) + (h - 0.5) * 0.40 + 0.22 * (c.z - 1.35) + vies


def cor_do_papel(papel, n, c):
    """(rgb sRGB, brilho) da face pelo papel, pela normal n e pelo centro c (variação por faceta)."""
    h = _hash(c)
    if papel in ("ouro", "aureola", "coroa"):
        vies = {"ouro": 0.0, "aureola": 0.18, "coroa": 0.12}[papel]
        tom = rampa(lapidado(n, c, h, vies), (OURO_ESCURO, OURO_MEDIO, OURO, OURO_CLARO, OURO_BRANCO),
                    (-0.42, -0.12, 0.18, 0.46))
        return tom, (0.12 if papel == "aureola" else 0.0)
    if papel == "ouro_escuro":  # molduras e frestas
        return (OURO_FUNDO if n.z < 0.2 or h < 0.4 else OURO_ESCURO), 0.0
    if papel == "pele":
        return rampa(lapidado(n, c, h), (PELE_FUNDO, PELE_SOMBRA, PELE, PELE_CLARA), (-0.42, -0.10, 0.25)), 0.0
    if papel == "tronco":
        if c.z > 1.40:
            return rampa(lapidado(n, c, h), (OURO_ESCURO, OURO_MEDIO, OURO, OURO_CLARO), (-0.4, -0.1, 0.25)), 0.0
        # Abdome em placas: faixas alternadas de areia clara e média, com a fresta escura entre elas.
        faixa = int((c.z - 1.17) / 0.042)
        if (c.z - 1.17) % 0.042 < 0.008:
            return PELE_FUNDO, 0.0
        base = (PELE_CLARA, PELE) if faixa % 2 else (PELE, PELE_SOMBRA)
        return (base[0] if lapidado(n, c, h, 0.15) > 0 else base[1]), 0.0
    if papel == "mascara":
        return (MARFIM if lapidado(n, c, h, 0.35) > 0 else MARFIM_SOMBRA), 0.0
    if papel == "fenda":
        return FENDA, 0.0
    if papel == "olho":
        return (TURQUESA if n.z < 0.3 else TURQUESA_CLARA), 0.85
    if papel == "gema":  # facetas alternando turquesa e turquesa claro
        return (TURQUESA_CLARA if (n.x > 0) == (n.z > 0.2) else TURQUESA), 0.6
    if papel == "marinho":
        return rampa(lapidado(n, c, h, 0.1), (MARINHO_ESCURO, MARINHO, MARINHO_CLARO), (-0.25, 0.2)), 0.0
    if papel in ("laranja", "tabardo"):
        # Pano laranja com ondas de calor (faixas onduladas laranja claro) e o lado de dentro escuro.
        onda = math.sin(c.z * 26.0 + math.sin(c.x * 30.0 + c.y * 18.0) * 2.2)
        v = lapidado(n, c, h, 0.05)
        if v < -0.45:
            return LARANJA_FUNDO, 0.0
        if onda > 0.72:
            return LARANJA_CLARO, 0.1
        return (LARANJA if v > -0.12 else LARANJA_ESCURO), 0.0
    if papel == "calor":
        # Cauda de névoa de calor: âmbar escuro embaixo da saia, clareando e acendendo até a ponta.
        k = max(0.0, min(1.0, (1.02 - c.z) / 0.86))
        onda = math.sin(c.z * 34.0 + math.sin(c.x * 40.0 + c.y * 25.0) * 2.5)
        v = 0.55 * n.z - 0.25 * abs(n.x) + (h - 0.5) * 0.5 + k * 0.8 - 0.35
        if onda > 0.6 and k > 0.15:
            tom = AMARELO_CALOR
        else:
            tom = rampa(v, (LARANJA_FUNDO, LARANJA_ESCURO, LARANJA, AMBAR, LARANJA_CLARO), (-0.45, -0.15, 0.15, 0.4))
        return tom, 0.15 + 0.55 * k * k
    if papel == "barbatana":
        return rampa(lapidado(n, c, h, 0.15), (LARANJA_ESCURO, LARANJA, AMBAR, LARANJA_CLARO), (-0.3, 0.0, 0.3)), 0.25
    if papel == "gelo":  # asas: gelo azulado e branco-azulado por faceta, pouco acesas
        if n.z < -0.55:
            return GELO_AZUL, 0.15
        return (GELO_BRANCO if h < 0.3 else (GELO if h < 0.65 else (GELO_AZUL if h < 0.85 else GELO_LILAS))), 0.22
    raise ValueError(papel)


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


# --- Pesos por região -----------------------------------------------------------------------------------------------
JUNTAS_CAUDA = [(0.88, "Hips", "Tail1"), (0.74, "Tail1", "Tail2"), (0.61, "Tail2", "Tail3"), (0.50, "Tail3", "Tail4"),
                (0.41, "Tail4", "Tail5")]


def pesos_cauda(q):
    """Cadeia de baixo por altura, com mistura suave de ±0,035 m em cada junta."""
    z, h = q.z, 0.035
    for zj, cima, baixo in JUNTAS_CAUDA:
        if z >= zj + h:
            return {cima: 1.0}
        if z > zj - h:
            return mistura_pesos({cima: 1.0}, {baixo: 1.0}, (zj + h - z) / (2 * h))
    return {"Tail5": 1.0}


def pesos_eixo(q):
    """Eixo do corpo: Chest em cima, Spine no meio, Hips na bacia e a cadeia da cauda embaixo."""
    z = q.z
    if z >= 1.47:
        return {"Chest": 1.0}
    if z >= 1.33:
        return mistura_pesos({"Spine": 1.0}, {"Chest": 1.0}, (z - 1.33) / 0.14)
    if z >= 1.22:
        return {"Spine": 1.0}
    if z >= 1.10:
        return mistura_pesos({"Hips": 1.0}, {"Spine": 1.0}, (z - 1.10) / 0.12)
    return pesos_cauda(q)


def pesos_saia(q):
    """Tabardo: topo no eixo (cinto), corpo no Hips e as pontas puxadas um pouco pela cauda (Tail1)."""
    if q.z >= 1.10:
        return pesos_eixo(q)
    return mistura_pesos({"Hips": 1.0}, {"Hips": 0.55, "Tail1": 0.45}, (1.10 - q.z) / 0.30)


def pesos_faixa(q):
    """Faixas do cachecol: Chest no alto, Spine e Hips no meio, e na ponta um pouco da cadeia de baixo (ondula com
    a cauda sem girar demais)."""
    z = q.z
    if z >= 1.10:
        return pesos_eixo(q)
    return mistura_pesos({"Hips": 1.0}, {"Hips": 0.45, "Tail1": 0.35, "Tail2": 0.20}, (1.10 - z) / 0.45)


def pesos_pescoco(q):
    return mistura_pesos({"Chest": 1.0}, {"Neck": 1.0}, (q.z - 1.62) / 0.08)


# =====================================================================================================================
# 1. Tronco: antiprisma de 10 lados, peito largo, cintura fina (frente rasa, costas um pouco mais fundas)
# =====================================================================================================================
TRONCO = [  # (z, meia-largura, prof. frente, prof. costas, y do centro)
    (1.160, 0.076, 0.062, 0.062, 0.006),
    (1.200, 0.080, 0.064, 0.064, 0.004),
    (1.245, 0.084, 0.067, 0.066, 0.002),
    (1.290, 0.090, 0.071, 0.068, 0.000),
    (1.335, 0.100, 0.077, 0.071, -0.002),
    (1.380, 0.116, 0.086, 0.076, -0.004),
    (1.425, 0.136, 0.097, 0.082, -0.008),
    (1.475, 0.152, 0.104, 0.088, -0.010),
    (1.530, 0.163, 0.104, 0.092, -0.008),
    (1.585, 0.160, 0.096, 0.092, -0.004),
    (1.630, 0.136, 0.078, 0.080, 0.000),
    (1.660, 0.090, 0.056, 0.060, 0.000),
]
tronco = peca("Tronco", "tronco", pesos_eixo)
aneis, fases = [], []
for i, (z, ax, bf, bt, cy) in enumerate(TRONCO):
    f = 0.5 * (i % 2)
    aneis.append(geo.anel((0, cy, z), (0, 0, 1), (0, -1, 0), bf, ax, 10, f, ry_tras=bt))
    fases.append(f)
geo.loft(tronco, aneis, fases, polo_ini=(0, 0.006, 1.13), polo_fim=(0, 0, 1.675))
bvh_tronco = tronco.bvh()


def meia_largura_tronco(z):
    for (z0, a0, *_), (z1, a1, *_) in zip(TRONCO, TRONCO[1:]):
        if z0 <= z <= z1:
            return a0 + (a1 - a0) * (z - z0) / (z1 - z0)
    return TRONCO[-1][1] if z > TRONCO[-1][0] else TRONCO[0][1]


# Peitoral dourado colado na frente, com a borda de baixo em V (ponta no meio).
def mapa_peitoral(u, v):
    s = 2 * u - 1
    zb = 1.372 + 0.055 * abs(s)
    z = zb + (1.628 - zb) * v
    return s * 0.84 * meia_largura_tronco(z), z


peitoral = peca("Peitoral", "ouro", pesos_eixo)
geo.placa(peitoral, bvh_tronco, "-Y", mapa_peitoral, 8, 6, 0.013, -0.004)


# Placa das costas (ponta para baixo) e, por cima, a capa do cachecol em V.
def mapa_costas(u, v):
    s = 2 * u - 1
    zb = 1.300 + 0.075 * abs(s)
    z = zb + (1.615 - zb) * v
    return s * 0.80 * meia_largura_tronco(z), z


costas = peca("PlacaCostas", "ouro", pesos_eixo)
geo.placa(costas, bvh_tronco, "+Y", mapa_costas, 8, 6, 0.012, -0.004)


def mapa_capa(u, v):
    s = 2 * u - 1
    zb = 1.455 + 0.135 * abs(s)
    z = zb + (1.632 - zb) * v
    return s * (0.032 + 0.062 * v), z


capa = peca("Capa", "laranja", pesos_eixo)
geo.placa(capa, bvh_tronco, "+Y", mapa_capa, 6, 4, 0.024, 0.0)

# Gema redonda do peito numa moldura dourada.
GEMA_PEITO, _n = geo.projetar(bvh_tronco, [(0.0, 1.485)], "-Y", None)[0]
moldura = peca("MolduraPeito", "ouro_escuro", congelar(pesos_eixo, GEMA_PEITO))
geo.prisma(moldura, GEMA_PEITO + V((0, 0.01, 0)), GEMA_PEITO + V((0, -0.040, 0)), [(0.25, 0.050), (0.7, 0.046)],
           lados=10, ref=(1, 0, 0), anti=False)
gema = peca("GemaPeito", "gema", congelar(pesos_eixo, GEMA_PEITO))
geo.prisma(gema, GEMA_PEITO + V((0, 0.0, 0)), GEMA_PEITO + V((0, -0.058, 0)), [(0.45, 0.034), (0.75, 0.027)],
           lados=8, ref=(1, 0, 0), anti=True)

# =====================================================================================================================
# 2. Cinto azul-marinho com gema, e o tabardo em painéis
# =====================================================================================================================
cinto = peca("Cinto", "marinho", pesos_eixo)
geo.cinta(cinto, (0, 0.003, 1.205), 0.080, 0.064, [(-0.006, -0.024), (0.013, -0.024), (0.016, 0.0), (0.013, 0.024),
                                                     (-0.006, 0.024)], n=16)
FRENTE_CINTO = V((0, 0.003 - 0.064 - 0.016, 1.205))
gema_cinto_m = peca("MolduraCinto", "ouro", congelar(pesos_eixo, FRENTE_CINTO))
geo.losango(gema_cinto_m, FRENTE_CINTO + V((0, 0.002, -0.004)), (0, -1, 0), (0, 0, 1), 0.030, 0.042, 0.018, 0.012)
gema_cinto = peca("GemaCinto", "gema", congelar(pesos_eixo, FRENTE_CINTO))
geo.losango(gema_cinto, FRENTE_CINTO + V((0, -0.006, -0.004)), (0, -1, 0), (0, 0, 1), 0.018, 0.028, 0.017, 0.01)


def painel_saia(nome, papel, theta, z_topo, wt, wb, zb, zt, rt, rb, esp=0.012, frente=0.0):
    """Painel plano do tabardo pendurado no cinto no ângulo theta (0 = frente): topo (raio rt, meia-largura wt),
    base (zb, rb, wb) e ponta em zt no mesmo plano."""
    a = math.radians(theta)
    d = V((math.sin(a), -math.cos(a), 0))
    lat = V((math.cos(a), math.sin(a), 0))
    ct = d * (rt + frente) + V((0, 0, z_topo))
    cb = d * (rb + frente) + V((0, 0, zb))
    k = (z_topo - zt) / (z_topo - zb)
    cp = ct + (cb - ct) * k
    contorno = [ct - lat * wt, ct + lat * wt, cb + lat * wb, cp, cb - lat * wb]
    nrm = lat.cross(cb - ct).normalized()
    p = peca(nome, papel, pesos_saia)
    geo.painel(p, contorno, nrm, esp)


# Frente: painel laranja (névoa de calor) numa moldura dourada, ponta descendo até z ~0,75.
painel_saia("TabardoFrenteMoldura", "ouro", 0, 1.205, 0.074, 0.072, 0.880, 0.745, 0.086, 0.122)
painel_saia("TabardoFrente", "tabardo", 0, 1.180, 0.054, 0.052, 0.895, 0.785, 0.086, 0.122, frente=0.010)
# Lados (de frente e de trás) e costas: dourado com borda azul-marinho.
for s, lado in ((1, "L"), (-1, "R")):
    painel_saia(f"TabardoLadoBorda.{lado}", "marinho", s * 58, 1.205, 0.066, 0.078, 0.950, 0.870, 0.084, 0.180)
    painel_saia(f"TabardoLado.{lado}", "ouro", s * 58, 1.190, 0.052, 0.062, 0.960, 0.900, 0.084, 0.180, frente=0.009)
    painel_saia(f"TabardoTrasBorda.{lado}", "marinho", s * 118, 1.205, 0.060, 0.070, 0.960, 0.890, 0.080, 0.170)
    painel_saia(f"TabardoTras.{lado}", "ouro", s * 118, 1.190, 0.047, 0.055, 0.970, 0.915, 0.080, 0.170, frente=0.009)
painel_saia("TabardoCostasBorda", "marinho", 180, 1.205, 0.078, 0.074, 0.905, 0.770, 0.082, 0.165)
painel_saia("TabardoCostas", "ouro", 180, 1.190, 0.063, 0.058, 0.915, 0.805, 0.082, 0.165, frente=0.009)

# =====================================================================================================================
# 3. Cauda de névoa de calor: antiprisma de 8 lados pela cadeia da cauda, em S, afinando até uma ponta acesa
# =====================================================================================================================
CAUDA = [  # (x, y, z, raio X, raio Y)
    (0.000, 0.006, 1.180, 0.074, 0.060),
    (0.000, 0.010, 1.100, 0.098, 0.080),
    (0.000, 0.016, 1.000, 0.104, 0.086),
    (-0.004, 0.022, 0.880, 0.094, 0.082),
    (-0.010, 0.050, 0.740, 0.082, 0.072),
    (0.000, 0.090, 0.610, 0.068, 0.062),
    (0.022, 0.128, 0.500, 0.054, 0.050),
    (0.024, 0.166, 0.410, 0.042, 0.040),
    (0.000, 0.200, 0.325, 0.032, 0.031),
    (-0.026, 0.198, 0.250, 0.023, 0.023),
    (-0.022, 0.172, 0.185, 0.014, 0.014),
]
PONTA_CAUDA = V((0.010, 0.140, 0.110))
cauda = peca("Cauda", "calor", pesos_eixo)
aneis, fases = [], []
C = [V(c[:3]) for c in CAUDA]
for i, (x, y, z, rx, ry) in enumerate(CAUDA):
    t = (C[min(len(C) - 1, i + 1)] - C[max(0, i - 1)]).normalized() * -1  # eixo para cima
    f = 0.5 * (i % 2)
    aneis.append(geo.anel(C[i], t, (1, 0, 0), rx, ry, 8, f))
    fases.append(f)
geo.loft(cauda, aneis, fases, polo_ini=V((0, 0.006, 1.215)), polo_fim=PONTA_CAUDA)


def eixo_cauda(z):
    """Centro e raio X da cauda numa altura z (interpolado)."""
    for a, b in zip(CAUDA, CAUDA[1:]):
        if b[2] <= z <= a[2]:
            k = (a[2] - z) / (a[2] - b[2])
            return V(a[:3]).lerp(V(b[:3]), k), a[3] + (b[3] - a[3]) * k
    return V(CAUDA[-1][:3]), CAUDA[-1][3]


# Barbatanas pontudas laranja: três pares nos lados e duas nas costas.
for i, (z, comp, cai, raio) in enumerate(((0.860, 0.150, 0.11, 0.030), (0.665, 0.120, 0.09, 0.026),
                                          (0.470, 0.090, 0.07, 0.020))):
    c0, r0 = eixo_cauda(z)
    for s, lado in ((1, "L"), (-1, "R")):
        base = c0 + V((s * r0 * 0.7, 0.01, 0.0))
        ponta = base + V((s * comp, 0.03, -cai))
        eixo = (ponta - base).normalized()
        ref = V((-eixo.z, 0, eixo.x))  # largo no plano XZ (visto de frente)
        b = peca(f"Barbatana{i}.{lado}", "barbatana", congelar(pesos_cauda, c0))
        geo.cristal(b, base - eixo * 0.02, ponta, raio, lados=4, meio=0.3, ref=ref, achatar=0.35)
for i, (z, comp, cai, raio) in enumerate(((0.780, 0.120, 0.10, 0.026), (0.560, 0.090, 0.08, 0.020))):
    c0, r0 = eixo_cauda(z)
    base = c0 + V((0, r0 * 0.75, 0))
    ponta = base + V((0, comp, -cai))
    eixo = (ponta - base).normalized()
    ref = V((0, -eixo.z, eixo.y))  # largo no plano YZ (visto de lado)
    b = peca(f"BarbatanaCostas{i}", "barbatana", congelar(pesos_cauda, c0))
    geo.cristal(b, base - eixo * 0.02, ponta, raio, lados=4, meio=0.3, ref=ref, achatar=0.35)

# =====================================================================================================================
# 4. Pescoço, cabeça com máscara, olhos, gema da testa, coroa de lâminas
# =====================================================================================================================
pescoco = peca("Pescoco", "pele", pesos_pescoco)
geo.prisma(pescoco, (0, 0.004, 1.600), (0, -0.022, 1.745), [(0.2, 0.044), (0.8, 0.038)], lados=6, ref=(0, -1, 0),
           anti=False)

CABECA = [  # (z, meia-largura, prof. frente, prof. costas, y do centro)
    (1.680, 0.022, 0.016, 0.022, -0.072),
    (1.712, 0.048, 0.046, 0.050, -0.052),
    (1.752, 0.066, 0.074, 0.072, -0.036),
    (1.795, 0.074, 0.086, 0.088, -0.028),
    (1.838, 0.071, 0.080, 0.090, -0.024),
    (1.872, 0.054, 0.060, 0.070, -0.020),
    (1.893, 0.030, 0.034, 0.040, -0.018),
]
cabeca = peca("Cabeca", "ouro", rigido("Head"))
aneis, fases = [], []
for i, (z, ax, bf, bt, cy) in enumerate(CABECA):
    f = 0.5 * (i % 2)
    aneis.append(geo.anel((0, cy, z), (0, 0, 1), (0, -1, 0), bf, ax, 12, f, ry_tras=bt))
    fases.append(f)
geo.loft(cabeca, aneis, fases, polo_ini=(0, -0.082, 1.664), polo_fim=(0, -0.018, 1.902))
bvh_cab = cabeca.bvh()


def meia_largura_cabeca(z):
    for (z0, a0, *_), (z1, a1, *_) in zip(CABECA, CABECA[1:]):
        if z0 <= z <= z1:
            return a0 + (a1 - a0) * (z - z0) / (z1 - z0)
    return CABECA[0][1]


# Máscara marfim colada no rosto: testa larga, maçãs e queixo estreito.
def mapa_mascara(u, v):
    s = 2 * u - 1
    z = 1.676 + (1.862 - 1.676) * v
    largura = 0.80 * meia_largura_cabeca(z) * (0.55 + 0.45 * min(1.0, v * 2.2))
    return s * largura, z


mascara = peca("Mascara", "mascara", rigido("Head"))
geo.placa(mascara, bvh_cab, "-Y", mapa_mascara, 8, 8, 0.007, -0.003)

# Olhos em fenda inclinada (canto de fora mais alto): fenda escura e o olho turquesa aceso.
for s, lado in ((1, "L"), (-1, "R")):
    q, nrm = geo.projetar(bvh_cab, [(s * 0.032, 1.778)], "-Y", None)[0]
    frente = (nrm + V((0, -1, 0))).normalized()
    ang = math.radians(16) * s
    cima = V((-math.sin(ang), 0, math.cos(ang)))
    f1 = peca(f"Fenda.{lado}", "fenda", rigido("Head"))
    geo.losango(f1, q + nrm * 0.006, frente, cima, 0.031, 0.012, 0.004, 0.012)
    o1 = peca(f"Olho.{lado}", "olho", rigido("Head"))
    geo.losango(o1, q + nrm * 0.008, frente, cima, 0.024, 0.0075, 0.004, 0.010)
# Boca: risco curto e fino.
q, nrm = geo.projetar(bvh_cab, [(0.0, 1.703)], "-Y", None)[0]
boca = peca("Boca", "fenda", rigido("Head"))
geo.losango(boca, q + nrm * 0.006, nrm, (0, 0, 1), 0.012, 0.0025, 0.003, 0.008)
# Nariz: aresta marfim curta.
q, nrm = geo.projetar(bvh_cab, [(0.0, 1.745)], "-Y", None)[0]
nariz = peca("Nariz", "mascara", rigido("Head"))
geo.cristal(nariz, q + V((0, 0.004, 0.030)), q + V((0, -0.004, -0.012)), 0.011, lados=4, meio=0.75, ref=(0, -1, 0),
            achatar=0.8, giro=0.5)
# Gema da testa em gota (ponta para baixo) numa moldura dourada.
q, nrm = geo.projetar(bvh_cab, [(0.0, 1.828)], "-Y", None)[0]
gm = peca("MolduraTesta", "ouro", rigido("Head"))
geo.losango(gm, q + nrm * 0.006, nrm, (0, 0, 1), 0.022, 0.034, 0.012, 0.012)
gt = peca("GemaTesta", "gema", rigido("Head"))
geo.losango(gt, q + nrm * 0.012, nrm, (0, 0, 1), 0.013, 0.022, 0.012, 0.010)

# Coroa de lâminas douradas em leque sobre a cabeça, varridas um pouco para trás.
CENTRO_CAB = V((0, -0.028, 1.790))
coroa = peca("Coroa", "coroa", rigido("Head"))
for fi, comp, raio in ((0, 0.235, 0.024), (22, 0.175, 0.020), (44, 0.150, 0.018), (66, 0.125, 0.016),
                       (88, 0.095, 0.014)):
    for s in ((1,) if fi == 0 else (1, -1)):
        a = math.radians(fi) * s
        base = CENTRO_CAB + V((math.sin(a) * 0.060, 0.000 if fi else -0.045, math.cos(a) * 0.080))
        d = V((math.sin(a), 0.30 + 0.15 * (fi / 88), math.cos(a))).normalized()
        ref = V((math.cos(a), 0, -math.sin(a)))
        geo.cristal(coroa, base - d * 0.02, base + d * comp, raio, lados=4, meio=0.22, ref=ref, achatar=0.45)

# =====================================================================================================================
# 5. Auréola de sol partida (plano XZ atrás da cabeça), presa por uma haste
# =====================================================================================================================
Y_AUR = 0.125
CENTRO_AUR = V((0, Y_AUR, 1.925))
aur = peca("Aureola", "aureola", rigido("Head"))
# Disco facetado (bicone baixo de 16 lados).
geo.prisma(aur, CENTRO_AUR + V((0, -0.022, 0)), CENTRO_AUR + V((0, 0.030, 0)), [(0.35, 0.096), (0.55, 0.096)],
           lados=16, ref=(0, 0, 1), anti=False)
# Haste curta da nuca até o disco.
geo.prisma(aur, V((0, 0.035, 1.835)), CENTRO_AUR + V((0, 0.0, -0.06)), [(0.2, 0.020), (0.8, 0.018)], lados=5,
           ref=(1, 0, 0), anti=False)
# Crescentes embaixo do disco.
geo.arco(aur, CENTRO_AUR, 0.106, 0.126, 198, 342, 0.020, n=8)
geo.arco(aur, CENTRO_AUR, 0.150, 0.166, 212, 328, 0.018, n=7)
# Aro interno partido (em cima) e aro externo em segmentos entre os raios.
for a0 in (22, 112):
    geo.arco(aur, CENTRO_AUR, 0.140, 0.158, a0, a0 + 46, 0.018, n=4)
for k in range(8):
    if k in (5, 6):  # embaixo: só os crescentes (o pescoço e a capa ficam ali)
        continue
    c = 22.5 + 45 * k
    geo.arco(aur, CENTRO_AUR, 0.196, 0.214, c - 15, c + 15, 0.018, n=4)
# Raios em losango: os de cima e dos lados maiores, os diagonais em ponta de flecha.
for ang, r0, r1, raio in ((90, 0.175, 0.335, 0.034), (0, 0.180, 0.315, 0.030), (180, 0.180, 0.315, 0.030),
                          (45, 0.190, 0.262, 0.026), (135, 0.190, 0.262, 0.026), (225, 0.185, 0.245, 0.022),
                          (315, 0.185, 0.245, 0.022)):
    a = math.radians(ang)
    d = V((math.cos(a), 0, math.sin(a)))
    ref = V((-math.sin(a), 0, math.cos(a)))
    geo.cristal(aur, CENTRO_AUR + d * r0, CENTRO_AUR + d * r1, raio, lados=4, meio=0.32, ref=ref, achatar=0.45)
# Pontas pequenas no aro interno (em cima, como no desenho de costas).
for ang in (62, 118):
    a = math.radians(ang)
    d = V((math.cos(a), 0, math.sin(a)))
    ref = V((-math.sin(a), 0, math.cos(a)))
    geo.cristal(aur, CENTRO_AUR + d * 0.096, CENTRO_AUR + d * 0.138, 0.014, lados=4, meio=0.3, ref=ref, achatar=0.5)

# =====================================================================================================================
# 6. Cachecol: gola grossa (com caimento na frente) e duas faixas largas que descem pelas costas e pelos lados
# =====================================================================================================================
def perfil_gola(a):
    frente = max(0.0, math.cos(a)) ** 2
    dz = -0.030 * frente
    return [(-0.012, -0.030 + dz * 1.4), (0.024, -0.034 + dz * 1.2), (0.044, -0.002 + dz), (0.036, 0.034 + dz * 0.5),
            (0.010, 0.056 + dz * 0.3), (-0.016, 0.020)]


gola = peca("Gola", "laranja", lambda q: mistura_pesos({"Chest": 1.0}, {"Chest": 0.6, "Neck": 0.4}, (q.z - 1.60) / 0.08))
geo.cinta(gola, (0, 0.000, 1.640), 0.070, 0.062, perfil_gola, n=14)

for s, lado in ((1, "L"), (-1, "R")):
    centros = [(s * 0.070, 0.100, 1.625), (s * 0.080, 0.132, 1.520), (s * 0.092, 0.148, 1.400),
               (s * 0.140, 0.152, 1.270), (s * 0.196, 0.156, 1.120), (s * 0.228, 0.172, 0.960),
               (s * 0.250, 0.198, 0.805), (s * 0.262, 0.226, 0.690)]
    larguras = [0.052, 0.058, 0.062, 0.078, 0.090, 0.096, 0.098, 0.094]
    dirs = [(s * 1.0, 0.0, 0.0), (s * 1.0, 0.05, 0), (s * 1.0, 0.15, 0), (s * 0.95, 0.35, 0), (s * 0.85, 0.55, 0),
            (s * 0.78, 0.66, 0), (s * 0.74, 0.70, 0), (s * 0.72, 0.72, 0)]
    f = peca(f"Faixa.{lado}", "laranja", pesos_faixa)
    geo.fita(f, centros, larguras, dirs, 0.013, ncol=3, ponta=(s * 0.268, 0.246, 0.575))

# =====================================================================================================================
# 7. Asas de cristal: três lâminas longas por lado em leque, nascendo das costas (por baixo das faixas)
# =====================================================================================================================
for s, lado in ((1, "L"), (-1, "R")):
    for i, (raiz, ponta, larg) in enumerate((((0.125, 0.062, 1.535), (0.585, 0.400, 1.870), 0.138),
                                             ((0.135, 0.058, 1.470), (0.645, 0.420, 1.560), 0.130),
                                             ((0.130, 0.058, 1.405), (0.540, 0.360, 1.270), 0.114))):
        r = V((s * raiz[0], raiz[1], raiz[2]))
        t = V((s * ponta[0], ponta[1], ponta[2]))
        asa = peca(f"Asa{i}.{lado}", "gelo", rigido("Chest"))
        geo.lamina(asa, r, t, (0, 0, 1), larg, 0.026, t1=0.24, t2=0.76)

# =====================================================================================================================
# 8. Ombreiras pontudas, braços finos com braçadeiras e gemas, mãos abertas
# =====================================================================================================================
for lado, s in (("L", 1.0), ("R", -1.0)):
    ua, fa, ha = f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}"
    ombro, cot = B[ua]
    _c, pul = B[fa]
    _p, ponta_mao = B[ha]
    # Ombreira rígida no braço (2026-12-20): com 65% braço + 35% peito, a mistura linear de pesos arrastava a ombreira
    # para longe do ombro quando o braço subia (no "cantar" ela ia parar perto da cintura).
    p_ombreira = rigido(ua)

    # Ombreira: concha facetada sobre o ombro, com um espinho grande para cima e dois menores (fora e trás).
    omb = peca(f"Ombreira.{lado}", "ouro", p_ombreira)
    geo.prisma(omb, V((s * 0.135, 0.0, 1.615)), V((s * 0.330, 0.004, 1.505)), [(0.20, 0.052), (0.55, 0.070),
                                                                                  (0.85, 0.050)],
               lados=5, ref=(0, 0, 1), achatar=0.85, anti=False)
    geo.cristal(omb, V((s * 0.215, -0.004, 1.610)), V((s * 0.285, -0.010, 1.790)), 0.030, lados=4, meio=0.25,
                ref=(1, 0, 0), achatar=0.75)
    geo.cristal(omb, V((s * 0.285, 0.0, 1.580)), V((s * 0.380, 0.0, 1.680)), 0.022, lados=4, meio=0.25,
                ref=(1, 0, 0), achatar=0.75)
    geo.cristal(omb, V((s * 0.235, 0.040, 1.600)), V((s * 0.260, 0.120, 1.700)), 0.018, lados=4, meio=0.25,
                ref=(1, 0, 0), achatar=0.75)

    # Junta do ombro: um cristal curto centrado no pivô do braço, rígido nele. Como gira em volta do próprio centro,
    # tampa o vão entre o tronco e o braço erguido sem sair do lugar.
    junta = peca(f"JuntaOmbro.{lado}", "pele", rigido(ua))
    eixo_j = (cot - ombro).normalized()
    geo.cristal(junta, ombro - eixo_j * 0.055, ombro + eixo_j * 0.05, 0.05, lados=6, meio=0.5, ref=(0, -1, 0))

    # Braço (pele) e a braçadeira de cima com gema, perto do cotovelo.
    braco = peca(f"Braco.{lado}", "pele", rigido(ua))
    geo.prisma(braco, ombro.lerp(cot, 0.0), ombro.lerp(cot, 1.02), [(0.08, 0.040), (0.6, 0.038), (0.94, 0.032)],
               lados=6, ref=(0, -1, 0), anti=False)
    banda = peca(f"BandaBraco.{lado}", "ouro", rigido(ua))
    geo.prisma(banda, ombro.lerp(cot, 0.62), ombro.lerp(cot, 0.86), [(0.1, 0.045), (0.9, 0.043)], lados=8,
               ref=(0, -1, 0), anti=False)
    eixo_b = (cot - ombro).normalized()
    fora_b = (V((s, -0.35, 0)) - eixo_b * eixo_b.dot(V((s, -0.35, 0)))).normalized()
    gb = peca(f"GemaBraco.{lado}", "gema", rigido(ua))
    cg = ombro.lerp(cot, 0.74) + fora_b * 0.040
    geo.losango(gb, cg, fora_b, eixo_b, 0.012, 0.018, 0.012, 0.008)

    # Cotovelo, antebraço (pele) com a braçadeira dourada e a gema de fora; punho dourado.
    jc = peca(f"Cotovelo.{lado}", "pele", rigido(fa))
    geo.cristal(jc, cot - (cot - ombro).normalized() * 0.03, cot + (pul - cot).normalized() * 0.04, 0.034, lados=6,
                meio=0.45, ref=(0, -1, 0))
    ante = peca(f"Antebraco.{lado}", "pele", rigido(fa))
    geo.prisma(ante, cot.lerp(pul, 0.0), cot.lerp(pul, 1.0), [(0.08, 0.034), (0.5, 0.032), (0.92, 0.026)],
               lados=6, ref=(0, -1, 0), anti=False)
    bracad = peca(f"Bracadeira.{lado}", "ouro", rigido(fa))
    geo.prisma(bracad, cot.lerp(pul, 0.30), cot.lerp(pul, 0.97), [(0.06, 0.040), (0.45, 0.046), (0.94, 0.040)],
               lados=8, ref=(0, -1, 0), anti=False)
    eixo_a = (pul - cot).normalized()
    fora_a = (V((s, -0.5, 0)) - eixo_a * eixo_a.dot(V((s, -0.5, 0)))).normalized()
    ga_m = peca(f"MolduraAntebraco.{lado}", "ouro_escuro", rigido(fa))
    cga = cot.lerp(pul, 0.62) + fora_a * 0.044
    geo.losango(ga_m, cga, fora_a, eixo_a, 0.019, 0.028, 0.008, 0.012)
    ga = peca(f"GemaAntebraco.{lado}", "gema", rigido(fa))
    geo.losango(ga, cga + fora_a * 0.004, fora_a, eixo_a, 0.013, 0.020, 0.010, 0.010)

    # Mão aberta: palma achatada, quatro dedos em dois segmentos e o polegar (pele).
    eixo_mao = (ponta_mao - pul).normalized()
    lateral = V((s, 0, 0)) - eixo_mao * eixo_mao.dot(V((s, 0, 0)))
    lateral.normalize()
    frente_mao = eixo_mao.cross(lateral).normalized()
    if frente_mao.y > 0:
        frente_mao = -frente_mao
    abre = (frente_mao + lateral * 0.6).normalized()  # plano em que os dedos abrem
    costas_mao = eixo_mao.cross(abre).normalized()
    if costas_mao.x * s < 0:
        costas_mao = -costas_mao
    L = (ponta_mao - pul).length
    mao = peca(f"Mao.{lado}", "pele", rigido(ha))
    geo.prisma(mao, pul + eixo_mao * (0.02 * L), pul + eixo_mao * (0.34 * L), [(0.2, 0.036), (0.8, 0.040)],
               lados=6, ref=abre, achatar=0.55, anti=False)
    for desvio, enc in ((0.027, 0.85), (0.009, 1.0), (-0.009, 0.97), (-0.027, 0.80)):
        b0 = pul + eixo_mao * (0.32 * L) + abre * desvio
        dirf = (eixo_mao + abre * desvio * 3.0).normalized()
        p1 = b0 + dirf * (0.15 * L * enc)
        p2 = p1 + (dirf - costas_mao * 0.25).normalized() * (0.17 * L * enc)
        geo.cristal(mao, b0, p1 + dirf * 0.006, 0.0105, lados=4, meio=0.4, ref=abre)
        geo.cristal(mao, p1 - dirf * 0.004, p2, 0.0095, lados=4, meio=0.3, ref=abre)
    b0 = pul + eixo_mao * (0.12 * L) + abre * 0.030
    dirp = (eixo_mao * 0.6 + abre * 0.8 - costas_mao * 0.2).normalized()
    geo.cristal(mao, b0, b0 + dirp * 0.055, 0.012, lados=4, meio=0.35, ref=abre)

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
me = bpy.data.meshes.new("Miralume")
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

mat = bpy.data.materials.get("Miralume") or bpy.data.materials.new("Miralume")
mat.use_nodes = True
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

corpo = bpy.data.objects.new("Miralume", me)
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
