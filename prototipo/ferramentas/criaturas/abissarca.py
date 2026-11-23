"""Abissarca: guardião oceânico de casco, quadrúpede pesado como uma tartaruga (Marés, Maré + Pedra).

Concept (docs/design-teralume.md §2): tronco enorme coberto por casco, armadura aquática pesada, ombros largos,
patas curtas e fortes, placas do casco azul-escuras com bordas turquesa. Ficha: design/conteudo/criaturas-modelos.md.
O casco é a silhueta: uma cúpula larga que cobre o dorso, com borda turquesa, placas mais claras e cracas.
"""
import math

from mathutils import Vector

NOME = "Abissarca"

# Paleta (sRGB). O azul é a cor da Abissarca de primitivas; a borda turquesa, a cor_detalhe dela.
PELE = (0.27, 0.44, 0.58)
PELE_ESCURA = (0.15, 0.26, 0.38)
PELE_CLARA = (0.58, 0.74, 0.80)
CASCO = (0.09, 0.20, 0.46)
CASCO_CLARO = (0.16, 0.33, 0.66)
TURQUESA = (0.40, 0.92, 0.95)
CRACA = (0.86, 0.90, 0.86)
PRETO = (0.02, 0.04, 0.08)

# Tanque pesado: tronco firme, cauda curta e baixa; no Cântico só ergue a frente (o casco não deixa sentar).
ANIM = {"ondulacao": 0.4, "erguer_cauda": 0.3, "sentar": 0.3}

NOS = [
    ("bacia", (0, 0.45, 0.75), 0.42, None),
    ("lombo", (0, 0.05, 0.78), 0.45, "bacia"),
    ("peito", (0, -0.40, 0.78), 0.45, "lombo"),
    ("cernelha", (0, -0.72, 0.82), 0.36, "peito"),
    ("pescoco", (0, -0.98, 0.86), 0.26, "cernelha"),
    ("cabeca", (0, -1.20, 0.92), 0.27, "pescoco"),
    ("focinho", (0, -1.42, 0.86), 0.20, "cabeca"),
    ("nariz", (0, -1.56, 0.82), 0.14, "focinho"),
    ("cauda0", (0, 0.86, 0.70), 0.20, "bacia"),
    ("cauda1", (0, 1.04, 0.64), 0.16, "cauda0"),
    ("cauda2", (0, 1.18, 0.58), 0.13, "cauda1"),
    ("cauda3", (0, 1.29, 0.53), 0.10, "cauda2"),
    ("cauda4", (0, 1.37, 0.49), 0.08, "cauda3"),
    ("cauda5", (0, 1.43, 0.46), 0.06, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Patas curtas, grossas e bem afastadas (o casco é largo).
        (f"ombro.{lado}", (s * 0.46, -0.48, 0.56), 0.26, "peito"),
        (f"cotovelo.{lado}", (s * 0.56, -0.44, 0.36), 0.21, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.56, -0.52, 0.16), 0.18, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.57, -0.58, 0.09), 0.20, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.58, -0.73, 0.08), 0.15, f"pata_d.{lado}"),
        (f"quadril.{lado}", (s * 0.42, 0.45, 0.56), 0.28, "bacia"),
        (f"joelho.{lado}", (s * 0.53, 0.30, 0.38), 0.22, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.53, 0.56, 0.22), 0.17, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.53, 0.50, 0.09), 0.19, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.54, 0.36, 0.08), 0.15, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Pele azul-acinzentada, ventre claro com sulcos, patas escuras embaixo."""
    base = osso.split(".")[0]
    cor = PELE
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.z < -0.2:
            # Plastrão (ventre) claro, com sulcos transversais.
            cor = PELE_CLARA if (abs(p.y) % 0.24) > 0.03 else PELE
    elif osso == "Head":
        if n.z < -0.3:
            cor = mistura(PELE, PELE_CLARA, (-n.z - 0.3) / 0.4)
        if p.y < P["nariz"].y - 0.07:
            cor = PELE_ESCURA  # bico
    elif osso.startswith("Tail"):
        cor = mistura(PELE, PELE_ESCURA, (int(osso[4]) - 1) / 4.0)
    elif base in ("Forearm", "Hand", "Shin", "Foot", "Toe"):
        cor = mistura(PELE, PELE_ESCURA, (0.34 - p.z) / 0.22)
    return cor


# Cúpula do casco (elipsoide): centro, raio e achatamento.
CENTRO_CASCO = (0, 0.02, 1.00)
RAIO_CASCO = 0.96
ESCALA_CASCO = (0.84, 1.0, 0.52)


def _altura_casco(x, y):
    """Altura da superfície do casco no ponto (x, y), para pôr as cracas em cima dele."""
    rx, ry, rz = (RAIO_CASCO * e for e in ESCALA_CASCO)
    resto = 1 - (x / rx) ** 2 - ((y - CENTRO_CASCO[1]) / ry) ** 2
    return CENTRO_CASCO[2] + rz * math.sqrt(max(0.0, resto))


def pecas(cone, esfera, P, caixa=None):
    # Casco: cúpula larga sobre o dorso, com a borda turquesa saindo por baixo.
    esfera("Casco", "Spine", CENTRO_CASCO, RAIO_CASCO, CASCO, ESCALA_CASCO)
    esfera("BordaCasco", "Spine", (0, 0.02, 0.93), 0.98, TURQUESA, (0.87, 1.02, 0.17), brilho=0.8)
    # Placas mais claras no alto do casco: uma no meio e um anel de seis.
    esfera("PlacaCasco0", "Spine", (0, 0.02, 1.48), 0.30, CASCO_CLARO, (1.0, 1.1, 0.22))
    for i, (x, y, z, giro_x, giro_y) in enumerate(((0.40, -0.30, 1.34, 12, 28), (-0.40, -0.30, 1.34, 12, -28),
            (0.46, 0.20, 1.34, -12, 30), (-0.46, 0.20, 1.34, -12, -30), (0.0, -0.58, 1.30, 32, 0), (0.0, 0.62, 1.30, -32, 0))):
        esfera(f"PlacaCasco{i + 1}", "Spine", (x, y, z), 0.26, CASCO_CLARO, (1.0, 1.0, 0.22), (giro_x, giro_y, 0))
    # Cracas: grupinhos de cones baixos e claros sobre o casco.
    for i, (x, y) in enumerate(((0.50, -0.10), (0.44, -0.02), (0.54, 0.02), (-0.30, 0.48), (-0.22, 0.54),
            (-0.56, -0.30), (0.16, -0.66), (0.24, -0.62))):
        z = _altura_casco(x, y)
        cone(f"Craca{i}", "Spine", (x, y, z - 0.03), (x * 1.04, y * 1.04, z + 0.08), 0.055, CRACA, TURQUESA, segmentos=7)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Ombreiras: placas largas que cobrem o alto das patas da frente.
        esfera(f"Ombreira.{lado}", f"UpperArm.{lado}", (s * 0.56, -0.50, 0.66), 0.26, CASCO, (0.9, 1.0, 0.45), (0, -30 * s, 0))
        esfera(f"BordaOmbreira.{lado}", f"UpperArm.{lado}", (s * 0.56, -0.50, 0.62), 0.27, TURQUESA, (0.92, 1.02, 0.16),
            (0, -30 * s, 0), brilho=0.8)
        # Olhos pequenos e brilhantes, de bicho do fundo do mar.
        esfera(f"Olho.{lado}", "Head", (s * 0.17, -1.33, 0.98), 0.05, TURQUESA, brilho=1.0)
        esfera(f"Pupila.{lado}", "Head", (s * 0.19, -1.37, 0.985), 0.024, PRETO)
        # Unhas grossas: três por pata.
        for i, dx in enumerate((-0.08, 0.0, 0.08)):
            d = P[f"dedos_d.{lado}"] + Vector((dx, -0.10, -0.03))
            cone(f"UnhaD{i}.{lado}", f"Hand.{lado}", d, d + Vector((dx * 0.2, -0.07, -0.02)), 0.04, CRACA, TURQUESA,
                segmentos=6)
            t = P[f"dedos_t.{lado}"] + Vector((dx, -0.10, -0.03))
            cone(f"UnhaT{i}.{lado}", f"Toe.{lado}", t, t + Vector((dx * 0.2, -0.06, -0.02)), 0.038, CRACA, TURQUESA,
                segmentos=6)
    # Elmo: placa do casco que cobre o alto da cabeça, com borda turquesa.
    esfera("Elmo", "Head", (0, -1.18, 1.08), 0.27, CASCO, (0.95, 1.15, 0.45), (-12, 0, 0))
    esfera("BordaElmo", "Head", (0, -1.18, 1.04), 0.28, TURQUESA, (0.97, 1.17, 0.16), (-12, 0, 0), brilho=0.8)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_007(t, a):
    # Âncora Viva (salto): crava as quatro patas abertas e encolhe a cabeça (0-0,5), salta pesado com as patas
    # recolhidas como uma tartaruga (0,5-0,89) e cai de barriga, esmagando o chão (0,89-1).
    plantado = a.mescla(a.agachar(0.9), {
        "Neck": [(a.X, 18)], "Head": [(a.X, -12)], "UpperArm.L": [(a.Y, -12)], "UpperArm.R": [(a.Y, 12)],
        "Thigh.L": [(a.Y, -8)], "Thigh.R": [(a.Y, 8)], "Hips_loc": (0, 0, -0.16),
    }, a.cauda(0, 0, -10))
    if t < 0.5:
        return a.pesar(plantado, a.suave(t / 0.4))
    if t < 0.89:
        u = (t - 0.5) / 0.39
        ar = a.mescla(a.agachar(1.15), {
            "Hips": [(a.X, -16 + 30 * a.suave(u))], "Neck": [(a.X, 22)], "Head": [(a.X, -14)],
        }, a.cauda(0, 0, -16))
        return a.transicao(plantado, ar, a.suave(u / 0.2))
    impacto = a.mescla(a.agachar(1.0), {"Neck": [(a.X, 26)], "Head": [(a.X, -4)], "Hips_loc": (0, 0, -0.24)},
        a.cauda(0, 0, -6))
    u = (t - 0.89) / 0.11
    if u < 0.35:
        ar = a.mescla(a.agachar(1.15), {"Hips": [(a.X, 14)], "Neck": [(a.X, 22)], "Head": [(a.X, -14)]})
        return a.transicao(ar, impacto, a.suave(u / 0.35))
    return a.pesar(impacto, 1 - a.suave((u - 0.35) / 0.65))


def clipe_008(t, a):
    # Maré Baixa (área): recolhe-se no casco, patas e cabeça para dentro (0-0,5), e se abre de uma vez, patas
    # esticadas para os lados e cabeça para o alto, empurrando a água em volta (0,5-0,65); volta devagar.
    casco = a.mescla(a.agachar(1.1), {
        "Neck": [(a.X, 30)], "Head": [(a.X, 10)], "Hips_loc": (0, 0, -0.20),
    }, a.cauda(0, 0, -20))
    aberto = a.mescla(a.agachar(0.4), {
        "UpperArm.L": [(a.Y, -34)], "UpperArm.R": [(a.Y, 34)], "Thigh.L": [(a.Y, -26)], "Thigh.R": [(a.Y, 26)],
        "Neck": [(a.X, -22)], "Head": [(a.X, -16)], "Hips_loc": (0, 0, -0.04),
    }, a.cauda(0, 0, 18))
    if t < 0.5:
        k = a.suave(t / 0.42)
        return a.mescla(a.pesar(casco, k), {"Chest": [(a.Z, 3 * k * math.sin(t * math.tau * 8))]})
    if t < 0.62:
        return a.transicao(casco, aberto, a.suave((t - 0.5) / 0.12))
    return a.pesar(aberto, 1 - a.suave((t - 0.68) / 0.32))


CLIPES = {"clipe_007": (36, clipe_007), "clipe_008": (30, clipe_008)}
