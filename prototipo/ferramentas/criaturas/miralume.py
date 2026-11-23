"""Miralume: entidade do horizonte quente, místico flutuante e esguio (Areia, Tempestade + Brasa).

Concept (docs/design-teralume.md §2): corpo esguio pairando, barbatanas translúcidas em camadas como ondas de calor,
olhos e nós turquesa que brilham, armadura dourada do deserto. Ficha: design/conteudo/criaturas-modelos.md.
Corpo de gênio: tronco fino com armadura dourada e o corpo afinando para baixo numa ponta que não toca o chão. As
"lâminas" do Miralume de primitivas viram barbatanas de calor em leque nos dois lados, e a auréola vira uma coroa de
lâminas presa à cabeça (nada solto no ar, para não parecer peça descolada).
"""
import math

from mathutils import Vector

NOME = "Miralume"
CORPO = "mistico"

# Paleta (sRGB). O dourado-areia é a cor do Miralume de primitivas; o turquesa, a cor_detalhe dele.
OURO = (0.79, 0.57, 0.29)
OURO_ESCURO = (0.52, 0.34, 0.14)
OURO_CLARO = (0.98, 0.85, 0.56)
PELE = (0.93, 0.78, 0.58)
TURQUESA = (0.49, 0.91, 0.88)
CALOR = (1.00, 0.62, 0.30)
PRETO = (0.05, 0.04, 0.03)

NOS = [
    ("bacia", (0, 0.02, 1.00), 0.19, None),
    ("lombo", (0, 0.00, 1.18), 0.16, "bacia"),
    ("peito", (0, -0.02, 1.40), 0.21, "lombo"),
    ("cernelha", (0, 0.00, 1.60), 0.17, "peito"),
    ("pescoco", (0, -0.02, 1.72), 0.09, "cernelha"),
    ("cabeca", (0, -0.06, 1.86), 0.16, "pescoco"),
    ("focinho", (0, -0.19, 1.83), 0.10, "cabeca"),
    ("nariz", (0, -0.26, 1.80), 0.05, "focinho"),
    # Corpo de gênio: afina para baixo numa ponta que flutua.
    ("cauda0", (0, 0.02, 0.88), 0.19, "bacia"),
    ("cauda1", (0, 0.05, 0.74), 0.15, "cauda0"),
    ("cauda2", (0, 0.09, 0.61), 0.11, "cauda1"),
    ("cauda3", (0, 0.13, 0.50), 0.08, "cauda2"),
    ("cauda4", (0, 0.17, 0.41), 0.05, "cauda3"),
    ("cauda5", (0, 0.20, 0.34), 0.025, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.22, 0.00, 1.54), 0.08, "peito"),
        (f"cotovelo.{lado}", (s * 0.36, 0.02, 1.30), 0.06, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.42, -0.06, 1.08), 0.05, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.43, -0.08, 1.02), 0.06, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.44, -0.13, 0.96), 0.04, f"pata_d.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Armadura dourada em faixas, pele clara no rosto e nas mãos, e a ponta do corpo esquentando até o laranja."""
    base = osso.split(".")[0]
    if osso == "Head":
        return OURO_ESCURO if n.z > 0.35 else PELE
    if base in ("Hand", "Forearm"):
        return PELE if base == "Hand" else OURO
    if osso.startswith("Tail"):
        i = int(osso[4])
        cor = OURO if (p.z * 7.0) % 1.0 > 0.25 else OURO_ESCURO
        cor = mistura(cor, CALOR, (i - 2) / 3.0)
        return cor, max(0.0, min(0.7, (i - 3) / 3.0))
    # Tronco: armadura em faixas douradas, com um nó turquesa aceso no peito.
    if (p.z * 6.0) % 1.0 < 0.18:
        cor = OURO_ESCURO
    else:
        cor = mistura(OURO, OURO_CLARO, max(0.0, n.z) * 0.4)
    return cor


def pecas(cone, esfera, P, caixa=None):
    # Nó turquesa no peito e na testa.
    esfera("NoPeito", "Chest", (0, -0.21, 1.44), 0.06, TURQUESA, brilho=1.0)
    esfera("NoTesta", "Head", (0, -0.20, 1.97), 0.035, TURQUESA, brilho=1.0)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Olhos turquesa acesos.
        esfera(f"Olho.{lado}", "Head", (s * 0.07, -0.19, 1.88), 0.032, TURQUESA, (1.3, 0.7, 0.9), brilho=1.0)
        # Barbatanas de calor em camadas, saindo das costas para os lados (três por lado, em leque).
        for i, (dz, comprimento, raio) in enumerate(((0.18, 0.62, 0.12), (0.02, 0.70, 0.13), (-0.16, 0.54, 0.11))):
            base = (s * 0.10, 0.12, 1.42 + dz)
            ponta = (s * (0.10 + comprimento), 0.30, 1.50 + dz * 1.6)
            cone(f"Barbatana{i}.{lado}", "Chest", base, ponta, raio, CALOR, TURQUESA, 0.15, brilho=0.35)
        # Ombreiras douradas em lâmina.
        cone(f"Ombreira.{lado}", "Chest", (s * 0.20, 0.0, 1.58), (s * 0.40, 0.04, 1.72), 0.09, OURO, OURO_CLARO, 0.4)
        # Braçadeira com nó turquesa.
        esfera(f"NoBraco.{lado}", f"Forearm.{lado}", (s * 0.40, -0.06, 1.18), 0.03, TURQUESA, brilho=1.0)
    # Coroa de lâminas na cabeça (o lugar da auréola do Miralume de primitivas).
    for i, (x, dy, altura) in enumerate(((0.0, 0.0, 0.26), (0.08, 0.02, 0.20), (-0.08, 0.02, 0.20), (0.14, 0.06, 0.14),
            (-0.14, 0.06, 0.14))):
        cone(f"Coroa{i}", "Head", (x, -0.02 + dy, 1.95), (x * 1.6, 0.06 + dy, 1.95 + altura), 0.05, OURO, OURO_CLARO, 0.4)
    # Ponta do corpo: uma lâmina de calor acesa.
    ponta = P["cauda5"]
    cone("PontaCorpo", "Tail5", ponta + Vector((0, -0.02, 0.06)), ponta + Vector((0, 0.06, -0.16)), 0.05, CALOR, TURQUESA,
        brilho=0.8)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_017(t, a):
    # Miragem Cortante (salto): cruza as lâminas no peito e se encolhe girando, como quem some (0-0,5), atravessa o
    # ar rodopiando (0,5-0,89) e reaparece abrindo as lâminas num corte duplo (0,89-1).
    cruzado = a.mescla({
        "Chest": [(a.X, 22)], "Head": [(a.X, 14)],
        "UpperArm.L": [(a.X, -60), (a.Y, 22)], "UpperArm.R": [(a.X, -60), (a.Y, -22)],
        "Forearm.L": [(a.X, -95)], "Forearm.R": [(a.X, -95)], "Hips_loc": (0, 0, -0.06),
    }, a.manto(0, 0, -20))
    if t < 0.5:
        k = a.suave(t / 0.4)
        return a.mescla(a.pesar(cruzado, k), {"Hips": [(a.Z, 180 * a.suave(t / 0.5))]})
    if t < 0.89:
        u = (t - 0.5) / 0.39
        return a.mescla(cruzado, {"Hips": [(a.Z, 180 + 540 * a.suave(u))]}, a.manto(u * math.tau * 2, 10, 30))
    u = (t - 0.89) / 0.11
    corte = a.mescla({
        "Chest": [(a.X, -8)], "UpperArm.L": [(a.X, -20), (a.Y, -100)], "UpperArm.R": [(a.X, -20), (a.Y, 100)],
        "Forearm.L": [(a.X, -5)], "Forearm.R": [(a.X, -5)],
    }, a.manto(0, 0, 20))
    return a.pesar(a.transicao(cruzado, corte, a.suave(u / 0.4)), 1 - a.suave((u - 0.5) / 0.5))


def clipe_018(t, a):
    # Reflexo Solar (projétil): vira de lado e gira as lâminas no alto juntando a luz (0-0,5), volta-se de frente e
    # aponta as duas lâminas para o alvo (0,5-0,7).
    if t < 0.5:
        k = a.suave(t / 0.45)
        giro = 30 * math.sin(t / 0.5 * math.tau * 1.5)
        return a.mescla({
            "Hips": [(a.Z, 40 * k)], "Chest": [(a.X, -10 * k)], "Head": [(a.Z, -30 * k)],
            "UpperArm.L": [(a.X, -150 * k), (a.Y, -30 * k + giro * k)], "UpperArm.R": [(a.X, -150 * k), (a.Y, 30 * k - giro * k)],
            "Forearm.L": [(a.X, -30 * k)], "Forearm.R": [(a.X, -30 * k)], "Hips_loc": (0, 0, 0.06 * k),
        }, a.manto(t * math.tau * 2, 6))
    u = a.suave((t - 0.5) / 0.14)
    aponta = a.mescla({
        "Hips": [(a.Z, 40 * (1 - u))], "Chest": [(a.X, -10 + 18 * u)], "Head": [(a.Z, -30 * (1 - u))],
        "UpperArm.L": [(a.X, -150 + 65 * u), (a.Y, -30 + 22 * u)], "UpperArm.R": [(a.X, -150 + 65 * u), (a.Y, 30 - 22 * u)],
        "Forearm.L": [(a.X, -30 * (1 - u))], "Forearm.R": [(a.X, -30 * (1 - u))],
        "Hips_loc": (0, 0.06 * u, 0.06 * (1 - u)),
    }, a.manto(0, 0, -20 * u))
    return a.pesar(aponta, 1 - a.suave((t - 0.7) / 0.3))


CLIPES = {"clipe_017": (36, clipe_017), "clipe_018": (24, clipe_018)}
