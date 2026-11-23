"""Braseonte: colosso de minério queimado, gorila de pedra apoiado nos punhos (Cinzas, Brasa + Pedra).

Concept (docs/design-teralume.md §2): tronco de pedra muito largo, placas vulcânicas pretas, brilho de magma entre os
segmentos da armadura, punhos pesados, pernas curtas e grossas. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com o Talhuno (ereto e retangular): curvado como um gorila, cabeça baixa e para
a frente, braços que quase tocam o chão com punhos enormes, chaminés vulcânicas nas costas. A pele é rocha avermelhada
cortada por fissuras de magma acesas; as placas pretas têm o magma saindo por baixo.
"""
import math

from mathutils import Vector

NOME = "Braseonte"
CORPO = "gorila"

# Paleta (sRGB). O vermelho-ferrugem vem da cor do Braseonte de primitivas; o laranja, da cor_detalhe dele.
ROCHA = (0.42, 0.17, 0.13)
ROCHA_ESCURA = (0.24, 0.11, 0.09)
BASALTO = (0.13, 0.11, 0.11)
BASALTO_CLARO = (0.22, 0.19, 0.18)
MAGMA = (1.00, 0.42, 0.08)
MAGMA_CLARO = (1.00, 0.78, 0.36)
PRETO = (0.04, 0.03, 0.03)

NOS = [
    # Pose de quatro apoios: tronco inclinado para a frente, punhos no chão à frente dos pés.
    ("bacia", (0, 0.42, 0.98), 0.36, None),
    ("lombo", (0, 0.16, 1.20), 0.43, "bacia"),
    ("peito", (0, -0.16, 1.40), 0.52, "lombo"),
    ("cernelha", (0, -0.40, 1.52), 0.42, "peito"),
    ("pescoco", (0, -0.60, 1.50), 0.26, "cernelha"),
    ("cabeca", (0, -0.74, 1.46), 0.26, "pescoco"),
    ("focinho", (0, -0.94, 1.40), 0.18, "cabeca"),
    ("nariz", (0, -1.04, 1.36), 0.10, "focinho"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Braços longos e grossos até o chão.
        (f"ombro.{lado}", (s * 0.66, -0.36, 1.44), 0.32, "peito"),
        (f"cotovelo.{lado}", (s * 0.80, -0.52, 0.92), 0.27, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.80, -0.70, 0.44), 0.25, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.80, -0.74, 0.28), 0.32, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.80, -0.88, 0.20), 0.24, f"pata_d.{lado}"),
        # Pernas curtas e grossas.
        (f"quadril.{lado}", (s * 0.32, 0.42, 0.90), 0.32, "bacia"),
        (f"joelho.{lado}", (s * 0.38, 0.26, 0.54), 0.28, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.38, 0.40, 0.20), 0.24, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.38, 0.32, 0.10), 0.25, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.38, 0.12, 0.09), 0.19, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _fissura(p):
    """Fissuras de magma em faixas quase horizontais e tortas, que acompanham os anéis da malha (linhas cruzadas finas
    demais viram manchas, porque a cor é por vértice)."""
    return (p.z * 4.0 + 0.3 * math.sin(p.x * 7.0 + p.y * 5.0)) % 1.0 < 0.05


def pintar(osso, p, n, P):
    """Rocha avermelhada, mais escura embaixo, cortada por fissuras de magma acesas; nós dos punhos em brasa."""
    base = osso.split(".")[0]
    if base == "Hand":
        if p.y < P["dedos_d.L"].y + 0.02 and p.z > 0.12:
            return MAGMA, 1.0  # a frente dos punhos (Punho de Magma)
        return ROCHA_ESCURA
    if base in ("Hips", "Spine", "Chest", "Neck", "UpperArm", "Forearm", "Thigh") and abs(n.z) < 0.7 and _fissura(p):
        return MAGMA, 1.0
    cor = mistura(ROCHA, ROCHA_ESCURA, (0.9 - p.z) / 0.8)
    if osso == "Head":
        cor = ROCHA_ESCURA
    return cor


def pecas(cone, esfera, P, caixa):
    def placa(nome, osso, centro, tamanho, rotacao, cor=BASALTO):
        # Bloco de basalto chanfrado com o magma aparecendo só nas arestas: por dentro há um bloco aceso sem chanfro,
        # um pouco menor, que só fica à mostra onde o chanfro corta os cantos.
        caixa(nome, osso, centro, tamanho, cor, rotacao, None, 0.035, 1.0)
        dentro = tuple(max(0.02, t - 0.03) for t in tamanho)
        caixa("Magma" + nome, osso, centro, dentro, MAGMA, rotacao, None, 0.0, 0.0, brilho=1.0)

    # Peito (voltado para baixo e para a frente) e costas (voltadas para cima) em segmentos de basalto.
    placa("Peito1", "Chest", (0, -0.66, 1.26), (0.62, 0.14, 0.26), (-50, 0, 0))
    placa("Peito2", "Spine", (0, -0.36, 1.00), (0.66, 0.14, 0.24), (-55, 0, 3), BASALTO_CLARO)
    placa("Costas1", "Chest", (0, -0.30, 1.98), (0.80, 0.46, 0.16), (-20, 0, 0), BASALTO_CLARO)
    placa("Costas2", "Chest", (0, 0.06, 1.84), (0.86, 0.40, 0.16), (-36, 0, 2))
    placa("Costas3", "Spine", (0, 0.36, 1.58), (0.78, 0.38, 0.16), (-44, 0, -2), BASALTO_CLARO)
    placa("Costas4", "Hips", (0, 0.60, 1.30), (0.66, 0.34, 0.16), (-52, 0, 0))
    # Chaminés vulcânicas nas costas, com a boca acesa.
    for i, (x, y, z, altura) in enumerate(((0.24, -0.20, 1.96, 0.40), (-0.26, -0.02, 1.90, 0.34), (0.0, 0.22, 1.76, 0.28))):
        topo = (x * 1.2, y + 0.10, z + altura)
        cone(f"Chamine{i}", "Chest", (x, y, z - 0.1), topo, 0.13, BASALTO, BASALTO_CLARO, segmentos=7, afinar=0.6)
        esfera(f"BocaChamine{i}", "Chest", (topo[0], topo[1], topo[2] - 0.01), 0.075, MAGMA_CLARO, (1.0, 1.0, 0.45),
            brilho=1.0)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        ombro, cotovelo, pulso, punho = (P[f"{n}.{lado}"] for n in ("ombro", "cotovelo", "pulso", "pata_d"))
        # Ombros de basalto empilhados, inclinados para fora.
        placa(f"Ombro.{lado}", f"UpperArm.{lado}", ombro + Vector((s * 0.10, 0.02, 0.24)), (0.50, 0.56, 0.20), (-20, -20 * s, 0))
        placa(f"Ombro2.{lado}", f"UpperArm.{lado}", ombro + Vector((s * 0.26, -0.04, 0.02)), (0.22, 0.48, 0.30), (-18, -12 * s, 0),
            BASALTO_CLARO)
        # Braçadeira de basalto no antebraço.
        meio = cotovelo.lerp(pulso, 0.5)
        placa(f"Bracadeira.{lado}", f"Forearm.{lado}", meio + Vector((0, -0.04, 0)), (0.50, 0.46, 0.26), (20, 0, 6 * s))
        # Olhos de magma, fundos sob a testa.
        esfera(f"Olho.{lado}", "Head", P["focinho"] + Vector((s * 0.11, 0.06, 0.12)), 0.04, MAGMA_CLARO, (1.3, 0.7, 0.7),
            brilho=1.0)
        # Nós dos punhos: três blocos de basalto na frente do punho, no chão.
        for i, dx in enumerate((-0.15, 0.0, 0.15)):
            caixa(f"No{i}.{lado}", f"Hand.{lado}", punho + Vector((dx, -0.22, -0.10)), (0.13, 0.14, 0.16), BASALTO_CLARO,
                (0, 0, 0), None, 0.02, 1.0)
        # Joelheira.
        placa(f"Joelho.{lado}", f"Shin.{lado}", P[f"joelho.{lado}"] + Vector((0, -0.24, 0.0)), (0.34, 0.14, 0.30), (10, 0, 0))
    # Testa de basalto e a boca de fornalha.
    placa("Testa", "Head", P["cabeca"] + Vector((0, -0.06, 0.20)), (0.40, 0.26, 0.12), (-14, 0, 0))
    esfera("Boca", "Head", P["nariz"] + Vector((0, 0.02, -0.06)), 0.07, MAGMA, (1.6, 0.6, 0.45), brilho=1.0)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_003(t, a):
    # Levanta e recua o punho direito torcendo o tronco (0-0,5), avança em passadas com o punho armado (0,5-0,72),
    # solta o soco reto (0,72-0,85) e volta.
    tremor = 2.5 * math.sin(t * math.tau * 9)
    armado = a.mescla(a.em_pe(0.7), {
        "UpperArm.R": [(a.X, 55 + tremor), (a.Y, 12)], "Forearm.R": [(a.X, -85)],
        "UpperArm.L": [(a.X, 8), (a.Y, -10)], "Forearm.L": [(a.X, -75)],
        "Chest": [(a.Z, -26)], "Spine": [(a.Z, -10)], "Head": [(a.Z, 22)],
    })
    if t < 0.5:
        return a.pesar(armado, a.suave(t / 0.45))
    f = (t - 0.5) * 4 * math.tau
    passadas = a.mescla(a.passo_perna("L", f, 1.5), a.passo_perna("R", f + math.pi, 1.5),
        {"Hips_loc": (0, 0, -0.05 + 0.04 * abs(math.sin(f)))})
    if t < 0.72:
        return a.mescla(armado, a.pesar(passadas, a.suave((t - 0.5) / 0.06)))
    soco = a.mescla(a.em_pe(0.4), {
        "UpperArm.R": [(a.X, -74), (a.Y, -6)], "Forearm.R": [(a.X, -4)], "Hand.R": [(a.X, -10)],
        "UpperArm.L": [(a.X, 34)], "Forearm.L": [(a.X, -50)],
        "Chest": [(a.Z, 30), (a.X, 8)], "Spine": [(a.Z, 12)], "Head": [(a.Z, -24)],
        "Thigh.L": [(a.X, -24)], "Shin.L": [(a.X, 30)], "Thigh.R": [(a.X, 22)],
        "Hips_loc": (0, 0, -0.06),
    })
    if t < 0.9:
        return a.transicao(a.mescla(armado, passadas), soco, a.suave((t - 0.72) / 0.11))
    return a.pesar(soco, 1 - a.suave((t - 0.9) / 0.1))


def clipe_004(t, a):
    # Fica de pé e sobe os dois punhos (0-0,28), segura a erupção com os punhos tremendo no alto (0,28-0,42), desce os
    # dois no chão (0,42-0,5), fica cravado e se levanta (0,5-1).
    if t < 0.42:
        k = a.suave(t / 0.28)
        tremor = 5 * math.sin(t * math.tau * 14) * a.suave((t - 0.2) / 0.1)
        return a.mescla(a.em_pe(k), {
            "UpperArm.L": [(a.X, -155 * k + tremor), (a.Y, -12 * k)], "UpperArm.R": [(a.X, -155 * k - tremor), (a.Y, 12 * k)],
            "Forearm.L": [(a.X, -40 * k)], "Forearm.R": [(a.X, -40 * k)],
            "Chest": [(a.X, -10 * k)], "Hips_loc": (0, 0, 0.03 * k),
        })
    cravado = {
        "Hips": [(a.X, 10)], "Chest": [(a.X, 10)], "Head": [(a.X, -18)],
        "UpperArm.L": [(a.X, 16), (a.Y, 8)], "UpperArm.R": [(a.X, 16), (a.Y, -8)],
        "Forearm.L": [(a.X, -12)], "Forearm.R": [(a.X, -12)],
        "Thigh.L": [(a.X, -34)], "Thigh.R": [(a.X, -34)], "Shin.L": [(a.X, 50)], "Shin.R": [(a.X, 50)],
        "Hips_loc": (0, 0, -0.20),
    }
    if t < 0.5:
        alto = a.mescla(a.em_pe(1.0), {
            "UpperArm.L": [(a.X, -155), (a.Y, -12)], "UpperArm.R": [(a.X, -155), (a.Y, 12)],
            "Forearm.L": [(a.X, -40)], "Forearm.R": [(a.X, -40)], "Chest": [(a.X, -10)], "Hips_loc": (0, 0, 0.03),
        })
        k = (t - 0.42) / 0.08
        return a.transicao(alto, cravado, k * k)  # acelera até bater
    return a.pesar(cravado, 1 - a.suave((t - 0.68) / 0.32))


CLIPES = {"clipe_003": (30, clipe_003), "clipe_004": (36, clipe_004)}
