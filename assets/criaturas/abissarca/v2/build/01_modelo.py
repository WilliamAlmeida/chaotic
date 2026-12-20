"""Abissarca v2, passo 1: modela a tartaruga-guardiã do abismo por código em volta do esqueleto ATUAL e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto de 26 ossos + 18 clipes do abissarca.glb do jogo, sem a malha antiga).
Reexecutável: apaga e refaz a malha "Abissarca" da coleção LOW. Nenhum osso criado nem renomeado; repouso igual.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala tirada dos pés (centro da pata
da frente em y -0,62 e da de trás em y 0,44 no esqueleto; 380 px no desenho) -> ~0,0028 m/px. Daí: topo do casco
~1,72, pontas dos espinhos ~1,95, borda do casco ~0,95, beirada da frente ~1,27 sobre o pescoço, plastrão ~0,40,
cabeça de 0,75 a 1,32 (bem acima do osso Head, em z 0,86), pernas com ~0,26 de raio.

Peças (sólidos fechados, sombreamento chapado):
  casco em domo oco (superelipsoide que abre em aba na borda; a borda sobe na frente como um arco sobre o pescoço),
  coberto por escudos de Voronoi (vertebrais, costais em duas fileiras) com as juntas turquesa acesas entre eles e
  uma saia de escudos marginais pontudos; espinhos de cristal azul nos vertebrais e em parte dos costais; corais
  vermelhos e verde, cracas, uma corrente enferrujada atravessando o casco e espinhos verdes pendurados sob a aba;
  tronco com a ponte turquesa nos lados e o plastrão creme em placas; pescoço grosso com dobras; cabeça grande de
  tartaruga-aligátor (bico em gancho, sobrancelhas pesadas, olhos turquesa acesos, crista de cristais, boca larga e
  duas presas compridas penduradas); pernas grossas de elefante com pintas, esporão creme e unhas creme; cauda grossa
  com crista de cristais e uma âncora na ponta.
Cor: só cor de vértice (sem textura), por canto; brilho pelo alfa (alfa = 1 - brilho, toon.gdshader).
Pesos: casco e tudo o que está preso nele rígidos no Spine; tronco Hips/Spine/Chest em degradê; pescoço
Chest/Neck/Head; cabeça no Head; cada segmento de perna rígido no seu osso; cauda em degradê na cadeia Tail1..Tail5;
âncora no Tail5.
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
R = math.radians

# --- Paleta (sRGB) --------------------------------------------------------------------------------------------------
RAMPA_ESCUDO = [(0.00, (0.04, 0.08, 0.18)), (0.35, (0.08, 0.15, 0.32)), (0.65, (0.13, 0.24, 0.46)),
                (1.00, (0.24, 0.40, 0.64))]
RAMPA_CRISTAL = [(0.00, (0.12, 0.28, 0.60)), (0.50, (0.24, 0.48, 0.82)), (1.00, (0.52, 0.78, 0.96))]
SULCO = (0.03, 0.06, 0.13)
JUNTA = (0.10, 0.78, 0.82)
CASCO_ESCURO = (0.05, 0.09, 0.18)
OCO = (0.07, 0.11, 0.20)
ALGA = (0.46, 0.43, 0.27)
PELE = (0.22, 0.35, 0.53)
PELE_ESCURA = (0.10, 0.17, 0.31)
PELE_CLARA = (0.40, 0.50, 0.55)
ROSTO = (0.44, 0.53, 0.53)
PLASTRAO = (0.66, 0.58, 0.36)
PLASTRAO_SULCO = (0.34, 0.27, 0.15)
PONTE = (0.05, 0.30, 0.34)
PONTE_CLARA = (0.09, 0.42, 0.45)
UNHA = (0.76, 0.73, 0.62)
UNHA_ESCURA = (0.55, 0.52, 0.43)
BICO = (0.47, 0.51, 0.51)
BICO_ESCURO = (0.28, 0.32, 0.34)
OLHO = (0.25, 0.95, 0.88)
OLHO_CLARO = (0.70, 1.00, 0.95)
ESCURO = (0.03, 0.05, 0.09)
CORAL = (0.76, 0.24, 0.24)
CORAL_CLARO = (0.88, 0.38, 0.34)
CORAL_VERDE = (0.13, 0.46, 0.38)
CORAL_VERDE_CLARO = (0.26, 0.62, 0.50)
CORRENTE = (0.26, 0.14, 0.08)
CORRENTE_CLARA = (0.44, 0.25, 0.12)
CRACA = (0.62, 0.60, 0.50)
CRACA_FURO = (0.16, 0.14, 0.11)
PRESA = (0.68, 0.70, 0.64)
PRESA_BASE = (0.48, 0.52, 0.50)
ANCORA = (0.30, 0.37, 0.45)
ANCORA_CLARA = (0.48, 0.56, 0.62)
PENDENTE = (0.16, 0.48, 0.40)
PENDENTE_CLARO = (0.32, 0.66, 0.54)


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def rampa(tabela, t):
    t = max(0.0, min(1.0, t))
    for (t0, c0), (t1, c1) in zip(tabela, tabela[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return tuple(a + (b - a) * k for a, b in zip(c0, c1))
    return tabela[-1][1]


def mist(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(x + (y - x) * k for x, y in zip(a, b))


def baixo(q, z0=1.0, faixa=0.9):
    """0 em cima, 1 perto do chão: escurece o que fica embaixo."""
    return max(0.0, min(1.0, (z0 - q.z) / faixa))


def alga(q):
    """Manchas de alga/limo perto da borda do casco."""
    v = math.sin(q.x * 7.1 + 1.3) * math.sin(q.y * 6.3 + q.z * 4.1) + 0.45 * math.sin(q.x * 13.0 + q.y * 11.0 + 2.0)
    return v > 0.62 and q.z < 1.22


def pele(n, q, fc, escala=4.3, z0=1.0):
    """Pele azul com pintas escuras (por face), mais clara em cima e escura embaixo."""
    cor = mist(PELE, PELE_CLARA, 0.45 * n.z + 0.15 - 0.25 * baixo(q, z0, 0.8))
    cor = mist(cor, PELE_ESCURA, 0.55 * baixo(q, z0 - 0.25, 0.6))
    if _hash(fc * escala) < 0.20:
        cor = mist(cor, PELE_ESCURA, 0.45)
    return cor


def cor_canto(papel, n, q, nivel, fc):
    """(rgb sRGB, brilho) de um canto: papel da face, normal da face, posição, nível na placa e centro da face."""
    nome = papel[0] if isinstance(papel, tuple) else papel
    if nome == "escudo":
        _, semente, tipo = papel
        t = 0.42 + 0.26 * n.z + 0.10 * nivel + (semente - 0.5) * 0.22 - 0.30 * baixo(q, 1.25, 0.5)
        if tipo == "m":
            t -= 0.06
        cor = rampa(RAMPA_ESCUDO, t)
        if tipo != "v" and alga(fc):
            cor = mist(cor, ALGA, 0.85)
        return cor, 0.0
    if nome == "sulco":
        return SULCO, 0.0
    if nome == "junta":
        return JUNTA, 0.85
    if nome == "casco_escuro":
        return CASCO_ESCURO, 0.0
    if nome == "oco":
        return OCO, 0.0
    if nome == "cristal":
        t = 0.45 + 0.35 * n.z + (_hash(fc * 7.7) - 0.5) * 0.5 + 0.15 * nivel
        return rampa(RAMPA_CRISTAL, t), 0.12
    if nome == "pele":
        return pele(n, q, fc), 0.0
    if nome == "perna":
        return pele(n, q, fc, 5.1, 0.75), 0.0
    if nome == "pescoco":
        if n.z < -0.25:
            return mist(PELE_CLARA, ROSTO, 0.4), 0.0
        return pele(n, q, fc, 4.0, 1.3), 0.0
    if nome == "cabeca":
        if q.z < 0.93 or n.z < -0.35 or (n.y < -0.55 and q.z < 1.08):
            return mist(ROSTO, PELE_CLARA, 0.5 - 0.5 * n.z), 0.0
        cor = mist(PELE, PELE_CLARA, 0.35 * (1 - n.z))
        if _hash(fc * 6.0) < 0.25 and n.z > 0.2:
            cor = mist(cor, PELE_ESCURA, 0.6)
        return cor, 0.0
    if nome == "sobrancelha":
        return mist(PELE_ESCURA, PELE, 0.3 + 0.3 * n.z), 0.0
    if nome == "cauda":
        if n.z < -0.3:
            return mist(PELE_CLARA, PELE, 0.4), 0.0
        return pele(n, q, fc, 5.0, 0.9), 0.0
    if nome == "plastrao":
        return mist(PLASTRAO, PLASTRAO_SULCO, 0.25 - 0.1 * nivel + 0.25 * baixo(q, 0.55, 0.2)), 0.0
    if nome == "plastrao_sulco":
        return PLASTRAO_SULCO, 0.0
    if nome == "ponte":
        return mist(PONTE, PONTE_CLARA, 0.5 + 0.5 * n.z - 0.6 * baixo(q, 0.8, 0.3)), 0.0
    if nome == "unha":
        return mist(UNHA, UNHA_ESCURA, 0.5 - 0.6 * n.z), 0.0
    if nome == "bico":
        return mist(BICO, BICO_ESCURO, (0.95 - q.z) / 0.12), 0.0
    if nome == "olho":
        return (OLHO_CLARO if nivel else OLHO), 1.0
    if nome == "escuro":
        return ESCURO, 0.0
    if nome == "coral":
        return mist(CORAL, CORAL_CLARO, 0.5 + 0.5 * n.z), 0.05
    if nome == "coral_verde":
        return mist(CORAL_VERDE, CORAL_VERDE_CLARO, 0.5 + 0.5 * n.z), 0.05
    if nome == "corrente":
        return mist(CORRENTE, CORRENTE_CLARA, 0.5 + 0.5 * n.z), 0.0
    if nome == "craca":
        return mist(CRACA, CRACA_FURO, 0.25 - 0.3 * n.z), 0.0
    if nome == "craca_furo":
        return CRACA_FURO, 0.0
    if nome == "presa":
        return mist(PRESA_BASE, PRESA, (0.86 - q.z) / 0.2), 0.0
    if nome == "ancora":
        return mist(ANCORA, ANCORA_CLARA, 0.5 + 0.5 * n.z), 0.0
    if nome == "pendente":
        return mist(PENDENTE, PENDENTE_CLARO, 0.5 + 0.5 * n.x * (1 if q.x > 0 else -1)), 0.1
    raise ValueError(papel)


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


def interp(tabela, x):
    """Interpolação suave numa tabela [(x, y)] ordenada."""
    if x <= tabela[0][0]:
        return tabela[0][1]
    for (x0, y0), (x1, y1) in zip(tabela, tabela[1:]):
        if x <= x1:
            k = (x - x0) / (x1 - x0)
            k = k * k * (3 - 2 * k)
            return y0 + (y1 - y0) * k
    return tabela[-1][1]


# --- Pesos ----------------------------------------------------------------------------------------------------------
CASCO_PESO = rigido("Spine")


def pesos_tronco(q):
    """Hips atrás, Spine no meio, Chest na frente."""
    w = mistura_pesos({"Hips": 1.0}, {"Spine": 1.0}, (0.38 - q.y) / 0.3)
    if q.y < -0.25:
        w = mistura_pesos(w, {"Chest": 1.0}, (-0.25 - q.y) / 0.3)
    return w


def pesos_pescoco(q):
    if q.y > -0.60:
        return mistura_pesos({"Spine": 1.0}, {"Chest": 1.0}, (-0.40 - q.y) / 0.15)
    if q.y > -0.86:
        return mistura_pesos({"Chest": 1.0}, {"Neck": 1.0}, (-0.62 - q.y) / 0.16)
    return mistura_pesos({"Neck": 1.0}, {"Head": 1.0}, (-0.86 - q.y) / 0.10)


CADEIA_CAUDA = ["Tail1", "Tail2", "Tail3", "Tail4", "Tail5"]


def pesos_cauda(q):
    """Projeta na cadeia da cauda; degradê entre ossos vizinhos perto de cada junta (e Hips antes do Tail1)."""
    melhor = None
    for i, o in enumerate(CADEIA_CAUDA):
        a, b = B[o]
        t = max(0.0, min(1.0, (q - a).dot(b - a) / (b - a).length_squared))
        d = (q - a.lerp(b, t)).length
        if melhor is None or d < melhor[0] - 1e-6:
            melhor = (d, i, t, (q - a).dot(b - a) / (b - a).length_squared)
    _d, i, t, t_bruto = melhor
    if i == 0 and t_bruto < 0.15:
        return mistura_pesos({"Hips": 1.0}, {"Tail1": 1.0}, (t_bruto + 0.35) / 0.5)
    o = CADEIA_CAUDA[i]
    if t < 0.25 and i > 0:
        return mistura_pesos({CADEIA_CAUDA[i - 1]: 1.0}, {o: 1.0}, 0.5 + t / 0.5)
    if t > 0.75 and i < len(CADEIA_CAUDA) - 1:
        return mistura_pesos({o: 1.0}, {CADEIA_CAUDA[i + 1]: 1.0}, (t - 0.75) / 0.5)
    return {o: 1.0}


def normal_numerica(S, centro_eixo):
    """Normal de S(u, v) por diferenças finitas, virada para fora de centro_eixo(q)."""
    def N(u, v):
        e = 1e-3
        a = S(u + e, v) - S(u - e, v)
        b = S(u, v + e) - S(u, v - e)
        n = a.cross(b)
        q = S(u, v)
        if n.length < 1e-9:
            n = q - centro_eixo(q)
        n.normalize()
        if n.dot(q - centro_eixo(q)) < 0:
            n = -n
        return n
    return N


# =====================================================================================================================
# 1. Casco: domo superelíptico com aba, escudos de Voronoi, marginais pontudos
# =====================================================================================================================
C_CASCO = V((0, 0.06, 0.78))
RX, RYF, RYT, RZ = 0.80, 1.00, 0.88, 0.94
E_CASCO = 0.7
TF = R(74)                       # onde o domo vira aba
HF, ZF = math.sin(TF) ** E_CASCO, math.cos(TF) ** E_CASCO
# Borda (|phi| em graus -> theta máximo em graus): sobe na frente num arco sobre o pescoço.
BORDA = [(0, 67), (25, 68), (45, 72), (65, 83), (85, 94), (120, 95), (180, 95)]
LARG_MARGINAL = [(0, 11), (60, 13), (100, 15), (180, 16)]


def perfil(th):
    if th <= TF:
        return math.sin(th) ** E_CASCO, math.cos(th) ** E_CASCO
    d = th - TF
    return HF + 0.45 * d, ZF - 0.55 * d


def S_casco(phi, th):
    h, z = perfil(th)
    sy = -math.cos(phi)
    ry = RYF if sy < 0 else RYT
    return C_CASCO + V((RX * h * math.sin(phi), ry * h * sy, RZ * z))


def _abs_graus(phi):
    return abs(math.degrees(math.atan2(math.sin(phi), math.cos(phi))))


def tmax(phi):
    return R(interp(BORDA, _abs_graus(phi)))


def t_dentro(phi):
    """Theta da linha entre os escudos de cima e os marginais."""
    return tmax(phi) - R(interp(LARG_MARGINAL, _abs_graus(phi)))


_C_BAIXO = V((0, 0.06, 0.35))


def N_casco(phi, th):
    th = max(th, 0.02)
    e = 1e-3
    a = S_casco(phi + e, th) - S_casco(phi - e, th)
    b = S_casco(phi, th + e) - S_casco(phi, th - e)
    n = a.cross(b).normalized()
    if n.dot(S_casco(phi, th) - _C_BAIXO) < 0:
        n = -n
    return n


def polar(a, b):
    """(a, b) em graus no plano 'azimutal' do casco -> (phi, theta) em radianos."""
    return math.atan2(a, -b), R(math.hypot(a, b))


def plano(phi, th):
    return (math.degrees(th) * math.sin(phi), -math.degrees(th) * math.cos(phi))


def S2(a, b):
    return S_casco(*polar(a, b))


def N2(a, b):
    return N_casco(*polar(a, b))


def ponto_casco(a, b, sobe=0.0):
    return S2(a, b) + N2(a, b) * sobe, N2(a, b)


# Casca oca (de fora turquesa acesa onde ficam as juntas; escura sob os marginais e na aba; oco por dentro).
ESP_CASCA = 0.06
N_PHI, N_TH = 32, 8


def aneis_theta(phi):
    tm = tmax(phi)
    if tm > TF + R(3):
        return [TF * j / 6 for j in range(1, 7)] + [TF + (tm - TF) * k / 2 for k in (1, 2)]
    return [tm * j / N_TH for j in range(1, N_TH + 1)]


casca = peca("Casca", "junta", CASCO_PESO)


def grade_casca(fora):
    polo = casca.vert(S_casco(0, 0) - (V() if fora else V((0, 0, ESP_CASCA))))
    g = []
    for i in range(N_PHI):
        phi = -math.pi + 2 * math.pi * i / N_PHI
        linha = []
        for th in aneis_theta(phi):
            q = S_casco(phi, th)
            if not fora:
                q = q - N_casco(phi, th) * ESP_CASCA
            linha.append(casca.vert(q))
        g.append(linha)
    return polo, g


pf, gf = grade_casca(True)
pd, gd = grade_casca(False)
for i in range(N_PHI):
    i2 = (i + 1) % N_PHI
    phi_c = -math.pi + 2 * math.pi * (i + 0.5) / N_PHI
    ths = aneis_theta(phi_c)
    casca.face([pf, gf[i][0], gf[i2][0]], "junta")
    casca.face([pd, gd[i2][0], gd[i][0]], "oco")
    for j in range(N_TH - 1):
        th_c = (ths[j] + ths[j + 1]) / 2
        papel = "junta" if th_c < t_dentro(phi_c) + R(1.5) else "casco_escuro"
        casca.face([gf[i][j], gf[i][j + 1], gf[i2][j + 1], gf[i2][j]], papel)
        casca.face([gd[i][j], gd[i2][j], gd[i2][j + 1], gd[i][j + 1]], "oco")
    casca.face([gf[i][-1], gd[i][-1], gd[i2][-1], gf[i2][-1]], "casco_escuro")

# Escudos de cima: Voronoi de sementes no plano azimutal (graus), cortados na linha dos marginais.
GAP = 3.2
VERTEBRAIS = [(0, -28), (0, -4), (0, 20), (0, 44), (0, 66)]
COSTAIS_DENTRO = [(30, -10), (30, 14), (30, 38)]
COSTAIS_FORA = []
for phi_g in (52, 78, 104, 130, 156):
    th_g = math.degrees(t_dentro(R(phi_g))) - 9
    COSTAIS_FORA.append(plano(R(phi_g), R(th_g)))
SEMENTES = list(VERTEBRAIS)
for (a, b) in COSTAIS_DENTRO + COSTAIS_FORA:
    SEMENTES += [(a, b), (-a, b)]
TIPOS = ["v"] * len(VERTEBRAIS) + ["c"] * (len(SEMENTES) - len(VERTEBRAIS))

escudos = peca("Escudos", "escudo", CASCO_PESO)
CENTROS = []
for k, cel in enumerate(geo.voronoi(SEMENTES, GAP)):
    for k_c in range(24):  # corta as células abertas num círculo de 100 graus antes de subdividir (evita dobras)
        ang = 2 * math.pi * k_c / 24
        cel = geo.recortar(cel, (math.cos(ang), math.sin(ang)), 100.0)
    cel = geo.subdividir(cel, 12.0)
    cortada = []
    for (a, b) in cel:
        phi, th = polar(a, b)
        lim = math.degrees(t_dentro(phi)) - GAP / 2
        r = math.hypot(a, b)
        if r > lim:
            a, b = a * lim / r, b * lim / r
        cortada.append((a, b))
    cel = geo.limpar(cortada, 0.8)
    if len(cel) < 3 or abs(geo.area2(cel)) < 40:
        CENTROS.append(None)
        continue
    c = geo.centroide(cel)
    CENTROS.append(c)
    geo.placa(escudos, S2, N2, cel, c, alto=0.055, fundo=0.035, inset=0.13, meio=0.45, bojo=1.45,
              papel_topo=("escudo", _hash(V((c[0], c[1], 0.3)) * 0.37), TIPOS[k]), papel_lado="sulco")

# Marginais: anel de placas da linha dos marginais até a borda, cada uma com ponta para fora (borda serrilhada).
N_MARG = 26
GAP_PHI = R(2.6)
for k in range(N_MARG):
    f0 = -math.pi + 2 * math.pi * k / N_MARG + math.pi / N_MARG
    f1 = f0 + 2 * math.pi / N_MARG
    fc = (f0 + f1) / 2
    a0, a1 = f0 + GAP_PHI / 2, f1 - GAP_PHI / 2
    ponta = R(interp([(0, 2), (60, 3.5), (120, 6), (180, 9)], _abs_graus(fc)))
    cont_pf = [(a0, t_dentro(a0) + R(GAP / 2)), (fc, t_dentro(fc) + R(GAP / 2)), (a1, t_dentro(a1) + R(GAP / 2)),
               (a1, tmax(a1) - R(0.5)), (fc, tmax(fc) + ponta), (a0, tmax(a0) - R(0.5))]
    cont = [plano(ph, th) for ph, th in cont_pf]
    cont = geo.subdividir(cont, 10.0)
    th_c = (t_dentro(fc) + tmax(fc)) / 2
    c = plano(fc, th_c)
    geo.placa(escudos, S2, N2, cont, c, alto=0.05, fundo=0.035, inset=0.14, meio=0.45, bojo=1.35,
              papel_topo=("escudo", _hash(V((c[0], c[1], 0.7)) * 0.41), "m"), papel_lado="sulco")

# Espinhos de cristal (lâminas facetadas, deitadas para trás).
cristais = peca("Cristais", "cristal", CASCO_PESO)


def espinho_casco(a, b, comp, raio, tras=0.35, fora=0.0):
    base, nn = ponto_casco(a, b, 0.04)
    lado = V((1 if a >= 0 else -1, 0, 0))
    d = (nn + V((0, tras, 0)) + lado * fora).normalized()
    geo.cone(cristais, base - d * 0.03, base + d * comp, raio, lados=5, ref=(0, 1, 0), achatar=0.62)


for (a, b), comp, raio in zip(VERTEBRAIS, (0.30, 0.38, 0.32, 0.22, 0.14), (0.10, 0.12, 0.11, 0.085, 0.07)):
    espinho_casco(a, b, comp, raio, tras=0.3)
for s in (1, -1):
    espinho_casco(s * 30, -10, 0.19, 0.07, 0.25, 0.2)
    espinho_casco(s * 30, 38, 0.17, 0.065, 0.35, 0.2)
    for phi_g, comp in ((52, 0.15), (104, 0.16), (156, 0.12)):
        a, b = plano(R(phi_g), t_dentro(R(phi_g)) - R(9))
        espinho_casco(s * a, b, comp, 0.06, 0.25, 0.3)

# Corais (vermelhos dos dois lados, verde no lado direito), presos no casco.
corais = peca("Corais", "coral", CASCO_PESO)
corais_verdes = peca("CoraisVerdes", "coral_verde", CASCO_PESO)
GALHOS = [[(0, 0), (0, 0.12), (-0.08, 0.22), (-0.09, 0.32)], [(0, 0.12), (0.07, 0.20), (0.08, 0.30)],
          [(-0.08, 0.22), (-0.15, 0.27)], [(0.07, 0.20), (0.13, 0.24)], [(0, 0.05), (-0.06, 0.10)]]


def coral(p, a, b, escala, giro):
    base, nn = ponto_casco(a, b, 0.03)
    cima = (nn * 0.35 + V((0, 0, 0.65))).normalized()
    lado = V((math.cos(giro), math.sin(giro), 0))
    lado = (lado - cima * lado.dot(cima)).normalized()
    for galho in GALHOS:
        for i in range(len(galho) - 1):
            u0, v0 = galho[i]
            u1, v1 = galho[i + 1]
            q0 = base + (lado * u0 + cima * v0) * escala
            q1 = base + (lado * u1 + cima * v1) * escala
            r0 = (0.034 - 0.045 * v0) * escala
            r1 = (0.034 - 0.045 * v1) * escala
            S, _n = geo.tubo(q0, q1, lado, lambda t, r0=r0, r1=r1: (r0 + (r1 - r0) * t,) * 2)
            d = (q1 - q0).normalized()
            geo.tubo_solido(p, S, 5, [0.0, 1.0], q0 - d * r0 * 0.8, q1 + d * r1 * 0.9)


coral(corais, 32, -18, 1.25, R(20))
coral(corais, -40, -2, 1.15, R(-30))
coral(corais_verdes, -26, 30, 1.05, R(60))

# Cracas em grupinhos (cone baixo com cratera escura).
cracas = peca("Cracas", "craca", CASCO_PESO)


def craca(a, b, r):
    base, nn = ponto_casco(a, b, 0.045)
    t1 = nn.orthogonal().normalized()
    t2 = nn.cross(t1)
    n = 6
    anel_b = [cracas.vert(base - nn * 0.03 + (t1 * math.cos(2 * math.pi * k / n) + t2 * math.sin(2 * math.pi * k / n)) * r)
              for k in range(n)]
    anel_t = [cracas.vert(base + nn * r * 0.9 + (t1 * math.cos(2 * math.pi * k / n) + t2 * math.sin(2 * math.pi * k / n))
                          * r * 0.62) for k in range(n)]
    anel_i = [cracas.vert(base + nn * r * 0.75 + (t1 * math.cos(2 * math.pi * k / n) + t2 * math.sin(2 * math.pi * k / n))
                          * r * 0.36) for k in range(n)]
    fundo_c = cracas.vert(base - nn * 0.03)
    furo = cracas.vert(base + nn * r * 0.3)
    for k in range(n):
        k2 = (k + 1) % n
        cracas.face([anel_b[k], anel_b[k2], anel_t[k2], anel_t[k]], "craca")
        cracas.face([anel_t[k], anel_t[k2], anel_i[k2], anel_i[k]], "craca")
        cracas.face([anel_i[k], anel_i[k2], furo], "craca_furo")
        cracas.face([anel_b[k2], anel_b[k], fundo_c], "craca")


for a, b, r in ((46, -40, 0.045), (50, -33, 0.032), (40, -46, 0.028),                 # lado esquerdo, frente
                (36, 6, 0.055), (42, 12, 0.035), (31, 0, 0.03),                       # lado esquerdo, meio
                (62, 12, 0.04), (66, 20, 0.03), (58, 22, 0.034), (70, 30, 0.028),     # lado esquerdo, baixo
                (60, 48, 0.04),                                                        # lado esquerdo, trás
                (-44, -36, 0.045), (-50, -30, 0.03),                                   # lado direito, frente
                (-62, 40, 0.042), (-58, 47, 0.03), (-30, 56, 0.035), (-36, 62, 0.026)):
    craca(a, b, r)

# Espinhos verdes pendurados sob a aba.
pendentes = peca("Pendentes", "pendente", CASCO_PESO)
for s in (1, -1):
    for phi_g, comp in ((58, 0.26), (72, 0.30), (126, 0.28)):
        phi = R(s * phi_g)
        th = tmax(phi) - R(5)
        q = S_casco(phi, th) - N_casco(phi, th) * (ESP_CASCA + 0.005)
        fora = V((math.sin(phi), -math.cos(phi), 0))
        d = (V((0, 0, -1)) + fora * 0.12).normalized()
        geo.cone(pendentes, q + V((0, 0, 0.03)), q + d * comp, 0.045, lados=5, ref=fora, achatar=0.7)

# Corrente enferrujada: atravessa o casco por cima, baixa na frente dos lados e alta atrás.
INCL_A, INCL_B = 1.433, 0.467        # plano z = A + B * y
corrente = peca("Corrente", "corrente", CASCO_PESO)
caminho = []
for k in range(0, 361):
    phi = R(k)
    f = lambda th, phi=phi: S_casco(phi, th).z - INCL_B * S_casco(phi, th).y - INCL_A  # noqa: E731
    tm = tmax(phi) - R(3)
    if f(tm) > -0.01 or f(0.0) < 0:
        caminho.append(None)
        continue
    lo, hi = 0.0, tm
    for _ in range(40):
        md = (lo + hi) / 2
        if f(md) > 0:
            lo = md
        else:
            hi = md
    th = (lo + hi) / 2
    caminho.append((S_casco(phi, th) + N_casco(phi, th) * 0.10, N_casco(phi, th)))
# Trecho contínuo mais longo (o arco que passa por trás).
trechos, atual = [], []
for item in caminho + caminho:
    if item is None:
        if atual:
            trechos.append(atual)
        atual = []
    else:
        atual.append(item)
trecho = max(trechos, key=len)
trecho = trecho[2:-2]
PASSO_ELO = 0.088
dist = 0.0
proximo = 0.0
n_elos = 0
for i in range(1, len(trecho)):
    a, na = trecho[i - 1]
    b, nb = trecho[i]
    seg = (b - a).length
    while proximo <= dist + seg:
        t = (proximo - dist) / seg
        c = a.lerp(b, t)
        nn = na.lerp(nb, t).normalized()
        tang = (b - a).normalized()
        plano_elo = nn if n_elos % 2 else tang.cross(nn)
        geo.elo(corrente, c, tang, plano_elo, 0.12, 0.072, 0.017, n=8, lados=3)
        n_elos += 1
        proximo += PASSO_ELO
    dist += seg

# =====================================================================================================================
# 2. Tronco: ponte turquesa nos lados e plastrão creme em placas
# =====================================================================================================================
C_TRONCO = V((0, 0.02, 0.72))
TRX, TRYF, TRYT, TRZ = 0.64, 0.88, 0.85, 0.34
S_tr, N_tr = geo.elipsoide(C_TRONCO, TRX, TRYF, TRYT, TRZ)
tronco = peca("Tronco", "ponte", pesos_tronco)
TH_TR = [R(t) for t in (18, 38, 58, 78, 98, 118, 138, 158)]
geo.loft(tronco, [[S_tr(2 * math.pi * k / 20, th) for k in range(20)] for th in TH_TR], [0.0] * len(TH_TR),
         polo_ini=S_tr(0, 0), polo_fim=S_tr(0, math.pi))


def S_pl(x, s):
    """Fundo do tronco: x em metros, s = ângulo em volta do eixo X (0 embaixo, < 0 para a frente)."""
    k = math.sqrt(max(0.0, 1 - (x / TRX) ** 2))
    ry = TRYF if s < 0 else TRYT
    return C_TRONCO + V((x, ry * math.sin(s) * k, -TRZ * math.cos(s) * k))


N_pl = normal_numerica(S_pl, lambda q: C_TRONCO)
plastrao = peca("Plastrao", "plastrao", pesos_tronco)
for (s0, s1) in ((-84, -62), (-60, -38), (-36, -13), (-11, 13), (15, 38), (40, 62)):
    for (x0, x1) in ((-0.44, -0.016), (0.016, 0.44)):
        if s0 < -55:
            x0, x1 = (x0 * 0.85, x1) if x0 < 0 else (x0, x1 * 0.85)
        cont = geo.contorno_chanfrado(x0, x1, R(s0), R(s1), chanfro=0.18)
        c = ((x0 + x1) / 2, R((s0 + s1) / 2))
        geo.placa(plastrao, S_pl, N_pl, cont, c, alto=0.04, fundo=0.04, inset=0.12, meio=None, bojo=1.25,
                  papel_topo="plastrao", papel_lado="plastrao_sulco")

# =====================================================================================================================
# 3. Pescoço grosso com dobras e cabeça grande de tartaruga-aligátor
# =====================================================================================================================
pescoco = peca("Pescoco", "pescoco", pesos_pescoco)
EST_PESC = [(-0.42, 0.95, 0.23, 0.25, 0.25), (-0.52, 0.96, 0.265, 0.27, 0.27), (-0.60, 0.97, 0.245, 0.255, 0.26),
            (-0.68, 0.98, 0.27, 0.275, 0.285), (-0.76, 0.99, 0.25, 0.245, 0.27), (-0.84, 0.99, 0.27, 0.22, 0.28),
            (-0.92, 1.00, 0.25, 0.22, 0.26)]
aneis = [geo.anel_super(V((0, y, z)), (0, -1, 0), (0, 0, 1), w, t, b_, 14, e=2.3) for (y, z, w, t, b_) in EST_PESC]
geo.loft(pescoco, aneis, [0.0] * len(aneis), polo_ini=V((0, -0.36, 0.95)), polo_fim=V((0, -0.97, 1.01)))

# Cabeça: (y, meia-largura, z de cima, z de baixo), seção quase quadrada.
EST_CAB = [(-0.86, 0.25, 1.18, 0.74), (-0.99, 0.30, 1.30, 0.76), (-1.13, 0.31, 1.32, 0.78), (-1.26, 0.28, 1.30, 0.80),
           (-1.38, 0.23, 1.26, 0.83), (-1.47, 0.17, 1.21, 0.855), (-1.54, 0.11, 1.15, 0.89)]
cabeca = peca("Cabeca", "cabeca", rigido("Head"))
aneis = [geo.anel_super(V((0, y, (zt + zb) / 2)), (0, -1, 0), (0, 0, 1), w, (zt - zb) / 2, (zt - zb) / 2, 16, e=2.6)
         for (y, w, zt, zb) in EST_CAB]
geo.loft(cabeca, aneis, [0.0] * len(aneis), polo_ini=V((0, -0.80, 0.99)), polo_fim=V((0, -1.575, 1.04)))
bvh_cab = cabeca.bvh()

# Bico em gancho, cinza.
bico = peca("Bico", "bico", rigido("Head"))
geo.cone(bico, V((0, -1.47, 1.03)), V((0, -1.61, 0.97)), 0.10, lados=6, ref=(1, 0, 0), achatar=0.8,
         curva=V((0, 0.0, -0.13)), aneis=3)
# Presas compridas penduradas do queixo.
presas = peca("Presas", "presa", rigido("Head"))
for s in (1, -1):
    geo.cone(presas, V((s * 0.12, -1.36, 0.86)), V((s * 0.125, -1.29, 0.60)), 0.036, lados=5, ref=(1, 0, 0),
             curva=V((0, -0.05, 0)), aneis=3)
# Olhos turquesa acesos em órbitas escuras; sobrancelhas pesadas (cara brava); boca larga; narinas.
olhos = peca("Olhos", "olho", rigido("Head"))
escuros = peca("Escuros", "escuro", rigido("Head"))
sobr = peca("Sobrancelhas", "sobrancelha", rigido("Head"))
for s in (1, -1):
    q, nn = geo.projetar(bvh_cab, [(s * 0.175, 1.085)], "-Y", None)[0]
    frente = (nn + V((0, -0.5, 0))).normalized()
    cima = V((s * 0.30, 0, 1)).normalized()
    geo.losango(escuros, q + frente * 0.004, frente, cima, 0.072, 0.046, 0.02, 0.03)
    geo.losango(olhos, q + frente * 0.012, frente, cima, 0.056, 0.032, 0.02, 0.02)
    linha = geo.projetar(bvh_cab, geo.densificar([(s * 0.055, 1.135), (s * 0.15, 1.18), (s * 0.25, 1.185)], 0.02),
                         "-Y", None)
    geo.veio(sobr, linha, largura=0.06, espessura=0.06, saliencia=0.02, papel="sobrancelha")
    q, nn = geo.projetar(bvh_cab, [(s * 0.035, 1.075)], "-Y", None)[0]
    geo.losango(escuros, q, nn, (0, 0, 1), 0.014, 0.01, 0.008, 0.01)
    # Boca pelo lado: do canto do bico até a bochecha, um pouco caída.
    boca = geo.projetar(bvh_cab, geo.densificar([(-1.53, 0.925), (-1.46, 0.90), (-1.36, 0.895), (-1.24, 0.885),
                                                 (-1.12, 0.87), (-1.02, 0.85)], 0.025), "+X" if s > 0 else "-X", None)
    geo.veio(escuros, boca, largura=0.02, espessura=0.016, saliencia=0.004, papel="escuro")
frente_boca = geo.projetar(bvh_cab, geo.densificar([(-0.10, 0.905), (-0.065, 0.885), (-0.03, 0.905), (0.0, 0.89),
                                                    (0.03, 0.905), (0.065, 0.885), (0.10, 0.905)], 0.015), "-Y", None)
geo.veio(escuros, frente_boca, largura=0.018, espessura=0.016, saliencia=0.004, papel="escuro")
# Crista de cristais no alto da cabeça e atrás dos olhos.
cristais_cab = peca("CristaisCabeca", "cristal", rigido("Head"))
for y, comp, raio in ((-1.03, 0.17, 0.06), (-1.16, 0.14, 0.05), (-1.29, 0.10, 0.04)):
    base = V((0, y, 1.30))
    d = V((0, 0.45, 1)).normalized()
    geo.cone(cristais_cab, base - d * 0.03, base + d * comp, raio, lados=5, ref=(0, 1, 0), achatar=0.6)
for s in (1, -1):
    base = V((s * 0.24, -1.06, 1.22))
    d = V((s * 0.5, 0.5, 0.8)).normalized()
    geo.cone(cristais_cab, base - d * 0.03, base + d * 0.12, 0.045, lados=5, ref=(0, 1, 0), achatar=0.6)

# =====================================================================================================================
# 4. Pernas grossas de elefante, pés redondos com unhas creme, esporões
# =====================================================================================================================


def membro(nome, osso, a, b, raios, estacoes, papel="perna"):
    p = peca(nome, papel, rigido(osso))
    S, _n = geo.tubo(a, b, (1, 0, 0), raios)
    d = (b - a).normalized()
    geo.tubo_solido(p, S, 14, estacoes, a - d * 0.06, b + d * 0.05)
    return p


def pe(nome, osso, centro, rx, ry):
    p = peca(nome, "perna", rigido(osso))
    c = V((centro[0], centro[1], 0))
    perfil_pe = [(0.0, 1.0), (0.07, 1.06), (0.15, 0.98), (0.24, 0.86)]
    aneis = [geo.anel(c + V((0, 0, z)), (0, 0, 1), (1, 0, 0), rx * k, ry * k, 14) for z, k in perfil_pe]
    geo.loft(p, aneis, [0.0] * len(aneis), polo_ini=c, polo_fim=c + V((0, 0, 0.30)))
    return p


def unhas(nome, osso, centro, rx, ry, angulos):
    p = peca(nome, "unha", rigido(osso))
    for ang in angulos:
        a = R(ang)
        b0 = V((centro[0] + math.sin(a) * rx * 0.95, centro[1] - math.cos(a) * ry * 0.95, 0.065))
        d = V((math.sin(a) * 0.5, -1, -0.45)).normalized()
        geo.cone(p, b0 - d * 0.03, b0 + d * 0.10, 0.048, lados=5, ref=(0, 0, 1), achatar=0.8, curva=V((0, 0, -0.03)))


for lado, s in (("L", 1.0), ("R", -1.0)):
    # Pata da frente.
    membro(f"Braco.{lado}", f"UpperArm.{lado}", V((s * 0.40, -0.48, 0.86)), V((s * 0.57, -0.45, 0.40)),
           lambda t: (0.25 - 0.01 * t, 0.25 - 0.01 * t), [0.0, 0.5, 1.0])
    membro(f"Antebraco.{lado}", f"Forearm.{lado}", V((s * 0.57, -0.46, 0.50)), V((s * 0.58, -0.56, 0.12)),
           lambda t: (0.25 - 0.03 * t + 0.02 * math.sin(math.pi * t), 0.24 - 0.02 * t), [0.0, 0.35, 0.7, 1.0])
    pe(f"PataFrente.{lado}", f"Hand.{lado}", (s * 0.58, -0.62), 0.24, 0.27)
    unhas(f"UnhasFrente.{lado}", f"Hand.{lado}", (s * 0.58, -0.62), 0.24, 0.27, (-42, -14, 14, 42))
    esp = peca(f"EsporaoFrente.{lado}", "unha", rigido(f"Forearm.{lado}"))
    b0 = V((s * 0.78, -0.38, 0.42))
    d = V((s * 0.65, 0.65, -0.15)).normalized()
    geo.cone(esp, b0 - d * 0.04, b0 + d * 0.14, 0.05, lados=5, ref=(0, 0, 1))
    # Pata de trás.
    membro(f"Coxa.{lado}", f"Thigh.{lado}", V((s * 0.38, 0.50, 0.86)), V((s * 0.54, 0.34, 0.42)),
           lambda t: (0.28 - 0.04 * t, 0.29 - 0.04 * t), [0.0, 0.5, 1.0])
    membro(f"Canela.{lado}", f"Shin.{lado}", V((s * 0.54, 0.32, 0.46)), V((s * 0.55, 0.50, 0.14)),
           lambda t: (0.245 - 0.02 * t, 0.25 - 0.01 * t), [0.0, 0.5, 1.0])
    pe(f"PataTras.{lado}", f"Foot.{lado}", (s * 0.55, 0.44), 0.245, 0.27)
    unhas(f"UnhasTras.{lado}", f"Toe.{lado}", (s * 0.55, 0.44), 0.245, 0.27, (-36, -12, 12, 36))
    esp = peca(f"EsporaoTras.{lado}", "unha", rigido(f"Shin.{lado}"))
    b0 = V((s * 0.77, 0.44, 0.40))
    d = V((s * 0.7, 0.55, -0.2)).normalized()
    geo.cone(esp, b0 - d * 0.04, b0 + d * 0.12, 0.045, lados=5, ref=(0, 0, 1))

# =====================================================================================================================
# 5. Cauda grossa com crista de cristais e âncora na ponta
# =====================================================================================================================
CAUDA = [(V((0, 0.60, 0.80)), 0.19), (V((0, 0.76, 0.74)), 0.185), (V((0, 0.88, 0.69)), 0.165),
         (V((0, 1.04, 0.63)), 0.135), (V((0, 1.18, 0.57)), 0.11), (V((0, 1.29, 0.52)), 0.09),
         (V((0, 1.37, 0.48)), 0.075), (V((0, 1.45, 0.44)), 0.06), (V((0, 1.55, 0.385)), 0.045)]
cauda = peca("Cauda", "cauda", pesos_cauda)
aneis = []
for i, (c, r) in enumerate(CAUDA):
    a = CAUDA[max(0, i - 1)][0]
    b = CAUDA[min(len(CAUDA) - 1, i + 1)][0]
    aneis.append(geo.anel_super(c, b - a, (0, 0, 1), r * 1.05, r, r * 0.95, 10, e=2.2))
geo.loft(cauda, aneis, [0.0] * len(aneis), polo_ini=V((0, 0.50, 0.82)), polo_fim=V((0, 1.60, 0.36)))
for i, (comp, raio) in enumerate(((0.13, 0.06), (0.12, 0.055), (0.11, 0.05), (0.095, 0.045), (0.08, 0.04),
                                  (0.065, 0.034))):
    t = 1.6 + i * 1.0
    k = int(t)
    c0, r0 = CAUDA[k]
    c1, r1 = CAUDA[k + 1]
    f = t - k
    base = c0.lerp(c1, f) + V((0, 0, (r0 + (r1 - r0) * f) * 0.92))
    d = V((0, 0.55, 1)).normalized()
    pc = peca(f"CristalCauda{i}", "cristal", congelar(pesos_cauda, base - V((0, 0, 0.1))))
    geo.cone(pc, base - d * 0.03, base + d * comp, raio, lados=5, ref=(0, 1, 0), achatar=0.5)

# Âncora: lâmina em crescente (braços para os lados, subindo e virando para a frente) e ponta para trás.
ancora = peca("Ancora", "ancora", rigido("Tail5"))
COROA = V((0, 1.62, 0.33))
braco = [V((0.25, 1.46, 0.50)), V((0.21, 1.54, 0.42)), V((0.13, 1.60, 0.355)), V((0.0, 1.63, 0.325))]
caminho_anc = braco + [V((-q.x, q.y, q.z)) for q in reversed(braco[:-1])]
larg_anc = [0.012, 0.035, 0.05, 0.06, 0.05, 0.035, 0.012]
aneis = []
for i, q in enumerate(caminho_anc):
    a = caminho_anc[max(0, i - 1)]
    b = caminho_anc[min(len(caminho_anc) - 1, i + 1)]
    t = (b - a).normalized()
    plano_up = t.cross(V((0, 1, 0))).normalized()
    if plano_up.z < 0:
        plano_up = -plano_up
    w = larg_anc[i]
    aneis.append([q + plano_up * w, q + V((0, 0.024, 0)), q - plano_up * w * 1.4, q - V((0, 0.024, 0))])
geo.loft(ancora, aneis, [0.0] * len(aneis), polo_ini=caminho_anc[0] + (caminho_anc[0] - caminho_anc[1]) * 0.5,
         polo_fim=caminho_anc[-1] + (caminho_anc[-1] - caminho_anc[-2]) * 0.5)
geo.cone(ancora, V((0, 1.52, 0.39)), V((0, 1.76, 0.28)), 0.055, lados=4, ref=(1, 0, 0), achatar=0.5)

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
me = bpy.data.meshes.new("Abissarca")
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
        rgb, brilho = cor_canto(papel, poli.normal, me.vertices[vi].co, niveis[vi], poli.center)
        cor.data[li].color = linear(rgb, brilho)
me.color_attributes.active_color = cor
me.color_attributes.render_color_index = me.color_attributes.find("Cor")
for poli in me.polygons:
    poli.use_smooth = False
nome_papel = [x[0] if isinstance(x, tuple) else x for x in papeis]
NOMES_PAPEIS = sorted(set(nome_papel))
papel_at = me.attributes.new("papel", "INT", "FACE")
papel_at.data.foreach_set("value", [NOMES_PAPEIS.index(x) for x in nome_papel])

mat = bpy.data.materials.get("Abissarca") or bpy.data.materials.new("Abissarca")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

corpo = bpy.data.objects.new("Abissarca", me)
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
por_peca = {}
for p in PECAS:
    chave = p.nome.split(".")[0].rstrip("0123456789-.")
    por_peca[chave] = por_peca.get(chave, 0) + sum(len(f) - 2 for f in p.f)
print("tris por peça:", sorted(por_peca.items(), key=lambda x: -x[1]))
print(f"elos: {n_elos}  peças: {len(PECAS)}  vértices: {len(me.vertices)}  faces: {len(me.polygons)}  triângulos: {tris}")
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
