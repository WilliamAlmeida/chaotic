"""Sirocal: caçador das dunas que corre com o vento, bípede no estilo velociraptor (Areia, Tempestade + Pedra).

Concept (docs/design-teralume.md §2): corpo muito magro, tiras de armadura de arenito varridas para trás, pernas
longas, crista aerodinâmica, dourado e amarelo-claro. Ficha: design/conteudo/criaturas-modelos.md.
Corpo horizontal de raptor: cabeça comprida à frente, cauda rígida atrás como contrapeso, braços curtos com garras,
pernas dobradas de corredor com a garra em foice, e penas (crista, braços e ponta da cauda) varridas para trás.
Versão 2 (frente H2b, 2026-12-19): crista de penas em camadas com as pontas cor de vento, babados de penas nas
bochechas e gola de penas na nuca (dão largura de frente), narinas, maxilar com dentes dos dois lados, ombreiras e
tiras de arenito chanfradas e inclinadas para trás, marcas de vento acesas nos flancos, asinhas de penas em duas
camadas, peitoral, caneleira e esporão no joelho, anéis escuros na cauda e leque de penas duplo na ponta.
"""
import math

from mathutils import Vector

NOME = "Sirocal"
CORPO = "raptor"

# Paleta (sRGB). O dourado é a cor do Sirocal de primitivas; o amarelo-claro, a cor_detalhe dele.
DOURADO = (0.84, 0.63, 0.24)
DOURADO_ESCURO = (0.58, 0.40, 0.14)
CLARO = (1.00, 0.94, 0.66)
BRANCO = (1.00, 0.99, 0.92)
VENTO = (0.62, 0.86, 0.92)
PRETO = (0.06, 0.04, 0.03)
VENTO_FORTE = (0.40, 0.84, 0.95)
ARENITO = (0.93, 0.82, 0.58)
ARENITO_ESCURO = (0.72, 0.58, 0.36)
OCO = (0.22, 0.10, 0.06)

# Cauda rígida: balança pouco e fica reta.
ANIM = {"erguer_cauda": 0.6}

NOS = [
    ("bacia", (0, 0.10, 1.02), 0.19, None),
    ("lombo", (0, -0.12, 1.06), 0.20, "bacia"),
    ("peito", (0, -0.36, 1.10), 0.21, "lombo"),
    ("cernelha", (0, -0.56, 1.18), 0.16, "peito"),
    ("pescoco", (0, -0.72, 1.34), 0.11, "cernelha"),
    ("cabeca", (0, -0.86, 1.48), 0.14, "pescoco"),
    ("focinho", (0, -1.08, 1.44), 0.095, "cabeca"),
    ("nariz", (0, -1.22, 1.41), 0.055, "focinho"),
    ("cauda0", (0, 0.34, 1.02), 0.13, "bacia"),
    ("cauda1", (0, 0.62, 1.02), 0.10, "cauda0"),
    ("cauda2", (0, 0.90, 1.03), 0.075, "cauda1"),
    ("cauda3", (0, 1.16, 1.05), 0.055, "cauda2"),
    ("cauda4", (0, 1.40, 1.07), 0.04, "cauda3"),
    ("cauda5", (0, 1.62, 1.09), 0.025, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Braços curtos, dobrados junto ao peito.
        (f"ombro.{lado}", (s * 0.17, -0.44, 1.00), 0.07, "peito"),
        (f"cotovelo.{lado}", (s * 0.20, -0.38, 0.82), 0.055, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.20, -0.54, 0.74), 0.045, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.20, -0.60, 0.71), 0.05, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.20, -0.68, 0.66), 0.035, f"pata_d.{lado}"),
        # Pernas de corredor: joelho à frente, calcanhar alto atrás, apoio nos dedos.
        (f"quadril.{lado}", (s * 0.17, 0.08, 0.96), 0.16, "bacia"),
        (f"joelho.{lado}", (s * 0.20, -0.14, 0.68), 0.11, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.20, 0.12, 0.36), 0.065, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.20, 0.04, 0.07), 0.07, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.20, -0.18, 0.05), 0.05, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Dourado com listras escuras no dorso (como um predador de emboscada), ventre claro e canelas escuras."""
    base = osso.split(".")[0]
    if osso.startswith("Tail") and (p.y * 6.0) % 1.0 < 0.2 and n.z > -0.3:
        return DOURADO_ESCURO  # anéis escuros na cauda
    if osso in ("Hips", "Spine", "Chest", "Neck") or osso.startswith("Tail"):
        if n.z < -0.3:
            return CLARO
        if n.z > 0.2 and (p.y * 5.5) % 1.0 < 0.22:
            return DOURADO_ESCURO
        # Marcas de vento acesas nos flancos: três riscos curvos varridos para trás.
        if abs(n.x) > 0.55 and osso in ("Chest", "Spine") and abs(math.sin(p.y * 12.0 + p.z * 9.0)) < 0.3 \
                and 0.95 < p.z < 1.22:
            return VENTO_FORTE, 0.7
        return DOURADO
    if osso == "Head":
        if n.z < -0.2:
            return CLARO
        return DOURADO_ESCURO if p.y < P["nariz"].y + 0.02 else DOURADO
    if base in ("Shin", "Foot", "Toe", "Hand"):
        return mistura(DOURADO, DOURADO_ESCURO, (0.6 - p.z) / 0.4) if base != "Hand" else DOURADO_ESCURO
    return DOURADO


def pecas(cone, esfera, P, caixa, folha):
    def pena(nome, osso, base, ponta, raio, cor_base=CLARO, cor_ponta=VENTO, brilho=0.0):
        """Pena chata em pé (fina na lateral), como as da crista e da gola."""
        cone(nome, osso, base, ponta, raio, cor_base, cor_ponta, 0.25, segmentos=7, brilho=brilho, lamina=(1, 0, 0))

    def placa(nome, osso, centro, tamanho, rotacao, cor=ARENITO):
        caixa(nome, osso, centro, tamanho, cor, rotacao, None, 0.012, 1.0)

    # --- Cabeça -------------------------------------------------------------------------------------------------
    # Crista de penas em camadas, varrida para trás: as de fora claras, as do meio com a ponta cor de vento.
    for i, (y, z, comprimento, raio) in enumerate(((-0.96, 1.60, 0.26, 0.06), (-0.90, 1.62, 0.36, 0.075),
            (-0.82, 1.60, 0.42, 0.08), (-0.74, 1.52, 0.36, 0.07), (-0.66, 1.42, 0.28, 0.06))):
        osso = "Head" if i < 3 else "Neck"
        pena(f"Crista{i}", osso, (0, y, z - 0.04), (0, y + comprimento, z + 0.14 + comprimento * 0.2), raio,
            CLARO if i % 2 else BRANCO, VENTO_FORTE if i in (1, 2) else VENTO, 0.25 if i in (1, 2) else 0.0)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Olhos de predador, voltados para a frente, sob uma sobrancelha de arenito.
        esfera(f"Olho.{lado}", "Head", (s * 0.10, -0.96, 1.53), 0.038, BRANCO)
        esfera(f"Iris.{lado}", "Head", (s * 0.11, -0.985, 1.532), 0.026, (0.95, 0.62, 0.12), (0.6, 0.6, 1.0), brilho=0.3)
        esfera(f"Pupila.{lado}", "Head", (s * 0.112, -0.995, 1.532), 0.016, PRETO, (0.5, 0.6, 1.3))
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.06, -1.01, 1.59), (s * 0.15, -0.84, 1.61), 0.04, ARENITO_ESCURO, ARENITO,
            0.4)
        # Narina.
        esfera(f"Narina.{lado}", "Head", (s * 0.04, -1.215, 1.445), 0.012, OCO, (1.0, 1.4, 0.7))
        # Dentes à mostra: quatro de cada lado do focinho, maiores na frente.
        for i in range(4):
            y = -1.16 + i * 0.065
            comprimento = 0.07 - i * 0.008
            cone(f"Dente{i}.{lado}", "Head", (s * 0.055, y, 1.40), (s * 0.058, y - 0.008, 1.40 - comprimento), 0.015,
                BRANCO, BRANCO, segmentos=5, ancorado=False)
        # Babado de penas nas bochechas (dá largura à cabeça de frente).
        for i, (dz, comprimento) in enumerate(((0.04, 0.16), (-0.03, 0.20), (-0.10, 0.14))):
            pena(f"Babado{i}.{lado}", "Head", (s * 0.10, -0.84, 1.48 + dz), (s * 0.24, -0.70 + comprimento * 0.3,
                1.50 + dz * 1.6), 0.05, CLARO, VENTO if i == 1 else ARENITO)
        # Gola de penas na nuca, de cada lado do pescoço.
        for i, (y, z) in enumerate(((-0.64, 1.30), (-0.56, 1.22))):
            pena(f"Gola{i}.{lado}", "Neck", (s * 0.08, y, z), (s * 0.22, y + 0.20, z + 0.06), 0.06, CLARO, VENTO)

        # --- Braços: asinha de penas em duas camadas e garras ---------------------------------------------------
        cotovelo, pulso = P[f"cotovelo.{lado}"], P[f"pulso.{lado}"]
        frente = [(cotovelo + Vector((s * 0.03, 0, 0.02)), f"Forearm.{lado}"),
            (pulso + Vector((s * 0.03, 0, 0.02)), f"Forearm.{lado}")]
        tras = [(cotovelo + Vector((s * 0.12, 0.34, 0.12)), f"Forearm.{lado}"),
            (pulso + Vector((s * 0.14, 0.36, 0.0)), f"Forearm.{lado}")]
        folha(f"PenasBraco.{lado}", frente, tras, CLARO, VENTO)
        tras2 = [(cotovelo + Vector((s * 0.08, 0.20, 0.10)), f"Forearm.{lado}"),
            (pulso + Vector((s * 0.09, 0.22, 0.02)), f"Forearm.{lado}")]
        frente2 = [(p + Vector((s * 0.012, 0, 0.0)), o) for p, o in frente]
        folha(f"PenasBraco2.{lado}", frente2, [(p + Vector((s * 0.012, 0, 0)), o) for p, o in tras2], ARENITO,
            DOURADO_ESCURO)
        mao = P[f"dedos_d.{lado}"]
        for i, dx in enumerate((-0.03, 0.0, 0.03)):
            cone(f"GarraMao{i}.{lado}", f"Hand.{lado}", mao + Vector((dx, 0.02, 0.02)), mao + Vector((dx * 1.3, -0.08, -0.07)),
                0.016, DOURADO_ESCURO, PRETO, segmentos=6)
        # Ombreira de arenito inclinada para trás.
        placa(f"Ombreira.{lado}", "Chest", P[f"ombro.{lado}"] + Vector((s * 0.04, 0.02, 0.08)), (0.07, 0.20, 0.10),
            (30, 0, s * 18))

        # --- Pernas ---------------------------------------------------------------------------------------------
        pe = P[f"dedos_t.{lado}"]
        for i, dx in enumerate((0.0, 0.05)):
            cone(f"Garra{i}.{lado}", f"Toe.{lado}", pe + Vector((s * dx, -0.02, 0.0)), pe + Vector((s * dx, -0.13, -0.04)),
                0.024, DOURADO_ESCURO, PRETO, segmentos=6)
        cone(f"Foice.{lado}", f"Toe.{lado}", pe + Vector((-s * 0.05, 0.02, 0.03)), pe + Vector((-s * 0.07, -0.12, 0.17)),
            0.034, CLARO, PRETO, 0.5, segmentos=6)
        # Tira de armadura na coxa (duas placas), caneleira e esporão no joelho.
        placa(f"TiraCoxa.{lado}", f"Thigh.{lado}", P[f"quadril.{lado}"] + Vector((s * 0.13, -0.10, -0.12)),
            (0.05, 0.30, 0.14), (40, 0, 0))
        placa(f"TiraCoxa2.{lado}", f"Thigh.{lado}", P[f"quadril.{lado}"] + Vector((s * 0.12, 0.02, -0.02)),
            (0.05, 0.22, 0.10), (30, 0, 0), ARENITO_ESCURO)
        joelho, jarrete = P[f"joelho.{lado}"], P[f"jarrete.{lado}"]
        placa(f"Caneleira.{lado}", f"Shin.{lado}", joelho.lerp(jarrete, 0.45) + Vector((0, -0.05, 0)), (0.10, 0.05, 0.16),
            (-50, 0, 0))
        cone(f"Esporao.{lado}", f"Thigh.{lado}", joelho + Vector((0, -0.04, 0.02)), joelho + Vector((0, -0.16, 0.06)),
            0.03, ARENITO, BRANCO, segmentos=6)

    # --- Dorso: tiras de arenito chanfradas, inclinadas para trás, com uma pena atrás de cada uma ---------------
    for i, (osso, y, z) in enumerate((("Chest", -0.50, 1.31), ("Chest", -0.32, 1.28), ("Spine", -0.12, 1.24),
            ("Hips", 0.08, 1.20), ("Hips", 0.26, 1.16))):
        largura = 0.22 - i * 0.02
        placa(f"TiraDorso{i}", osso, (0, y, z), (largura, 0.14, 0.05), (-18, 0, 0), ARENITO if i % 2 else BRANCO)
        pena(f"PenaDorso{i}", osso, (0, y + 0.06, z - 0.02), (0, y + 0.26, z + 0.08), 0.05, CLARO, VENTO)
    # Leque de penas duplo na ponta da cauda e penas laterais na cauda.
    fim = P["cauda5"]
    frente = [(P["cauda4"] + Vector((dx, 0, 0)), "Tail5") for dx in (-0.04, 0.0, 0.04)]
    tras = [(fim + Vector((dx, 0.38 - abs(dx) * 0.5, 0.04)), "Tail5") for dx in (-0.26, 0.0, 0.26)]
    folha("LequeCauda", frente, tras, CLARO, VENTO_FORTE, brilho=0.2)
    tras2 = [(fim + Vector((dx, 0.18 - abs(dx) * 0.3, 0.06)), "Tail5") for dx in (-0.12, 0.0, 0.12)]
    folha("LequeCauda2", [(p + Vector((0, 0, 0.012)), o) for p, o in frente], tras2, ARENITO, DOURADO_ESCURO)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        for i, osso in enumerate(("Tail3", "Tail4")):
            base = P[f"cauda{i + 2}"]
            cone(f"PenaCauda{i}.{lado}", osso, base + Vector((s * 0.03, 0, 0.01)), base + Vector((s * 0.22, 0.24, 0.05)),
                0.05, CLARO, VENTO, 0.25, segmentos=7, lamina=(0, 0, 1))
    # Peitoral de arenito.
    placa("Peitoral", "Chest", (0, -0.52, 1.04), (0.20, 0.06, 0.14), (-35, 0, 0))


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_025(t, a):
    # Dardo de Siroco (projétil): torce o pescoço e o peito para a esquerda e abre os braços (0-0,5), chicoteia a
    # cabeça para a frente com a cauda indo para o outro lado (0,5-0,66) e volta.
    if t < 0.5:
        k = a.suave(t / 0.45)
        return a.mescla(a.bracos_raptor(0.7 * k), {
            "Hips": [(a.X, -8 * k)], "Chest": [(a.Z, 20 * k)], "Neck": [(a.Z, 26 * k), (a.X, -14 * k)],
            "Head": [(a.Z, 10 * k)],
        }, a.cauda(0, 0, 6 * k), {f"Tail{i}": [(a.Z, -5 * k)] for i in range(1, 9)})
    u = a.suave((t - 0.5) / 0.16)
    golpe = a.mescla(a.bracos_raptor(0.7 - 0.7 * u, 0.5 * u), {
        "Hips": [(a.X, -8 + 16 * u)], "Chest": [(a.Z, 20 - 34 * u)], "Neck": [(a.Z, 26 - 40 * u), (a.X, -14 + 20 * u)],
        "Head": [(a.Z, 10 - 16 * u), (a.X, -10 * u)], "Hips_loc": (0, -0.08 * u, 0),
    }, {f"Tail{i}": [(a.Z, -5 + 11 * u)] for i in range(1, 9)})
    return a.pesar(golpe, 1 - a.suave((t - 0.66) / 0.34))


def clipe_026(t, a):
    # Passo de Vendaval (investida): agacha como um velocista com a cabeça baixa (0-0,5), dispara em passadas
    # enormes com o corpo quase deitado (0,5-0,82) e salta chutando com a garra do pé direito (0,82-1).
    largada = a.mescla({
        "Hips": [(a.X, 14)], "Neck": [(a.X, 8)], "Head": [(a.X, -18)],
        "Thigh.L": [(a.X, -34)], "Shin.L": [(a.X, 46)], "Foot.L": [(a.X, -24)],
        "Thigh.R": [(a.X, 10)], "Shin.R": [(a.X, 30)], "Foot.R": [(a.X, -20)], "Hips_loc": (0, 0, -0.16),
    }, a.bracos_raptor(0.0, -0.6), a.cauda(0, 0, 6))
    if t < 0.5:
        return a.pesar(largada, a.suave(t / 0.42))
    f = (t - 0.5) / 0.32 * 2 * math.tau
    corrida = a.mescla(a.perna_raptor("R", f, 2.4), a.perna_raptor("L", f + math.pi, 2.4), a.bracos_raptor(0.0, -0.8), {
        "Hips": [(a.X, 16)], "Neck": [(a.X, 8)], "Head": [(a.X, -18)], "Hips_loc": (0, 0, -0.12),
    }, a.cauda(f, 3, 10))
    if t < 0.82:
        return a.transicao(largada, corrida, a.suave((t - 0.5) / 0.06))
    u = (t - 0.82) / 0.18
    chute = a.mescla(a.bracos_raptor(0.6, 0.4), {
        "Hips": [(a.X, -18)], "Neck": [(a.X, 12)], "Head": [(a.X, 6)],
        "Thigh.R": [(a.X, -75)], "Shin.R": [(a.X, -20)], "Toe.R": [(a.X, -50)],
        "Thigh.L": [(a.X, 10)], "Shin.L": [(a.X, 40)], "Hips_loc": (0, 0, 0.08),
    }, a.cauda(0, 0, -12))
    return a.pesar(a.transicao(corrida, chute, a.suave(u / 0.3)), 1 - a.suave((u - 0.55) / 0.45))


CLIPES = {"clipe_025": (24, clipe_025), "clipe_026": (30, clipe_026)}
