"""Talhuno v2: segunda versão do gigante de pedra, para comparar com a primeira (talhuno.py) no visualizador.

Mesma ideia do concept (docs/design-teralume.md §2): tronco retangular enorme, armadura de arenito em camadas, cabeça
embutida entre os ombros, antebraços enormes, desenho mineral geométrico. O que muda em relação à v1:
  - o tronco é feito de lajes empilhadas e um pouco desalinhadas (camadas de arenito), em vez de uma placa só;
  - os blocos têm arestas chanfradas e um tom por face (de cima mais claro, de baixo mais escuro), sem ar de papelão;
  - o rosto aparece: testa, maçãs e queixo de bloco, com uma fresta de olhos acesa;
  - antebraços em dois blocos, punhos com nós dos dedos, coxas, joelhos e canelas blindados;
  - núcleo âmbar (não branco) numa moldura, com rachaduras acesas, e cristais âmbar crescendo nas costas e no ombro.
Para gerar: gerar_criatura.py talhuno_v2 modelos/talhuno_v2/talhuno_v2.glb (não tem cena no jogo ainda).
"""
from mathutils import Vector

NOME = "Talhuno v2"
CORPO = "bipede"

PEDRA = (0.45, 0.40, 0.34)
PEDRA_ESCURA = (0.27, 0.24, 0.21)
SULCO = (0.20, 0.18, 0.16)
ARENITO = (0.80, 0.69, 0.49)
ARENITO_MEDIO = (0.69, 0.58, 0.41)
ARENITO_ESCURO = (0.56, 0.46, 0.33)
AMBAR = (1.00, 0.70, 0.28)
AMBAR_CLARO = (1.00, 0.88, 0.58)
PRETO = (0.05, 0.04, 0.03)

ANIM = {"ondulacao": 0.4}
CHANFRO = 0.035

NOS = [
    ("bacia", (0, 0.02, 1.00), 0.36, None),
    ("lombo", (0, 0.02, 1.28), 0.42, "bacia"),
    ("peito", (0, 0.00, 1.60), 0.50, "lombo"),
    ("cernelha", (0, 0.02, 1.90), 0.42, "peito"),
    ("pescoco", (0, -0.08, 2.00), 0.26, "cernelha"),
    ("cabeca", (0, -0.20, 2.06), 0.25, "pescoco"),
    ("focinho", (0, -0.38, 2.00), 0.15, "cabeca"),
    ("nariz", (0, -0.46, 1.96), 0.08, "focinho"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.64, 0.02, 1.88), 0.29, "peito"),
        (f"cotovelo.{lado}", (s * 0.80, 0.02, 1.42), 0.25, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.84, -0.06, 0.98), 0.27, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.86, -0.08, 0.78), 0.30, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.86, -0.14, 0.64), 0.22, f"pata_d.{lado}"),
        (f"quadril.{lado}", (s * 0.30, 0.02, 0.92), 0.31, "bacia"),
        (f"joelho.{lado}", (s * 0.34, -0.04, 0.54), 0.27, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.34, 0.04, 0.18), 0.23, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.34, -0.02, 0.10), 0.25, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.34, -0.22, 0.09), 0.19, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Pedra em camadas, com um sulco escuro entre uma camada e outra; mais escura perto do chão."""
    altura = p.z + 0.04
    faixa = altura % 0.16
    if faixa < 0.018:
        return SULCO
    cor = PEDRA if int(altura / 0.16) % 2 else mistura(PEDRA, PEDRA_ESCURA, 0.3)
    cor = mistura(cor, PEDRA_ESCURA, (0.5 - p.z) / 0.5)
    if osso == "Head":
        cor = PEDRA_ESCURA
    return cor


def pecas(cone, esfera, P, caixa):
    def bloco(nome, osso, centro, tamanho, cor, rotacao=(0, 0, 0), brilho=0.0):
        caixa(nome, osso, centro, tamanho, cor, rotacao, None, CHANFRO, 1.0, brilho)

    # Tronco: lajes de arenito empilhadas, um pouco desalinhadas, com uma janela no meio para o núcleo.
    bloco("PeitoAlto", "Chest", (0, -0.40, 1.82), (0.88, 0.20, 0.30), ARENITO, (-6, 0, 2))
    bloco("PeitoLadoDir", "Chest", (-0.29, -0.43, 1.57), (0.32, 0.18, 0.28), ARENITO_MEDIO, (0, 0, -4))
    bloco("PeitoLadoEsq", "Chest", (0.29, -0.43, 1.57), (0.32, 0.18, 0.28), ARENITO_MEDIO, (0, 0, 5))
    bloco("PeitoBaixo", "Spine", (0, -0.39, 1.34), (0.80, 0.18, 0.20), ARENITO, (4, 0, -2))
    bloco("CostasAlta", "Chest", (0, 0.42, 1.88), (1.02, 0.22, 0.30), ARENITO_MEDIO, (5, 0, -2))
    bloco("CostasMeio", "Chest", (0, 0.44, 1.60), (0.92, 0.24, 0.30), ARENITO, (0, 0, 3))
    bloco("CostasBaixa", "Spine", (0, 0.40, 1.32), (0.84, 0.20, 0.26), ARENITO_ESCURO, (-4, 0, 0))
    bloco("Cinta", "Spine", (0, -0.02, 1.14), (0.90, 0.80, 0.16), ARENITO_ESCURO, (0, 3, 0))
    # Núcleo âmbar na janela do peito, com moldura de pedra e rachaduras acesas que correm pelas lajes.
    esfera("Nucleo", "Chest", (0, -0.47, 1.57), 0.12, AMBAR, brilho=0.85)
    for i, (dx, dz, largura, altura) in enumerate(((0, 0.16, 0.30, 0.06), (0, -0.16, 0.30, 0.06), (0.15, 0, 0.06, 0.30),
            (-0.15, 0, 0.06, 0.30))):
        bloco(f"Moldura{i}", "Chest", (dx, -0.48, 1.57 + dz), (largura, 0.08, altura), PEDRA_ESCURA)
    centro = Vector((0, -0.52, 1.57))
    for i, direcao in enumerate(((0.30, 0.0, 0.18), (-0.32, 0.0, 0.14), (0.20, 0.0, -0.30), (-0.12, 0.0, -0.34))):
        cone(f"Rachadura{i}", "Chest", centro, centro + Vector(direcao), 0.025, AMBAR, AMBAR_CLARO, 0.3, segmentos=4,
            brilho=1.0, ancorado=False)
    # Rosto entre os ombros: testa, maçãs e queixo de bloco; a fresta dos olhos fica acesa.
    bloco("Testa", "Head", (0, -0.34, 2.18), (0.40, 0.18, 0.12), ARENITO_ESCURO, (12, 0, 0))
    bloco("Queixo", "Head", (0, -0.40, 1.95), (0.28, 0.16, 0.12), ARENITO_ESCURO, (-8, 0, 0))
    for lado, s in (("L", 1.0), ("R", -1.0)):
        bloco(f"Maca.{lado}", "Head", (s * 0.16, -0.36, 2.06), (0.10, 0.14, 0.14), ARENITO_MEDIO, (0, 0, 8 * s))
        esfera(f"Olho.{lado}", "Head", (s * 0.08, -0.42, 2.10), 0.035, AMBAR, (1.8, 0.6, 0.55), brilho=1.0)
        # Ombros: bloco de cima mais alto que a cabeça e um bloco de baixo, deslocados.
        bloco(f"Ombro.{lado}", f"UpperArm.{lado}", (s * 0.68, 0.02, 2.06), (0.58, 0.64, 0.30), ARENITO, (4, -12 * s, 0))
        bloco(f"Ombro2.{lado}", f"UpperArm.{lado}", (s * 0.76, 0.0, 1.84), (0.46, 0.54, 0.22), ARENITO_ESCURO,
            (-3, -16 * s, 0))
        bloco(f"Braco.{lado}", f"UpperArm.{lado}", (s * 0.76, 0.06, 1.60), (0.30, 0.38, 0.30), ARENITO_MEDIO, (0, 0, -10 * s))
        # Antebraço em dois blocos de tons diferentes e punho com os nós dos dedos.
        bloco(f"Antebraco.{lado}", f"Forearm.{lado}", (s * 0.82, -0.03, 1.30), (0.54, 0.52, 0.26), ARENITO, (0, 0, 4 * s))
        bloco(f"Antebraco2.{lado}", f"Forearm.{lado}", (s * 0.84, -0.05, 1.06), (0.50, 0.50, 0.24), ARENITO_MEDIO,
            (0, 3, -3 * s))
        bloco(f"Punho.{lado}", f"Hand.{lado}", (s * 0.86, -0.10, 0.76), (0.46, 0.48, 0.36), ARENITO_ESCURO)
        for i, dx in enumerate((-0.14, 0.0, 0.14)):
            bloco(f"No{i}.{lado}", f"Hand.{lado}", (s * 0.86 + dx, -0.36, 0.74), (0.12, 0.10, 0.14), ARENITO_MEDIO)
        # Pernas blindadas.
        bloco(f"Coxa.{lado}", f"Thigh.{lado}", (s * 0.32, -0.26, 0.82), (0.36, 0.12, 0.28), ARENITO_MEDIO, (8, 0, 0))
        bloco(f"Joelho.{lado}", f"Shin.{lado}", (s * 0.34, -0.26, 0.54), (0.32, 0.14, 0.26), ARENITO)
        bloco(f"Canela.{lado}", f"Shin.{lado}", (s * 0.34, -0.20, 0.32), (0.30, 0.12, 0.22), ARENITO_ESCURO, (-6, 0, 0))
        bloco(f"Pe.{lado}", f"Toe.{lado}", (s * 0.34, -0.14, 0.08), (0.42, 0.48, 0.16), ARENITO_ESCURO)
        for i, dx in enumerate((-0.11, 0.11)):
            bloco(f"Dedo{i}.{lado}", f"Toe.{lado}", (s * 0.34 + dx, -0.42, 0.07), (0.14, 0.14, 0.12), ARENITO_MEDIO)
    # Cristais âmbar crescendo nas costas e no ombro esquerdo.
    for i, (osso, base, ponta, raio) in enumerate((
            ("Chest", (0.22, 0.52, 1.98), (0.30, 0.70, 2.32), 0.08), ("Chest", (0.10, 0.54, 2.00), (0.08, 0.62, 2.26), 0.06),
            ("Chest", (-0.20, 0.52, 1.96), (-0.30, 0.66, 2.20), 0.06), ("UpperArm.L", (0.62, 0.10, 2.18), (0.66, 0.18, 2.42), 0.06),
            ("UpperArm.L", (0.74, 0.0, 2.18), (0.84, 0.04, 2.36), 0.045))):
        cone(f"Cristal{i}", osso, base, ponta, raio, AMBAR, AMBAR_CLARO, segmentos=5, brilho=0.7)
