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

from passada import Ciclo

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
# Regras do modelo novo (golem de blocos, v2 do Blender): as ombreiras são blocos grandes presos ao peito, por cima da
# junta do ombro. Braço acima da horizontal (UpperArm X < -95) ou aberto para o lado (mais de ~20°) atravessa a
# ombreira, então os punhos sobem dobrando o cotovelo, nunca erguendo o braço inteiro. Sinais: UpperArm X negativo leva
# o braço à frente; abrir para o lado é Y positivo no braço direito e negativo no esquerdo.
def _agachar_b(a, k):
    """Bípede: dobra as duas pernas (k de 0 a 1) para o corpo descer sem os pés afundarem."""
    return {"Thigh.L": [(a.X, -50 * k)], "Thigh.R": [(a.X, -50 * k)], "Shin.L": [(a.X, 85 * k)],
        "Shin.R": [(a.X, 85 * k)], "Foot.L": [(a.X, -35 * k)], "Foot.R": [(a.X, -35 * k)], "Hips_loc": (0, 0, -0.22 * k)}


def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _somar(*poses):
    """Junta poses somando as rotações de cada osso e também o deslocamento do corpo (Hips_loc)."""
    saida, loc = {}, [0.0, 0.0, 0.0]
    for pose in poses:
        for osso, valor in pose.items():
            if osso == "Hips_loc":
                loc = [loc[i] + valor[i] for i in range(3)]
            else:
                saida.setdefault(osso, []).extend(valor)
    saida["Hips_loc"] = tuple(loc)
    return saida


def _bracos(a, frente, abrir=0.0, cotovelo=0.0, lado="LR"):
    """Os dois braços (ou um, `lado` = "L"/"R") na mesma pose: `frente` (graus, negativo à frente), `abrir` (graus para
    fora; negativo fecha para o meio) e `cotovelo` (negativo dobra o antebraço para a frente e para cima)."""
    saida = {}
    for l, s in (("L", -1.0), ("R", 1.0)):
        if l in lado:
            saida[f"UpperArm.{l}"] = [(a.X, frente), (a.Y, s * abrir)]
            saida[f"Forearm.{l}"] = [(a.X, cotovelo)]
    return saida


def _muralha(a, k):
    """Guarda de paredão: antebraços em pé, cruzando à frente do rosto, cotovelos baixos (nada acima do ombro)."""
    return _bracos(a, -30 * k, -16 * k, -80 * k)


def clipe_027(t, a):
    # Avanço do Monólito (investida): firma as pernas, gira o ombro esquerdo para a frente e fecha a guarda de
    # paredão com os antebraços em pé; raspa o pé direito para trás duas vezes, como um touro (0-0,5). Arranca em
    # passadas pesadas com o ombro na frente (0,5-0,84) e termina num tranco de ombro que treme o corpo (0,84-1).
    tronco = {"Spine": [(a.X, 16)], "Chest": [(a.X, 14), (a.Z, -16)], "Head": [(a.X, -18), (a.Z, 10)]}
    if t < 0.5:
        k = a.suave(t / 0.3)
        raspa = _curva(t, [(0.14, 0.0), (0.22, 1.0), (0.3, 0.0), (0.36, 1.0), (0.44, 0.0)])
        return _somar(a.pesar(_somar(_agachar_b(a, 0.4), _muralha(a, 1.0), tronco), k),
            {"Thigh.R": [(a.X, 30 * raspa)], "Shin.R": [(a.X, 25 * raspa)], "Hips_loc": (0, 0, 0.02 * raspa)})
    firme = _somar(_agachar_b(a, 0.4), _muralha(a, 1.0), tronco)
    f = (t - 0.5) * 3 * math.tau
    passadas = _somar(a.b_andar((t - 0.5) * 3, 1.3, 0.0), tronco, {"Spine": [(a.X, 6)], "Chest": [(a.X, 4)],
        "Hips_loc": (0, 0, -0.08 + 0.04 * abs(math.cos(f)))})
    passadas.update(_muralha(a, 1.0))
    if t < 0.84:
        return a.transicao(firme, passadas, a.suave((t - 0.5) / 0.08))
    u = (t - 0.84) / 0.16
    tranco = _curva(u, [(0.0, 0.0), (0.25, 1.0), (0.45, 1.0), (1.0, 0.0)])
    treme = 3.0 * math.sin(u * 60) * (1 - u)
    pose = _somar(_agachar_b(a, 0.35), _muralha(a, 1.0), tronco, {
        "Spine": [(a.X, 10)], "Chest": [(a.X, 8 + treme), (a.Z, -14)], "Thigh.L": [(a.X, -24)], "Thigh.R": [(a.X, 18)]})
    return a.pesar(a.transicao(passadas, pose, tranco if u < 0.45 else 1.0), 1 - a.suave((u - 0.45) / 0.55))


def clipe_028(t, a):
    # Pilar Erguido (área): agacha fundo e crava os dois punhos no chão à frente dos pés, o corpo tremendo com o
    # esforço (0-0,5); em 0,5 arranca o pilar: se levanta num tranco, tronco para trás e os punhos sobem até a altura
    # do rosto dobrando os cotovelos (os braços não passam da horizontal); segura o peso e volta.
    cava = _curva(t, [(0.0, 0.0), (0.32, 1.0), (0.5, 1.0), (0.6, 0.0)])
    ergue = _curva(t, [(0.48, 0.0), (0.58, 1.0), (0.74, 1.0), (1.0, 0.0)])
    tremor = 3.0 * math.sin(t * 120) * _curva(t, [(0.3, 0.0), (0.4, 1.0), (0.5, 1.0), (0.54, 0.0)])
    baixo = _somar(_agachar_b(a, 0.95), _bracos(a, -38, 10, -12), {
        "Spine": [(a.X, 18)], "Chest": [(a.X, 28)], "Neck": [(a.X, -8)], "Head": [(a.X, -18)],
        "Hand.L": [(a.X, 20)], "Hand.R": [(a.X, 20)]})
    alto = _somar(_agachar_b(a, 0.15), _bracos(a, -60, 12, -38), {
        "Spine": [(a.X, -4)], "Chest": [(a.X, -4)], "Head": [(a.X, -6)], "Hips_loc": (0, 0, 0.03)})
    return _somar(a.pesar(baixo, cava), a.pesar(alto, ergue), {"Chest": [(a.Z, tremor)],
        "Hips_loc": (0, 0, 0.01 * tremor / 3.0)})


def clipe_057(t, a):
    # Fragmento do Núcleo (projétil): finca os pés, arqueia o peito para trás e puxa os dois braços para trás com os
    # cotovelos dobrados, carregando o núcleo, que treme (0-0,5); em 0,5 empurra o peito para a frente e os punhos
    # abrem para baixo e para os lados, como num rugido, e o coice empurra o corpo para trás; volta devagar.
    carrega = _curva(t, [(0.0, 0.0), (0.34, 1.0), (0.46, 1.0), (0.53, 0.0)])
    dispara = _curva(t, [(0.45, 0.0), (0.53, 1.0), (0.68, 1.0), (1.0, 0.0)])
    tremor = 2.5 * math.sin(t * 110) * _curva(t, [(0.26, 0.0), (0.36, 1.0), (0.46, 1.0), (0.5, 0.0)])
    return _somar(
        _agachar_b(a, 0.3 * carrega + 0.4 * dispara),
        _bracos(a, 38 * carrega - 34 * dispara, 10 * carrega + 18 * dispara, -55 * carrega - 18 * dispara), {
            "Spine": [(a.X, -8 * carrega + 8 * dispara)], "Chest": [(a.X, -18 * carrega + 16 * dispara + tremor)],
            "Neck": [(a.X, 6 * carrega)], "Head": [(a.X, 10 * carrega - 14 * dispara)],
            "Thigh.L": [(a.X, -24 * dispara)], "Shin.L": [(a.X, 14 * dispara)], "Thigh.R": [(a.X, 16 * dispara)],
            "Hips_loc": (0, 0.07 * dispara, 0),
        })


def clipe_058(t, a):
    # Desabamento (salto): agacha fundo com o tronco para a frente e os braços jogados para trás (0-0,5); em 0,5
    # arranca, encolhe os joelhos no ar e junta os punhos à frente do peito (0,5-0,78); cai como uma rocha (0,8),
    # pernas abertas dobradas, e afunda os dois punhos no chão à frente, o tranco passando pelo corpo, e se levanta.
    prepara = _curva(t, [(0.0, 0.0), (0.4, 1.0), (0.5, 1.0), (0.58, 0.0)])
    no_ar = _curva(t, [(0.5, 0.0), (0.6, 1.0), (0.72, 1.0), (0.8, 0.0)])
    impacto = _curva(t, [(0.74, 0.0), (0.8, 1.0), (0.88, 1.0), (1.0, 0.0)])
    onda = 5.0 * math.sin((t - 0.8) * 70) * (1 - (t - 0.8) / 0.2) if 0.8 < t < 1.0 else 0.0
    agachado = _somar(_agachar_b(a, 1.0), _bracos(a, 42, 8, -20), {
        "Spine": [(a.X, 12)], "Chest": [(a.X, 26)], "Head": [(a.X, -20)]})
    encolhido = _somar(_bracos(a, -50, -14, -60), {
        "Thigh.L": [(a.X, -70)], "Thigh.R": [(a.X, -70)], "Shin.L": [(a.X, 95)], "Shin.R": [(a.X, 95)],
        "Foot.L": [(a.X, -20)], "Foot.R": [(a.X, -20)], "Spine": [(a.X, 6)], "Chest": [(a.X, 4)], "Head": [(a.X, -6)]})
    caido = _somar(_agachar_b(a, 1.0), _bracos(a, -48, 10, -8), {
        "Thigh.L": [(a.Y, -8)], "Thigh.R": [(a.Y, 8)], "Spine": [(a.X, 16)], "Chest": [(a.X, 30 + onda)],
        "Head": [(a.X, -22)], "Hand.L": [(a.X, 20)], "Hand.R": [(a.X, 20)], "Hips_loc": (0, 0, -0.06)})
    return _somar(a.pesar(agachado, prepara), a.pesar(encolhido, no_ar), a.pesar(caido, impacto))


def atacar(t, a):
    # Golpe básico, um direto pesado: gira o tronco para a direita e recolhe o punho direito na cintura, com o
    # esquerdo na guarda e o peso afundando (0-0,46); em 0,5 desgira o tronco inteiro, dá um passo com o pé esquerdo
    # e solta o punho direito reto à frente (na altura do ombro, sem passar da horizontal); recolhe devagar.
    arma = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.46, 1.0), (0.53, 0.0)])
    soco = _curva(t, [(0.44, 0.0), (0.53, 1.0), (0.68, 1.0), (1.0, 0.0)])
    return _somar(_agachar_b(a, 0.3 * arma + 0.35 * soco), {
        "Spine": [(a.Z, -10 * arma + 10 * soco), (a.X, -4 * arma + 8 * soco)],
        "Chest": [(a.Z, -22 * arma + 24 * soco), (a.X, -6 * arma + 14 * soco)],
        "Head": [(a.Z, 18 * arma - 16 * soco), (a.X, 6 * arma - 12 * soco)],
        "UpperArm.R": [(a.X, 38 * arma - 88 * soco), (a.Y, 10 * arma - 6 * soco)],
        "Forearm.R": [(a.X, -45 * arma - 6 * soco)],
        "UpperArm.L": [(a.X, -40 * arma + 22 * soco), (a.Y, 6 * arma)],
        "Forearm.L": [(a.X, -55 * arma - 50 * soco)],
        "Thigh.L": [(a.X, -28 * soco)], "Shin.L": [(a.X, 16 * soco)], "Thigh.R": [(a.X, 14 * soco)],
    })


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): os joelhos cedem e
    # ele cai ajoelhado; o tronco desaba para a frente, a cabeça pende e os punhos pousam no chão à frente dos
    # joelhos, como uma estátua que se desligou. Nenhum membro aponta para cima.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    joelho = a.suave(min(k / 0.6, 1.0))
    tomba = a.suave(max(0.0, (k - 0.3) / 0.7))
    return _somar({
        "Thigh.L": [(a.X, -8 * joelho)], "Thigh.R": [(a.X, -14 * joelho)],
        "Shin.L": [(a.X, 92 * joelho)], "Shin.R": [(a.X, 96 * joelho)],
        "Foot.L": [(a.X, 30 * joelho)], "Foot.R": [(a.X, 30 * joelho)], "Hips_loc": (0, 0, -0.40 * joelho)},
        _bracos(a, -30 * tomba, 6 * tomba, -18 * tomba), {
            "Hips": [(a.Y, 5 * tomba)], "Spine": [(a.X, 16 * tomba)], "Chest": [(a.X, 26 * tomba), (a.Y, -6 * tomba)],
            "Neck": [(a.X, 16 * tomba)], "Head": [(a.X, 22 * tomba), (a.Z, 10 * tomba)],
        })


CLIPES = {"clipe_027": (30, clipe_027), "clipe_028": (30, clipe_028), "clipe_057": (27, clipe_057),
    "clipe_058": (36, clipe_058)}
# Substitui clipes do corpo "bipede" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
# Pernas do andar e do correr, presas ao chão (passada.py). Mudou aqui: rode passada.py talhuno para a cena.
PASSADA = {
    "andar": Ciclo(0.7, 0.52, {"TR": 0.25, "TL": 0.75},
        quadros=24, alto=0.510, desce=0.07, balanco=0.02, altura=0.12, giro=32),
    "correr": Ciclo(0.82, 0.27, {"TR": 0.25, "TL": 0.75},
        quadros=20, alto=0.635, desce=0.1, balanco=0.045, altura=0.2, giro=44),
}
