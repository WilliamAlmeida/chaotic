"""Prismolito: construto cristalino, místico flutuante e geométrico (Rocha, Pedra + Tempestade).

Concept (docs/design-teralume.md §2): corpo de pedra facetada, fragmentos de prisma em volta dos ombros, núcleo de
cristal ciano luminoso, silhueta geométrica e simétrica. Ficha: design/conteudo/criaturas-modelos.md.
É o único "geométrico" do elenco: o corpo liso por baixo é coberto de placas chanfradas em ângulo, a cabeça é um
octaedro, o corpo de baixo termina numa ponta de cristal, e os prismas dos ombros crescem presos a eles (nada solto).
"""
import math

from mathutils import Vector

NOME = "Prismolito"
CORPO = "mistico"

# Paleta (sRGB). O lilás-pedra é a cor do Prismolito de primitivas; o ciano-gelo, a cor_detalhe dele.
PEDRA = (0.47, 0.44, 0.56)
PEDRA_ESCURA = (0.30, 0.28, 0.38)
PEDRA_CLARA = (0.62, 0.59, 0.72)
CRISTAL = (0.62, 0.90, 1.00)
CRISTAL_CLARO = (0.86, 0.98, 1.00)
VIOLETA = (0.66, 0.52, 0.96)
PRETO = (0.04, 0.04, 0.08)

NOS = [
    ("bacia", (0, 0.02, 1.00), 0.21, None),
    ("lombo", (0, 0.00, 1.18), 0.19, "bacia"),
    ("peito", (0, -0.02, 1.40), 0.25, "lombo"),
    ("cernelha", (0, 0.00, 1.60), 0.21, "peito"),
    ("pescoco", (0, -0.02, 1.72), 0.09, "cernelha"),
    ("cabeca", (0, -0.04, 1.86), 0.13, "pescoco"),
    ("focinho", (0, -0.14, 1.84), 0.08, "cabeca"),
    ("nariz", (0, -0.20, 1.82), 0.04, "focinho"),
    ("cauda0", (0, 0.02, 0.88), 0.20, "bacia"),
    ("cauda1", (0, 0.02, 0.76), 0.16, "cauda0"),
    ("cauda2", (0, 0.02, 0.64), 0.12, "cauda1"),
    ("cauda3", (0, 0.02, 0.53), 0.08, "cauda2"),
    ("cauda4", (0, 0.02, 0.44), 0.05, "cauda3"),
    ("cauda5", (0, 0.02, 0.37), 0.03, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.26, 0.00, 1.54), 0.10, "peito"),
        (f"cotovelo.{lado}", (s * 0.40, 0.02, 1.30), 0.07, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.46, -0.06, 1.08), 0.06, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.47, -0.08, 1.02), 0.07, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.48, -0.13, 0.96), 0.05, f"pata_d.{lado}"),
    ]


def pintar(osso, p, n, P):
    """Pedra lilás, mais escura embaixo; a ponta do corpo vira cristal aceso."""
    if osso.startswith("Tail"):
        i = int(osso[4])
        if i >= 3:
            return CRISTAL, 0.5
        return PEDRA_ESCURA
    if osso == "Head":
        return PEDRA_ESCURA
    return PEDRA


def pecas(cone, esfera, P, caixa):
    def placa(nome, osso, centro, tamanho, rotacao, cor=PEDRA):
        caixa(nome, osso, centro, tamanho, cor, rotacao, None, 0.025, 1.0)

    # Tronco facetado: placas em ângulo no peito e nas costas, deixando uma janela para o núcleo.
    placa("PeitoAlto", "Chest", (0, -0.20, 1.56), (0.46, 0.10, 0.18), (-20, 0, 0), PEDRA_CLARA)
    placa("PeitoDir", "Chest", (-0.17, -0.20, 1.38), (0.16, 0.10, 0.26), (0, 0, -18))
    placa("PeitoEsq", "Chest", (0.17, -0.20, 1.38), (0.16, 0.10, 0.26), (0, 0, 18))
    placa("PeitoBaixo", "Spine", (0, -0.17, 1.20), (0.34, 0.10, 0.14), (15, 0, 0), PEDRA_CLARA)
    placa("Costas", "Chest", (0, 0.20, 1.44), (0.46, 0.10, 0.40), (12, 0, 0), PEDRA_ESCURA)
    # Cintura e corpo de baixo: anéis de placas em volta (frente, costas e lados), cada vez mais estreitos, para o
    # corpo liso não aparecer.
    for i, (osso, z, largura, altura) in enumerate((("Spine", 1.13, 0.40, 0.16), ("Hips", 0.98, 0.44, 0.14),
            ("Tail1", 0.84, 0.40, 0.14), ("Tail2", 0.70, 0.32, 0.14), ("Tail3", 0.58, 0.22, 0.12))):
        cor = PEDRA_CLARA if i % 2 else PEDRA
        giro = 45 if i % 2 else 0  # anéis alternados giram 45 graus, como facetas
        placa(f"Anel{i}", osso, (0, 0.01, z), (largura, largura, altura), (0, 0, giro), cor)
    # Núcleo de cristal ciano, aceso.
    esfera("Nucleo", "Chest", (0, -0.20, 1.38), 0.08, CRISTAL_CLARO, (1.0, 0.6, 1.0), (0, 0, 45), brilho=1.0)
    # Cabeça em octaedro: duas pirâmides de 4 lados, uma para cima e outra para baixo, com o olho em fresta.
    centro = P["cabeca"] + Vector((0, -0.02, 0.02))
    cone("OctaCima", "Head", centro, centro + Vector((0, 0, 0.24)), 0.15, PEDRA, PEDRA_CLARA, segmentos=4, ancorado=False)
    cone("OctaBaixo", "Head", centro, centro + Vector((0, 0, -0.18)), 0.15, PEDRA, PEDRA_ESCURA, segmentos=4, ancorado=False)
    esfera("Olho", "Head", centro + Vector((0, -0.12, 0.03)), 0.04, CRISTAL_CLARO, (2.2, 0.6, 0.6), brilho=1.0)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Prismas crescendo dos ombros em leque (os "fragmentos" do concept, presos ao ombro).
        for i, (dx, dy, altura, raio) in enumerate(((0.06, 0.02, 0.34, 0.07), (0.16, 0.06, 0.26, 0.06),
                (0.02, 0.10, 0.22, 0.05))):
            base = (s * (0.28 + dx * 0.3), dy, 1.62)
            cone(f"Prisma{i}.{lado}", f"UpperArm.{lado}", base, (s * (0.30 + dx), dy + 0.04, 1.62 + altura), raio,
                CRISTAL, CRISTAL_CLARO, segmentos=5, brilho=0.45)
        # Ombreira e braçadeira facetadas.
        placa(f"Ombreira.{lado}", f"UpperArm.{lado}", (s * 0.30, 0.0, 1.58), (0.18, 0.22, 0.08), (0, -25 * s, 0), PEDRA_CLARA)
        placa(f"Bracadeira.{lado}", f"Forearm.{lado}", (s * 0.43, -0.02, 1.20), (0.12, 0.12, 0.16), (0, 0, 10 * s))
        # Mãos: um cristal violeta em cada palma.
        cone(f"CristalMao.{lado}", f"Hand.{lado}", P[f"pata_d.{lado}"], P[f"dedos_d.{lado}"] + Vector((0, -0.04, -0.06)),
            0.05, VIOLETA, CRISTAL_CLARO, segmentos=5, brilho=0.6)
    # Ponta do corpo: um cristal longo, aceso.
    ponta = P["cauda5"]
    cone("CristalBase", "Tail5", ponta + Vector((0, 0, 0.10)), ponta + Vector((0, 0, -0.20)), 0.08, CRISTAL, CRISTAL_CLARO,
        segmentos=5, brilho=0.8)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_023(t, a):
    # Feixe Refratado (projétil): gira meia volta e volta, recolhendo os braços, até as faces se alinharem (0-0,5),
    # e junta os dois braços apontados para o alvo, recuando com o disparo (0,5-0,66).
    if t < 0.5:
        k = a.suave(t / 0.45)
        return a.mescla({
            "Hips": [(a.Z, 360 * a.suave(t / 0.5))], "Chest": [(a.X, 8 * k)],
            "UpperArm.L": [(a.X, -20 * k), (a.Y, 20 * k)], "UpperArm.R": [(a.X, -20 * k), (a.Y, -20 * k)],
            "Forearm.L": [(a.X, -70 * k)], "Forearm.R": [(a.X, -70 * k)], "Hips_loc": (0, 0, 0.05 * k),
        }, a.manto(0, 0, 0))
    u = a.suave((t - 0.5) / 0.14)
    disparo = {
        "Chest": [(a.X, 8 - 14 * u)], "UpperArm.L": [(a.X, -20 - 70 * u), (a.Y, 20 - 12 * u)],
        "UpperArm.R": [(a.X, -20 - 70 * u), (a.Y, -20 + 12 * u)],
        "Forearm.L": [(a.X, -70 * (1 - u))], "Forearm.R": [(a.X, -70 * (1 - u))],
        "Hips_loc": (0, 0.10 * u, 0.05),
    }
    return a.pesar(disparo, 1 - a.suave((t - 0.68) / 0.32))


def clipe_024(t, a):
    # Prisma Fincado (área): sobe com os braços juntos acima da cabeça, formando a ponta do cristal (0-0,42), desce
    # de uma vez cravando os braços no chão à frente (0,42-0,5), fica fincado e se ergue.
    alto = {"Chest": [(a.X, -10)], "UpperArm.L": [(a.X, -170), (a.Y, 10)], "UpperArm.R": [(a.X, -170), (a.Y, -10)],
        "Forearm.L": [(a.X, -10)], "Forearm.R": [(a.X, -10)], "Hips_loc": (0, 0, 0.26)}
    fincado = {"Spine": [(a.X, 20)], "Chest": [(a.X, 34)], "Head": [(a.X, 10)],
        "UpperArm.L": [(a.X, -50), (a.Y, 8)], "UpperArm.R": [(a.X, -50), (a.Y, -8)],
        "Hips_loc": (0, 0, -0.14)}
    if t < 0.42:
        return a.pesar(alto, a.suave(t / 0.36))
    if t < 0.5:
        k = (t - 0.42) / 0.08
        return a.transicao(alto, fincado, k * k)
    return a.pesar(fincado, 1 - a.suave((t - 0.66) / 0.34))


CLIPES = {"clipe_023": (24, clipe_023), "clipe_024": (30, clipe_024)}
