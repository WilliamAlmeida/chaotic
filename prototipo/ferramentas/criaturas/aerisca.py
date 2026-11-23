"""Aerisca: ave de rapina das dunas que caça planando nas correntes quentes (Areia, Tempestade + Pedra).

Ficha: design/conteudo/criaturas-modelos.md. Esqueleto de ave: os ossos dos braços são as asas (abertas para os
lados, com as penas presas a eles), as pernas são de ave (coxa curta, tarso longo, garras) e a cauda é um leque de
penas. Ave de verdade, para não confundir com o Sirocal (corredor de pernas longas, sem asas).
"""
from mathutils import Vector

NOME = "Aerisca"
CORPO = "ave"

# Paleta (sRGB). O dourado é a cor da Aerisca de primitivas; o creme, a cor_detalhe dela. Pontas das asas escuras e
# faixas azul-tempestade nas penas grandes.
DOURADO = (0.85, 0.64, 0.25)
DOURADO_ESCURO = (0.55, 0.38, 0.14)
CREME = (1.00, 0.95, 0.69)
PENA_ESCURA = (0.34, 0.24, 0.12)
TEMPESTADE = (0.42, 0.62, 0.86)
BICO = (0.98, 0.80, 0.30)
GARRA = (0.20, 0.16, 0.12)
PRETO = (0.04, 0.03, 0.02)

NOS = [
    ("bacia", (0, 0.16, 0.92), 0.18, None),
    ("lombo", (0, 0.00, 1.02), 0.21, "bacia"),
    ("peito", (0, -0.16, 1.14), 0.24, "lombo"),
    ("cernelha", (0, -0.26, 1.28), 0.19, "peito"),
    ("pescoco", (0, -0.34, 1.42), 0.12, "cernelha"),
    ("cabeca", (0, -0.40, 1.54), 0.14, "pescoco"),
    ("focinho", (0, -0.54, 1.52), 0.08, "cabeca"),
    ("nariz", (0, -0.61, 1.49), 0.045, "focinho"),
    ("cauda0", (0, 0.30, 0.90), 0.10, "bacia"),
    ("cauda1", (0, 0.42, 0.88), 0.08, "cauda0"),
    ("cauda2", (0, 0.53, 0.86), 0.065, "cauda1"),
    ("cauda3", (0, 0.63, 0.84), 0.05, "cauda2"),
    ("cauda4", (0, 0.72, 0.82), 0.04, "cauda3"),
    ("cauda5", (0, 0.80, 0.80), 0.03, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Asas abertas para os lados, um pouco para trás e para cima.
        (f"ombro.{lado}", (s * 0.20, -0.20, 1.28), 0.09, "cernelha"),
        (f"cotovelo.{lado}", (s * 0.52, -0.14, 1.34), 0.065, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.86, -0.08, 1.36), 0.045, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.94, -0.06, 1.36), 0.04, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 1.06, -0.04, 1.35), 0.03, f"pata_d.{lado}"),
        # Pernas de ave: coxa curta, tarso longo e fino, pé com garras.
        (f"quadril.{lado}", (s * 0.12, 0.10, 0.84), 0.10, "bacia"),
        (f"joelho.{lado}", (s * 0.14, -0.02, 0.62), 0.075, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.14, 0.06, 0.36), 0.04, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.14, 0.00, 0.09), 0.045, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.14, -0.12, 0.07), 0.03, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Dorso dourado, peito creme com pintas, cabeça clara com a "máscara" escura nos olhos e tarsos amarelos."""
    base = osso.split(".")[0]
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.y < -0.3 or n.z < -0.4:
            # Peito creme com pintas douradas.
            return DOURADO if (abs(p.x * 30) % 1.0 < 0.18 and abs(p.z * 22) % 1.0 < 0.3) else CREME
        return DOURADO
    if osso == "Head":
        return CREME if n.z < 0.2 else DOURADO
    if base in ("Shin", "Foot", "Toe"):
        return BICO
    if base in ("UpperArm", "Forearm", "Hand"):
        return mistura(DOURADO, PENA_ESCURA, abs(p.x) - 0.5)
    if osso.startswith("Tail"):
        return DOURADO_ESCURO
    return DOURADO


def pecas(cone, esfera, P, caixa=None):
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Penas das asas: cobertura curta perto do corpo e rêmiges longas na ponta, todas varridas para trás.
        for i in range(7):
            k = i / 6.0
            x = s * (0.24 + 0.80 * k)
            osso = f"UpperArm.{lado}" if k < 0.35 else (f"Forearm.{lado}" if k < 0.75 else f"Hand.{lado}")
            comprimento = 0.34 + 0.30 * k
            base = (x, -0.18 + 0.12 * k, 1.31 + 0.05 * k)
            ponta = (x + s * 0.10 * k, base[1] + comprimento, base[2] - 0.04)
            cor_ponta = PENA_ESCURA if k > 0.5 else TEMPESTADE
            cone(f"Pena{i}.{lado}", osso, base, ponta, 0.09 + 0.02 * k, DOURADO, cor_ponta, 0.18, lamina=(0, 0, 1))
        # Rêmiges da ponta, abertas como dedos.
        for i, (dx, dy) in enumerate(((0.16, 0.10), (0.12, 0.22), (0.04, 0.30))):
            base = P[f"dedos_d.{lado}"] + Vector((-s * 0.04, 0.0, 0.0))
            cone(f"Remige{i}.{lado}", f"Hand.{lado}", base, base + Vector((s * dx, dy, -0.02)), 0.05, DOURADO, PENA_ESCURA,
                0.2, lamina=(0, 0, 1))
        # Olhos de águia, amarelos, sob uma sobrancelha escura.
        esfera(f"Olho.{lado}", "Head", (s * 0.08, -0.49, 1.58), 0.03, BICO, brilho=0.4)
        esfera(f"Pupila.{lado}", "Head", (s * 0.092, -0.51, 1.582), 0.016, PRETO)
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.04, -0.47, 1.63), (s * 0.13, -0.40, 1.62), 0.03, DOURADO_ESCURO,
            PENA_ESCURA, 0.4)
        # Garras: três para a frente e uma para trás.
        for i, dx in enumerate((-0.05, 0.0, 0.05)):
            d = P[f"dedos_t.{lado}"] + Vector((dx, -0.02, -0.01))
            cone(f"Garra{i}.{lado}", f"Toe.{lado}", d, d + Vector((dx * 0.6, -0.08, -0.04)), 0.02, GARRA, PRETO, segmentos=6)
        t = P[f"pata_t.{lado}"]
        cone(f"GarraTras.{lado}", f"Foot.{lado}", t, t + Vector((0, 0.08, -0.04)), 0.018, GARRA, PRETO, segmentos=6)
        # Crista de penas atrás da cabeça.
        cone(f"Crista.{lado}", "Head", (s * 0.05, -0.34, 1.62), (s * 0.10, -0.12, 1.70), 0.05, DOURADO, TEMPESTADE, 0.25)
    # Bico curvo de rapina.
    nariz = P["nariz"]
    cone("Bico", "Head", P["focinho"] + Vector((0, -0.02, 0.02)), nariz + Vector((0, -0.08, -0.06)), 0.06, BICO, PENA_ESCURA,
        segmentos=8)
    # Leque da cauda: cinco penas largas.
    for i in range(5):
        dx = (i - 2) * 0.06
        base = P["cauda3"]
        cone(f"PenaCauda{i}", "Tail3", base, base + Vector((dx * 2.2, 0.34, -0.06)), 0.07, DOURADO, TEMPESTADE, 0.2,
            lamina=(0, 0, 1))
