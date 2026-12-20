"""Cindravil v2, passo 1: modela o lagarto vulcânico por código em volta do esqueleto ATUAL e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto + 18 clipes do cindravil.glb do jogo, sem a malha antiga). Reexecutável:
apaga e refaz a malha "Cindravil" da coleção LOW.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala medida no lado: focinho -> ponta
da cauda (~1330 px) = o do modelo atual (focinho y -1,60 a ponta da cauda y 2,65) -> ~0,0032 m/px. Daí: dorso no peito
z ~1,08, barriga z ~0,50, olho z ~1,07, chama mais alta da crista z ~1,65, cabeça de 0,52 m de largura.

Peças (sólidos fechados, facetados, sombreamento chapado):
  tronco + pescoço em um tubo de placas hexagonais de carvão com fissuras de lava acesas entre elas (barriga e
  garganta em placas laranja-ferrugem); cauda em outro tubo de placas, mais fino, terminando num tridente de chama;
  cabeça em cunha achatada (seções de 12 lados) com sobrancelha zangada, olhos em brasa, boca acesa, dentes, presas
  laranja no queixo e chifre na testa; colar de chamas em volta da nuca (visto de frente como um sol), barbatanas de
  chama na mandíbula; crista dorsal de chamas com espinhos de carvão dentro, que cresce até o meio do dorso e
  diminui até a cauda; espinhos pequenos no alto da cauda; patas grossas em tubos de placas (ombro e coxa grandes),
  esporões laranja nos cotovelos e nas canelas, patas com 4 dedos e garras laranja; raios azul-claros em zigue-zague
  nos flancos e no fim da cauda (a Tempestade).
Cor: só cor de vértice (sem textura). Alfa = 1 - brilho (toon.gdshader).
"""
import math
import os
import sys

import bpy  # noqa: I001
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import geo  # noqa: E402
import hexa  # noqa: E402
from geo import Peca, rigido, mistura_pesos, congelar  # noqa: E402
from hexa import suave  # noqa: E402

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
arm = bpy.data.objects["Esqueleto"]
OSSOS = [b.name for b in arm.data.bones]
B = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
V = Vector

# --- Paleta (sRGB) --------------------------------------------------------------------------------------------------
CARVAO_CLARO = (0.36, 0.34, 0.37)
CARVAO = (0.24, 0.225, 0.25)
CARVAO_ESCURO = (0.135, 0.12, 0.135)
FERRUGEM_CLARA = (0.80, 0.42, 0.17)   # barriga (placas)
FERRUGEM = (0.62, 0.27, 0.11)
FERRUGEM_ESCURA = (0.38, 0.13, 0.07)  # fresta da barriga e lado de dentro das patas
VERMELHO_PATA = (0.50, 0.15, 0.08)
LAVA = (0.92, 0.36, 0.05)             # fissura acesa (saturada: o brilho x1,8 do jogo clareia)
LAVA_CLARA = (1.00, 0.58, 0.12)
CHAMA_BASE = (0.62, 0.13, 0.04)
CHAMA = (0.95, 0.40, 0.05)
CHAMA_ESCURA = (0.85, 0.27, 0.04)
CHAMA_LARANJA = (1.00, 0.52, 0.08)
CHAMA_MIOLO = (1.00, 0.66, 0.14)
CHAMA_PONTA = (1.00, 0.78, 0.25)
RAIO = (0.62, 0.86, 1.00)
RAIO_BRANCO = (0.90, 0.97, 1.00)
OLHO = (1.00, 0.50, 0.06)
OLHO_MIOLO = (1.00, 0.80, 0.30)
DENTE = (0.80, 0.77, 0.70)
GARRA = (0.92, 0.42, 0.08)
GARRA_PONTA = (1.00, 0.70, 0.22)
PRETO = (0.06, 0.04, 0.04)


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def mist(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def cor_do_papel(papel, n, c):
    """(rgb sRGB, brilho) da face pelo papel (nome ou tupla (nome, parâmetros...)), pela normal n e pelo centro c."""
    nome, arg = (papel[0], papel[1:]) if isinstance(papel, tuple) else (papel, ())
    h = _hash(c)
    if nome == "placa":
        # arg = (barriga 0..1, tom da placa 0..1, vermelho de dentro 0..1). Faceta: +-0,05 por face.
        barriga, tom, dentro = arg
        tom = max(0.0, min(1.0, tom + (h - 0.5) * 0.18 + 0.12 * n.z))
        carvao = mist(CARVAO_ESCURO, CARVAO, tom * 1.6) if tom < 0.62 else mist(CARVAO, CARVAO_CLARO, (tom - 0.62) / 0.38)
        ferr = mist(FERRUGEM, FERRUGEM_CLARA, tom)
        cor = mist(carvao, ferr, barriga)
        return mist(cor, VERMELHO_PATA, dentro), 0.0
    if nome == "fresta":
        barriga, dentro = arg
        k = max(barriga, dentro)
        if k > 0.55:
            return FERRUGEM_ESCURA, 0.0
        return mist(LAVA, FERRUGEM, k / 0.55), 0.55 * (1 - k / 0.55) + 0.05
    if nome == "liso":  # pele escura sem placas (cabeça, dedos)
        tom = max(0.0, min(1.0, 0.5 + 0.45 * n.z + (h - 0.5) * 0.25))
        return mist(CARVAO_ESCURO, CARVAO_CLARO, tom), 0.0
    if nome == "liso_ventre":
        return mist(FERRUGEM, FERRUGEM_CLARA, 0.5 + 0.4 * h), 0.0
    if nome == "chama":
        u, dentro = arg
        if dentro:
            if u < 0.32:
                return CHAMA, 0.45
            return (CHAMA_MIOLO if u > 0.5 else CHAMA_LARANJA), 0.55
        if u < 0.2:
            return CHAMA_BASE, 0.15
        if u < 0.42:
            return CHAMA_ESCURA, 0.3
        return CHAMA, 0.4
    if nome == "espinho":
        tom = max(0.0, min(1.0, 0.45 + 0.4 * n.z + (h - 0.5) * 0.3))
        return mist(CARVAO_ESCURO, CARVAO_CLARO, tom), 0.0
    if nome == "esporao":  # espinho laranja (cotovelo, cauda, queixo, chifre)
        return (CHAMA_MIOLO if h < 0.4 else CHAMA), 0.4
    if nome == "garra":
        return (GARRA_PONTA if n.z < -0.2 else GARRA), 0.25
    if nome == "dente":
        return DENTE, 0.0
    if nome == "olho":
        return (OLHO_MIOLO if h < 0.35 else OLHO), 1.0
    if nome == "orbita":
        return PRETO, 0.0
    if nome == "boca":
        return LAVA, 0.7
    if nome == "raio":
        return (RAIO_BRANCO if h < 0.5 else RAIO), 0.9
    raise ValueError(papel)


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


# --- Pesos ao longo da coluna (pescoço -> tronco -> cauda), pela posição y ----------------------------------------
COLUNA = [  # (y da troca, osso antes, osso depois, meia-largura da mistura)
    (-0.98, "Head", "Neck", 0.07),
    (-0.66, "Neck", "Chest", 0.10),
    (-0.38, "Chest", "Spine", 0.12),
    (0.22, "Spine", "Hips", 0.15),
    (0.86, "Hips", "Tail1", 0.10),
    (1.22, "Tail1", "Tail2", 0.09),
    (1.60, "Tail2", "Tail3", 0.08),
    (1.98, "Tail3", "Tail4", 0.07),
    (2.32, "Tail4", "Tail5", 0.06),
]


def pesos_coluna(q):
    y = q.y
    for yb, a, b, w in COLUNA:
        if y < yb - w:
            return {a: 1.0}
        if y <= yb + w:
            return mistura_pesos({a: 1.0}, {b: 1.0}, suave(0.0, 1.0, (y - (yb - w)) / (2 * w)))
    return {"Tail5": 1.0}


def pesos_ombro(lado, raiz, z0, z1):
    """Alto da pata (dentro do tronco) metade no tronco, o resto no osso do braço/coxa."""
    osso = f"UpperArm.{lado}" if raiz == "Chest" else f"Thigh.{lado}"
    return lambda q: mistura_pesos({osso: 1.0}, {raiz: 0.6, osso: 0.4}, (q.z - z0) / (z1 - z0))


# --- Papéis das placas ---------------------------------------------------------------------------------------------
def fator_barriga(th, y):
    """1 na barriga (laranja-ferrugem), 0 no dorso e nos flancos (carvão). Na garganta e no peito sobe mais."""
    a = -0.42 + 0.22 * suave(-0.35, -0.75, y)
    return suave(a, a - 0.34, math.cos(th))


def papel_placa_tronco(semente):
    def f(meta, nrm, ik):
        th, y = meta
        barriga = fator_barriga(th, y)
        tom = 0.5 + 0.38 * nrm.z + (hexa._hash(ik[0], ik[1], semente) - 0.5) * 0.35
        return ("placa", barriga, tom, 0.0)
    return f


def papel_fresta_tronco(meta, nrm):
    th, y = meta
    return ("fresta", fator_barriga(th, y), 0.0)


def papel_placa_pata(s, semente):
    def f(meta, nrm, ik):
        tom = 0.5 + 0.38 * nrm.z + (hexa._hash(ik[0], ik[1], semente) - 0.5) * 0.35
        dentro = suave(0.25, 0.8, -nrm.x * s) * 0.75
        return ("placa", 0.0, tom, min(0.85, dentro))
    return f


def papel_fresta_pata(s):
    def f(meta, nrm):
        dentro = suave(0.25, 0.8, -nrm.x * s) * 0.9
        return ("fresta", 0.0, min(1.0, dentro))
    return f


def passo_corpo(s):
    return max(0.04, min(0.11, 0.9 * s))


def passo_cauda(s):
    return max(0.05, min(0.12, 1.35 * s))


# =====================================================================================================================
# 1. Tronco + pescoço: tubo de placas (n = 15). Perfil: (y, z do centro, meia-largura, alto em cima, alto embaixo)
# =====================================================================================================================
PERFIL = hexa.Perfil([
    (-1.06, 0.970, 0.135, 0.130, 0.125),
    (-0.90, 0.950, 0.185, 0.185, 0.200),
    (-0.72, 0.890, 0.255, 0.225, 0.300),
    (-0.48, 0.830, 0.305, 0.250, 0.320),
    (-0.22, 0.805, 0.300, 0.245, 0.295),
    (0.08, 0.790, 0.285, 0.235, 0.270),
    (0.38, 0.775, 0.285, 0.220, 0.250),
    (0.64, 0.730, 0.240, 0.190, 0.205),
    (0.86, 0.680, 0.170, 0.150, 0.150),
    (1.02, 0.650, 0.110, 0.100, 0.100),
])
aneis, normais, meta = hexa.aneis_corpo(PERFIL, -1.06, 1.02, 15, passo_corpo, semente=1.0)
tronco = peca("Tronco", "placa", pesos_coluna)
hexa.malha_hex(tronco, aneis, normais, meta, papel_placa_tronco(1.0), papel_fresta_tronco,
               polo_ini=(0, -1.10, 0.97), polo_fim=(0, 1.06, 0.65), inset=0.11)
bvh_tronco = tronco.bvh()

# =====================================================================================================================
# 2. Cauda: tubo de placas (n = 9) do quadril à ponta, que sobe no fim
# =====================================================================================================================
PERFIL_CAUDA = hexa.Perfil([
    (0.60, 0.740, 0.215, 0.190, 0.200),
    (0.86, 0.680, 0.175, 0.150, 0.155),
    (1.22, 0.610, 0.130, 0.115, 0.110),
    (1.60, 0.550, 0.095, 0.085, 0.080),
    (1.98, 0.520, 0.068, 0.060, 0.056),
    (2.30, 0.535, 0.048, 0.043, 0.040),
    (2.52, 0.585, 0.034, 0.031, 0.029),
    (2.60, 0.610, 0.028, 0.026, 0.024),
])
aneis_c, normais_c, meta_c = hexa.aneis_corpo(PERFIL_CAUDA, 0.60, 2.60, 9, passo_cauda, semente=2.0)
cauda = peca("Cauda", "placa", pesos_coluna)
hexa.malha_hex(cauda, aneis_c, normais_c, meta_c, papel_placa_tronco(2.0), papel_fresta_tronco,
               polo_ini=(0, 0.56, 0.74), polo_fim=(0, 2.64, 0.625), inset=0.12)
bvh_cauda = cauda.bvh()

# =====================================================================================================================
# 3. Cabeça: cunha achatada em seções de 12 lados (topo chato, bochecha larga, queixo estreito)
# =====================================================================================================================
CABECA = [  # (y, topo, base, meia-largura)
    (-0.86, 1.07, 0.86, 0.12),
    (-0.96, 1.17, 0.80, 0.215),
    (-1.10, 1.23, 0.775, 0.250),
    (-1.24, 1.245, 0.785, 0.235),
    (-1.34, 1.190, 0.800, 0.195),
    (-1.45, 1.095, 0.820, 0.145),
    (-1.55, 1.035, 0.836, 0.118),
    (-1.62, 1.005, 0.852, 0.100),
]


def secao_cabeca(y, topo, base, w):
    a = topo - base
    meia = [(0.5 * w, topo - 0.012), (0.93 * w, topo - 0.30 * a), (w, base + 0.48 * a), (0.93 * w, base + 0.23 * a),
            (0.62 * w, base + 0.03)]
    pts = [V((0, y, topo))] + [V((x, y, z)) for x, z in meia] + [V((0, y, base))] + [V((-x, y, z)) for x, z in reversed(meia)]
    return pts


cabeca = peca("Cabeca", "liso", rigido("Head"))
geo.loft(cabeca, [secao_cabeca(*s) for s in CABECA], [0.0] * len(CABECA), polo_ini=(0, -0.82, 0.965),
         polo_fim=(0, -1.652, 0.94))
bvh_cab = cabeca.bvh()


def na_cabeca(x, y, z, fora=0.0):
    """Ponto da superfície da cabeça na altura (y, z), do lado de x (raio vindo de fora)."""
    de = "+X" if x > 0 else "-X"
    r = geo.projetar(bvh_cab, [(y, z)], de, None)
    q, nrm = r[0]
    return q + nrm * fora, nrm


# Boca acesa nos dois lados, do focinho até embaixo do olho.
boca = peca("Boca", "boca", rigido("Head"))
for s in (1, -1):
    linha = [(-1.640, 0.892), (-1.60, 0.878), (-1.50, 0.868), (-1.40, 0.866), (-1.29, 0.872), (-1.19, 0.892)]
    pts = []
    for y, z in geo.densificar(linha, 0.05):
        pts += geo.projetar(bvh_cab, [(y, z)], "+X" if s > 0 else "-X", None)
    geo.veio(boca, pts, largura=0.022, espessura=0.016, saliencia=0.004, papel="boca")

for lado, s in (("L", 1.0), ("R", -1.0)):
    # Olho em brasa num losango, numa órbita preta, olhando para a frente e para fora.
    # Na quina entre a frente e o lado da cabeça: visto de frente e de lado, como no conceito.
    q, nrm = geo.projetar(bvh_cab, [(s * 0.17, 1.10)], "-Y", None)[0]
    frente = (nrm + V((s * 0.9, -0.8, 0))).normalized()
    orb = peca(f"Orbita.{lado}", "orbita", rigido("Head"))
    geo.losango(orb, q + frente * 0.006, frente, (0, 0.1, 1), 0.092, 0.060, 0.024, 0.05)
    olho = peca(f"Olho.{lado}", "olho", rigido("Head"))
    geo.losango(olho, q + frente * 0.018, frente, (0, 0.1, 1), 0.074, 0.044, 0.030, 0.04)
    # Sobrancelha zangada: cunha de carvão, ponta de dentro mais baixa e mais à frente.
    sob = peca(f"Sobrancelha.{lado}", "espinho", rigido("Head"))
    geo.prisma(sob, (s * 0.045, -1.41, 1.175), (s * 0.27, -1.22, 1.245), [(0.15, 0.048), (0.7, 0.050)], lados=4,
               ref=(0, -0.3, 1), achatar=0.7, anti=False)
    # Crista de carvão do alto da cabeça, da sobrancelha para trás.
    crista = peca(f"CristaCabeca.{lado}", "espinho", rigido("Head"))
    geo.prisma(crista, (s * 0.13, -1.30, 1.17), (s * 0.20, -0.92, 1.20), [(0.2, 0.035), (0.75, 0.04)], lados=4,
               ref=(s, 0, 1), achatar=0.7, anti=False)
    # Narina (fenda preta no alto do focinho).
    nar = peca(f"Narina.{lado}", "orbita", rigido("Head"))
    geo.losango(nar, V((s * 0.045, -1.625, 0.968)), (0, -0.5, 1), (s * 0.3, -1, 0), 0.018, 0.010, 0.008, 0.008)
    # Dentes de cima (para baixo), na beira da boca; presas maiores na frente.
    dentes = peca(f"Dentes.{lado}", "dente", rigido("Head"))
    for y, x, comp, r in ((-1.615, 0.060, 0.085, 0.019), (-1.53, 0.098, 0.055, 0.014), (-1.44, 0.122, 0.065, 0.016),
                          (-1.34, 0.150, 0.045, 0.012)):
        geo.cristal(dentes, (s * x, y, 0.885), (s * x * 1.03, y + 0.008, 0.885 - comp), r, lados=4, meio=0.3,
                    ref=(1, 0, 0))
    # Presas laranja no queixo, para baixo e para trás.
    presa = peca(f"PresaQueixo.{lado}", "esporao", rigido("Head"))
    geo.cristal(presa, (s * 0.07, -1.52, 0.84), (s * 0.085, -1.47, 0.70), 0.024, lados=4, meio=0.3, ref=(1, 0, 0))
    geo.cristal(presa, (s * 0.12, -1.38, 0.82), (s * 0.14, -1.32, 0.73), 0.018, lados=4, meio=0.3, ref=(1, 0, 0))

# Chifre de chama na testa (sobe e vai para trás).
chifre = peca("Chifre", "esporao", rigido("Head"))
geo.cristal(chifre, (0, -1.30, 1.18), (0, -1.14, 1.40), 0.042, lados=4, meio=0.28, ref=(1, 0, 0), giro=0.5)


def papel_chama(u, dentro):
    return ("chama", u, dentro)


# Colar de chamas em volta da nuca: de frente um sol (4 por lado), de lado varrido para trás.
CENTRO_COLAR = V((0, -1.00, 1.00))
for lado, s in (("L", 1.0), ("R", -1.0)):
    col = peca(f"Colar.{lado}", "chama", rigido("Head"))
    for i, (ang, comp, raio0, tras) in enumerate(((24, 0.42, 0.17, 0.85), (52, 0.38, 0.20, 0.80), (80, 0.32, 0.22, 0.72),
                                                  (108, 0.25, 0.21, 0.62), (134, 0.18, 0.18, 0.55))):
        a = math.radians(ang)
        radial = V((s * math.sin(a), 0, math.cos(a)))
        d = (radial + V((0, tras, 0))).normalized()
        base = CENTRO_COLAR + radial * raio0 + V((0, 0.05, 0))
        tang = V((s * math.cos(a), 0, -math.sin(a)))
        hexa.lamina(col, base, d, tang, comp, comp * 0.62, 0.035 + 0.03 * comp, papel=papel_chama, espelhar=(i % 2 == 1),
                    curva=0.12)
    # Barbatanas de chama na mandíbula, para trás e para baixo.
    barb = peca(f"Barbatana.{lado}", "chama", rigido("Head"))
    for base, d, comp in ((V((s * 0.20, -1.06, 0.84)), V((s * 0.35, 0.8, -0.45)), 0.26),
                          (V((s * 0.16, -1.16, 0.82)), V((s * 0.25, 0.75, -0.65)), 0.20)):
        hexa.lamina(barb, base, d, V((0, 0, 1)), comp, comp * 0.55, 0.03, contorno=hexa.CHAMA_SIMPLES,
                    papel=papel_chama, curva=-0.1)

# =====================================================================================================================
# 4. Crista dorsal: chamas no plano do corpo com espinhos de carvão dentro (crescem até o meio do dorso)
# =====================================================================================================================
CRISTA = [  # (y da base, comprimento, inclinação para trás em graus)
    (-0.84, 0.42, 42), (-0.66, 0.50, 36), (-0.45, 0.56, 32), (-0.26, 0.62, 30), (-0.06, 0.66, 30),
    (0.14, 0.60, 32), (0.33, 0.50, 36), (0.50, 0.40, 40), (0.65, 0.30, 44), (0.79, 0.22, 48),
]


def topo_corpo(y):
    zc, _hw, ht, _hb = PERFIL.em(y)
    return zc + ht


for i, (y, comp, incl) in enumerate(CRISTA):
    base = V((0.012 * (1 if i % 2 else -1), y, topo_corpo(y) - 0.05))
    a = math.radians(incl)
    d = V((0.04 * (1 if i % 2 else -1), math.sin(a), math.cos(a)))
    w = congelar(pesos_coluna, base)
    ch = peca(f"Crista{i}", "chama", w)
    hexa.lamina(ch, base + V((0, -0.04, 0)), d, V((0, math.cos(a), -math.sin(a))), comp, comp * 0.62,
                0.028 + 0.03 * comp, papel=papel_chama, espelhar=(i % 2 == 0), curva=0.10)
    esp = peca(f"EspinhoCrista{i}", "espinho", w)
    geo.cristal(esp, base - V((0, 0, 0.03)), base + d * (comp * 0.86) + V((0, 0.04, 0)), 0.042 + 0.025 * comp, lados=4,
                meio=0.18, ref=(1, 0, 0), achatar=1.4, giro=0.5)

# Espinhos laranja no alto da cauda, diminuindo até a ponta.
for i, y in enumerate((0.98, 1.15, 1.32, 1.50, 1.68, 1.86, 2.03, 2.20)):
    zc, _hw, ht, _hb = PERFIL_CAUDA.em(y)
    comp = 0.15 - 0.012 * i
    base = V((0, y, zc + ht - 0.02))
    esp = peca(f"EspinhoCauda{i}", "esporao", congelar(pesos_coluna, base))
    geo.cristal(esp, base, base + V((0, comp * 0.75, comp * 0.66)), 0.035 - 0.0025 * i, lados=4, meio=0.3,
                ref=(1, 0, 0), achatar=0.5, giro=0.5)

# Tridente de chama no fim da cauda (duas lâminas cruzadas: lado e costas).
zc, _hw, _ht, _hb = PERFIL_CAUDA.em(2.50)
base_t = V((0, 2.44, zc + 0.01))
d_t = V((0, math.cos(math.radians(28)), math.sin(math.radians(28))))
tri = peca("Tridente", "chama", rigido("Tail5"))
hexa.lamina(tri, base_t, d_t, V((0, -d_t.z, d_t.y)), 0.46, 0.40, 0.05, contorno=hexa.TRIDENTE, papel=papel_chama)
hexa.lamina(tri, base_t + V((0, 0.02, 0.01)), d_t, V((1, 0, 0)), 0.36, 0.34, 0.04, contorno=hexa.TRIDENTE,
            papel=papel_chama)

# =====================================================================================================================
# 5. Patas: tubos de placas (n = 9) por segmento, sobrepostos nas juntas; patas com 4 dedos e garras
# =====================================================================================================================
def dedos(p_dedo, p_garra, base, direcoes, comp, raio, baixo=V((0, 0, -1))):
    for k, (d, esc) in enumerate(direcoes):
        d = d.normalized()
        p1 = base + d * (comp * 0.55 * esc)
        p2 = p1 + (d * 0.85 + baixo * 0.15).normalized() * (comp * 0.45 * esc)
        geo.prisma(p_dedo, base - d * 0.01, p1 + d * 0.012, [(0.2, raio), (0.8, raio * 0.95)], lados=5, ref=(0, 0, 1),
                   anti=False)
        geo.prisma(p_dedo, p1 - d * 0.01, p2, [(0.25, raio * 0.92), (0.8, raio * 0.8)], lados=5, ref=(0, 0, 1),
                   anti=False)
        ponta = p2 + (d * 0.55 + baixo * 0.45).normalized() * (raio * 2.6 * esc)
        geo.cristal(p_garra, p2 - d * 0.012 + V((0, 0, 0.008)), ponta, raio * 0.85, lados=4, meio=0.28, ref=(0, 0, 1),
                    giro=0.5)


def tubo_pata(nome, pontos, raios, pesos, s, semente, polos=(0.6, 0.6), ref=(0, 0, 1)):
    p = peca(nome, "placa", pesos)
    an, nr, mt = hexa.aneis_linha(pontos, raios, 9, lambda sv: max(0.035, min(0.09, 0.95 * sv)), ref=ref,
                                  semente=semente)
    pts = [V(q) for q in pontos]
    ini = pts[0] + (pts[0] - pts[1]).normalized() * (raios[0] * polos[0])
    fim = pts[-1] + (pts[-1] - pts[-2]).normalized() * (raios[-1] * polos[1])
    hexa.malha_hex(p, an, nr, mt, papel_placa_pata(s, semente), papel_fresta_pata(s), polo_ini=ini, polo_fim=fim,
                   inset=0.12)
    return p


for lado, s in (("L", 1.0), ("R", -1.0)):
    ua, fa, ha = f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}"
    th, sh, ft, to = f"Thigh.{lado}", f"Shin.{lado}", f"Foot.{lado}", f"Toe.{lado}"
    # --- Pata da frente: ombro grande, antebraço grosso, mão larga com 4 dedos.
    tubo_pata(f"Ombro.{lado}", [(s * 0.15, -0.45, 0.78), (s * 0.27, -0.44, 0.60), (s * 0.36, -0.37, 0.49),
                                (s * 0.41, -0.32, 0.43)], [0.10, 0.175, 0.15, 0.115],
              pesos_ombro(lado, "Chest", 0.62, 0.76), s, 10 + s, polos=(0.4, 0.5), ref=(s, 0, 0.3))
    tubo_pata(f"Antebraco.{lado}", [(s * 0.415, -0.30, 0.46), (s * 0.415, -0.39, 0.29), (s * 0.405, -0.47, 0.15)],
              [0.12, 0.105, 0.082], rigido(fa), s, 12 + s, polos=(0.5, 0.4), ref=(s, 0, 0))
    mao = peca(f"Mao.{lado}", "liso", rigido(ha))
    geo.prisma(mao, V((s * 0.405, -0.44, 0.15)), V((s * 0.42, -0.64, 0.035)), [(0.15, 0.065), (0.55, 0.062), (0.9, 0.05)],
               lados=6, ref=(0, 0, 1), achatar=1.6, anti=False)
    dedos_m = peca(f"DedosMao.{lado}", "liso", rigido(ha))
    garras_m = peca(f"GarrasMao.{lado}", "garra", rigido(ha))
    base_d = V((s * 0.42, -0.62, 0.045))
    dirs = [(V((s * math.sin(math.radians(g)), -math.cos(math.radians(g)), -0.05)), e)
            for g, e in ((-28, 0.9), (-6, 1.05), (18, 1.0), (42, 0.85))]
    dedos(dedos_m, garras_m, base_d, dirs, 0.21, 0.030)
    # Esporão de trás (dedo do pulso) e esporões laranja no cotovelo.
    geo.cristal(garras_m, V((s * 0.46, -0.47, 0.08)), V((s * 0.53, -0.40, 0.03)), 0.022, lados=4, meio=0.3,
                ref=(0, 0, 1))
    esp_c = peca(f"EsporaoCotovelo.{lado}", "esporao", rigido(fa))
    geo.cristal(esp_c, V((s * 0.47, -0.30, 0.42)), V((s * 0.60, -0.18, 0.53)), 0.035, lados=4, meio=0.3, ref=(0, 0, 1),
                achatar=0.6)
    geo.cristal(esp_c, V((s * 0.48, -0.36, 0.31)), V((s * 0.62, -0.27, 0.36)), 0.028, lados=4, meio=0.3, ref=(0, 0, 1),
                achatar=0.6)

    # --- Pata de trás: coxa grande, canela, metatarso e pé com 4 dedos.
    tubo_pata(f"Coxa.{lado}", [(s * 0.14, 0.57, 0.78), (s * 0.26, 0.55, 0.60), (s * 0.34, 0.45, 0.50),
                               (s * 0.39, 0.37, 0.43)], [0.12, 0.20, 0.17, 0.125],
              pesos_ombro(lado, "Hips", 0.62, 0.76), s, 20 + s, polos=(0.4, 0.5), ref=(s, 0, 0.3))
    tubo_pata(f"Canela.{lado}", [(s * 0.39, 0.35, 0.44), (s * 0.395, 0.52, 0.32), (s * 0.395, 0.68, 0.22)],
              [0.12, 0.095, 0.075], rigido(sh), s, 22 + s, polos=(0.5, 0.5), ref=(s, 0, 0))
    meta_p = peca(f"Metatarso.{lado}", "liso", rigido(ft))
    geo.prisma(meta_p, V((s * 0.395, 0.71, 0.25)), V((s * 0.40, 0.59, 0.05)), [(0.15, 0.072), (0.85, 0.068)], lados=6,
               ref=(s, 0, 0), anti=False)
    pe = peca(f"Pe.{lado}", "liso", rigido(to))
    geo.prisma(pe, V((s * 0.40, 0.63, 0.05)), V((s * 0.41, 0.48, 0.032)), [(0.15, 0.065), (0.6, 0.062), (0.9, 0.05)],
               lados=6, ref=(0, 0, 1), achatar=1.6, anti=False)
    dedos_p = peca(f"DedosPe.{lado}", "liso", rigido(to))
    garras_p = peca(f"GarrasPe.{lado}", "garra", rigido(to))
    dirs = [(V((s * math.sin(math.radians(g)), -math.cos(math.radians(g)), -0.05)), e)
            for g, e in ((-25, 0.9), (-4, 1.05), (19, 1.0), (42, 0.85))]
    dedos(dedos_p, garras_p, V((s * 0.41, 0.50, 0.038)), dirs, 0.20, 0.029)
    geo.cristal(garras_p, V((s * 0.43, 0.66, 0.05)), V((s * 0.47, 0.75, 0.015)), 0.02, lados=4, meio=0.3, ref=(0, 0, 1))
    esp_t = peca(f"EsporaoCanela.{lado}", "esporao", rigido(sh))
    geo.cristal(esp_t, V((s * 0.45, 0.58, 0.30)), V((s * 0.60, 0.68, 0.40)), 0.03, lados=4, meio=0.3, ref=(0, 0, 1),
                achatar=0.6)
    esp_k = peca(f"EsporaoCoxa.{lado}", "esporao", rigido(th))
    geo.cristal(esp_k, V((s * 0.43, 0.42, 0.50)), V((s * 0.56, 0.50, 0.60)), 0.03, lados=4, meio=0.3, ref=(0, 0, 1),
                achatar=0.6)

# =====================================================================================================================
# 6. Raios da Tempestade: zigue-zagues azul-claros projetados nos flancos e no fim da cauda
# =====================================================================================================================
RAIOS = [
    (bvh_tronco, [(-0.70, 0.99), (-0.58, 0.92), (-0.50, 1.00), (-0.36, 0.95), (-0.27, 1.02), (-0.12, 0.96),
                  (-0.02, 1.02), (0.10, 0.97)]),
    (bvh_tronco, [(0.40, 0.84), (0.50, 0.76), (0.58, 0.82), (0.70, 0.72), (0.78, 0.77), (0.90, 0.66)]),
    (bvh_cauda, [(0.98, 0.66), (1.08, 0.60), (1.16, 0.645), (1.28, 0.575), (1.38, 0.605)]),
    (bvh_cauda, [(2.00, 0.525), (2.08, 0.495), (2.14, 0.535), (2.24, 0.505), (2.30, 0.54)]),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    rp = peca(f"Raios.{lado}", "raio", pesos_coluna)
    for j, (bvh, linha) in enumerate(RAIOS):
        desl = 0.0 if s > 0 else 0.04 * (1 if j % 2 else -1)
        pts = geo.projetar(bvh, geo.densificar([(y + desl, z) for y, z in linha], 0.045), "+X" if s > 0 else "-X", None)
        geo.veio(rp, pts, largura=0.020, espessura=0.012, saliencia=0.014, papel="raio")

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
me = bpy.data.meshes.new("Cindravil")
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
NOMES = sorted({x[0] if isinstance(x, tuple) else x for x in papeis})
papel_at.data.foreach_set("value", [NOMES.index(x[0] if isinstance(x, tuple) else x) for x in papeis])

mat = bpy.data.materials.get("Cindravil") or bpy.data.materials.new("Cindravil")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

corpo = bpy.data.objects.new("Cindravil", me)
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
