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

from passada import Ciclo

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
# Cuidados do modelo v2: as penas são rígidas, cada uma presa a um osso. A crista vai na cabeça (não jogar a cabeça
# para trás sobre o pescoço), as asinhas nos antebraços (braço para trás entra no flanco) e o leque na ponta da cauda
# (cauda baixa demais raspa o chão).
def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _inclinar(a, graus):
    """Inclina o corpo inteiro na bacia (positivo: cabeça desce e cauda sobe) sem levar as pernas junto."""
    return {"Hips": [(a.X, graus)], "Thigh.L": [(a.X, -graus)], "Thigh.R": [(a.X, -graus)]}


def _dobrar(a, k, lados=("L", "R")):
    """Dobra as pernas de corredor (k = 1 desce a bacia uns 0,16) sem os pés afundarem. Devolve só as rotações."""
    saida = {}
    for lado in lados:
        saida[f"Thigh.{lado}"] = [(a.X, -20 * k)]
        saida[f"Shin.{lado}"] = [(a.X, 30 * k)]
        saida[f"Foot.{lado}"] = [(a.X, -20 * k)]
    return saida


def _cauda_lado(a, graus):
    """Curva a cauda inteira para um lado (graus por osso, eixo Z)."""
    return {f"Tail{i}": [(a.Z, graus)] for i in range(1, 6)}


def clipe_025(t, a):
    # Dardo de Siroco (projétil): empina e torce o peito, abre as asinhas para trás e enche o peito de vento, com a
    # cauda erguida (0-0,5); em 0,5 dá o bote de cabeça para a frente e abana as asinhas à frente, soltando o dardo,
    # com um tranco para trás; volta.
    armar = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.46, 1.0), (0.54, 0.0)])
    solta = _curva(t, [(0.44, 0.0), (0.53, 1.0), (0.68, 1.0), (1.0, 0.0)])
    tremor = 2.0 * math.sin(t * 120) * armar if 0.30 < t < 0.48 else 0.0
    return a.mescla(_inclinar(a, -12 * armar + 10 * solta), _dobrar(a, 0.35 * armar + 0.45 * solta),
        a.bracos_raptor(0.9 * armar + 0.2 * solta, -0.2 * armar + 1.0 * solta), {
            "Chest": [(a.Z, 14 * armar - 6 * solta), (a.X, -6 * armar + 6 * solta + tremor)],
            "Neck": [(a.X, -16 * armar + 20 * solta), (a.Z, 8 * armar)],
            "Head": [(a.X, 8 * armar - 14 * solta)],
            "Hips_loc": (0, 0.05 * armar + 0.06 * solta, -0.05 * armar - 0.07 * solta),
        }, a.cauda(0, 0, 14 * armar - 4 * solta), _cauda_lado(a, -5 * armar + 6 * solta))


def clipe_026(t, a):
    # Passo de Vendaval (investida): agacha como um velocista, cabeça baixa e cauda reta, e raspa o chão duas vezes
    # com o pé direito (0-0,5); em 0,5 dispara em passadas enormes com o corpo deitado (0,5-0,8) e termina num chute
    # voador com a garra em foice do pé direito erguida (0,8-0,9), voltando à pose de descanso.
    k = a.suave(t / 0.30)
    raspa = math.sin(min(max((t - 0.18) / 0.28, 0.0), 1.0) * 2 * math.tau) * (1 if 0.18 < t < 0.46 else 0)
    largada = a.mescla(_dobrar(a, 1.3 * k, ("L",)), _dobrar(a, 0.6 * k, ("R",)), {
        "Hips": [(a.X, 14 * k)], "Neck": [(a.X, 10 * k)], "Head": [(a.X, -20 * k)],
        "Thigh.L": [(a.X, -10 * k)], "Thigh.R": [(a.X, 12 * k + 10 * raspa)], "Shin.R": [(a.X, 14 * max(0.0, raspa))],
        "Toe.R": [(a.X, 20 * max(0.0, raspa))], "Hips_loc": (0, 0.04 * k, -0.18 * k),
    }, a.bracos_raptor(0.3 * k, -0.4 * k), a.cauda(0, 0, 8 * k))
    if t < 0.5:
        return largada
    f = (t - 0.5) / 0.30 * 2 * math.tau
    corrida = a.mescla(a.perna_raptor("R", f, 2.4), a.perna_raptor("L", f + math.pi, 2.4), a.bracos_raptor(0.2, -0.5), {
        "Hips": [(a.X, 16)], "Neck": [(a.X, 8)], "Head": [(a.X, -18)], "Hips_loc": (0, 0, -0.12),
    }, a.cauda(f, 3, 10))
    if t < 0.8:
        return a.transicao(largada, corrida, a.suave((t - 0.5) / 0.06))
    u = (t - 0.8) / 0.2
    chute = a.mescla(a.bracos_raptor(0.8, 0.3), {
        "Hips": [(a.X, -16)], "Neck": [(a.X, 10)], "Head": [(a.X, 6)],
        "Thigh.R": [(a.X, -70)], "Shin.R": [(a.X, -15)], "Foot.R": [(a.X, -10)], "Toe.R": [(a.X, -45)],
        "Thigh.L": [(a.X, 14)], "Shin.L": [(a.X, 40)], "Foot.L": [(a.X, -10)], "Hips_loc": (0, -0.06, 0.06),
    }, a.cauda(0, 0, 4))
    return a.pesar(a.transicao(corrida, chute, a.suave(u / 0.3)), 1 - a.suave((u - 0.5) / 0.5))


def clipe_055(t, a):
    # Ciclone de Cauda (área): agacha, torce o corpo para trás e enrola a cauda do outro lado como uma mola, as
    # asinhas fechadas (0-0,5); em 0,5 solta o giro: uma volta inteira num saltinho, a cauda esticada varrendo o chão
    # em volta com o leque aberto e as asinhas abertas; pousa e assenta.
    coil = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.50, 1.0)])
    if t < 0.5:
        return a.mescla(_dobrar(a, 1.0 * coil), a.bracos_raptor(0.0, 0.4 * coil), {
            "Hips": [(a.Z, -40 * coil)], "Chest": [(a.Z, -14 * coil)], "Neck": [(a.Z, 18 * coil), (a.X, 8 * coil)],
            "Head": [(a.Z, 12 * coil), (a.X, -8 * coil)], "Hips_loc": (0, 0, -0.16 * coil),
        }, _cauda_lado(a, 9 * coil), a.cauda(0, 0, 8 * coil))
    g = a.suave((t - 0.5) / 0.32)
    voo = math.sin(min((t - 0.5) / 0.32, 1.0) * math.pi)
    assenta = _curva(t, [(0.80, 0.0), (0.86, 1.0), (1.0, 0.0)])
    chicote = _curva(t, [(0.50, 9.0), (0.56, -8.0), (0.80, -6.0), (0.92, 0.0)])
    abre = _curva(t, [(0.50, 0.0), (0.56, 1.0), (0.82, 1.0), (0.96, 0.0)])
    return a.mescla(_dobrar(a, 1.0 * (1 - a.suave((t - 0.5) / 0.08)) + 0.8 * assenta),
        a.bracos_raptor(0.9 * abre, 0.0), {
            "Hips": [(a.Z, -40 + 400 * g), (a.Y, 6 * voo)],
            "Chest": [(a.Z, -14 * (1 - a.suave((t - 0.5) / 0.1)))],
            "Neck": [(a.Z, 18 * (1 - a.suave((t - 0.5) / 0.1))), (a.X, 6 * abre)],
            "Head": [(a.X, -6 * abre)],
            "Shin.L": [(a.X, 24 * voo)], "Shin.R": [(a.X, 24 * voo)], "Toe.L": [(a.X, 16 * voo)], "Toe.R": [(a.X, 16 * voo)],
            "Hips_loc": (0, 0, -0.16 * (1 - a.suave((t - 0.5) / 0.08)) + 0.10 * voo - 0.12 * assenta),
        }, _cauda_lado(a, chicote), a.cauda(0, 0, 6 * abre))


def clipe_056(t, a):
    # Bote de Foice (salto): abaixa rente ao chão, a cauda erguida e dura de contrapeso, as asinhas abertas, e
    # rebola a bacia como um gato antes do bote (0-0,5); em 0,5 estica as pernas e salta; no ar traz os dois pés à
    # frente com as garras em foice erguidas (0,6-0,8); cai cravando as garras com uma bicada e se levanta.
    if t < 0.5:
        k = a.suave(t / 0.36)
        rebola = 5 * math.sin(t * 40) * a.suave((t - 0.2) / 0.15)
        return a.mescla(_dobrar(a, 1.6 * k), a.bracos_raptor(0.6 * k, 0.2 * k), _inclinar(a, 10 * k), {
            "Hips": [(a.Z, rebola)], "Neck": [(a.X, 6 * k)], "Head": [(a.X, -16 * k)],
            "Hips_loc": (0, 0.04 * k, -0.24 * k),
        }, a.cauda(0, 0, 10 * k), _cauda_lado(a, -0.6 * rebola))
    estica = _curva(t, [(0.50, 0.0), (0.56, 1.0), (0.62, 0.0)])
    ar = _curva(t, [(0.54, 0.0), (0.64, 1.0), (0.80, 1.0), (0.85, 0.0)])
    crava = _curva(t, [(0.80, 0.0), (0.86, 1.0), (0.92, 1.0), (1.0, 0.0)])
    agacha = 1.6 * (1 - a.suave((t - 0.5) / 0.06))
    return a.mescla(_dobrar(a, agacha - 0.4 * estica + 1.1 * crava), _inclinar(a, 10 * (1 - estica) * (1 - ar) - 14 * ar + 14 * crava),
        a.bracos_raptor(0.6 + 0.3 * ar - 0.6 * crava, 0.2 + 0.6 * ar + 0.4 * crava), {
            "Thigh.L": [(a.X, -55 * ar)], "Thigh.R": [(a.X, -55 * ar)], "Shin.L": [(a.X, -10 * ar)],
            "Shin.R": [(a.X, -10 * ar)], "Foot.L": [(a.X, -10 * ar)], "Foot.R": [(a.X, -10 * ar)],
            "Toe.L": [(a.X, -40 * ar)], "Toe.R": [(a.X, -40 * ar)],
            "Neck": [(a.X, -6 * estica + 8 * ar + 22 * crava)], "Head": [(a.X, -10 * ar - 8 * crava)],
            "Hips_loc": (0, -0.06 * ar, -0.24 * agacha / 1.6 + 0.06 * estica + 0.12 * ar - 0.16 * crava),
        }, a.cauda(0, 0, 10 * (1 - ar) + 8 * ar + 10 * crava))


def atacar(t, a):
    # Golpe básico, o chute em foice: apoia no pé esquerdo, recolhe o direito com a garra encolhida, abre as
    # asinhas e joga o corpo para trás (0-0,44); em 0,5 rasga para a frente e para baixo com a garra em foice,
    # inclinado sobre o alvo com a boca aberta para a frente, e recolhe.
    armar = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.44, 1.0), (0.52, 0.0)])
    golpe = _curva(t, [(0.42, 0.0), (0.52, 1.0), (0.66, 1.0), (1.0, 0.0)])
    return a.mescla(_inclinar(a, -10 * armar + 14 * golpe), _dobrar(a, 0.5 * armar + 0.6 * golpe, ("L",)),
        a.bracos_raptor(0.8 * armar + 0.3 * golpe, -0.2 * armar + 0.7 * golpe), {
            "Thigh.R": [(a.X, -58 * armar - 62 * golpe)], "Shin.R": [(a.X, 78 * armar - 10 * golpe)],
            "Foot.R": [(a.X, -20 * armar - 10 * golpe)], "Toe.R": [(a.X, 25 * armar - 45 * golpe)],
            "Neck": [(a.X, -14 * armar + 14 * golpe)], "Head": [(a.X, 10 * armar - 16 * golpe)],
            "Hips_loc": (0, 0.05 * armar - 0.14 * golpe, -0.08 * armar - 0.10 * golpe),
        }, a.cauda(0, 0, 12 * armar - 6 * golpe), _cauda_lado(a, 4 * armar - 4 * golpe))


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): desaba de barriga,
    # com as pernas dobradas por baixo do corpo, o pescoço deitado de lado no chão, as asinhas recolhidas e a cauda
    # pousada no chão. Sem tombar de lado: assim o leque da cauda e as penas não ficam de pé, apontando para cima.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return a.mescla({
        "Hips": [(a.X, 4 * k), (a.Y, 10 * k)],
        "Thigh.L": [(a.X, -50 * k)], "Thigh.R": [(a.X, -50 * k)], "Shin.L": [(a.X, 110 * k)], "Shin.R": [(a.X, 110 * k)],
        "Foot.L": [(a.X, -60 * k)], "Foot.R": [(a.X, -60 * k)], "Toe.L": [(a.X, 10 * k)], "Toe.R": [(a.X, 10 * k)],
        "Chest": [(a.X, 6 * k)], "Neck": [(a.X, 26 * k), (a.Z, 30 * k)], "Head": [(a.X, -22 * k), (a.Y, 34 * k)],
        "Hips_loc": (0, 0, -0.62 * k),
    }, a.bracos_raptor(0.25 * k, 0.0), a.cauda(0, 0, -16 * k), _cauda_lado(a, 6 * k))


CLIPES = {"clipe_025": (24, clipe_025), "clipe_026": (30, clipe_026), "clipe_055": (30, clipe_055),
    "clipe_056": (36, clipe_056)}
# Substitui clipes do corpo "raptor" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
# Pernas do andar e do correr, presas ao chão (passada.py). Mudou aqui: rode passada.py sirocal para a cena.
PASSADA = {
    "andar": Ciclo(0.78, 0.5, {"TR": 0.25, "TL": 0.75},
        quadros=24, alto=0.500, desce=0.04, balanco=0.02, altura=0.18, giro=34),
    "correr": Ciclo(1.08, 0.22, {"TR": 0.25, "TL": 0.75},
        quadros=20, alto=0.610, desce=0.06, balanco=0.05, altura=0.3, giro=46),
}
