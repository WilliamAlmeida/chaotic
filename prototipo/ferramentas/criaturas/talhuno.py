"""Talhuno: gigante mineral em volta de um núcleo denso, bípede robusto e monolítico (Rocha, Pedra).

Concept (docs/design-teralume.md §2): tronco retangular enorme, armadura de arenito em camadas, cabeça compacta
embutida entre os ombros, antebraços enormes, desenho mineral geométrico. Ficha: design/conteudo/criaturas-modelos.md.
O corpo liso por baixo é coberto de blocos (caixas de arestas duras); o núcleo brilha no peito.
"""
from mathutils import Vector

NOME = "Talhuno"
CORPO = "bipede"

# Paleta (sRGB). O cinza-terroso é a cor do Talhuno de primitivas; o arenito claro, a cor_detalhe dele.
PEDRA = (0.45, 0.40, 0.34)
PEDRA_ESCURA = (0.29, 0.26, 0.23)
ARENITO = (0.83, 0.73, 0.52)
ARENITO_ESCURO = (0.66, 0.56, 0.40)
NUCLEO = (1.00, 0.84, 0.48)
PRETO = (0.05, 0.04, 0.03)

# Passo pesado: tronco quase sem balanço.
ANIM = {"ondulacao": 0.4}

NOS = [
    ("bacia", (0, 0.02, 1.00), 0.34, None),
    ("lombo", (0, 0.02, 1.28), 0.40, "bacia"),
    ("peito", (0, 0.00, 1.60), 0.48, "lombo"),
    ("cernelha", (0, 0.02, 1.90), 0.40, "peito"),
    ("pescoco", (0, -0.04, 2.02), 0.24, "cernelha"),
    ("cabeca", (0, -0.12, 2.08), 0.24, "pescoco"),
    ("focinho", (0, -0.30, 2.04), 0.14, "cabeca"),
    ("nariz", (0, -0.38, 2.00), 0.08, "focinho"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Braços longos de gorila, antebraços e punhos enormes.
        (f"ombro.{lado}", (s * 0.64, 0.02, 1.88), 0.28, "peito"),
        (f"cotovelo.{lado}", (s * 0.80, 0.02, 1.42), 0.24, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.84, -0.06, 0.98), 0.27, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.86, -0.08, 0.78), 0.30, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.86, -0.14, 0.64), 0.22, f"pata_d.{lado}"),
        # Pernas curtas e grossas, pé chato.
        (f"quadril.{lado}", (s * 0.30, 0.02, 0.92), 0.30, "bacia"),
        (f"joelho.{lado}", (s * 0.34, -0.04, 0.54), 0.26, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.34, 0.04, 0.18), 0.22, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.34, -0.02, 0.10), 0.24, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.34, -0.22, 0.09), 0.18, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Pedra em camadas horizontais (faixas alternadas, como arenito), mais escura embaixo."""
    camada = int((p.z + 0.04) / 0.16) % 2
    cor = PEDRA if camada else mistura(PEDRA, PEDRA_ESCURA, 0.35)
    if osso == "Head":
        cor = PEDRA_ESCURA
    elif osso.split(".")[0] in ("Shin", "Foot", "Toe"):
        cor = mistura(cor, PEDRA_ESCURA, 0.5)
    return cor


def pecas(cone, esfera, P, caixa):
    # Tronco: placa do peito, laje das costas e a cinta da cintura, como blocos de arenito.
    caixa("PlacaPeito", "Chest", (0, -0.40, 1.66), (0.80, 0.16, 0.58), ARENITO_ESCURO, (-4, 0, 0))
    caixa("LajeCostas", "Chest", (0, 0.40, 1.66), (0.96, 0.22, 0.86), ARENITO_ESCURO, (6, 0, 0))
    caixa("Cinta", "Spine", (0, -0.02, 1.20), (0.86, 0.78, 0.18), PEDRA_ESCURA, (0, 0, 0), ARENITO_ESCURO)
    # Núcleo denso que brilha no meio do peito, com uma moldura de pedra.
    esfera("Nucleo", "Chest", (0, -0.49, 1.62), 0.13, NUCLEO, brilho=1.0)
    caixa("MolduraNucleo", "Chest", (0, -0.47, 1.62), (0.36, 0.06, 0.36), PEDRA_ESCURA, (0, 0, 45))
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Ombros em bloco, mais altos que a cabeça: a cabeça fica embutida entre eles.
        caixa(f"Ombro.{lado}", f"UpperArm.{lado}", (s * 0.68, 0.02, 2.04), (0.52, 0.58, 0.34), ARENITO_ESCURO,
            (0, -10 * s, 0))
        caixa(f"Ombro2.{lado}", f"UpperArm.{lado}", (s * 0.74, 0.02, 1.80), (0.44, 0.52, 0.20), PEDRA_ESCURA, (0, -14 * s, 0))
        # Antebraços blindados e punhos de bloco.
        caixa(f"Bracadeira.{lado}", f"Forearm.{lado}", (s * 0.83, -0.03, 1.20), (0.50, 0.50, 0.40), PEDRA_ESCURA,
            (0, 0, 0), ARENITO_ESCURO)
        caixa(f"Punho.{lado}", f"Hand.{lado}", (s * 0.86, -0.10, 0.72), (0.44, 0.46, 0.38), PEDRA_ESCURA, (0, 0, 0),
            ARENITO_ESCURO)
        # Joelheiras e pés em bloco.
        caixa(f"Joelheira.{lado}", f"Shin.{lado}", (s * 0.34, -0.22, 0.54), (0.32, 0.14, 0.32), ARENITO_ESCURO)
        caixa(f"Pe.{lado}", f"Toe.{lado}", (s * 0.34, -0.14, 0.08), (0.38, 0.42, 0.16), PEDRA_ESCURA, (0, 0, 0),
            ARENITO_ESCURO)
        # Olhos: duas frestas do mesmo brilho do núcleo, sob uma testa de bloco.
        esfera(f"Olho.{lado}", "Head", (s * 0.10, -0.33, 2.10), 0.045, NUCLEO, (1.4, 0.6, 0.6), brilho=1.0)
        caixa(f"Testa.{lado}", "Head", (s * 0.10, -0.30, 2.20), (0.18, 0.18, 0.10), ARENITO_ESCURO, (10, 0, 0))
    # Rachaduras do núcleo: três lascas que brilham saindo do centro do peito.
    centro = Vector((0, -0.50, 1.62))
    for i, direcao in enumerate(((0.26, 0, 0.16), (-0.26, 0, 0.16), (0, 0, -0.30))):
        cone(f"Rachadura{i}", "Chest", centro, centro + Vector(direcao), 0.03, NUCLEO, ARENITO, 0.3, segmentos=4,
            brilho=1.0, ancorado=False)
