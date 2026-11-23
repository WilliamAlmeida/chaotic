"""Nacarim: oráculo marinho, místico flutuante como uma água-viva (Marés, Maré + Tempestade).

Concept (docs/design-teralume.md §2): corpo esguio flutuando, armadura de nácar, nós de pérola, apêndices em forma de
barbatana que ondulam, brilho ciano-claro. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta de água-viva: um capuz de nácar grande sobre a cabeça, tronco fino com pérolas no peito, véus longos que
descem do quadril em vez do "cone de sorvete" do Nacarim de primitivas, e barbatanas nos antebraços.
"""
import math

from mathutils import Vector

NOME = "Nacarim"
CORPO = "mistico"

# Paleta (sRGB). O azul-mar é a cor do Nacarim de primitivas; o branco-gelo, a cor_detalhe dele.
MAR = (0.30, 0.66, 0.78)
MAR_ESCURO = (0.15, 0.38, 0.52)
NACAR = (0.92, 0.90, 0.96)
NACAR_ROSA = (0.96, 0.82, 0.88)
NACAR_AZUL = (0.78, 0.90, 0.98)
CIANO = (0.55, 0.96, 1.00)
PRETO = (0.02, 0.05, 0.10)

NOS = [
    ("bacia", (0, 0.02, 1.02), 0.17, None),
    ("lombo", (0, 0.00, 1.20), 0.14, "bacia"),
    ("peito", (0, -0.02, 1.40), 0.19, "lombo"),
    ("cernelha", (0, 0.00, 1.58), 0.15, "peito"),
    ("pescoco", (0, -0.02, 1.70), 0.08, "cernelha"),
    ("cabeca", (0, -0.04, 1.84), 0.17, "pescoco"),
    ("focinho", (0, -0.18, 1.80), 0.10, "cabeca"),
    ("nariz", (0, -0.24, 1.77), 0.05, "focinho"),
    # Corpo afinando para baixo; os véus (peças) caem por fora dele.
    ("cauda0", (0, 0.02, 0.90), 0.16, "bacia"),
    ("cauda1", (0, 0.03, 0.77), 0.13, "cauda0"),
    ("cauda2", (0, 0.05, 0.65), 0.10, "cauda1"),
    ("cauda3", (0, 0.07, 0.54), 0.07, "cauda2"),
    ("cauda4", (0, 0.09, 0.45), 0.05, "cauda3"),
    ("cauda5", (0, 0.10, 0.38), 0.03, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.20, 0.00, 1.52), 0.07, "peito"),
        (f"cotovelo.{lado}", (s * 0.34, 0.02, 1.30), 0.055, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.40, -0.06, 1.10), 0.045, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.41, -0.08, 1.04), 0.055, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.42, -0.12, 0.98), 0.035, f"pata_d.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _nacar(p):
    """Brilho de madrepérola: o tom gira entre branco, rosa e azul conforme a posição."""
    k = 0.5 + 0.5 * math.sin(p.x * 9.0 + p.z * 7.0)
    return mistura(NACAR_ROSA, NACAR_AZUL, k)


def pintar(osso, p, n, P):
    """Armadura de nácar no tronco, pele azul-mar nos braços e no corpo de baixo, que clareia até o ciano na ponta."""
    base = osso.split(".")[0]
    if osso == "Head":
        return MAR if n.y < -0.4 else MAR_ESCURO
    if base in ("UpperArm", "Forearm", "Hand"):
        return MAR
    if osso.startswith("Tail"):
        i = int(osso[4])
        return mistura(MAR, CIANO, i / 5.0), max(0.0, min(0.6, (i - 2) / 4.0))
    return _nacar(p)


def pecas(cone, esfera, P, caixa=None):
    # Capuz de nácar sobre a cabeça (o "sino" da água-viva), com a borda ciano acesa.
    esfera("Capuz", "Head", (0, 0.02, 1.92), 0.26, NACAR, (1.0, 1.05, 0.62), (-15, 0, 0))
    esfera("BordaCapuz", "Head", (0, 0.02, 1.88), 0.27, CIANO, (1.0, 1.05, 0.30), (-15, 0, 0), brilho=0.6)
    # Pérolas no peito, em arco, levemente acesas.
    for i in range(5):
        angulo = (i - 2) * 0.42
        x, z = math.sin(angulo) * 0.15, 1.46 - abs(i - 2) * 0.04
        esfera(f"Perola{i}", "Chest", (x, -0.18 + abs(x) * 0.3, z), 0.04, NACAR, brilho=0.4)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Olhos grandes e escuros com brilho ciano.
        esfera(f"Olho.{lado}", "Head", (s * 0.08, -0.17, 1.86), 0.04, CIANO, brilho=0.8)
        esfera(f"Pupila.{lado}", "Head", (s * 0.09, -0.20, 1.862), 0.022, PRETO)
        # Barbatanas nos antebraços, longas e varridas para baixo e para trás.
        cone(f"BarbatanaBraco.{lado}", f"Forearm.{lado}", (s * 0.38, -0.02, 1.24), (s * 0.48, 0.26, 0.98), 0.11, MAR, CIANO,
            0.15, brilho=0.3)
        # Ombreiras de nácar.
        esfera(f"Ombreira.{lado}", "Chest", (s * 0.20, 0.0, 1.56), 0.09, NACAR, (1.2, 1.0, 0.6), (0, -25 * s, 0))
    # Véus: seis lâminas longas que caem do quadril em volta do corpo, cada uma presa a um osso do manto.
    for i in range(6):
        angulo = i / 6 * math.tau + 0.5
        x, y = math.cos(angulo) * 0.15, math.sin(angulo) * 0.15 + 0.03
        osso = "Tail1" if i % 2 else "Tail2"
        cone(f"Veu{i}", osso, (x, y, 0.94), (x * 2.2, y * 2.2 + 0.08, 0.36), 0.08, NACAR, CIANO, 0.18, brilho=0.4,
            ancorado=False)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_019(t, a):
    # Concha Ecoante (área): fecha os véus e os braços na frente do corpo como uma concha, encolhido (0-0,5), e se
    # abre de uma vez soltando a onda, braços e véus esticados para fora (0,5-0,62); volta a boiar.
    concha = a.mescla({
        "Spine": [(a.X, 16)], "Chest": [(a.X, 26)], "Head": [(a.X, 20)],
        "UpperArm.L": [(a.X, -55), (a.Y, 26)], "UpperArm.R": [(a.X, -55), (a.Y, -26)],
        "Forearm.L": [(a.X, -80)], "Forearm.R": [(a.X, -80)], "Hips_loc": (0, 0, -0.06),
    }, a.manto(0, 0, -50))
    aberto = a.mescla({
        "Chest": [(a.X, -14)], "Head": [(a.X, -12)],
        "UpperArm.L": [(a.X, -20), (a.Y, -110)], "UpperArm.R": [(a.X, -20), (a.Y, 110)],
        "Forearm.L": [(a.X, -6)], "Forearm.R": [(a.X, -6)], "Hips_loc": (0, 0, 0.12),
    }, a.manto(0, 12, 40))
    if t < 0.5:
        k = a.suave(t / 0.42)
        return a.mescla(a.pesar(concha, k), {"Chest": [(a.Y, 3 * k * math.sin(t * math.tau * 6))]})
    if t < 0.62:
        return a.transicao(concha, aberto, a.suave((t - 0.5) / 0.12))
    return a.mescla(a.pesar(aberto, 1 - a.suave((t - 0.66) / 0.34)), a.manto(t * math.tau * 2, 6))


def clipe_020(t, a):
    # Pérola Guia (projétil): junta as mãos em concha diante do peito (0-0,5) e estende a mão direita para o alvo,
    # soltando a pérola, enquanto a esquerda se abre (0,5-0,7).
    if t < 0.5:
        k = a.suave(t / 0.45)
        return a.mescla({
            "Chest": [(a.X, 10 * k)], "Head": [(a.X, 14 * k)],
            "UpperArm.L": [(a.X, -40 * k), (a.Y, 18 * k)], "UpperArm.R": [(a.X, -40 * k), (a.Y, -18 * k)],
            "Forearm.L": [(a.X, -80 * k)], "Forearm.R": [(a.X, -80 * k)],
        }, a.manto(t * math.tau, 5))
    u = a.suave((t - 0.5) / 0.2)
    solta = a.mescla({
        "Chest": [(a.X, 10 - 14 * u), (a.Z, 10 * u)], "Head": [(a.X, 14 - 18 * u)],
        "UpperArm.L": [(a.X, -40 + 20 * u), (a.Y, 18 - 70 * u)], "UpperArm.R": [(a.X, -40 - 55 * u), (a.Y, -18 + 26 * u)],
        "Forearm.L": [(a.X, -80 + 60 * u)], "Forearm.R": [(a.X, -80 + 80 * u)],
    }, a.manto(t * math.tau, 5, -15 * u))
    return a.pesar(solta, 1 - a.suave((t - 0.72) / 0.28))


CLIPES = {"clipe_019": (30, clipe_019), "clipe_020": (24, clipe_020)}
