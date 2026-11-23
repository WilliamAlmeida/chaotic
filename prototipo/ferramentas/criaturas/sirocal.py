"""Sirocal: corredor das dunas, bípede magro de pernas longas (Areia, Tempestade + Pedra).

Concept (docs/design-teralume.md §2): corpo muito magro, tiras de armadura de arenito varridas para trás, pernas
longas, crista aerodinâmica, cores dourada e amarelo-claro. Ficha: design/conteudo/criaturas-modelos.md.
Corredor de pé "de avestruz" (o joelho vai para a frente e o calcanhar fica alto, atrás), tronco inclinado para a
frente, véus atrás da cabeça e cauda fina com penacho, para não confundir com a Aerisca.
"""
from mathutils import Vector

NOME = "Sirocal"
CORPO = "bipede"

# Paleta (sRGB). O dourado é a cor do Sirocal de primitivas; o amarelo-claro, a cor_detalhe dele.
DOURADO = (0.84, 0.63, 0.24)
DOURADO_ESCURO = (0.58, 0.40, 0.14)
CLARO = (1.00, 0.94, 0.66)
BRANCO = (1.00, 0.99, 0.92)
VENTO = (0.62, 0.86, 0.92)
PRETO = (0.06, 0.04, 0.03)

# Corredor de pernas de avestruz: andar e correr com a passada própria (canela e pé fazem a passada, tronco firme).
ANIM = {"ondulacao": 0.7, "erguer_cauda": 1.0, "corrida": "avestruz"}

NOS = [
    ("bacia", (0, 0.18, 1.10), 0.18, None),
    ("lombo", (0, 0.00, 1.20), 0.17, "bacia"),
    ("peito", (0, -0.18, 1.32), 0.20, "lombo"),
    ("cernelha", (0, -0.28, 1.48), 0.17, "peito"),
    ("pescoco", (0, -0.36, 1.66), 0.11, "cernelha"),
    ("cabeca", (0, -0.44, 1.82), 0.15, "pescoco"),
    ("focinho", (0, -0.62, 1.80), 0.09, "cabeca"),
    ("nariz", (0, -0.74, 1.77), 0.05, "focinho"),
    ("cauda0", (0, 0.36, 1.12), 0.11, "bacia"),
    ("cauda1", (0, 0.62, 1.10), 0.08, "cauda0"),
    ("cauda2", (0, 0.88, 1.08), 0.06, "cauda1"),
    ("cauda3", (0, 1.12, 1.08), 0.045, "cauda2"),
    ("cauda4", (0, 1.32, 1.10), 0.035, "cauda3"),
    ("cauda5", (0, 1.48, 1.14), 0.025, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Braços finos e curtos.
        (f"ombro.{lado}", (s * 0.20, -0.24, 1.36), 0.08, "peito"),
        (f"cotovelo.{lado}", (s * 0.26, -0.20, 1.12), 0.06, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.26, -0.36, 0.98), 0.05, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.26, -0.42, 0.94), 0.055, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.26, -0.50, 0.90), 0.04, f"pata_d.{lado}"),
        # Pernas longas de corredor: joelho para a frente, calcanhar alto e para trás.
        (f"quadril.{lado}", (s * 0.16, 0.16, 1.04), 0.15, "bacia"),
        (f"joelho.{lado}", (s * 0.20, -0.10, 0.76), 0.10, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.20, 0.18, 0.36), 0.06, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.20, 0.08, 0.06), 0.065, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.20, -0.14, 0.05), 0.05, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Dourado, peito e garganta claros, canelas escuras e cauda clareando até a ponta."""
    base = osso.split(".")[0]
    cor = DOURADO
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.y < -0.3 or n.z < -0.4:
            cor = mistura(DOURADO, CLARO, max(-n.y, -n.z) - 0.3)  # peito e barriga claros
    elif osso == "Head":
        if n.z < -0.2:
            cor = CLARO
        if p.y < P["nariz"].y - 0.02:
            cor = DOURADO_ESCURO
    elif osso.startswith("Tail"):
        cor = mistura(DOURADO, CLARO, (int(osso[4]) - 1) / 4.0)
    elif base in ("Shin", "Foot", "Toe"):
        cor = mistura(DOURADO, DOURADO_ESCURO, (0.6 - p.z) / 0.4)
    return cor


def pecas(cone, esfera, P, caixa):
    # Crista aerodinâmica, varrida para trás a partir da testa.
    cone("Crista", "Head", (0, -0.52, 1.92), (0, -0.04, 2.16), 0.10, CLARO, BRANCO, 0.25)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Véus atrás da cabeça, longos e finos, que esvoaçam com o vento.
        cone(f"Veu.{lado}", "Head", (s * 0.10, -0.40, 1.88), (s * 0.30, 0.10, 2.02), 0.07, CLARO, VENTO, 0.25)
        cone(f"Veu2.{lado}", "Head", (s * 0.11, -0.38, 1.80), (s * 0.30, 0.04, 1.80), 0.05, CLARO, VENTO, 0.25)
        # Ombreiras de arenito, inclinadas para trás (tiras do concept).
        caixa(f"Ombreira.{lado}", "Chest", (s * 0.22, -0.20, 1.46), (0.10, 0.36, 0.05), CLARO, (-28, 0, 22 * s))
        # Tiras de armadura nas coxas.
        caixa(f"TiraCoxa.{lado}", f"Thigh.{lado}", (s * 0.24, -0.02, 0.92), (0.05, 0.30, 0.12), CLARO, (30, 0, 0))
        # Olhos grandes de corredor.
        esfera(f"Olho.{lado}", "Head", (s * 0.10, -0.55, 1.86), 0.04, BRANCO)
        esfera(f"Pupila.{lado}", "Head", (s * 0.115, -0.585, 1.862), 0.022, PRETO)
        # Garras: três dedos longos por pé, para a frente; uma garra pequena por mão.
        for i, dx in enumerate((-0.05, 0.0, 0.05)):
            t = P[f"dedos_t.{lado}"] + Vector((dx, -0.02, -0.01))
            cone(f"Garra{i}.{lado}", f"Toe.{lado}", t, t + Vector((dx * 0.6, -0.10, -0.03)), 0.022, DOURADO_ESCURO, CLARO,
                segmentos=6)
        m = P[f"dedos_d.{lado}"]
        cone(f"GarraMao.{lado}", f"Hand.{lado}", m, m + Vector((0, -0.06, -0.04)), 0.02, DOURADO_ESCURO, CLARO, segmentos=6)
    # Tiras de armadura no dorso, varridas para trás.
    for i, (y, z) in enumerate(((-0.28, 1.62), (-0.10, 1.40), (0.10, 1.32))):
        cone(f"TiraDorso{i}", "Chest" if y < -0.15 else "Spine", (0, y, z), (0, y + 0.30, z + 0.06), 0.06, CLARO, BRANCO, 0.3)
    # Penacho na ponta da cauda: três pontas em leque.
    ponta = P["cauda5"]
    for i, (dx, dz) in enumerate(((0.0, 0.10), (0.09, 0.04), (-0.09, 0.04))):
        cone(f"Penacho{i}", "Tail5", ponta, ponta + Vector((dx, 0.22, dz)), 0.045, CLARO, VENTO, 0.4)
