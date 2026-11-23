"""Fumarel: felino quadrúpede de cinza (Cinzas, Brasa + Pedra). Ficha: design/conteudo/criaturas-modelos.md."""
from mathutils import Vector

NOME = "Fumarel"

# Paleta (sRGB). O cinza é a cor do Fumarel de primitivas; a brasa vem das barbatanas e dos chifres dele.
CINZA = (0.44, 0.42, 0.47)
CARVAO = (0.20, 0.19, 0.23)
CLARO = (0.63, 0.61, 0.66)
BRASA = (1.00, 0.52, 0.12)
BRASA_CLARA = (1.00, 0.84, 0.30)
BRASA_ESCURA = (0.78, 0.24, 0.08)
PRETO = (0.05, 0.04, 0.06)

NOS = [
    ("bacia", (0, 0.50, 0.95), 0.36, None),
    ("lombo", (0, 0.06, 0.96), 0.30, "bacia"),
    ("peito", (0, -0.40, 0.97), 0.42, "lombo"),
    ("cernelha", (0, -0.70, 1.08), 0.36, "peito"),
    ("pescoco", (0, -0.95, 1.26), 0.28, "cernelha"),
    ("cabeca", (0, -1.17, 1.42), 0.35, "pescoco"),
    ("focinho", (0, -1.45, 1.32), 0.20, "cabeca"),
    ("nariz", (0, -1.60, 1.28), 0.12, "focinho"),
    ("cauda0", (0, 0.85, 1.02), 0.16, "bacia"),
    ("cauda1", (0, 1.12, 1.00), 0.125, "cauda0"),
    ("cauda2", (0, 1.38, 1.08), 0.105, "cauda1"),
    ("cauda3", (0, 1.56, 1.26), 0.09, "cauda2"),
    ("cauda4", (0, 1.62, 1.50), 0.075, "cauda3"),
    ("cauda5", (0, 1.55, 1.72), 0.055, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.27, -0.48, 0.80), 0.22, "peito"),
        (f"cotovelo.{lado}", (s * 0.29, -0.36, 0.52), 0.16, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.29, -0.48, 0.22), 0.12, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.29, -0.58, 0.11), 0.14, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.29, -0.74, 0.09), 0.11, f"pata_d.{lado}"),
        (f"quadril.{lado}", (s * 0.27, 0.50, 0.78), 0.27, "bacia"),
        (f"joelho.{lado}", (s * 0.31, 0.26, 0.50), 0.18, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.30, 0.62, 0.33), 0.11, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.30, 0.52, 0.11), 0.13, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.30, 0.36, 0.09), 0.11, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Dorso de carvão, barriga e focinho claros, "meias" escuras e a ponta da cauda em brasa."""
    cor = CINZA
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.z < -0.25:
            cor = mistura(CINZA, CLARO, (-n.z - 0.25) / 0.45)  # barriga e peito claros
        elif n.z > 0.35 and abs(p.x) < 0.24:
            cor = mistura(CINZA, CARVAO, (0.24 - abs(p.x)) / 0.10)  # faixa de carvão no dorso
    elif osso == "Head":
        if p.y < -1.40 and p.z < 1.36:
            cor = mistura(CINZA, CLARO, (-1.40 - p.y) / 0.08)  # focinho claro
        elif n.z > 0.35 and abs(p.x) < 0.20:
            cor = mistura(CINZA, CARVAO, (0.20 - abs(p.x)) / 0.08)
        if p.y < P["nariz"].y - 0.03 and p.z > P["nariz"].z - 0.02:
            cor = PRETO  # ponta do nariz
    elif osso.startswith("Tail"):
        cor = mistura(CINZA, CARVAO, (int(osso[4]) - 1) / 2.0)
        cor = mistura(cor, BRASA_ESCURA, (p.z - 1.45) / 0.22)  # a ponta esquenta
        return cor, max(0.0, min(1.0, (p.z - 1.55) / 0.15))
    elif osso.split(".")[0] in ("Forearm", "Hand", "Shin", "Foot", "Toe", "UpperArm", "Thigh"):
        cor = mistura(CINZA, CARVAO, (0.42 - p.z) / 0.22)  # "meias" de carvão
    return cor


def pecas(cone, esfera, P, caixa=None):
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Chifres curvados para trás, no lugar das orelhas.
        cone(f"Chifre.{lado}", "Head", (s * 0.17, -1.12, 1.64), (s * 0.29, -0.82, 2.00), 0.085, BRASA, BRASA_CLARA,
            brilho=0.3)
        # Lâminas de brasa nos ombros (as "barbatanas" do Fumarel de primitivas).
        cone(f"LaminaOmbro.{lado}", "Chest", (s * 0.24, -0.60, 1.24), (s * 0.50, -0.16, 1.70), 0.17, BRASA, BRASA_CLARA, 0.35,
            brilho=0.35)
        # Olhos em brasa, com pupila em fenda.
        esfera(f"Olho.{lado}", "Head", (s * 0.165, -1.385, 1.50), 0.072, BRASA_CLARA, brilho=1.0)
        esfera(f"Pupila.{lado}", "Head", (s * 0.180, -1.443, 1.503), 0.034, PRETO, (0.45, 0.6, 1.25))
        # Tufos de pelo nas bochechas.
        cone(f"Tufo.{lado}", "Head", (s * 0.22, -1.22, 1.34), (s * 0.44, -1.06, 1.26), 0.09, CINZA, CARVAO, 0.5)
        # Garras em brasa: três por pata.
        for i, dx in enumerate((-0.055, 0.0, 0.055)):
            d = P[f"dedos_d.{lado}"] + Vector((dx, -0.05, -0.01))
            cone(f"GarraD{i}.{lado}", f"Hand.{lado}", d, d + Vector((dx * 0.3, -0.10, -0.045)), 0.022, BRASA, BRASA_CLARA,
                segmentos=6, brilho=0.6)
            t = P[f"dedos_t.{lado}"] + Vector((dx, -0.05, -0.01))
            cone(f"GarraT{i}.{lado}", f"Toe.{lado}", t, t + Vector((dx * 0.3, -0.09, -0.045)), 0.020, BRASA, BRASA_CLARA,
                segmentos=6, brilho=0.6)
    # Cristas de brasa no dorso, cada vez menores.
    cone("Crista1", "Chest", (0, -0.50, 1.30), (0, -0.22, 1.66), 0.12, BRASA_ESCURA, BRASA, 0.3, brilho=0.5)
    cone("Crista2", "Spine", (0, -0.10, 1.20), (0, 0.12, 1.46), 0.10, BRASA_ESCURA, BRASA, 0.3, brilho=0.5)
    cone("Crista3", "Hips", (0, 0.26, 1.22), (0, 0.44, 1.42), 0.08, BRASA_ESCURA, BRASA, 0.3, brilho=0.5)
    # Chama na ponta da cauda.
    cone("ChamaCauda", "Tail5", P["cauda5"] + Vector((0, 0.02, -0.05)), P["cauda5"] + Vector((0, -0.12, 0.38)), 0.11,
        BRASA, BRASA_CLARA, brilho=1.0)
