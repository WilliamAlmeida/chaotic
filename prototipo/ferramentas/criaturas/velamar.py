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

from passada import Ciclo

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
# Regra do modelo v3 (Tripo): os leques da cabeça abrem dos dois lados do crânio, à altura dos olhos. Nenhum clipe
# leva a mão acima do ombro perto da cabeça; os golpes de braço passam na altura do peito ou longe, para o lado.
def _agachar_b(a, k):
    """Bípede: dobra as duas pernas (k de 0 a 1) para o corpo descer sem os pés afundarem nem saírem do chão.
    A descida foi medida no modelo v3 (pernas de rã mais compridas que as do gerador): -0,22·k não bastava e os pés
    subiam até 20 cm no agachamento fundo; o termo em k^1,6 compensa."""
    return {"Thigh.L": [(a.X, -50 * k)], "Thigh.R": [(a.X, -50 * k)], "Shin.L": [(a.X, 85 * k)],
        "Shin.R": [(a.X, 85 * k)], "Foot.L": [(a.X, -35 * k)], "Foot.R": [(a.X, -35 * k)],
        "Hips_loc": (0, 0, -0.22 * k - 0.21 * max(k, 0.0) ** 1.6)}


def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _tremor(t, de, ate, graus=3.0):
    """Tremor de tensão entre `de` e `ate` (some nas pontas)."""
    if not de < t < ate:
        return 0.0
    meio, meia = (de + ate) / 2, (ate - de) / 2
    return graus * math.sin(t * 110) * (1 - abs(t - meio) / meia)


def clipe_029(t, a):
    # Borrifo em Leque (área): agacha torcendo o corpo para a direita, os braços varridos baixos para trás e a
    # cauda enrolada do mesmo lado, tremendo de tensão (0-0,5); em 0,5 solta a mola e dá uma volta inteira para a
    # esquerda com os braços abertos na altura dos ombros, espalhando a água em leque (0,5-0,78), e se endireita.
    torcer = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.48, 1.0), (0.62, 0.0)])
    abrir = _curva(t, [(0.46, 0.0), (0.56, 1.0), (0.76, 1.0), (1.0, 0.0)])
    giro = 360 * _curva(t, [(0.5, 0.0), (0.78, 1.0)])
    agacha = 0.45 * torcer + 0.25 * abrir
    treme = _tremor(t, 0.30, 0.50)
    return a.mescla(_agachar_b(a, agacha), {
        "Hips": [(a.Z, -22 * torcer + giro)], "Spine": [(a.Z, -16 * torcer), (a.X, 8 * torcer)],
        "Chest": [(a.Z, -30 * torcer + treme), (a.X, 10 * torcer - 4 * abrir)], "Head": [(a.Z, 30 * torcer)],
        "UpperArm.R": [(a.X, 35 * torcer - 10 * abrir), (a.Y, 30 * torcer + 75 * abrir)],
        "UpperArm.L": [(a.X, -30 * torcer - 10 * abrir), (a.Y, 10 * torcer - 75 * abrir)],
        "Forearm.R": [(a.X, -35 * torcer - 5 * abrir)], "Forearm.L": [(a.X, -50 * torcer - 5 * abrir)],
    }, a.cauda(1.2, 22 * torcer - 10 * abrir, -6 * torcer + 12 * abrir))


def _surfe(a, k, onda=0.0):
    """Base de surfe da Corrente: de lado, agachado, braço esquerdo à frente apontando e o direito armado atrás."""
    return a.pesar(a.mescla(_agachar_b(a, 0.55 + 0.12 * onda), {
        "Hips": [(a.Z, 28)], "Spine": [(a.X, 10)], "Chest": [(a.Z, -14), (a.X, 14)], "Head": [(a.Z, -14), (a.X, -12)],
        "Thigh.L": [(a.X, -12)], "Thigh.R": [(a.X, 14)], "Toe.R": [(a.X, -25)],
        "UpperArm.L": [(a.X, -60), (a.Y, -28)], "Forearm.L": [(a.X, -15)],
        "UpperArm.R": [(a.X, 40), (a.Y, 55)], "Forearm.R": [(a.X, -40)],
    }, a.cauda(onda * 2, 10, -6)), k)


def clipe_030(t, a):
    # Corte de Corrente (investida): baixa de lado como quem surfa, braço esquerdo apontando o alvo e a nadadeira
    # do braço direito armada atrás, balançando na onda (0-0,5); arranca em 0,5 deslizando sem passos, subindo e
    # descendo na onda (0,5-0,78), corta na horizontal com a nadadeira do braço direito na altura do peito
    # (0,78-0,86) e volta à guarda.
    k = a.suave(t / 0.38)
    if t < 0.78:
        onda = math.sin(max(t - 0.30, 0.0) / 0.24 * math.tau) * (0.4 if t < 0.5 else 1.0)
        return _surfe(a, k, onda)
    corte = _curva(t, [(0.78, 0.0), (0.86, 1.0), (0.92, 1.0)])
    volta = 1 - _curva(t, [(0.90, 0.0), (1.0, 1.0)])
    pose = _surfe(a, 1.0)
    pose["UpperArm.R"] = [(a.X, 40 - 115 * corte), (a.Y, 55 - 30 * corte)]
    pose["Forearm.R"] = [(a.X, -40 + 35 * corte)]
    pose["Chest"] = [(a.Z, -14 + 44 * corte), (a.X, 14)]
    pose["UpperArm.L"] = [(a.X, -60 + 70 * corte), (a.Y, -28 - 10 * corte)]
    return a.pesar(pose, volta)


def clipe_059(t, a):
    # Arpão de Maré (projétil, carta exclusiva): vira de lado, aponta o alvo com o braço esquerdo e puxa o direito
    # para trás na altura do ombro, como quem arma um arpão, com o peso no pé de trás e a cauda enrolada, tremendo
    # (0-0,5); em 0,5 dá o passo à frente e arremessa o braço direito reto para o alvo, torcendo o tronco todo, com o
    # esquerdo recolhido na cintura e a cauda chicoteando, e volta.
    armar = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.47, 1.0), (0.56, 0.0)])
    lancar = _curva(t, [(0.46, 0.0), (0.56, 1.0), (0.70, 1.0), (1.0, 0.0)])
    treme = _tremor(t, 0.32, 0.48, 2.5)
    return a.mescla(_agachar_b(a, 0.30 * armar + 0.30 * lancar), {
        "Hips": [(a.Z, -20 * armar + 8 * lancar)], "Spine": [(a.Z, -14 * armar + 12 * lancar), (a.X, -4 * armar + 10 * lancar)],
        "Chest": [(a.Z, -24 * armar + 30 * lancar + treme), (a.X, -6 * armar + 12 * lancar)],
        "Head": [(a.Z, 26 * armar - 14 * lancar)],
        "UpperArm.R": [(a.X, 30 * armar - 88 * lancar), (a.Y, 70 * armar + 14 * lancar)],
        "Forearm.R": [(a.X, -55 * armar - 4 * lancar)], "Hand.R": [(a.X, -20 * armar + 15 * lancar)],
        "UpperArm.L": [(a.X, -82 * armar + 30 * lancar), (a.Y, -12 * armar - 22 * lancar)],
        "Forearm.L": [(a.X, -6 * armar - 60 * lancar)],
        "Thigh.R": [(a.X, 14 * armar + 18 * lancar)], "Thigh.L": [(a.X, 8 * armar - 30 * lancar)],
        "Toe.R": [(a.X, -20 * armar - 25 * lancar)],
        "Shin.L": [(a.X, 20 * lancar)],
    }, a.cauda(2.0 * lancar, 18 * armar + 10 * lancar, 8 * armar - 6 * lancar))


def clipe_060(t, a):
    # Tromba-d'Água (salto, carta exclusiva): agacha fundo como uma rã, o tronco à frente e os braços puxados para
    # trás, tremendo (0-0,5); em 0,5 salta girando uma volta inteira no ar como uma tromba-d'água, pernas encolhidas e
    # braços cruzados diante do peito, a cauda enrolando (0,5-0,8); cai agachado batendo as duas mãos no chão à
    # frente, com o tranco passando pelo corpo (0,8), e se levanta.
    mola = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.48, 1.0), (0.56, 0.0)])
    voo = _curva(t, [(0.48, 0.0), (0.58, 1.0), (0.74, 1.0), (0.82, 0.0)])
    queda = _curva(t, [(0.74, 0.0), (0.82, 1.0), (0.88, 1.0), (1.0, 0.0)])
    giro = 360 * _curva(t, [(0.52, 0.0), (0.78, 1.0)])
    onda = math.sin(max(t - 0.8, 0.0) / 0.2 * math.pi * 3) * (1 - max(t - 0.8, 0.0) / 0.2) * 6 if t > 0.8 else 0.0
    treme = _tremor(t, 0.30, 0.50, 2.5)
    pose = a.mescla(_agachar_b(a, 0.95 * mola + 0.85 * queda), {
        "Hips": [(a.Z, giro)], "Spine": [(a.X, 12 * mola + 10 * queda)],
        "Chest": [(a.X, 20 * mola + 22 * queda + treme + onda)], "Head": [(a.X, -18 * mola - 14 * queda)],
        "UpperArm.L": [(a.X, 50 * mola - 25 * voo - 55 * queda), (a.Y, -18 * mola + 6 * voo - 22 * queda)],
        "UpperArm.R": [(a.X, 50 * mola - 25 * voo - 55 * queda), (a.Y, 18 * mola - 6 * voo + 22 * queda)],
        "Forearm.L": [(a.X, -20 * mola - 100 * voo - 15 * queda)], "Forearm.R": [(a.X, -20 * mola - 100 * voo - 15 * queda)],
        "Thigh.L": [(a.X, -55 * voo)], "Thigh.R": [(a.X, -55 * voo)], "Shin.L": [(a.X, 85 * voo)],
        "Shin.R": [(a.X, 85 * voo)], "Foot.L": [(a.X, -20 * voo)], "Foot.R": [(a.X, -20 * voo)],
    }, a.cauda(giro / 40.0, 18 * voo, -8 * mola + 10 * voo))
    return pose


def atacar(t, a):
    # Golpe básico, o talho de nadadeira: torce o tronco para a direita com o braço direito aberto para trás e a
    # nadadeira virada para o alvo, o esquerdo em guarda à frente (0-0,44); em 0,5 dá o passo com o pé direito e
    # varre o braço na horizontal, na altura do peito, cortando com a nadadeira, e recolhe.
    armar = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.44, 1.0), (0.54, 0.0)])
    golpe = _curva(t, [(0.42, 0.0), (0.54, 1.0), (0.66, 1.0), (1.0, 0.0)])
    return a.mescla(_agachar_b(a, 0.25 * armar + 0.35 * golpe), {
        "Spine": [(a.Z, -12 * armar + 14 * golpe), (a.X, 4 * golpe)],
        "Chest": [(a.Z, -28 * armar + 34 * golpe), (a.X, -4 * armar + 12 * golpe)],
        "Head": [(a.Z, 22 * armar - 16 * golpe)],
        "UpperArm.R": [(a.X, 18 * armar - 80 * golpe), (a.Y, 70 * armar + 22 * golpe)],
        "Forearm.R": [(a.X, -50 * armar - 8 * golpe)],
        "UpperArm.L": [(a.X, -50 * armar + 25 * golpe), (a.Y, -14 * armar - 25 * golpe)],
        "Forearm.L": [(a.X, -45 * armar - 40 * golpe)],
        "Thigh.R": [(a.X, 10 * armar - 32 * golpe)], "Shin.R": [(a.X, 18 * golpe)], "Thigh.L": [(a.X, 14 * golpe)],
        "Toe.L": [(a.X, -25 * golpe)], "Toe.R": [(a.X, -15 * armar)],
    }, a.cauda(2.4 * golpe, 14 * armar + 16 * golpe, 6 * armar))


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): tomba sobre o lado
    # esquerdo com os joelhos dobrados, os dois braços recolhidos diante do peito (o de cima não abre para o céu), o
    # queixo encolhido e a cauda pousada no chão.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return a.mescla({
        "Hips": [(a.Y, 84 * k)], "Spine": [(a.X, 10 * k)], "Chest": [(a.X, 8 * k)], "Neck": [(a.X, 14 * k)],
        "Head": [(a.X, 8 * k), (a.Y, -10 * k)],
        "UpperArm.R": [(a.X, -38 * k), (a.Y, -8 * k)], "Forearm.R": [(a.X, -70 * k)],
        "UpperArm.L": [(a.X, -45 * k), (a.Y, 5 * k)], "Forearm.L": [(a.X, -55 * k)],
        "Thigh.R": [(a.X, -45 * k), (a.Y, 14 * k)], "Thigh.L": [(a.X, -30 * k), (a.Y, 14 * k)],
        "Shin.R": [(a.X, 70 * k)], "Shin.L": [(a.X, 55 * k)],
        # A bacia desce no ritmo do tombo (1 - cos do ângulo), senão o pé de baixo afunda no meio da queda.
        "Hips_loc": (0, 0, -0.50 * (1 - math.cos(math.radians(84 * k))) / (1 - math.cos(math.radians(84)))),
    }, a.cauda(0, 0, -10 * k))


CLIPES = {"clipe_029": (30, clipe_029), "clipe_030": (30, clipe_030), "clipe_059": (27, clipe_059),
    "clipe_060": (36, clipe_060)}
# Substitui clipes do corpo "bipede" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
# Pernas do andar e do correr, presas ao chão (passada.py). Mudou aqui: rode passada.py velamar para a cena.
PASSADA = {
    "andar": Ciclo(0.74, 0.52, {"TR": 0.25, "TL": 0.75},
        quadros=24, alto=0.510, desce=0.04, balanco=0.02, altura=0.14, giro=34),
    "correr": Ciclo(1.0, 0.25, {"TR": 0.25, "TL": 0.75},
        quadros=20, alto=0.625, desce=0.07, balanco=0.05, altura=0.26, giro=48),
}
