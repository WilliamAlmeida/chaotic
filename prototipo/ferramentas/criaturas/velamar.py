"""Velamar: caçador anfíbio de movimentos largos, bípede esguio com cauda (Marés, Maré + Tempestade).

Concept (docs/design-teralume.md §2): armadura aquática lisa, membros aerodinâmicos, antebraços em forma de barbatana,
marcas azuis e turquesa, pose atlética. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com o Sirocal (corredor de pernas de avestruz): tronco mais ereto, pernas de rã,
barbatanas grandes nos antebraços e na cabeça, crista dorsal contínua, cauda longa com nadadeira e pintas
bioluminescentes nos flancos.
Versão 3 (frente H2b, 2026-12-19): escamas em faixas (fileiras de escamas no dorso e na cauda, placas claras em
faixas na barriga, faixas de escamas nos braços e nas coxas), dorso em losangos escuros e barriga clara bem
contrastada, barbatanas dos antebraços, vela dorsal e nadadeira da cauda com nervuras escuras, mãos e pés com
membrana entre os dedos e rosto expressivo (pálpebra e sobrancelha bravas, sorriso largo com dentinhos, guelras
riscadas no pescoço).
"""
import math

from mathutils import Vector

NOME = "Velamar"
CORPO = "bipede"

# Paleta (sRGB). O azul é a cor do Velamar de primitivas; o turquesa-claro, a cor_detalhe dele.
AZUL = (0.20, 0.53, 0.85)
AZUL_ESCURO = (0.10, 0.27, 0.52)
VENTRE = (0.72, 0.92, 0.98)
TURQUESA = (0.36, 0.90, 0.92)
BARBATANA = (0.55, 0.88, 1.00)
BRANCO = (0.95, 0.99, 1.00)
PRETO = (0.02, 0.04, 0.08)
ARMADURA = (0.78, 0.93, 1.00)
ARMADURA_ESCURA = (0.46, 0.70, 0.88)
FUNDO = (0.05, 0.14, 0.30)

# Movimento em fluxo: o tronco ondula bastante ao andar e correr.
ANIM = {"ondulacao": 1.6, "erguer_cauda": 0.8}

NOS = [
    ("bacia", (0, 0.10, 1.00), 0.22, None),
    ("lombo", (0, 0.00, 1.22), 0.22, "bacia"),
    ("peito", (0, -0.10, 1.46), 0.26, "lombo"),
    ("cernelha", (0, -0.14, 1.66), 0.22, "peito"),
    ("pescoco", (0, -0.22, 1.80), 0.15, "cernelha"),
    ("cabeca", (0, -0.32, 1.92), 0.19, "pescoco"),
    ("focinho", (0, -0.52, 1.88), 0.13, "cabeca"),
    ("nariz", (0, -0.64, 1.84), 0.08, "focinho"),
    ("cauda0", (0, 0.30, 0.98), 0.15, "bacia"),
    ("cauda1", (0, 0.58, 0.88), 0.12, "cauda0"),
    ("cauda2", (0, 0.86, 0.80), 0.095, "cauda1"),
    ("cauda3", (0, 1.12, 0.76), 0.075, "cauda2"),
    ("cauda4", (0, 1.36, 0.76), 0.055, "cauda3"),
    ("cauda5", (0, 1.56, 0.80), 0.04, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.26, -0.12, 1.58), 0.11, "peito"),
        (f"cotovelo.{lado}", (s * 0.40, -0.10, 1.28), 0.09, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.44, -0.22, 1.04), 0.07, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.45, -0.26, 0.98), 0.08, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.46, -0.34, 0.92), 0.06, f"pata_d.{lado}"),
        # Pernas de rã: coxa forte, joelho para a frente, pé comprido.
        (f"quadril.{lado}", (s * 0.20, 0.08, 0.92), 0.17, "bacia"),
        (f"joelho.{lado}", (s * 0.26, -0.10, 0.58), 0.13, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.26, 0.10, 0.24), 0.09, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.26, 0.00, 0.07), 0.10, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.28, -0.22, 0.05), 0.08, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Dorso azul-escuro, ventre claro, faixas turquesa e duas fileiras de pintas que brilham nos flancos."""
    base = osso.split(".")[0]
    cor = AZUL
    if osso in ("Hips", "Spine", "Chest", "Neck") or osso.startswith("Tail"):
        if n.y < -0.35 or n.z < -0.5:
            cor = VENTRE
        elif n.y > 0.4 or n.z > 0.6:
            # Dorso em losangos: a borda de cada losango mais escura (pele de escamas).
            u, v = p.x * 11.0 + p.z * 11.0, p.x * 11.0 - p.z * 11.0
            borda = min(abs(u % 1.0 - 0.5), abs(v % 1.0 - 0.5))
            cor = FUNDO if borda > 0.40 else AZUL_ESCURO
        # Pintas bioluminescentes: duas fileiras nos flancos.
        if abs(n.x) > 0.6:
            fase = (p.y * 9.0 + p.z * 9.0) % 1.0
            if fase < 0.30 and (abs(math.sin(p.z * 10.0)) > 0.78):
                return TURQUESA, 0.8
    elif osso == "Head":
        cor = AZUL_ESCURO if n.z > 0.3 else (VENTRE if n.z < -0.3 else AZUL)
    elif base in ("UpperArm", "Thigh", "Hand", "Foot", "Toe") and n.y > 0.3:
        cor = AZUL_ESCURO  # parte de trás dos membros mais escura
    elif base in ("Forearm", "Shin"):
        # Faixas turquesa nos antebraços e canelas.
        cor = TURQUESA if (p.z * 8.0) % 1.0 < 0.25 else AZUL
    return cor


def _leque(raiz_a, raiz_b, borda, osso):
    """Membrana em leque: raiz na reta raiz_a-raiz_b (presa ao corpo), borda de fora no arco `borda`. Devolve as duas
    bordas no formato da `folha`."""
    n = len(borda)
    return ([(raiz_a.lerp(raiz_b, i / (n - 1)), osso) for i in range(n)], [(p, osso) for p in borda])


def pecas(cone, esfera, P, caixa, folha):
    def escama(nome, osso, base, ponta, raio, cor=AZUL_ESCURO, cor_ponta=AZUL, normal=(0, 1, 0)):
        """Escama chata deitada na pele (fina na direção `normal`), de seis lados."""
        cone(nome, osso, base, ponta, raio, cor, cor_ponta, 0.3, segmentos=6, afinar=0.25, lamina=normal,
            ancorado=False)

    def nervura(nome, osso, de, ate, raio=0.010):
        cone(nome, osso, de, ate, raio, AZUL_ESCURO, FUNDO, segmentos=4, afinar=0.4, ancorado=False)

    def placa(nome, osso, centro, tamanho, cor, rotacao):
        caixa(nome, osso, centro, tamanho, cor, rotacao, None, min(tamanho) * 0.35, 0.6)

    # --- Cabeça: olhos com pálpebra brava, sorriso largo com dentinhos, hastes e leque de guelras -------------
    for lado, s in (("L", 1.0), ("R", -1.0)):
        for i, (dz, comprimento) in enumerate(((0.10, 0.34), (0.0, 0.40), (-0.10, 0.30))):
            cone(f"Guelra{i}.{lado}", "Head", (s * 0.14, -0.26, 1.92 + dz), (s * 0.30, -0.26 + comprimento, 1.96 + dz * 1.8),
                0.05, BARBATANA, TURQUESA, 0.3, brilho=0.4)
        borda = [Vector((s * 0.28, 0.06, 2.12)), Vector((s * 0.31, 0.12, 2.00)), Vector((s * 0.30, 0.12, 1.90)),
            Vector((s * 0.27, 0.02, 1.80))]
        raiz, borda_f = _leque(Vector((s * 0.15, -0.26, 2.02)), Vector((s * 0.15, -0.24, 1.82)), borda, "Head")
        folha(f"LequeGuelra.{lado}", raiz, borda_f, AZUL, BARBATANA, 0.012, 0.25)
        olho = Vector((s * 0.11, -0.46, 1.98))
        esfera(f"Olho.{lado}", "Head", olho, 0.056, BRANCO)
        esfera(f"Iris.{lado}", "Head", olho + Vector((s * 0.008, -0.036, -0.006)), 0.036, TURQUESA, (0.8, 0.6, 1.0),
            brilho=0.35)
        esfera(f"Pupila.{lado}", "Head", olho + Vector((s * 0.01, -0.05, -0.008)), 0.022, PRETO, (0.7, 0.6, 1.15))
        # Pálpebra: meia casca escura caindo sobre o alto do olho, inclinada para dentro (cara de caçador).
        esfera(f"Palpebra.{lado}", "Head", olho + Vector((0, -0.006, 0.024)), 0.06, AZUL_ESCURO, (1.05, 1.0, 0.45),
            (0, s * 16, 0))
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.04, -0.50, 2.04), (s * 0.19, -0.42, 2.09), 0.03, FUNDO, AZUL_ESCURO,
            0.45, ancorado=False)
        # Cantos da boca subindo (sorriso) e um dentinho de cada lado.
        cone(f"CantoBoca.{lado}", "Head", (s * 0.06, -0.595, 1.835), (s * 0.15, -0.53, 1.865), 0.014, FUNDO, FUNDO,
            segmentos=4, ancorado=False)
        cone(f"Dente.{lado}", "Head", (s * 0.045, -0.60, 1.835), (s * 0.045, -0.605, 1.80), 0.013, BRANCO, BRANCO,
            segmentos=4, ancorado=False)
        cone(f"Narina.{lado}", "Head", (s * 0.04, -0.67, 1.885), (s * 0.04, -0.69, 1.885), 0.012, FUNDO, FUNDO,
            segmentos=5, afinar=1.0, ancorado=False)
        # Guelras riscadas no pescoço: três fendas turquesa.
        for i in range(3):
            cone(f"Fenda{i}.{lado}", "Neck", (s * 0.16, -0.30 + i * 0.05, 1.80), (s * 0.15, -0.28 + i * 0.05, 1.70),
                0.012, TURQUESA, TURQUESA, 0.5, segmentos=4, brilho=0.6, ancorado=False, afinar=0.8)
    cone("Boca", "Head", (0.06, -0.60, 1.835), (-0.06, -0.60, 1.835), 0.014, FUNDO, FUNDO, segmentos=4, afinar=1.0,
        ancorado=False)

    # --- Tronco: placas da barriga em faixas, escamas no dorso e nos ombros -----------------------------------
    for i, (osso, z, y, largura) in enumerate((("Chest", 1.60, -0.29, 0.30), ("Chest", 1.49, -0.30, 0.34),
            ("Spine", 1.38, -0.27, 0.32), ("Spine", 1.27, -0.23, 0.29), ("Hips", 1.16, -0.18, 0.26),
            ("Hips", 1.05, -0.12, 0.22))):
        placa(f"Barriga{i}", osso, (0, y, z), (largura, 0.04, 0.09), VENTRE if i % 2 else ARMADURA, (-12 - i * 4, 0, 0))
    for i, (osso, z, y) in enumerate((("Chest", 1.62, 0.12), ("Chest", 1.48, 0.15), ("Spine", 1.32, 0.18),
            ("Hips", 1.16, 0.25), ("Hips", 1.04, 0.31))):
        for lado, s in (("L", 1.0), ("R", -1.0)):
            escama(f"EscamaDorso{i}.{lado}", osso, (s * 0.10, y - 0.03, z + 0.05), (s * 0.12, y + 0.03, z - 0.10), 0.075,
                AZUL_ESCURO, AZUL, (0, 1, 0.3))
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Ombreira de escamas em duas camadas.
        for i, (dz, raio, cor) in enumerate(((0.08, 0.12, ARMADURA), (-0.02, 0.10, ARMADURA_ESCURA))):
            escama(f"Ombreira{i}.{lado}", "Chest", (s * 0.24, -0.12, 1.72 + dz), (s * 0.42, -0.12, 1.58 + dz), raio, cor,
                BARBATANA, (s * 0.6, 0, 1))

        # --- Braços: faixa de escamas, barbatana em leque com nervuras, mão palmada --------------------------
        omb, cot, pul = P[f"ombro.{lado}"], P[f"cotovelo.{lado}"], P[f"pulso.{lado}"]
        for i, k in enumerate((0.3, 0.65)):
            c = omb.lerp(cot, k)
            escama(f"EscamaBraco{i}.{lado}", f"UpperArm.{lado}", c + Vector((s * 0.06, -0.02, 0.05)),
                c + Vector((s * 0.08, 0.0, -0.08)), 0.06, AZUL_ESCURO, TURQUESA, (s, 0, 0))
        borda = [cot + Vector((s * 0.10, 0.12, 0.06)), cot.lerp(pul, 0.35) + Vector((s * 0.18, 0.30, 0.0)),
            cot.lerp(pul, 0.7) + Vector((s * 0.18, 0.36, -0.12)), pul + Vector((s * 0.12, 0.28, -0.20)),
            pul + Vector((s * 0.06, 0.10, -0.08))]
        raiz_a, raiz_b = cot + Vector((s * 0.05, 0.03, 0.0)), pul + Vector((s * 0.04, 0.04, 0.04))
        raiz, borda_f = _leque(raiz_a, raiz_b, borda, f"Forearm.{lado}")
        folha(f"Barbatana.{lado}", raiz, borda_f, AZUL, BARBATANA, 0.014, 0.25)
        for i, (r, b) in enumerate(zip(raiz, borda_f)):
            if 0 < i < len(borda) - 1:
                nervura(f"NervuraBraco{i}.{lado}", f"Forearm.{lado}", r[0], b[0] + (r[0] - b[0]) * 0.08)
        # Mão: três dedos com garra e membrana entre eles.
        mao, dedos = P[f"pata_d.{lado}"], P[f"dedos_d.{lado}"]
        pontas = []
        for i, dx in enumerate((-0.05, 0.0, 0.05)):
            base = dedos + Vector((s * dx * 0.6, -0.01, 0.01))
            ponta = dedos + Vector((s * dx * 1.6, -0.09, -0.08))
            cone(f"Dedo{i}.{lado}", f"Hand.{lado}", base, ponta, 0.02, AZUL, BRANCO, segmentos=6, ancorado=False)
            pontas.append(ponta)
        folha(f"Membrana.{lado}", [(mao + Vector((s * dx, -0.02, 0.0)), f"Hand.{lado}") for dx in (-0.03, 0.0, 0.03)],
            [(p_ + Vector((0, 0.01, 0.02)), f"Hand.{lado}") for p_ in pontas], AZUL, BARBATANA, 0.01, 0.2)

        # --- Pernas: escamas na coxa, barbatana no joelho, pé de pato com três dedos e membrana --------------
        quad, joelho = P[f"quadril.{lado}"], P[f"joelho.{lado}"]
        for i, k in enumerate((0.35, 0.7)):
            c = quad.lerp(joelho, k)
            escama(f"EscamaCoxa{i}.{lado}", f"Thigh.{lado}", c + Vector((s * 0.10, -0.03, 0.06)),
                c + Vector((s * 0.12, -0.01, -0.08)), 0.07, AZUL_ESCURO, TURQUESA, (s, 0, 0))
        cone(f"BarbatanaJoelho.{lado}", f"Shin.{lado}", joelho + Vector((s * 0.06, 0.02, 0.0)),
            joelho + Vector((s * 0.16, 0.22, -0.14)), 0.07, BARBATANA, TURQUESA, 0.25, brilho=0.3)
        pe, dedos_t = P[f"pata_t.{lado}"], P[f"dedos_t.{lado}"]
        pontas = []
        for i, dx in enumerate((-0.08, 0.0, 0.08)):
            ponta = dedos_t + Vector((s * 0.02 + dx, -0.17, -0.03))
            cone(f"DedoPe{i}.{lado}", f"Toe.{lado}", dedos_t + Vector((dx * 0.4, 0.0, 0.0)), ponta, 0.025, AZUL_ESCURO,
                BRANCO, segmentos=6, ancorado=False)
            pontas.append(ponta)
        folha(f"MembranaPe.{lado}", [(pe + Vector((dx * 0.5, -0.06, -0.02)), f"Toe.{lado}") for dx in (-0.08, 0.0, 0.08)],
            [(p_ + Vector((0, 0.01, 0.01)), f"Toe.{lado}") for p_ in pontas], AZUL_ESCURO, BARBATANA, 0.012, 0.15)

    # --- Vela dorsal contínua com nervuras e escamas na cauda --------------------------------------------------
    trecho = (("Neck", -0.20, 1.86, 0.12), ("Chest", -0.08, 1.66, 0.17), ("Chest", 0.04, 1.50, 0.15),
        ("Spine", 0.12, 1.30, 0.17), ("Hips", 0.22, 1.12, 0.13), ("Tail1", 0.46, 1.02, 0.14), ("Tail2", 0.74, 0.92, 0.10),
        ("Tail3", 1.00, 0.86, 0.09), ("Tail4", 1.24, 0.84, 0.05))
    base = [(Vector((0, y - 0.02, z - 0.04)), osso) for osso, y, z, _h in trecho]
    topo = [(Vector((0, y + h * 0.8, z + h)), osso) for osso, y, z, h in trecho]
    folha("Vela", base, topo, AZUL, TURQUESA, 0.016, 0.2)
    for i, ((ponto, osso), (b, _o)) in enumerate(zip(topo, base)):
        nervura(f"NervuraVela{i}", osso, b.lerp(ponto, 0.25), ponto + (ponto - b) * 0.06, 0.013)
    for i, (osso, no) in enumerate((("Tail1", "cauda1"), ("Tail2", "cauda2"), ("Tail3", "cauda3"))):
        c = P[no]
        for lado, s in (("L", 1.0), ("R", -1.0)):
            escama(f"EscamaCauda{i}.{lado}", osso, c + Vector((s * 0.07, -0.08, 0.05)), c + Vector((s * 0.08, 0.06, 0.03)),
                0.06 - i * 0.01, AZUL_ESCURO, AZUL, (s, 0, 1))
    # Nadadeira da cauda: duas membranas em V, com nervuras.
    ponta = P["cauda5"]
    for i, dz in enumerate((0.30, -0.22)):
        raiz = [(ponta + Vector((0, -0.10, 0.0)), "Tail5"), (ponta + Vector((0, 0.02, 0.0)), "Tail5")]
        borda = [(ponta + Vector((0, 0.10, dz * 0.6)), "Tail5"), (ponta + Vector((0, 0.30, dz)), "Tail5")]
        folha(f"NadadeiraCauda{i}", raiz, borda, BARBATANA, TURQUESA, 0.016, 0.3)
        nervura(f"NervuraCauda{i}", "Tail5", ponta + Vector((0, -0.04, 0.0)), ponta + Vector((0, 0.26, dz * 0.9)), 0.012)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def _agachar_b(a, k):
    """Bípede: dobra as duas pernas (k de 0 a 1) para o corpo descer sem os pés afundarem."""
    return {"Thigh.L": [(a.X, -50 * k)], "Thigh.R": [(a.X, -50 * k)], "Shin.L": [(a.X, 85 * k)],
        "Shin.R": [(a.X, 85 * k)], "Foot.L": [(a.X, -35 * k)], "Foot.R": [(a.X, -35 * k)], "Hips_loc": (0, 0, -0.22 * k)}


def clipe_029(t, a):
    # Borrifo em Leque (área): torce o corpo para a direita com os braços abertos (0-0,3), gira uma volta inteira
    # espalhando a água, com a cauda aberta (0,3-0,5), e volta à guarda.
    abertos = {"UpperArm.L": [(a.Y, -85), (a.X, -10)], "UpperArm.R": [(a.Y, 85), (a.X, -10)],
        "Forearm.L": [(a.X, -10)], "Forearm.R": [(a.X, -10)]}
    if t < 0.3:
        k = a.suave(t / 0.3)
        return a.mescla(a.pesar(_agachar_b(a, 0.3), k), a.pesar(abertos, k), {
            "Chest": [(a.Z, -36 * k)], "Spine": [(a.Z, -18 * k)], "Head": [(a.Z, 24 * k)],
        }, a.cauda(0, 0, 10 * k))
    if t < 0.5:
        u = a.suave((t - 0.3) / 0.2)
        return a.mescla(_agachar_b(a, 0.3), abertos, {
            "Hips": [(a.Z, 360 * u)], "Chest": [(a.Z, -36 + 36 * u)], "Spine": [(a.Z, -18 + 18 * u)],
            "Head": [(a.Z, 24 - 24 * u)],
        }, a.cauda(u * math.pi, 22, 14))
    return a.pesar(a.mescla(_agachar_b(a, 0.3), abertos, a.cauda(0, 0, 14)), 1 - a.suave((t - 0.55) / 0.45))


def clipe_030(t, a):
    # Corte de Corrente (investida): agacha de lado como quem surfa, braço esquerdo à frente (0-0,5), desliza sem
    # passos subindo e descendo numa onda (0,5-0,8) e corta com a nadadeira do braço direito (0,8-1).
    def surfe(onda):
        return a.mescla(_agachar_b(a, 0.8), {
            "Hips": [(a.Z, 32)], "Spine": [(a.X, 12)], "Chest": [(a.Z, -24), (a.X, 18)], "Head": [(a.Z, -12), (a.X, -14)],
            "Thigh.L": [(a.X, -14)], "Thigh.R": [(a.X, 18)],
            "UpperArm.L": [(a.X, -80), (a.Y, -30)], "UpperArm.R": [(a.X, 50), (a.Y, 40)],
            "Forearm.L": [(a.X, -20)], "Forearm.R": [(a.X, -30)],
            "Hips_loc": (0, 0, -0.10 + 0.07 * onda),
        }, a.cauda(onda * 2, 16, -8))
    if t < 0.5:
        return a.pesar(surfe(0.0), a.suave(t / 0.42))
    if t < 0.8:
        return surfe(math.sin((t - 0.5) / 0.3 * math.tau))
    u = (t - 0.8) / 0.2
    risco = a.suave(u / 0.45)
    corte = surfe(0.0)
    corte["UpperArm.R"] = [(a.X, 40 - 150 * risco), (a.Y, 20 + 30 * risco)]
    corte["Forearm.R"] = [(a.X, -30 + 30 * risco)]
    corte["Chest"] = [(a.Z, -22 + 50 * risco), (a.X, 14)]
    return a.pesar(corte, 1 - a.suave((u - 0.55) / 0.45))


CLIPES = {"clipe_029": (30, clipe_029), "clipe_030": (30, clipe_030)}
