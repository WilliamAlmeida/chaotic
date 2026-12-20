"""Prismolito v2, passo 1: modela o corpo de cristal por código em volta do esqueleto ATUAL e liga a ele.

Uso: python 01_modelo.py -- <mestre.blend>
O mestre vem de _comum/base.py (esqueleto + 18 clipes do prismolito.glb do jogo, sem a malha antiga). Reexecutável:
apaga e refaz a malha "Prismolito" da coleção LOW.

Referência: ref/conceito_gemini.jpeg (frente, lado virado à esquerda, costas). Escala medida na frente: o braço do
conceito (ombro -> pulso, ~376 px na imagem reduzida) = o do esqueleto (0,50 m) -> ~0,00135 m/px; ombro do conceito
(y 560) = z 1,54. Daí: topo da coroa z ~2,20, olho z ~1,83, núcleo z ~1,39, anel z ~1,27, ponta da saia z ~0,86 e o
último cristal solto z ~0,42.

Peças (todas sólidos fechados, facetadas, sombreamento chapado):
  cabeça em poliedro (antiprisma) com UM olho em losango aceso numa moldura escura; pescoço; coroa de 5 cristais
  num círculo acima da cabeça com um aro fino de luz (soltos, presos ao osso Head); tronco facetado que afina na
  cintura, com veios de energia acesos entre as placas (frente: gola em V, risco entre os peitorais, linhas sob os
  peitorais; costas: espinha e ramos em Y) e o núcleo em octaedro aceso no peito; anel octogonal grosso em volta da
  cintura (osso Spine); ombros = leque de estilhaços soltos (UpperArm); braços em prismas separados por juntas de luz;
  mãos com palma de cristal e dedos em segmentos com garras; saia de estilhaços pontudos (Hips -> Tail1) com
  cristais claros por dentro; cristais soltos caindo em coluna (Tail1..Tail5).
Cor: só cor de vértice (sem textura): lavanda clara / lavanda / violeta nas facetas, índigo nas facetas viradas
para baixo, ciano-branco aceso no núcleo, olho, juntas, veios e aro. Alfa = 1 - brilho (toon.gdshader).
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
cena = bpy.context.scene
arm = bpy.data.objects["Esqueleto"]
OSSOS = [b.name for b in arm.data.bones]
B = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
V = Vector

# --- Paleta (sRGB) e papéis ------------------------------------------------------------------------------------------
LAVANDA_CLARA = (0.84, 0.76, 0.97)
LAVANDA = (0.72, 0.62, 0.91)
VIOLETA = (0.55, 0.43, 0.80)
INDIGO = (0.33, 0.25, 0.56)
INDIGO_FUNDO = (0.17, 0.13, 0.33)
INDIGO_ESCURO = (0.25, 0.18, 0.45)
BRANCO_LAVANDA = (0.93, 0.89, 1.00)
CIANO = (0.26, 0.80, 1.00)  # saturado: no jogo o brilho (x1,8) clareia muito
CIANO_BRANCO = (0.86, 1.00, 1.00)
GELO = (0.74, 0.86, 1.00)
GELO_LILAS = (0.78, 0.74, 0.98)


def _hash(c):
    s = math.sin(c.x * 12.9898 + c.y * 78.233 + c.z * 37.719) * 43758.5453
    return s - math.floor(s)


def cor_do_papel(papel, n, c):
    """(rgb sRGB, brilho) da face pelo papel, pela normal n e pelo centro c (variação por faceta)."""
    h = _hash(c)
    if papel in ("pedra", "anel"):
        # Lapidação: o tom da faceta sai de quanto ela vira para cima (e um pouco para a frente), menos quando vira
        # para os lados, com um sorteio por faceta. Cima quase branco-lavanda; lados/baixo violeta e índigo escuros.
        v = 0.75 * n.z - 0.12 * n.y - 0.22 * abs(n.x) + (h - 0.5) * 0.55 + 0.10
        for limite, tom in ((-0.45, INDIGO_ESCURO), (-0.18, INDIGO), (0.08, VIOLETA), (0.30, LAVANDA),
                            (0.52, LAVANDA_CLARA)):
            if v < limite:
                return tom, 0.0
        return BRANCO_LAVANDA, 0.0
    if papel == "pedra_escura":
        return (INDIGO if h < 0.5 or n.z < 0 else VIOLETA), 0.0
    if papel == "moldura":
        return INDIGO_FUNDO, 0.0
    if papel == "cristal":  # coroa, estilhaços dos ombros: lavanda clara com facetas de gelo
        if n.z < -0.4:
            return VIOLETA, 0.1
        return (GELO_LILAS if h < 0.5 else (LAVANDA_CLARA if h < 0.8 else GELO)), 0.15
    if papel == "gelo":  # cristais soltos e os de dentro da saia: gelo azulado e lilás, pouco acesos
        if h < 0.35:
            return GELO_LILAS, 0.12
        if h < 0.7:
            return GELO, 0.2
        return (LAVANDA_CLARA if n.z < 0 else CIANO_BRANCO), 0.2
    if papel == "nucleo":  # facetas alternando ciano-branco e ciano (lapidação)
        return (CIANO_BRANCO if (n.x > 0) == (n.z > 0) else CIANO), 1.0
    if papel == "veio":
        return CIANO, 0.7
    if papel in ("olho", "aura"):
        return CIANO_BRANCO, 1.0
    if papel == "junta":
        return CIANO, 0.75
    if papel == "brilho_moldura":  # losango claro em volta do núcleo
        return (GELO if h < 0.5 else CIANO_BRANCO), 0.45
    raise ValueError(papel)


def linear(rgb, brilho):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in rgb) + (1.0 - brilho,)


PECAS = []


def peca(nome, papel, pesos):
    p = Peca(nome, papel, pesos)
    PECAS.append(p)
    return p


# --- Pesos por região -----------------------------------------------------------------------------------------------
def pesos_tronco(q):
    """Spine embaixo, Chest em cima, transição entre z 1,33 e 1,47 (Chest começa em 1,40)."""
    return mistura_pesos({"Spine": 1.0}, {"Chest": 1.0}, (q.z - 1.33) / 0.14)


def pesos_saia(q):
    """Topo (atrás do anel) meio Spine, corpo da saia no Hips, pontas puxadas pela cauda (Tail1)."""
    if q.z >= 1.12:
        return mistura_pesos({"Hips": 1.0}, {"Spine": 0.6, "Hips": 0.4}, (q.z - 1.12) / 0.10)
    return mistura_pesos({"Hips": 1.0}, {"Hips": 0.4, "Tail1": 0.6}, (1.06 - q.z) / 0.18)


def osso_da_cauda(z):
    """Osso da cadeia de baixo que contém a altura z (Tail1 0,88-0,76 ... Tail5 0,44-0,35)."""
    melhor = "Tail1"
    for i in range(1, 6):
        h, t = B[f"Tail{i}"]
        if z <= h.z + 1e-6:
            melhor = f"Tail{i}"
    return melhor


# =====================================================================================================================
# 1. Tronco: antiprisma de 10 lados, largo no peito, fino na cintura (frente rasa, costas mais fundas)
# =====================================================================================================================
TRONCO = [  # (z, meia-largura, prof. frente, prof. costas, y do centro)
    (1.25, 0.060, 0.050, 0.050, 0.000),
    (1.31, 0.080, 0.064, 0.060, 0.000),
    (1.38, 0.112, 0.086, 0.072, -0.004),
    (1.45, 0.146, 0.110, 0.086, -0.010),
    (1.52, 0.170, 0.120, 0.096, -0.010),
    (1.585, 0.176, 0.114, 0.096, -0.006),
    (1.64, 0.166, 0.090, 0.088, 0.000),
    (1.683, 0.118, 0.062, 0.064, 0.000),
]
tronco = peca("Tronco", "pedra", pesos_tronco)
aneis, fases = [], []
for i, (z, ax, bf, bt, cy) in enumerate(TRONCO):
    f = 0.5 * (i % 2)
    aneis.append(geo.anel((0, cy, z), (0, 0, 1), (0, -1, 0), bf, ax, 10, f, ry_tras=bt))
    fases.append(f)
geo.loft(tronco, aneis, fases, polo_ini=(0, 0, 1.22), polo_fim=(0, 0, 1.705))
bvh_tronco = tronco.bvh()

# Veios de energia entre as placas (desenhados na frente/costas e projetados na superfície).
veios = peca("VeiosTronco", "veio", pesos_tronco)
FRENTE = []
for s in (1, -1):
    FRENTE += [
        [(s * 0.168, 1.625), (s * 0.10, 1.615), (s * 0.045, 1.60), (0.0, 1.575)],          # gola em V
        [(s * 0.035, 1.455), (s * 0.09, 1.47), (s * 0.15, 1.505), (s * 0.172, 1.535)],      # sob o peitoral
        [(s * 0.030, 1.335), (s * 0.06, 1.305), (s * 0.075, 1.27)],                         # abdome
    ]
FRENTE.append([(0.0, 1.575), (0.0, 1.47)])  # risco entre os peitorais, até o núcleo
COSTAS = [[(0.0, 1.695), (0.0, 1.27)]]  # espinha
for s in (1, -1):
    COSTAS += [
        [(0.0, 1.61), (s * 0.06, 1.595), (s * 0.12, 1.60), (s * 0.172, 1.63)],              # ramo dos ombros (Y)
        [(0.0, 1.47), (s * 0.06, 1.445), (s * 0.12, 1.455), (s * 0.16, 1.50)],              # ramo do meio
        [(0.0, 1.35), (s * 0.05, 1.33), (s * 0.075, 1.29)],
    ]
for linha in FRENTE:
    geo.veio(veios, geo.projetar(bvh_tronco, geo.densificar(linha, 0.015), "-Y", None))
for linha in COSTAS:
    geo.veio(veios, geo.projetar(bvh_tronco, geo.densificar(linha, 0.015), "+Y", None))

# Núcleo: octaedro aceso saindo do peito, numa moldura clara em losango.
NUCLEO = V((0, -0.092, 1.395))
moldura = peca("MolduraNucleo", "brilho_moldura", congelar(pesos_tronco, NUCLEO))
geo.losango(moldura, NUCLEO, (0, -1, 0.1), (0, 0, 1), 0.072, 0.098, 0.022, 0.03)
nucleo = peca("Nucleo", "nucleo", congelar(pesos_tronco, NUCLEO))
geo.losango(nucleo, NUCLEO + V((0, -0.006, 0.0)), (0, -1, 0.05), (0, 0, 1), 0.050, 0.074, 0.050, 0.03)

# =====================================================================================================================
# 2. Pescoço e cabeça (poliedro: antiprisma de 8 lados, frente mais rasa, queixo estreito)
# =====================================================================================================================
pescoco = peca("Pescoco", "pedra", lambda q: mistura_pesos({"Chest": 1.0}, {"Neck": 1.0}, (q.z - 1.64) / 0.06))
geo.prisma(pescoco, (0, 0.010, 1.60), (0, -0.018, 1.79), [(0.25, 0.056), (0.75, 0.036)], lados=6,
           ref=(0, -1, 0), anti=True)
veios_pescoco = peca("VeiosPescoco", "veio", lambda q: mistura_pesos({"Chest": 1.0}, {"Neck": 1.0}, (q.z - 1.64) / 0.06))
geo.veio(veios_pescoco, geo.projetar(pescoco.bvh(), geo.densificar([(0.0, 1.75), (0.0, 1.66)], 0.015), "+Y", None))

CABECA = [  # (z, meia-largura, prof. frente, prof. costas, y do centro): elmo mais largo em cima, queixo fino
    (1.737, 0.040, 0.040, 0.045, -0.050),
    (1.776, 0.078, 0.072, 0.084, -0.040),
    (1.830, 0.104, 0.088, 0.104, -0.034),
    (1.885, 0.106, 0.084, 0.104, -0.030),
    (1.922, 0.074, 0.060, 0.074, -0.026),
]
cabeca = peca("Cabeca", "pedra", rigido("Head"))
aneis, fases = [], []
for i, (z, ax, bf, bt, cy) in enumerate(CABECA):
    f = 0.5 * (i % 2)
    aneis.append(geo.anel((0, cy, z), (0, 0, 1), (0, -1, 0), bf, ax, 8, f, ry_tras=bt))
    fases.append(f)
geo.loft(cabeca, aneis, fases, polo_ini=(0, -0.062, 1.706), polo_fim=(0, -0.026, 1.947))
# Olho único em losango, deitado, numa moldura escura (fresta).
bvh_cab = cabeca.bvh()
frente_olho = geo.projetar(bvh_cab, [(0.0, 1.83)], "-Y", None)[0][0]
olho_moldura = peca("MolduraOlho", "moldura", rigido("Head"))
geo.losango(olho_moldura, frente_olho + V((0, 0.012, 0)), (0, -1, 0), (0, 0, 1), 0.070, 0.036, 0.016, 0.03)
olho_halo = peca("HaloOlho", "junta", rigido("Head"))
geo.losango(olho_halo, frente_olho + V((0, 0.008, 0)), (0, -1, 0), (0, 0, 1), 0.056, 0.026, 0.016, 0.02)
olho = peca("Olho", "olho", rigido("Head"))
geo.losango(olho, frente_olho + V((0, 0.003, 0)), (0, -1, 0), (0, 0, 1), 0.040, 0.016, 0.016, 0.02)

# Coroa: 5 cristais num círculo acima da cabeça (o da frente maior) e o aro fino de luz.
CENTRO_COROA = V((0, -0.03, 2.035))
coroa = peca("Coroa", "cristal", rigido("Head"))
for ang, base_dz, altura, raio in ((0, -0.06, 0.24, 0.030), (72, -0.05, 0.19, 0.022), (-72, -0.05, 0.19, 0.022),
                                   (144, -0.035, 0.14, 0.018), (-144, -0.035, 0.14, 0.018)):
    a = math.radians(ang)
    d = V((math.sin(a), -math.cos(a), 0))
    base = CENTRO_COROA + d * 0.13 + V((0, 0, base_dz))
    geo.cristal(coroa, base, base + V((0, 0, altura)) + d * 0.012, raio, lados=4, meio=0.40, ref=d, giro=0.5)
aro = peca("AroCoroa", "aura", rigido("Head"))
geo.toro(aro, CENTRO_COROA, 0.13, 0.0065, n=20, lados=4)

# =====================================================================================================================
# 3. Anel octogonal grosso em volta da cintura (solto)
# =====================================================================================================================
anel = peca("Anel", "anel", rigido("Spine"))
PERFIL_ANEL = [(0.212, -0.022), (0.212, 0.022), (0.230, 0.042), (0.268, 0.042), (0.288, 0.0), (0.268, -0.042),
               (0.230, -0.042)]
geo.anel_poligonal(anel, (0, 0.0, 1.272), PERFIL_ANEL, n=8)
# Inclinado 13° para a frente (borda da frente mais baixa), como no conceito visto um pouco de cima.
INCLINACAO_ANEL = math.radians(13)
_giro = Matrix.Rotation(INCLINACAO_ANEL, 3, "X")
anel.v = [_giro @ (q - V((0, 0, 1.272))) + V((0, 0, 1.272)) for q in anel.v]

# =====================================================================================================================
# 4. Saia de estilhaços pontudos (coroa invertida: casca de fora, casca de dentro e pontas)
# =====================================================================================================================
saia = peca("Saia", "pedra", pesos_saia)
N_SAIA = 14
SAIA_ANEIS = [(1.245, 0.100, 0.076, 0.080), (1.190, 0.166, 0.118, 0.124), (1.075, 0.152, 0.110, 0.120)]


def ponto_saia(k, z, ax, bf, bt, fase=0.0, esc=1.0):
    a = 2 * math.pi * (k + fase) / N_SAIA
    sa, ca = math.sin(a), math.cos(a)
    return V((sa * ax * esc, -ca * (bf if ca >= 0 else bt) * esc, z))


fora = [[saia.vert(ponto_saia(k, *r)) for k in range(N_SAIA)] for r in SAIA_ANEIS]
dentro = [saia.vert(ponto_saia(k, *SAIA_ANEIS[-1], esc=0.72) + V((0, 0, 0.01))) for k in range(N_SAIA)]
topo = saia.vert((0, 0, 1.26))
fundo = saia.vert((0, 0.0, 1.13))
for k in range(N_SAIA):
    k2 = (k + 1) % N_SAIA
    saia.face([fora[0][k], fora[0][k2], topo])
    for i in range(len(fora) - 1):
        saia.face([fora[i][k], fora[i][k2], fora[i + 1][k2]])
        saia.face([fora[i][k], fora[i + 1][k2], fora[i + 1][k]])
    saia.face([dentro[k2], dentro[k], fundo])


def comp_ponta(a_graus, k):
    """Altura da ponta do estilhaço por ângulo (0 = frente): a da frente desce mais (z ~0,83, V do conceito), as de lado menos."""
    a = abs(((a_graus + 180) % 360) - 180)
    base = 0.835 + 0.10 * math.sin(math.radians(min(a, 90))) - 0.03 * max(0.0, (a - 120) / 60)
    return base + (0.05 if k % 2 else -0.015)


pontas = []
for k in range(N_SAIA):
    a = 2 * math.pi * (k + 0.5) / N_SAIA
    z = comp_ponta(math.degrees(a), k)
    r = ponto_saia(k + 0.5, z, *SAIA_ANEIS[-1][1:], esc=0.70)
    pontas.append(saia.vert(r))
ult = fora[-1]
for k in range(N_SAIA):
    k2 = (k + 1) % N_SAIA
    saia.face([ult[k], ult[k2], pontas[k]])            # face de fora do estilhaço
    saia.face([dentro[k], dentro[k2], pontas[k]])      # face de dentro
    saia.face([ult[k2], dentro[k2], pontas[k]])        # parede do entalhe (lado k2)
    saia.face([ult[k2], dentro[k2], pontas[k2]])       # parede do entalhe (lado do vizinho)
# Veios em V na frente da saia (bordas da placa do meio).
bvh_saia = saia.bvh()
veios_saia = peca("VeiosSaia", "veio", pesos_saia)
for s in (1, -1):
    geo.veio(veios_saia, geo.projetar(bvh_saia, geo.densificar([(s * 0.10, 1.22), (s * 0.05, 1.13), (s * 0.012, 1.02)],
                                                               0.015), "-Y", None))
# Cristais claros por dentro da saia, aparecendo entre os estilhaços.
gelo_saia = peca("GeloSaia", "gelo", pesos_saia)
for i in range(6):
    a = 2 * math.pi * (i + 0.25) / 6
    d = V((math.sin(a), -math.cos(a), 0))
    base = d * 0.07 + V((0, 0, 1.10))
    geo.cristal(gelo_saia, base, d * 0.10 + V((0, 0, 0.88 + 0.02 * (i % 2))), 0.026, lados=4, meio=0.3, ref=d)

# Cristais soltos caindo em coluna (cada um rígido no osso da cauda da sua altura).
SOLTOS = [  # (x, y, z de cima, comprimento, raio)
    (-0.125, -0.020, 0.875, 0.12, 0.022),
    (0.000, -0.060, 0.860, 0.16, 0.030),
    (0.120, -0.005, 0.875, 0.11, 0.021),
    (0.010, 0.085, 0.870, 0.12, 0.021),
    (-0.070, 0.030, 0.715, 0.11, 0.021),
    (0.072, -0.012, 0.712, 0.10, 0.020),
    (0.020, 0.060, 0.600, 0.08, 0.017),
    (0.000, -0.010, 0.590, 0.165, 0.027),
]
for i, (x, y, z, comp, r) in enumerate(SOLTOS):
    meio = z - comp * 0.5
    c = peca(f"Solto{i}", "gelo", rigido(osso_da_cauda(meio)))
    geo.cristal(c, (x, y, z), (x * 1.05, y, z - comp), r, lados=4, meio=0.33, ref=(1, 0, 0), giro=0.5)

# =====================================================================================================================
# 5. Ombros (leque de estilhaços), braços em prismas com juntas de luz, mãos com garras
# =====================================================================================================================
for lado, s in (("L", 1.0), ("R", -1.0)):
    ua, fa, ha = f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}"
    ombro, cot = B[ua]
    _c, pul = B[fa]
    _p, ponta_mao = B[ha]

    # Junta do ombro: losango aceso que liga o peito ao braço.
    j = peca(f"JuntaOmbro.{lado}", "junta", rigido(ua))
    geo.cristal(j, (s * 0.160, 0.0, 1.565), (s * 0.285, 0.004, 1.52), 0.017, lados=4, meio=0.6, ref=(0, 0, 1))

    # Leque de estilhaços (no plano frontal, abrindo para fora e para cima; um puxado para trás).
    leque = peca(f"Estilhacos.{lado}", "cristal", rigido(ua))
    raiz = V((s * 0.235, 0.0, 1.60))
    for ang, d0, comp, r, dy in ((52, 0.05, 0.21, 0.034, 0.015), (24, 0.07, 0.13, 0.023, -0.01),
                                 (-8, 0.13, 0.10, 0.018, 0.0), (96, 0.11, 0.08, 0.016, 0.0),
                                 (72, 0.06, 0.13, 0.022, 0.075)):
        a = math.radians(ang)
        d = V((s * math.cos(a), 0, math.sin(a)))
        base = raiz + d * d0 + V((0, dy, 0))
        geo.cristal(leque, base, base + d * comp + V((0, dy * 0.6, 0)), r, lados=4, meio=0.32, ref=(0, 1, 0),
                    achatar=0.75)

    # Braço: estilhaço comprido em prisma de 5 lados (arestas retas), topo chanfrado curto, largo até 3/4 e afilando na ponta; cotovelo
    # e pulso com juntas de luz pequenas.
    braco = peca(f"Braco.{lado}", "pedra", rigido(ua))
    geo.prisma(braco, ombro.lerp(cot, 0.04), ombro.lerp(cot, 1.0), [(0.08, 0.048), (0.72, 0.050), (0.93, 0.032)],
               lados=5, ref=(0, -1, 0), anti=False)
    jc = peca(f"JuntaCotovelo.{lado}", "junta", rigido(fa))
    geo.cristal(jc, cot + (cot - ombro).normalized() * -0.02, cot + (pul - cot).normalized() * 0.025, 0.015, lados=4,
                meio=0.47, ref=(0, -1, 0), giro=0.5)
    ante = peca(f"Antebraco.{lado}", "pedra", rigido(fa))
    geo.prisma(ante, cot.lerp(pul, 0.03), cot.lerp(pul, 1.0), [(0.07, 0.052), (0.42, 0.058), (0.92, 0.028)],
               lados=5, ref=(0, -1, 0), anti=False)
    jp = peca(f"JuntaPulso.{lado}", "junta", rigido(ha))
    eixo_mao = (ponta_mao - pul).normalized()
    geo.cristal(jp, pul - (pul - cot).normalized() * 0.018, pul + eixo_mao * 0.03, 0.015, lados=4, meio=0.5,
                ref=(0, -1, 0))

    # Mão: palma de cristal achatada (normal para dentro), quatro dedos de segmentos e garras.
    lateral = V((s, 0, 0)) - eixo_mao * eixo_mao.dot(V((s, 0, 0)))
    lateral.normalize()
    frente_mao = eixo_mao.cross(lateral).normalized()
    if frente_mao.y > 0:
        frente_mao = -frente_mao
    # Os dedos abrem num plano a 45° entre a frente e o lado de fora (no conceito a mão aparece aberta de frente e
    # de lado); `lateral` passa a ser a normal das costas da mão (para fora), e as garras curvam para o lado oposto.
    abre = (frente_mao + lateral).normalized()
    lateral = eixo_mao.cross(abre).normalized()
    if lateral.x * s < 0:
        lateral = -lateral
    L = (ponta_mao - pul).length
    mao = peca(f"Mao.{lado}", "pedra", rigido(ha))
    geo.prisma(mao, pul + eixo_mao * (0.05 * L), pul + eixo_mao * (0.44 * L), [(0.22, 0.050), (0.78, 0.054)],
               lados=6, ref=abre, achatar=0.58, anti=False)
    dedos = peca(f"Dedos.{lado}", "pedra", rigido(ha))
    juntas_dedos = peca(f"JuntasDedos.{lado}", "junta", rigido(ha))
    for desvio, enc, curva in ((0.036, 1.0, 0.022), (0.0, 1.08, 0.024), (-0.034, 0.95, 0.022)):
        b0 = pul + eixo_mao * (0.44 * L) + abre * desvio
        dirf = (eixo_mao + abre * desvio * 2.0).normalized()
        p1 = b0 + dirf * (0.17 * L * enc)
        p2 = p1 + dirf * (0.15 * L * enc) - lateral * curva * 0.3
        p3 = p2 + dirf * (0.27 * L * enc) - lateral * curva
        geo.cristal(dedos, b0, p1 - dirf * 0.008, 0.015, lados=4, meio=0.5, ref=abre)
        geo.cristal(juntas_dedos, p1 - dirf * 0.012, p1 + dirf * 0.012, 0.010, lados=4, meio=0.5, ref=abre)
        geo.cristal(dedos, p1 + dirf * 0.008, p2 - dirf * 0.006, 0.014, lados=4, meio=0.5, ref=abre)
        geo.cristal(dedos, p2, p3, 0.016, lados=4, meio=0.22, ref=abre)
    # Polegar: sai da frente da palma, mais curto.
    b0 = pul + eixo_mao * (0.22 * L) + abre * 0.040
    dirp = (eixo_mao * 0.7 + abre * 0.7 - lateral * 0.15).normalized()
    p1 = b0 + dirp * 0.040
    p2 = p1 + (dirp + eixo_mao).normalized() * 0.045 - lateral * 0.01
    geo.cristal(dedos, b0, p1, 0.015, lados=4, meio=0.5, ref=abre)
    geo.cristal(dedos, p1 + dirp * 0.004, p2, 0.015, lados=4, meio=0.25, ref=abre)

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
me = bpy.data.meshes.new("Prismolito")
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

mat = bpy.data.materials.get("Prismolito") or bpy.data.materials.new("Prismolito")
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
bsdf.inputs["Roughness"].default_value = 1.0
me.materials.append(mat)

corpo = bpy.data.objects.new("Prismolito", me)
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
