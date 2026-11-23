"""Pirocanto: entidade cerimonial do fogo, místico flutuante de manto (Cinzas, Brasa + Tempestade).

Concept (docs/design-teralume.md §2): corpo cerimonial flutuando, tronco estreito, manto de brasa em segmentos, núcleo
circular aceso no peito, ornamentos de chama simétricos, silhueta elegante de mago. Ficha:
design/conteudo/criaturas-modelos.md.
É a criatura dos Cânticos: o manto abre para baixo como um sino (bem diferente do Miralume e do Nacarim, que afinam),
e nas costas há tubos de órgão acesos, como um instrumento; a gola alta e o capuz em chama completam o "maestro".
"""
import math

from mathutils import Vector

NOME = "Pirocanto"
CORPO = "mistico"

# Paleta (sRGB). O vermelho é a cor do Pirocanto de primitivas; o creme-dourado, a cor_detalhe dele.
VERMELHO = (0.85, 0.23, 0.15)
VINHO = (0.45, 0.09, 0.08)
CARVAO = (0.16, 0.10, 0.10)
CREME = (1.00, 0.88, 0.60)
BRASA = (1.00, 0.50, 0.12)
BRASA_CLARA = (1.00, 0.82, 0.40)
PRETO = (0.05, 0.03, 0.03)

NOS = [
    ("bacia", (0, 0.02, 1.00), 0.18, None),
    ("lombo", (0, 0.00, 1.18), 0.15, "bacia"),
    ("peito", (0, -0.02, 1.40), 0.20, "lombo"),
    ("cernelha", (0, 0.00, 1.60), 0.16, "peito"),
    ("pescoco", (0, -0.02, 1.72), 0.09, "cernelha"),
    ("cabeca", (0, -0.04, 1.86), 0.15, "pescoco"),
    ("focinho", (0, -0.17, 1.83), 0.09, "cabeca"),
    ("nariz", (0, -0.24, 1.80), 0.045, "focinho"),
    # Manto em sino: abre para baixo e termina rente, flutuando.
    ("cauda0", (0, 0.02, 0.90), 0.20, "bacia"),
    ("cauda1", (0, 0.03, 0.78), 0.25, "cauda0"),
    ("cauda2", (0, 0.04, 0.66), 0.29, "cauda1"),
    ("cauda3", (0, 0.05, 0.54), 0.32, "cauda2"),
    ("cauda4", (0, 0.06, 0.44), 0.33, "cauda3"),
    ("cauda5", (0, 0.06, 0.38), 0.28, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Braços longos de regente.
        (f"ombro.{lado}", (s * 0.22, 0.00, 1.54), 0.08, "peito"),
        (f"cotovelo.{lado}", (s * 0.38, 0.02, 1.30), 0.06, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.46, -0.06, 1.06), 0.05, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.47, -0.08, 1.00), 0.06, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.48, -0.13, 0.94), 0.04, f"pata_d.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Túnica vermelha, manto em segmentos (vinho com as emendas em brasa acesas) e a barra do manto em chama."""
    base = osso.split(".")[0]
    if osso == "Head":
        return CARVAO if n.z > 0.3 else VINHO
    if base in ("Hand",):
        return CARVAO
    if osso.startswith("Tail"):
        # Segmentos do manto: faixas verticais com as emendas acesas, e a barra queimando.
        angulo = math.atan2(p.x, -(p.y - 0.04))
        if p.z < 0.44:
            return BRASA, 0.9
        if (angulo / math.tau * 10.0) % 1.0 < 0.10:
            return BRASA, 1.0
        return mistura(VINHO, VERMELHO, (p.z - 0.4) / 0.5)
    if base in ("UpperArm", "Forearm"):
        return VERMELHO if (p.z * 8.0) % 1.0 > 0.2 else CREME
    return VERMELHO


def pecas(cone, esfera, P, caixa=None):
    # Núcleo circular aceso no peito, com aro de carvão.
    esfera("Nucleo", "Chest", (0, -0.19, 1.42), 0.09, BRASA_CLARA, (1.0, 0.5, 1.0), brilho=1.0)
    esfera("AroNucleo", "Chest", (0, -0.175, 1.42), 0.12, CARVAO, (1.0, 0.35, 1.0))
    # Gola alta de lâminas em volta do pescoço.
    for i in range(7):
        angulo = (i - 3) * 0.42
        x, y = math.sin(angulo) * 0.17, -math.cos(angulo) * 0.12 + 0.08
        cone(f"Gola{i}", "Chest", (x, y, 1.60), (x * 1.5, y * 1.3 + 0.04, 1.86), 0.06, VINHO, BRASA, 0.35, brilho=0.4)
    # Tubos de órgão nas costas, acesos na boca (é a criatura dos Cânticos).
    for i, (x, altura) in enumerate(((-0.16, 0.36), (-0.08, 0.50), (0.0, 0.60), (0.08, 0.50), (0.16, 0.36))):
        topo = (x * 1.3, 0.24, 1.40 + altura)
        cone(f"Tubo{i}", "Chest", (x, 0.18, 1.40), topo, 0.05, CARVAO, VINHO, segmentos=8, afinar=0.8)
        esfera(f"BocaTubo{i}", "Chest", (topo[0], topo[1], topo[2] - 0.01), 0.038, BRASA_CLARA, (1.0, 1.0, 0.5),
            brilho=1.0)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Olhos em brasa.
        esfera(f"Olho.{lado}", "Head", (s * 0.065, -0.16, 1.88), 0.03, BRASA_CLARA, (1.3, 0.7, 0.9), brilho=1.0)
        # Ornamentos de chama nos ombros e nos punhos (simétricos).
        cone(f"ChamaOmbro.{lado}", "Chest", (s * 0.22, 0.02, 1.58), (s * 0.40, 0.06, 1.84), 0.07, BRASA, BRASA_CLARA,
            brilho=0.9)
        cone(f"ChamaPunho.{lado}", f"Forearm.{lado}", (s * 0.44, -0.04, 1.12), (s * 0.56, 0.06, 1.24), 0.05, BRASA,
            BRASA_CLARA, brilho=0.9)
    # Capuz em chama: três línguas de fogo saindo do alto da cabeça para trás.
    for i, (x, comprimento) in enumerate(((0.0, 0.34), (0.08, 0.26), (-0.08, 0.26))):
        cone(f"ChamaCabeca{i}", "Head", (x, -0.02, 1.96), (x * 1.8, 0.20, 1.96 + comprimento), 0.07, BRASA, BRASA_CLARA,
            brilho=0.9)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_021(t, a):
    # Coro de Brasas (área): abre os braços e os ergue devagar, num crescendo trêmulo com a cabeça para trás (0-0,5),
    # e corta o coro baixando os dois braços à frente com o corpo curvado (0,5-0,6); volta devagar.
    if t < 0.5:
        k = a.suave(t / 0.46)
        tremor = 6 * math.sin(t * math.tau * 10) * k
        return a.mescla({
            "Chest": [(a.X, -14 * k)], "Head": [(a.X, -20 * k)],
            "UpperArm.L": [(a.Y, -100 * k), (a.X, -40 * k + tremor)], "UpperArm.R": [(a.Y, 100 * k), (a.X, -40 * k - tremor)],
            "Forearm.L": [(a.X, -20 * k)], "Forearm.R": [(a.X, -20 * k)], "Hips_loc": (0, 0, 0.14 * k),
        }, a.manto(t * math.tau * 2, 6 + 6 * k))
    corte = a.mescla({
        "Spine": [(a.X, 14)], "Chest": [(a.X, 26)], "Head": [(a.X, 18)],
        "UpperArm.L": [(a.X, -50), (a.Y, -20)], "UpperArm.R": [(a.X, -50), (a.Y, 20)],
        "Forearm.L": [(a.X, -10)], "Forearm.R": [(a.X, -10)], "Hips_loc": (0, 0, -0.04),
    }, a.manto(0, 0, 30))
    alto = a.mescla({
        "Chest": [(a.X, -14)], "Head": [(a.X, -20)], "UpperArm.L": [(a.Y, -100), (a.X, -40)],
        "UpperArm.R": [(a.Y, 100), (a.X, -40)], "Forearm.L": [(a.X, -20)], "Forearm.R": [(a.X, -20)],
        "Hips_loc": (0, 0, 0.14),
    })
    if t < 0.6:
        return a.transicao(alto, corte, a.suave((t - 0.5) / 0.1))
    return a.pesar(corte, 1 - a.suave((t - 0.66) / 0.34))


def clipe_022(t, a):
    # Estrofe Ardente (projétil): ergue a batuta (braço direito) e marca dois tempos no alto, com a mão esquerda
    # aberta (0-0,5); o terceiro tempo desce apontando o alvo e solta a nota (0,5-0,65).
    if t < 0.5:
        k = a.suave(t / 0.3)
        compasso = 14 * math.sin(t / 0.5 * 2 * math.tau)
        return a.mescla({
            "Chest": [(a.X, -6 * k), (a.Z, 8 * k)], "Head": [(a.X, -8 * k)],
            "UpperArm.R": [(a.X, -140 * k + compasso * k), (a.Y, 14 * k)], "Forearm.R": [(a.X, -30 * k)],
            "UpperArm.L": [(a.Y, -50 * k), (a.X, -30 * k)], "Forearm.L": [(a.X, -20 * k)],
        }, a.manto(t * math.tau, 6))
    u = a.suave((t - 0.5) / 0.15)
    tempo = a.mescla({
        "Chest": [(a.X, -6 + 16 * u), (a.Z, 8 - 14 * u)], "Head": [(a.X, -8 + 4 * u)],
        "UpperArm.R": [(a.X, -140 + 55 * u), (a.Y, 14 - 6 * u)], "Forearm.R": [(a.X, -30 * (1 - u))],
        "UpperArm.L": [(a.Y, -50), (a.X, -30)], "Forearm.L": [(a.X, -20)],
    }, a.manto(t * math.tau, 6, -15 * u))
    return a.pesar(tempo, 1 - a.suave((t - 0.68) / 0.32))


CLIPES = {"clipe_021": (36, clipe_021), "clipe_022": (24, clipe_022)}
