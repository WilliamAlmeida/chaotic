"""Prismolito: construto cristalino, místico flutuante e geométrico (Rocha, Pedra + Tempestade).

Concept (docs/design-teralume.md §2): corpo de pedra facetada, fragmentos de prisma em volta dos ombros, núcleo de
cristal ciano luminoso, silhueta geométrica e simétrica. Ficha: design/conteudo/criaturas-modelos.md.
É o único "geométrico" do elenco (versão 2, frente H2b, 2026-12-19): o tronco é uma gema de seis faces (bipirâmide)
com o núcleo em octaedro aceso na frente, a cabeça é um octaedro com coroa de cristais, viseira e olho em fresta, as
ombreiras são prismas sextavados com cristais crescendo, os antebraços são manoplas facetadas com garras de cristal,
nas costas há uma auréola de seis fragmentos presos por raios acesos (a silhueta dele de frente) e o corpo de baixo
desce em anéis sextavados girados, cada vez menores, até uma ponta de cristal acesa. Entre as peças, a pedra escura
tem veios de cristal acesos.
"""
import math

from mathutils import Vector

NOME = "Prismolito"
CORPO = "mistico"

# Paleta (sRGB). O lilás-pedra é a cor do Prismolito de primitivas; o ciano-gelo, a cor_detalhe dele.
PEDRA = (0.47, 0.44, 0.56)
PEDRA_ESCURA = (0.30, 0.28, 0.38)
PEDRA_FUNDA = (0.20, 0.19, 0.27)
PEDRA_CLARA = (0.64, 0.60, 0.76)
PEDRA_BRANCA = (0.80, 0.78, 0.90)
CRISTAL = (0.62, 0.90, 1.00)
CRISTAL_CLARO = (0.86, 0.98, 1.00)
VIOLETA = (0.66, 0.52, 0.96)
VIOLETA_ESCURO = (0.42, 0.30, 0.70)
PRETO = (0.04, 0.04, 0.08)

NOS = [
    ("bacia", (0, 0.02, 1.00), 0.19, None),
    ("lombo", (0, 0.00, 1.18), 0.16, "bacia"),
    ("peito", (0, -0.02, 1.40), 0.22, "lombo"),
    ("cernelha", (0, 0.00, 1.60), 0.18, "peito"),
    ("pescoco", (0, -0.02, 1.72), 0.08, "cernelha"),
    ("cabeca", (0, -0.04, 1.86), 0.12, "pescoco"),
    ("focinho", (0, -0.10, 1.85), 0.06, "cabeca"),
    ("nariz", (0, -0.13, 1.84), 0.03, "focinho"),
    ("cauda0", (0, 0.02, 0.88), 0.17, "bacia"),
    ("cauda1", (0, 0.02, 0.76), 0.14, "cauda0"),
    ("cauda2", (0, 0.02, 0.64), 0.11, "cauda1"),
    ("cauda3", (0, 0.02, 0.53), 0.08, "cauda2"),
    ("cauda4", (0, 0.02, 0.44), 0.05, "cauda3"),
    ("cauda5", (0, 0.02, 0.37), 0.03, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.26, 0.00, 1.54), 0.09, "peito"),
        (f"cotovelo.{lado}", (s * 0.40, 0.02, 1.30), 0.06, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.46, -0.06, 1.08), 0.05, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.47, -0.08, 1.02), 0.06, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.48, -0.13, 0.96), 0.045, f"pata_d.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _veio(p):
    """Veios de cristal: linhas finas e retas em ziguezague (onde uma onda triangular passa perto de zero)."""
    u = p.z * 4.0 + 1.5 * abs(((p.x + p.y) * 3.0) % 2.0 - 1.0)
    return abs(u % 1.0 - 0.5) < 0.035


def pintar(osso, p, n, P):
    """Pedra escura entre as peças, com veios de cristal acesos; a ponta do corpo vira cristal aceso."""
    if osso.startswith("Tail"):
        i = int(osso[4])
        if i >= 4:
            return CRISTAL, 0.6
        return (CRISTAL, 0.8) if _veio(p) else PEDRA_FUNDA
    if osso == "Head":
        return PEDRA_ESCURA
    if _veio(p):
        return CRISTAL, 0.8
    return PEDRA_ESCURA


def pecas(cone, esfera, P, caixa):
    def faceta(nome, osso, base, ponta, raio, cor_base, cor_ponta, lados=6, afinar=0.04, giro=0.0, brilho=0.0):
        """Prisma ou pirâmide de `lados` faces, solto do corpo (não ancorado), girado `giro` graus no próprio eixo."""
        base, ponta = Vector(base), Vector(ponta)
        eixo = (ponta - base).normalized()
        lateral = Vector((math.cos(math.radians(giro)), math.sin(math.radians(giro)), 0))
        if abs(lateral.dot(eixo)) > 0.95:
            lateral = Vector((0, math.cos(math.radians(giro)), math.sin(math.radians(giro))))
        cone(nome, osso, base, ponta, raio, cor_base, cor_ponta, segmentos=lados, afinar=afinar, brilho=brilho,
            ancorado=False, lamina=tuple(lateral))

    def cristal(nome, osso, base, ponta, raio, cor=CRISTAL, brilho=0.5):
        faceta(nome, osso, base, ponta, raio, cor, CRISTAL_CLARO, 5, 0.04, 0.0, brilho)

    # --- Tronco: gema de seis faces (bipirâmide) com o núcleo em octaedro aceso na frente ----------------------
    equador = Vector((0, -0.02, 1.40))
    faceta("GemaCima", "Chest", equador, equador + Vector((0, 0.02, 0.34)), 0.30, PEDRA, PEDRA_CLARA, giro=30)
    faceta("GemaBaixo", "Spine", equador, equador + Vector((0, 0.02, -0.30)), 0.30, PEDRA, PEDRA_ESCURA, giro=30)
    faceta("Cinta", "Chest", equador + Vector((0, 0, -0.025)), equador + Vector((0, 0, 0.025)), 0.315, PEDRA_BRANCA,
        PEDRA_BRANCA, afinar=1.0, giro=30)
    nucleo = Vector((0, -0.235, 1.42))
    faceta("Moldura", "Chest", nucleo + Vector((0, 0.04, 0)), nucleo + Vector((0, -0.01, 0)), 0.11, PEDRA_FUNDA,
        PEDRA_FUNDA, lados=4, afinar=0.85, giro=0)
    faceta("NucleoCima", "Chest", nucleo + Vector((0, -0.02, 0)), nucleo + Vector((0, -0.02, 0.12)), 0.07, CRISTAL_CLARO,
        CRISTAL, lados=4, brilho=1.0)
    faceta("NucleoBaixo", "Chest", nucleo + Vector((0, -0.02, 0)), nucleo + Vector((0, -0.02, -0.12)), 0.075,
        CRISTAL_CLARO, CRISTAL, lados=4, brilho=1.0)
    # Faces de cristal acesas nos flancos da gema.
    for lado, s in (("L", 1.0), ("R", -1.0)):
        cristal(f"Flanco.{lado}", "Chest", (s * 0.22, -0.08, 1.40), (s * 0.34, -0.10, 1.52), 0.04, VIOLETA, 0.4)

    # --- Cabeça: octaedro com viseira, olho em fresta, coroa de cristais e "orelhas" de prisma -----------------
    centro = P["cabeca"] + Vector((0, -0.02, 0.02))
    faceta("OctaCima", "Head", centro, centro + Vector((0, 0, 0.25)), 0.16, PEDRA, PEDRA_CLARA, lados=4, giro=45)
    faceta("OctaBaixo", "Head", centro, centro + Vector((0, 0, -0.19)), 0.16, PEDRA, PEDRA_ESCURA, lados=4, giro=45)
    faceta("Viseira", "Head", centro + Vector((0, 0, 0.0)), centro + Vector((0, 0, 0.055)), 0.175, PEDRA_FUNDA,
        PEDRA_FUNDA, lados=4, afinar=0.8, giro=45)
    # Gola sextavada em volta do pescoço (une a cabeça à gema).
    faceta("Gola", "Neck", P["cernelha"] + Vector((0, -0.01, 0.02)), P["cernelha"] + Vector((0, -0.01, 0.17)), 0.19,
        PEDRA_CLARA, PEDRA, afinar=0.55, giro=0)
    esfera("Olho", "Head", centro + Vector((0, -0.135, 0.03)), 0.04, CRISTAL_CLARO, (2.4, 0.5, 0.45), brilho=1.0)
    for i, (dx, altura, raio) in enumerate(((0.0, 0.30, 0.045), (0.06, 0.20, 0.035), (-0.06, 0.20, 0.035))):
        cristal(f"Coroa{i}", "Head", centro + Vector((dx, 0.02, 0.16)), centro + Vector((dx * 2.2, 0.04, 0.16 + altura)),
            raio, CRISTAL, 0.55)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        cristal(f"Orelha.{lado}", "Head", centro + Vector((s * 0.10, 0.02, 0.04)), centro + Vector((s * 0.30, 0.08, 0.16)),
            0.035, VIOLETA, 0.4)

    # --- Ombros e braços ---------------------------------------------------------------------------------------
    for lado, s in (("L", 1.0), ("R", -1.0)):
        ombro, cot, pul = P[f"ombro.{lado}"], P[f"cotovelo.{lado}"], P[f"pulso.{lado}"]
        # Ombreira: prisma sextavado inclinado para fora, com cristais crescendo em leque.
        faceta(f"Ombreira.{lado}", f"UpperArm.{lado}", ombro + Vector((-s * 0.03, 0, -0.02)),
            ombro + Vector((s * 0.12, 0, 0.14)), 0.14, PEDRA_CLARA, PEDRA_BRANCA, afinar=0.7, giro=0)
        for i, (dx, dy, altura, raio, cor) in enumerate(((0.04, 0.0, 0.34, 0.06, CRISTAL), (0.14, 0.05, 0.24, 0.05, CRISTAL),
                (0.0, 0.08, 0.22, 0.045, VIOLETA), (0.10, -0.07, 0.18, 0.04, CRISTAL))):
            base = ombro + Vector((s * (0.06 + dx * 0.4), dy, 0.12))
            cristal(f"Prisma{i}.{lado}", f"UpperArm.{lado}", base, base + Vector((s * dx * 1.2, dy * 0.8, altura)), raio,
                cor, 0.5)
        # Braço facetado e manopla que abre para o punho, com uma faixa acesa.
        faceta(f"Braco.{lado}", f"UpperArm.{lado}", ombro.lerp(cot, 0.25), cot, 0.07, PEDRA, PEDRA_ESCURA, lados=5,
            afinar=0.8)
        faceta(f"Manopla.{lado}", f"Forearm.{lado}", cot.lerp(pul, 0.1), pul + (pul - cot).normalized() * 0.03, 0.06,
            PEDRA_ESCURA, PEDRA_CLARA, lados=6, afinar=1.75)
        faceta(f"FaixaManopla.{lado}", f"Forearm.{lado}", cot.lerp(pul, 0.62), cot.lerp(pul, 0.72), 0.09, CRISTAL,
            CRISTAL, lados=6, afinar=1.0, brilho=0.7)
        # Garras de cristal (três por mão).
        mao = P[f"pata_d.{lado}"]
        for i, dx in enumerate((-0.04, 0.0, 0.04)):
            cristal(f"Garra{i}.{lado}", f"Hand.{lado}", mao + Vector((s * dx, -0.01, 0.0)),
                mao + Vector((s * dx * 1.8, -0.10, -0.14)), 0.025, VIOLETA if i == 1 else CRISTAL, 0.5)

    # --- Costas: auréola de seis fragmentos presos por raios acesos a uma placa sextavada ---------------------
    centro_costas = Vector((0, 0.36, 1.56))
    faceta("Placa", "Chest", centro_costas + Vector((0, -0.12, 0)), centro_costas + Vector((0, 0.02, 0)), 0.12, PEDRA,
        PEDRA_CLARA, afinar=0.75, giro=0)
    cristal("JoiaCostas", "Chest", centro_costas, centro_costas + Vector((0, 0.08, 0)), 0.05, CRISTAL_CLARO, 0.9)
    for i in range(6):
        a = math.radians(30 + i * 60)
        d = Vector((math.cos(a), 0, math.sin(a)))
        fragmento = centro_costas + d * 0.40
        faceta(f"Raio{i}", "Chest", centro_costas + d * 0.08, fragmento - d * 0.04, 0.014, CRISTAL, CRISTAL_CLARO, lados=4,
            afinar=0.7, brilho=0.8)
        cristal(f"Fragmento{i}", "Chest", fragmento - d * 0.07, fragmento + d * 0.16, 0.06, VIOLETA if i % 2 else CRISTAL,
            0.5)
        faceta(f"FragmentoBase{i}", "Chest", fragmento - d * 0.07, fragmento - d * 0.13, 0.06, PEDRA_ESCURA, PEDRA_FUNDA,
            lados=5)

    # --- Corpo de baixo: anéis sextavados girados, cada vez menores, e a ponta de cristal acesa ----------------
    for i, (osso, cima, baixo, raio) in enumerate((("Hips", 1.08, 0.95, 0.23), ("Tail1", 0.93, 0.81, 0.20),
            ("Tail2", 0.79, 0.68, 0.16), ("Tail3", 0.66, 0.57, 0.125), ("Tail4", 0.55, 0.48, 0.09))):
        cor = PEDRA_CLARA if i % 2 else PEDRA
        faceta(f"Anel{i}", osso, (0, 0.02, cima), (0, 0.02, baixo), raio, cor, PEDRA_ESCURA, afinar=0.78, giro=30 * i)
    cristal("Ponta", "Tail5", (0, 0.02, 0.52), (0, 0.02, 0.18), 0.075, CRISTAL, 0.8)
    # Raízes de cristal saindo do segundo anel, para fora e para baixo.
    for i in range(4):
        a = i / 4 * math.tau + math.pi / 4
        d = Vector((math.cos(a), math.sin(a), 0))
        base = Vector((0, 0.02, 0.86)) + d * 0.14
        cristal(f"Raiz{i}", "Tail1", base, base + d * 0.14 + Vector((0, 0, -0.18)), 0.035, VIOLETA if i % 2 else CRISTAL,
            0.4)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
# Modelo do jogo (v2): anel de cristal grosso e inclinado em volta da cintura (osso Spine, raio externo ~0,31, de z 1,17
# a 1,37). Regra de todos os clipes: braço abaixo do anel fica sempre aberto para fora (UpperArm.R com Y >= 0,
# UpperArm.L com Y <= 0); braço que cruza a frente do corpo passa acima do anel, na altura dos ombros.
def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _bracos(a, x_dir, y_dir, ante_dir, x_esq=None, y_esq=None, ante_esq=None):
    """Os dois braços: X (frente < 0), abertura para fora (> 0 nos dois lados) e dobra do antebraço."""
    x_esq = x_dir if x_esq is None else x_esq
    y_esq = y_dir if y_esq is None else y_esq
    ante_esq = ante_dir if ante_esq is None else ante_esq
    return {"UpperArm.R": [(a.Y, y_dir), (a.X, x_dir)], "UpperArm.L": [(a.Y, -y_esq), (a.X, x_esq)],
        "Forearm.R": [(a.X, ante_dir)], "Forearm.L": [(a.X, ante_esq)]}


def clipe_023(t, a):
    # Feixe Refratado (projétil): sobe abrindo os braços bem para os lados e para o alto, o tronco para trás,
    # captando a luz (0-0,4); fecha os dois braços para a frente na altura dos ombros, as mãos quase juntas como as
    # faces de um prisma (0,4-0,5); em 0,5 dispara e o corpo recua com o tranco, e volta.
    abrir = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.42, 1.0), (0.5, 0.0)])
    mirar = _curva(t, [(0.40, 0.0), (0.5, 1.0), (0.70, 1.0), (1.0, 0.0)])
    tranco = _curva(t, [(0.48, 0.0), (0.54, 1.0), (0.66, 0.3), (1.0, 0.0)])
    tremor = 2.5 * math.sin(t * 80) * abrir if 0.2 < t < 0.45 else 0.0
    return a.mescla(_bracos(a, -55 * abrir - 88 * mirar, 75 * abrir + 6 * mirar, -50 * abrir - 6 * mirar), {
        "Spine": [(a.X, -4 * abrir + 4 * mirar)], "Chest": [(a.X, -12 * abrir + 6 * mirar - 10 * tranco + tremor)],
        "Head": [(a.X, -10 * abrir - 4 * mirar)],
        "Hips_loc": (0, 0.14 * tranco, 0.10 * abrir + 0.04 * mirar),
    }, a.manto(t * math.tau, 4, 20 * abrir - 30 * tranco))


def clipe_024(t, a):
    # Prisma Fincado (área): sobe com os dois braços erguidos e as mãos acima da cabeça (o braço sobe só até 104°, senão os estilhaços do ombro descem no anel), o
    # corpo esticado (0-0,42); despenca em 0,5 abrindo os braços em leque para os lados e para baixo, como estilhaços
    # cravando no chão em volta (longe do anel), o tronco curvado; treme, fica fincado e se ergue.
    alto = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.43, 1.0), (0.5, 0.0)])
    finca = _curva(t, [(0.43, 0.0), (0.5, 1.0), (0.72, 1.0), (1.0, 0.0)])
    tremor = 3.0 * math.sin(t * 110) * (1 - abs(t - 0.6) / 0.1) if 0.5 < t < 0.7 else 0.0
    return a.mescla(_bracos(a, -104 * alto - 20 * finca, 8 * alto + 80 * finca, -65 * alto + 10 * finca), {
        "Spine": [(a.X, -4 * alto + 14 * finca)], "Chest": [(a.X, -8 * alto + 18 * finca + tremor)],
        "Head": [(a.X, -14 * alto - 8 * finca)],
        "Hips_loc": (0, 0, 0.28 * alto - 0.16 * finca),
    }, a.manto(t * math.tau, 4, -20 * alto + 30 * finca))


def clipe_053(t, a):
    # Rodopio Prismático (investida): torce o tronco para trás abrindo os braços, como uma mola de cristal, e recua
    # o corpo (0-0,42); fecha os braços para trás rentes ao corpo e deita para a frente (0,42-0,5); avança girando no
    # próprio eixo como uma broca de prisma, duas voltas (0,5-0,86), e freia se endireitando.
    torcer = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.44, 1.0), (0.5, 0.0)])
    lanca = _curva(t, [(0.42, 0.0), (0.5, 1.0), (0.84, 1.0), (1.0, 0.0)])
    giro = 720 * _curva(t, [(0.5, 0.0), (0.86, 1.0)]) - 40 * torcer
    pose = a.mescla(_bracos(a, -30 * torcer + 55 * lanca, 70 * torcer + 12 * lanca, -40 * torcer - 10 * lanca), {
        "Chest": [(a.X, -8 * torcer + 6 * lanca)], "Head": [(a.X, -6 * torcer - 22 * lanca)],
        "Hips_loc": (0, 0.12 * torcer - 0.05 * lanca, 0.06 * torcer),
    }, a.manto(t * math.tau * 2, 3, 60 * lanca))
    pose["Hips"] = [(a.Z, giro), (a.X, 34 * lanca)]
    return pose


def clipe_054(t, a):
    # Estilhaço Cadente (salto): afunda e ergue os braços em V acima da cabeça, como as pontas de um cristal (0-0,5); sobe
    # esticado girando uma volta (0,5-0,78); cai em 0,8 abrindo os braços em leque para os lados, o corpo dando um
    # tranco para baixo como cristal que estilhaça, e se recompõe.
    afundar = _curva(t, [(0.0, 0.0), (0.4, 1.0), (0.5, 0.0)])
    ponta = _curva(t, [(0.05, 0.0), (0.42, 1.0), (0.74, 1.0), (0.8, 0.0)])
    estilhaca = _curva(t, [(0.74, 0.0), (0.8, 1.0), (0.88, 1.0), (1.0, 0.0)])
    giro = 360 * _curva(t, [(0.5, 0.0), (0.78, 1.0)])
    onda = 4.0 * math.sin(t * 120) * (1 - (t - 0.8) / 0.12) if 0.8 < t < 0.92 else 0.0
    pose = a.mescla(_bracos(a, -104 * ponta - 25 * estilhaca, 8 * ponta + 85 * estilhaca, -65 * ponta + 10 * estilhaca),
        {
        "Spine": [(a.X, 8 * afundar + 10 * estilhaca)], "Chest": [(a.X, 10 * afundar - 6 * ponta + 14 * estilhaca + onda)],
        "Head": [(a.X, -10 * ponta - 6 * estilhaca)],
        "Hips_loc": (0, 0, -0.14 * afundar + 0.10 * ponta * (1 - afundar) - 0.16 * estilhaca),
    }, a.manto(t * math.tau, 4, -15 * ponta + 35 * estilhaca))
    pose["Hips"] = [(a.Z, giro)]
    return pose


def atacar(t, a):
    # Golpe básico: estocada de estilhaço. Leva o braço direito à frente na altura do ombro, a mão de cristal
    # dobrada para cima, e torce o tronco para a direita, puxando o braço para trás (0-0,4); em 0,5 estoca para a
    # frente, o tronco girando para a esquerda e o corpo avançando um pouco; recolhe. O braço nunca desce ao anel.
    armar = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.42, 1.0), (0.5, 0.0)])
    estocar = _curva(t, [(0.42, 0.0), (0.5, 1.0), (0.64, 1.0), (1.0, 0.0)])
    return a.mescla({
        "UpperArm.R": [(a.Y, 20 * armar + 4 * estocar), (a.X, -75 * armar - 92 * estocar)],
        "Forearm.R": [(a.X, -70 * armar - 4 * estocar)], "Hand.R": [(a.X, 20 * armar)],
        "UpperArm.L": [(a.Y, -62 * armar - 22 * estocar), (a.X, 15 * armar + 20 * estocar)],
        "Forearm.L": [(a.X, -20 * armar)],
        "Spine": [(a.Z, -14 * armar + 10 * estocar)],
        "Chest": [(a.Z, -36 * armar + 24 * estocar), (a.X, -6 * armar + 10 * estocar)],
        "Head": [(a.Z, 18 * armar - 16 * estocar)],
        "Hips_loc": (0, 0.05 * armar - 0.10 * estocar, 0),
    }, a.manto(t * math.tau, 4, 20 * estocar))


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): a luz apaga, os
    # braços caem para a frente do peito (acima do anel) e ele tomba de lado no chão, os braços deitados.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    # Os dois braços vão para a frente do peito (acima do anel): deitado, ficam paralelos ao chão.
    return a.mescla(_bracos(a, -80 * k, -15 * k, -10 * k, x_esq=-70 * k, y_esq=-25 * k, ante_esq=-20 * k), {
        "Hips": [(a.Y, 82 * k)], "Spine": [(a.X, 8 * k)], "Chest": [(a.X, 14 * k)], "Head": [(a.X, 22 * k)],
        "Hips_loc": (0, 0, -0.62 * k),
    }, a.manto(0, 0, 45 * k))


CLIPES = {"clipe_023": (24, clipe_023), "clipe_024": (30, clipe_024), "clipe_053": (30, clipe_053),
    "clipe_054": (36, clipe_054)}
# Substitui clipes do corpo "mistico" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
