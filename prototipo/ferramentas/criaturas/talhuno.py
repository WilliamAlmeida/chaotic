"""Talhuno: gigante mineral em volta de um núcleo denso, bípede robusto e monolítico (Rocha, Pedra).

Concept (docs/design-teralume.md §2): tronco retangular enorme, armadura de arenito em camadas, cabeça embutida entre
os ombros, antebraços enormes, desenho mineral geométrico. Ficha: design/conteudo/criaturas-modelos.md.
É a segunda versão (escolhida pelo usuário em 2026-11-23 no visualizador); em relação à primeira:
  - o tronco é feito de lajes empilhadas e um pouco desalinhadas (camadas de arenito), em vez de uma placa só;
  - os blocos têm arestas chanfradas e um tom por face (de cima mais claro, de baixo mais escuro), sem ar de papelão;
  - o rosto aparece: testa, maçãs e queixo de bloco, com uma fresta de olhos acesa;
  - antebraços em dois blocos, punhos com nós dos dedos, coxas, joelhos e canelas blindados;
  - núcleo âmbar (não branco) numa moldura, com rachaduras acesas, e cristais âmbar crescendo nas costas e no ombro.
Versão 3 (frente H2b, 2026-12-19), pedra talhada em vez de caixas iguais: blocos de tamanhos e inclinações diferentes
com chanfro largo e um tom por face, lascas quebradas nas quinas, rachaduras âmbar acesas atravessando os blocos,
musgo nas faces de cima e nas frestas. Rosto com presença: testa pesada saliente, viseira acesa larga, queixo
projetado com duas presas. Ombros assimétricos que se leem de longe (o esquerdo com um aglomerado de cristais âmbar,
o direito coberto de musgo), antebraços que engrossam até punhos maciços com nós de pedra e polegar, peito em duas
placas com o núcleo âmbar facetado na fenda do meio, cinto de pedras, carapaça nas costas e pés largos com dedos.
"""
import math

from mathutils import Vector

NOME = "Talhuno"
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
CINZA = (0.58, 0.54, 0.48)
CINZA_ESCURO = (0.40, 0.37, 0.33)
MUSGO = (0.30, 0.42, 0.20)
MUSGO_CLARO = (0.42, 0.56, 0.26)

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
    # Rachaduras âmbar acesas na pedra que aparece entre os blocos.
    if abs(math.sin(p.x * 9.0 + 2.4 * math.sin(p.z * 5.0 + p.y * 4.0))) < 0.10 and osso != "Head":
        return AMBAR, 1.0
    if n.z > 0.75 and p.z > 1.0:
        return MUSGO  # musgo nas frestas de cima
    return cor


def pecas(cone, esfera, P, caixa):
    def bloco(nome, osso, centro, tamanho, cor, rotacao=(0, 0, 0), chanfro=None, brilho=0.0):
        """Bloco talhado: chanfro largo (proporcional ao bloco) e um tom por face."""
        if chanfro is None:
            chanfro = min(tamanho) * 0.22
        caixa(nome, osso, centro, tamanho, cor, rotacao, None, chanfro, 1.0, brilho)

    def musgo(nome, osso, centro, tamanho, rotacao=(0, 0, 0)):
        caixa(nome, osso, centro, tamanho, MUSGO, rotacao, MUSGO_CLARO, min(tamanho) * 0.4, 0.6)

    def racha(nome, osso, de, ate, largura=0.03):
        """Rachadura âmbar acesa correndo pela face de um bloco."""
        cone(nome, osso, de, ate, largura, AMBAR, AMBAR_CLARO, 0.35, segmentos=4, brilho=1.0, ancorado=False,
            afinar=0.5)

    def lasca(nome, osso, base, ponta, raio, cor=ARENITO_MEDIO):
        cone(nome, osso, base, ponta, raio, cor, CINZA, segmentos=4, afinar=0.15)

    def cristal(nome, osso, base, ponta, raio):
        cone(nome, osso, base, ponta, raio, AMBAR, AMBAR_CLARO, segmentos=5, brilho=0.75)

    # --- Peito: duas placas inclinadas com a fenda do núcleo no meio; barriga em lajes de larguras diferentes ----
    bloco("PeitoEsq", "Chest", (0.25, -0.42, 1.70), (0.42, 0.22, 0.44), ARENITO, (-8, -10, -6))
    bloco("PeitoDir", "Chest", (-0.24, -0.43, 1.68), (0.40, 0.22, 0.40), ARENITO_MEDIO, (-6, 12, 5))
    bloco("Clavicula", "Chest", (0.0, -0.36, 1.94), (0.70, 0.20, 0.14), CINZA, (-14, 0, 2))
    for i, (z, largura, dx, cor) in enumerate(((1.42, 0.66, 0.03, ARENITO_ESCURO), (1.26, 0.58, -0.04, ARENITO_MEDIO))):
        bloco(f"Barriga{i}", "Spine", (dx, -0.40, z), (largura, 0.18, 0.15), cor, (6, 0, 3 - i * 6))
    # Núcleo âmbar facetado na fenda, com brilho por trás e rachaduras que saem dele pelas placas.
    nucleo = Vector((0.0, -0.53, 1.66))
    cone("NucleoCima", "Chest", nucleo, nucleo + Vector((0, 0, 0.16)), 0.10, AMBAR_CLARO, AMBAR, segmentos=4,
        brilho=1.0, ancorado=False)
    cone("NucleoBaixo", "Chest", nucleo, nucleo + Vector((0, 0, -0.16)), 0.10, AMBAR_CLARO, AMBAR, segmentos=4,
        brilho=1.0, ancorado=False)
    bloco("Fenda", "Chest", (0.0, -0.47, 1.66), (0.12, 0.10, 0.50), AMBAR, chanfro=0.02, brilho=0.9)
    racha("RachaPeito0", "Chest", (0.10, -0.545, 1.74), (0.36, -0.53, 1.86))
    racha("RachaPeito1", "Chest", (0.08, -0.545, 1.58), (0.30, -0.53, 1.50))
    racha("RachaPeito2", "Chest", (-0.10, -0.545, 1.70), (-0.34, -0.54, 1.62))
    racha("RachaBarriga", "Spine", (0.05, -0.50, 1.45), (0.22, -0.49, 1.38))

    # --- Rosto: testa pesada, viseira acesa larga, queixo projetado com presas; coroa de lascas ----------------
    bloco("Testa", "Head", (0.0, -0.36, 2.25), (0.56, 0.24, 0.14), CINZA, (10, 0, 0))
    bloco("Viseira", "Head", (0.0, -0.46, 2.11), (0.38, 0.06, 0.075), AMBAR, chanfro=0.015, brilho=1.0)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        bloco(f"Maca.{lado}", "Head", (s * 0.19, -0.40, 2.06), (0.12, 0.16, 0.16), ARENITO_ESCURO, (0, 0, 12 * s))
        cone(f"Presa.{lado}", "Head", (s * 0.10, -0.50, 1.94), (s * 0.13, -0.55, 2.06), 0.035, ARENITO, CINZA,
            segmentos=5, ancorado=False)
    bloco("Queixo", "Head", (0.0, -0.46, 1.91), (0.40, 0.24, 0.16), ARENITO_MEDIO, (-12, 0, 0))
    for i, (x, y, altura) in enumerate(((0.10, -0.18, 0.16), (-0.08, -0.10, 0.20), (0.02, 0.02, 0.13))):
        lasca(f"Coroa{i}", "Head", (x, y, 2.20), (x * 1.4, y + 0.04, 2.20 + altura), 0.07, CINZA_ESCURO)

    # --- Ombros, braços e punhos -------------------------------------------------------------------------------
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Ombro maciço em três blocos desencontrados, mais alto que a cabeça.
        bloco(f"Ombro.{lado}", f"UpperArm.{lado}", (s * 0.70, 0.02, 2.10), (0.62, 0.66, 0.34), ARENITO, (6, -16 * s, 4 * s))
        bloco(f"OmbroFrente.{lado}", f"UpperArm.{lado}", (s * 0.78, -0.30, 1.92), (0.40, 0.18, 0.30), ARENITO_MEDIO,
            (-10, 0, -8 * s))
        bloco(f"OmbroTras.{lado}", f"UpperArm.{lado}", (s * 0.76, 0.32, 1.96), (0.44, 0.20, 0.34), ARENITO_ESCURO,
            (12, 0, 6 * s))
        lasca(f"LascaOmbro.{lado}", f"UpperArm.{lado}", (s * 0.94, -0.10, 2.20), (s * 1.08, -0.12, 2.34), 0.07)
        # Braço: bloco do bíceps e cotoveleira.
        bloco(f"Braco.{lado}", f"UpperArm.{lado}", (s * 0.78, 0.04, 1.62), (0.32, 0.36, 0.30), CINZA, (0, 0, -10 * s))
        bloco(f"Cotovelo.{lado}", f"Forearm.{lado}", (s * 0.82, 0.16, 1.44), (0.26, 0.20, 0.20), ARENITO_ESCURO,
            (20, 0, 6 * s))
        # Antebraço que engrossa até o punho (dois blocos, o de baixo maior).
        bloco(f"Antebraco.{lado}", f"Forearm.{lado}", (s * 0.82, -0.03, 1.30), (0.42, 0.44, 0.24), ARENITO_MEDIO,
            (4, 0, 6 * s))
        bloco(f"Antebraco2.{lado}", f"Forearm.{lado}", (s * 0.85, -0.05, 1.08), (0.56, 0.56, 0.24), ARENITO,
            (-3, 4, -4 * s))
        # Punho maciço: bloco grande, quatro nós de pedra e o polegar.
        bloco(f"Punho.{lado}", f"Hand.{lado}", (s * 0.86, -0.10, 0.76), (0.52, 0.54, 0.40), ARENITO_ESCURO, (0, 0, 3 * s))
        for i, dx in enumerate((-0.18, -0.06, 0.06, 0.18)):
            bloco(f"No{i}.{lado}", f"Hand.{lado}", (s * 0.86 + dx, -0.38, 0.78 - abs(dx) * 0.2), (0.12, 0.12, 0.15),
                CINZA if i % 2 else ARENITO_MEDIO, (0, 0, 8 * (i - 1.5)))
        bloco(f"Polegar.{lado}", f"Hand.{lado}", (s * 0.60, -0.26, 0.86), (0.12, 0.16, 0.18), ARENITO_MEDIO, (0, 0, -20 * s))

    # Ombro esquerdo: aglomerado de cristais âmbar. Ombro direito: manto de musgo com uma lasca.
    for i, (base, ponta, raio) in enumerate((((0.66, 0.06, 2.24), (0.70, 0.12, 2.62), 0.09),
            ((0.80, -0.04, 2.24), (0.96, -0.06, 2.50), 0.07), ((0.56, 0.20, 2.24), (0.46, 0.30, 2.48), 0.06),
            ((0.84, 0.18, 2.22), (0.98, 0.30, 2.40), 0.05))):
        cristal(f"CristalOmbro{i}", "UpperArm.L", base, ponta, raio)
    musgo("MusgoOmbro", "UpperArm.R", (-0.70, 0.04, 2.27), (0.50, 0.52, 0.06), (6, 16, -4))
    musgo("MusgoOmbro2", "UpperArm.R", (-0.86, 0.22, 2.24), (0.20, 0.22, 0.06), (14, 0, 10))
    musgo("MusgoTesta", "Head", (0.12, -0.32, 2.28), (0.24, 0.16, 0.05), (18, 0, 6))

    # --- Cinto de pedras, saiote e carapaça nas costas ---------------------------------------------------------
    for i in range(7):
        a = i / 7 * math.tau + 0.2
        x, y = math.sin(a) * 0.46, -math.cos(a) * 0.42
        bloco(f"Cinto{i}", "Hips", (x, y, 1.12), (0.24, 0.18, 0.18 + 0.03 * (i % 3)), CINZA_ESCURO if i % 2 else CINZA,
            (0, 0, -math.degrees(a)))
    bloco("SaioteTras", "Hips", (0, 0.38, 0.94), (0.66, 0.14, 0.26), ARENITO_MEDIO, (-10, 0, 3))
    bloco("Carapaca", "Chest", (0.02, 0.46, 1.74), (0.96, 0.28, 0.56), ARENITO, (8, 0, -3))
    bloco("CarapacaBaixa", "Spine", (-0.03, 0.42, 1.36), (0.78, 0.22, 0.30), ARENITO_ESCURO, (-6, 0, 4))
    racha("RachaCostas0", "Chest", (-0.30, 0.61, 1.86), (0.10, 0.62, 1.62))
    racha("RachaCostas1", "Chest", (0.10, 0.62, 1.62), (0.36, 0.61, 1.52))
    for i, (base, ponta, raio) in enumerate((((0.24, 0.56, 1.98), (0.34, 0.80, 2.30), 0.09),
            ((0.06, 0.58, 2.00), (0.02, 0.72, 2.24), 0.06), ((-0.24, 0.56, 1.94), (-0.36, 0.74, 2.16), 0.07))):
        cristal(f"CristalCostas{i}", "Chest", base, ponta, raio)
    musgo("MusgoCostas", "Chest", (-0.20, 0.50, 2.03), (0.36, 0.24, 0.06), (8, 0, -4))

    # --- Pernas: coxas, joelhos, canelas e pés largos com dedos -------------------------------------------------
    for lado, s in (("L", 1.0), ("R", -1.0)):
        bloco(f"Coxa.{lado}", f"Thigh.{lado}", (s * 0.32, -0.24, 0.80), (0.38, 0.14, 0.30), ARENITO_MEDIO, (8, 0, 4 * s))
        bloco(f"CoxaTras.{lado}", f"Thigh.{lado}", (s * 0.34, 0.24, 0.78), (0.34, 0.12, 0.30), ARENITO_ESCURO, (-6, 0, 0))
        bloco(f"Joelho.{lado}", f"Shin.{lado}", (s * 0.35, -0.28, 0.55), (0.30, 0.16, 0.22), CINZA, (-12, 0, -6 * s))
        bloco(f"Canela.{lado}", f"Shin.{lado}", (s * 0.34, -0.21, 0.32), (0.34, 0.12, 0.26), ARENITO, (-4, 0, 3 * s))
        bloco(f"Panturrilha.{lado}", f"Shin.{lado}", (s * 0.35, 0.22, 0.36), (0.28, 0.12, 0.26), ARENITO_MEDIO, (8, 0, 0))
        bloco(f"Pe.{lado}", f"Toe.{lado}", (s * 0.35, -0.14, 0.09), (0.48, 0.54, 0.18), ARENITO_ESCURO, (0, 0, 3 * s))
        for i, dx in enumerate((-0.14, 0.0, 0.14)):
            bloco(f"Dedo{i}.{lado}", f"Toe.{lado}", (s * 0.35 + dx, -0.44, 0.07), (0.13, 0.14, 0.12),
                CINZA if i == 1 else ARENITO_MEDIO, (0, 0, 10 * (i - 1)))
        lasca(f"LascaJoelho.{lado}", f"Shin.{lado}", (s * 0.36, -0.34, 0.60), (s * 0.40, -0.44, 0.68), 0.05, CINZA)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def _agachar_b(a, k):
    """Bípede: dobra as duas pernas (k de 0 a 1) para o corpo descer sem os pés afundarem."""
    return {"Thigh.L": [(a.X, -50 * k)], "Thigh.R": [(a.X, -50 * k)], "Shin.L": [(a.X, 85 * k)],
        "Shin.R": [(a.X, 85 * k)], "Foot.L": [(a.X, -35 * k)], "Foot.R": [(a.X, -35 * k)], "Hips_loc": (0, 0, -0.22 * k)}


def _muralha(a, k):
    """Braços cruzados à frente do peito, como um paredão."""
    return {"UpperArm.L": [(a.X, -70 * k), (a.Y, 24 * k)], "UpperArm.R": [(a.X, -70 * k), (a.Y, -24 * k)],
        "Forearm.L": [(a.X, -95 * k)], "Forearm.R": [(a.X, -95 * k)]}


def clipe_027(t, a):
    # Avanço do Monólito (investida): baixa o ombro e cruza os braços como um paredão, firmando os pés (0-0,5),
    # avança em passadas pesadas (0,5-0,84) e termina num tranco de ombro (0,84-1).
    firme = a.mescla(_agachar_b(a, 0.45), _muralha(a, 1.0), {
        "Spine": [(a.X, 16)], "Chest": [(a.X, 14), (a.Z, -12)], "Head": [(a.X, -14)],
    })
    if t < 0.5:
        return a.pesar(firme, a.suave(t / 0.45))
    f = (t - 0.5) * 3 * math.tau
    passadas = a.mescla(a.b_andar((t - 0.5) * 3, 1.3, 0.0), _muralha(a, 1.0), {
        "Spine": [(a.X, 20)], "Chest": [(a.X, 16), (a.Z, -12)], "Head": [(a.X, -16)],
        "Hips_loc": (0, 0, -0.06 + 0.03 * abs(math.cos(f))),
    })
    passadas["UpperArm.L"] = [(a.X, -70), (a.Y, 24)]
    passadas["UpperArm.R"] = [(a.X, -70), (a.Y, -24)]
    if t < 0.84:
        return a.transicao(firme, passadas, a.suave((t - 0.5) / 0.08))
    tranco = a.mescla(_agachar_b(a, 0.3), _muralha(a, 1.0), {
        "Spine": [(a.X, 26)], "Chest": [(a.X, 20), (a.Z, -28)], "Head": [(a.X, -18), (a.Z, 14)],
        "Thigh.L": [(a.X, -30)], "Thigh.R": [(a.X, 20)],
    })
    u = (t - 0.84) / 0.16
    return a.pesar(a.transicao(passadas, tranco, a.suave(u / 0.35)), 1 - a.suave((u - 0.5) / 0.5))


def clipe_028(t, a):
    # Pilar Erguido (área): agacha e enfia as mãos no chão (0-0,4), arranca o pilar puxando os dois braços para o
    # alto e se esticando (0,4-0,55), segura e volta.
    baixo = a.mescla(_agachar_b(a, 0.9), {
        "Spine": [(a.X, 20)], "Chest": [(a.X, 30)], "Head": [(a.X, -24)],
        "UpperArm.L": [(a.X, -40), (a.Y, -10)], "UpperArm.R": [(a.X, -40), (a.Y, 10)],
    })
    alto = {
        "Chest": [(a.X, -12)], "Head": [(a.X, -16)], "UpperArm.L": [(a.X, -165), (a.Y, -12)],
        "UpperArm.R": [(a.X, -165), (a.Y, 12)], "Forearm.L": [(a.X, -10)], "Forearm.R": [(a.X, -10)],
        "Hips_loc": (0, 0, 0.04),
    }
    if t < 0.4:
        tremor = 2 * math.sin(t * math.tau * 10) * a.suave((t - 0.25) / 0.1)
        return a.mescla(a.pesar(baixo, a.suave(t / 0.3)), {"Chest": [(a.Z, tremor)]})
    if t < 0.55:
        return a.transicao(baixo, alto, a.suave((t - 0.4) / 0.15))
    return a.pesar(alto, 1 - a.suave((t - 0.68) / 0.32))


CLIPES = {"clipe_027": (30, clipe_027), "clipe_028": (30, clipe_028)}
