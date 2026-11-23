"""Braseonte: colosso de minério queimado, bípede robusto e curvado (Cinzas, Brasa + Pedra).

Concept (docs/design-teralume.md §2): tronco de pedra muito largo, placas vulcânicas pretas, brilho de magma entre os
segmentos da armadura, punhos pesados, pernas curtas e grossas. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com o Talhuno (ereto e retangular): curvado como um gorila, cabeça baixa e para
a frente, braços que quase tocam o chão com punhos enormes, chaminés vulcânicas nas costas. A pele é rocha avermelhada
cortada por fissuras de magma acesas; as placas pretas têm o magma saindo por baixo.
"""
import math

from mathutils import Vector

NOME = "Braseonte"
CORPO = "bipede"

# Paleta (sRGB). O vermelho-ferrugem vem da cor do Braseonte de primitivas; o laranja, da cor_detalhe dele.
ROCHA = (0.42, 0.17, 0.13)
ROCHA_ESCURA = (0.24, 0.11, 0.09)
BASALTO = (0.13, 0.11, 0.11)
BASALTO_CLARO = (0.22, 0.19, 0.18)
MAGMA = (1.00, 0.42, 0.08)
MAGMA_CLARO = (1.00, 0.78, 0.36)
PRETO = (0.04, 0.03, 0.03)

# Passo pesado de gorila: tronco quase sem balanço.
ANIM = {"ondulacao": 0.5}

NOS = [
    ("bacia", (0, 0.10, 1.05), 0.36, None),
    ("lombo", (0, -0.05, 1.35), 0.43, "bacia"),
    ("peito", (0, -0.22, 1.62), 0.52, "lombo"),
    ("cernelha", (0, -0.30, 1.86), 0.42, "peito"),
    ("pescoco", (0, -0.50, 1.82), 0.26, "cernelha"),
    ("cabeca", (0, -0.64, 1.76), 0.26, "pescoco"),
    ("focinho", (0, -0.84, 1.70), 0.18, "cabeca"),
    ("nariz", (0, -0.94, 1.66), 0.10, "focinho"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Braços longos e grossos; os punhos chegam perto do chão.
        (f"ombro.{lado}", (s * 0.66, -0.26, 1.80), 0.32, "peito"),
        (f"cotovelo.{lado}", (s * 0.82, -0.30, 1.30), 0.27, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.84, -0.42, 0.82), 0.25, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.86, -0.46, 0.52), 0.36, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.86, -0.58, 0.34), 0.26, f"pata_d.{lado}"),
        # Pernas curtas e grossas.
        (f"quadril.{lado}", (s * 0.32, 0.10, 0.96), 0.32, "bacia"),
        (f"joelho.{lado}", (s * 0.36, -0.02, 0.58), 0.28, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.36, 0.10, 0.20), 0.24, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.36, 0.02, 0.10), 0.25, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.36, -0.18, 0.09), 0.19, f"pata_t.{lado}"),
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
        if p.y < P["dedos_d.L"].y + 0.02:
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

    # Peito e costas em segmentos de basalto.
    placa("Peito1", "Chest", (0, -0.70, 1.80), (0.62, 0.14, 0.26), (-25, 0, 0))
    placa("Peito2", "Chest", (0, -0.66, 1.54), (0.70, 0.14, 0.24), (-15, 0, 3), BASALTO_CLARO)
    placa("Peito3", "Spine", (0, -0.52, 1.30), (0.60, 0.14, 0.22), (-5, 0, -3))
    placa("Costas1", "Chest", (0, 0.06, 2.12), (0.80, 0.50, 0.16), (25, 0, 0), BASALTO_CLARO)
    placa("Costas2", "Chest", (0, 0.24, 1.88), (0.86, 0.40, 0.16), (45, 0, 2))
    placa("Costas3", "Spine", (0, 0.34, 1.60), (0.78, 0.36, 0.16), (60, 0, -2), BASALTO_CLARO)
    # Chaminés vulcânicas nas costas, com a boca acesa.
    for i, (x, y, z, altura) in enumerate(((0.24, 0.10, 2.16, 0.40), (-0.26, 0.16, 2.10, 0.34), (0.0, 0.30, 2.02, 0.28))):
        topo = (x * 1.2, y + 0.16, z + altura)
        cone(f"Chamine{i}", "Chest", (x, y, z - 0.1), topo, 0.13, BASALTO, BASALTO_CLARO, segmentos=7, afinar=0.6)
        esfera(f"BocaChamine{i}", "Chest", (topo[0], topo[1], topo[2] - 0.01), 0.075, MAGMA_CLARO, (1.0, 1.0, 0.45),
            brilho=1.0)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Ombros de basalto empilhados, inclinados para fora.
        placa(f"Ombro.{lado}", f"UpperArm.{lado}", (s * 0.74, -0.24, 2.02), (0.50, 0.56, 0.20), (0, -20 * s, 0))
        placa(f"Ombro2.{lado}", f"UpperArm.{lado}", (s * 0.84, -0.26, 1.80), (0.30, 0.48, 0.18), (0, -32 * s, 0),
            BASALTO_CLARO)
        # Braçadeira de basalto no antebraço.
        placa(f"Bracadeira.{lado}", f"Forearm.{lado}", (s * 0.86, -0.38, 1.06), (0.46, 0.44, 0.26), (0, 0, 6 * s))
        # Olhos de magma, fundos sob a testa.
        esfera(f"Olho.{lado}", "Head", (s * 0.11, -0.86, 1.80), 0.04, MAGMA_CLARO, (1.3, 0.7, 0.7), brilho=1.0)
        # Nós dos punhos: três blocos de basalto.
        for i, dx in enumerate((-0.15, 0.0, 0.15)):
            caixa(f"No{i}.{lado}", f"Hand.{lado}", (s * 0.86 + dx, -0.80, 0.42), (0.13, 0.12, 0.15), BASALTO_CLARO,
                (0, 0, 0), None, 0.02, 1.0)
    # Testa de basalto e a boca de fornalha.
    placa("Testa", "Head", (0, -0.74, 1.92), (0.40, 0.24, 0.12), (-25, 0, 0))
    esfera("Boca", "Head", (0, -0.92, 1.62), 0.07, MAGMA, (1.6, 0.6, 0.45), brilho=1.0)
