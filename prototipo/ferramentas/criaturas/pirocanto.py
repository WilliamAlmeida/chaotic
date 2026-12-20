"""Pirocanto: entidade cerimonial do fogo, místico flutuante de manto (Cinzas, Brasa + Tempestade).

Concept (docs/design-teralume.md §2): corpo cerimonial flutuando, tronco estreito, manto de brasa em segmentos, núcleo
circular aceso no peito, ornamentos de chama simétricos, silhueta elegante de mago. Ficha:
design/conteudo/criaturas-modelos.md.
É a criatura dos Cânticos (versão 2, frente H2b, 2026-12-19): rosto de carvão com olhos de brasa e a boca acesa aberta
em canto, coroa de chamas em camadas, gola alta de lâminas com as pontas douradas (aparece de frente), núcleo de sol no
peito (aros dourado e de carvão, raios acesos), ombreiras em camadas com chama, mangas em sino com punho dourado, batuta
acesa na mão direita, manto em sino com emendas acesas, faixa dourada e barra de chamas, tubos de órgão nas costas
com anéis dourados e duas brasas flutuando presas aos ombros por um fio de fogo.
"""
import math

from mathutils import Vector

NOME = "Pirocanto"
CORPO = "mistico"

# Paleta (sRGB). O vermelho é a cor do Pirocanto de primitivas; o creme-dourado, a cor_detalhe dele.
VERMELHO = (0.85, 0.23, 0.15)
VERMELHO_CLARO = (0.96, 0.40, 0.22)
VINHO = (0.45, 0.09, 0.08)
CARVAO = (0.16, 0.10, 0.10)
CINZA_CARVAO = (0.28, 0.20, 0.19)
CREME = (1.00, 0.88, 0.60)
DOURADO = (0.96, 0.72, 0.28)
DOURADO_ESCURO = (0.70, 0.46, 0.14)
BRASA = (1.00, 0.50, 0.12)
BRASA_CLARA = (1.00, 0.82, 0.40)
PRETO = (0.05, 0.03, 0.03)

NOS = [
    ("bacia", (0, 0.02, 1.00), 0.17, None),
    ("lombo", (0, 0.00, 1.18), 0.14, "bacia"),
    ("peito", (0, -0.02, 1.40), 0.20, "lombo"),
    ("cernelha", (0, 0.00, 1.60), 0.16, "peito"),
    ("pescoco", (0, -0.02, 1.72), 0.085, "cernelha"),
    ("cabeca", (0, -0.03, 1.86), 0.15, "pescoco"),
    ("focinho", (0, -0.12, 1.84), 0.105, "cabeca"),
    ("nariz", (0, -0.17, 1.82), 0.05, "focinho"),
    # Manto em sino: abre para baixo e termina rente, flutuando.
    ("cauda0", (0, 0.02, 0.90), 0.20, "bacia"),
    ("cauda1", (0, 0.03, 0.78), 0.25, "cauda0"),
    ("cauda2", (0, 0.04, 0.66), 0.29, "cauda1"),
    ("cauda3", (0, 0.05, 0.54), 0.32, "cauda2"),
    ("cauda4", (0, 0.06, 0.44), 0.33, "cauda3"),
    ("cauda5", (0, 0.06, 0.38), 0.28, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Braços longos de regente.
        (f"ombro.{lado}", (s * 0.22, 0.00, 1.54), 0.08, "peito"),
        (f"cotovelo.{lado}", (s * 0.38, 0.02, 1.30), 0.06, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.46, -0.06, 1.06), 0.05, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.47, -0.08, 1.00), 0.06, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.48, -0.13, 0.94), 0.04, f"pata_d.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Rosto de carvão; túnica vermelha com o peito mais claro e os flancos vinho; mangas listradas; manto em
    segmentos (vinho subindo ao vermelho, emendas em brasa acesas), faixa dourada e a barra queimando."""
    base = osso.split(".")[0]
    if osso in ("Head", "Neck"):
        return CINZA_CARVAO if n.y < -0.3 and osso == "Head" else CARVAO
    if base == "Hand":
        return CARVAO
    if osso.startswith("Tail"):
        angulo = math.atan2(p.x, -(p.y - 0.04))
        if p.z < 0.43:
            return BRASA, 0.9
        if p.z < 0.48:
            return DOURADO
        if (angulo / math.tau * 10.0) % 1.0 < 0.08:
            return BRASA, 1.0
        cor = mistura(VINHO, VERMELHO, (p.z - 0.45) / 0.5)
        if n.y > 0.5:
            cor = mistura(cor, VINHO, 0.4)  # costas do manto mais escuras
        return cor
    if base in ("UpperArm", "Forearm"):
        return VERMELHO if (p.z * 8.0) % 1.0 > 0.2 else CREME
    # Tronco: flancos e costas vinho, frente vermelha clareando no peito.
    if abs(n.x) > 0.75 or n.y > 0.55:
        return mistura(VERMELHO, VINHO, 0.6)
    return mistura(VERMELHO, VERMELHO_CLARO, (p.z - 1.2) / 0.4)


def _osso_manto(z):
    """Osso do manto na altura z (a peça acompanha o trecho do manto em que está)."""
    for i, limite in enumerate((0.90, 0.78, 0.66, 0.54, 0.44)):
        if z > limite:
            return "Hips" if i == 0 else f"Tail{i}"
    return "Tail5"


def pecas(cone, esfera, P, caixa, folha):
    def chama(nome, osso, base, ponta, raio, brilho=0.9, cor_base=BRASA, cor_ponta=BRASA_CLARA, ancorado=True):
        cone(nome, osso, base, ponta, raio, cor_base, cor_ponta, segmentos=7, brilho=brilho, ancorado=ancorado)

    # --- Cabeça -------------------------------------------------------------------------------------------------
    # Olhos de brasa amendoados e inclinados, sob uma sobrancelha de carvão; boca acesa aberta em canto.
    for lado, s in (("L", 1.0), ("R", -1.0)):
        esfera(f"Olho.{lado}", "Head", (s * 0.056, -0.19, 1.882), 0.024, BRASA, (1.45, 0.5, 0.62), (0, s * 20, 0),
            brilho=0.85)
        esfera(f"Pupila.{lado}", "Head", (s * 0.052, -0.20, 1.884), 0.01, BRASA_CLARA, (1.0, 0.5, 1.4), brilho=1.0)
        esfera(f"Sobrancelha.{lado}", "Head", (s * 0.065, -0.19, 1.925), 0.04, CARVAO, (1.4, 0.5, 0.35), (0, -s * 20, 0))
        # Marcas de chama nas bochechas.
        cone(f"Marca.{lado}", "Head", (s * 0.10, -0.165, 1.80), (s * 0.13, -0.15, 1.87), 0.014, BRASA, BRASA_CLARA,
            0.5, segmentos=5, brilho=0.9, ancorado=False)
    esfera("Boca", "Head", (0, -0.198, 1.80), 0.024, PRETO, (1.1, 0.5, 1.2))
    esfera("Canto", "Head", (0, -0.205, 1.80), 0.016, BRASA, (1.1, 0.5, 1.15), brilho=0.9)
    # Coroa de chamas em camadas: as de trás são mais altas e varridas para trás; no meio, línguas claras.
    for i, (x, y, comprimento, raio) in enumerate(((0.0, 0.02, 0.40, 0.075), (0.08, 0.0, 0.30, 0.06),
            (-0.08, 0.0, 0.30, 0.06), (0.13, 0.05, 0.22, 0.05), (-0.13, 0.05, 0.22, 0.05), (0.05, -0.08, 0.18, 0.045),
            (-0.05, -0.08, 0.18, 0.045))):
        base = Vector((x, y - 0.02, 1.95))
        ponta = Vector((x * 1.9, y + 0.18 + comprimento * 0.25, 1.95 + comprimento))
        chama(f"Coroa{i}", "Head", base, ponta, raio)
    for i, x in enumerate((-0.05, 0.05)):
        chama(f"CoroaClara{i}", "Head", (x, -0.02, 1.99), (x * 1.6, 0.10, 2.20), 0.035, 1.0, BRASA_CLARA, CREME)
    # Gola alta de lâminas em volta do pescoço, abrindo para fora, com as pontas douradas.
    for i in range(9):
        a = (i - 4) * 0.36
        x, y = math.sin(a) * 0.16, -math.cos(a) * 0.10 + 0.10
        cone(f"Gola{i}", "Chest", (x, y, 1.62), (x * 1.75, y * 1.25 + 0.06, 1.90 - abs(i - 4) * 0.015), 0.06, VINHO,
            DOURADO, 0.35, segmentos=7, brilho=0.15, lamina=(-math.cos(a), -math.sin(a), 0))

    # --- Tronco -------------------------------------------------------------------------------------------------
    # Núcleo de sol no peito: aro dourado, aro de carvão, miolo aceso e quatro raios.
    nucleo = Vector((0, -0.19, 1.42))
    esfera("AroDourado", "Chest", nucleo + Vector((0, 0.012, 0)), 0.13, DOURADO, (1.0, 0.3, 1.0))
    esfera("AroNucleo", "Chest", nucleo + Vector((0, 0.0, 0)), 0.105, CARVAO, (1.0, 0.32, 1.0))
    esfera("Nucleo", "Chest", nucleo + Vector((0, -0.015, 0)), 0.08, BRASA_CLARA, (1.0, 0.42, 1.0), brilho=1.0)
    for i in range(4):
        a = i / 4 * math.tau + math.pi / 4
        d = Vector((math.cos(a), 0, math.sin(a)))
        cone(f"Raio{i}", "Chest", nucleo + d * 0.12 + Vector((0, -0.01, 0)), nucleo + d * 0.21 + Vector((0, 0.02, 0)),
            0.025, BRASA, BRASA_CLARA, 0.5, segmentos=5, brilho=1.0, lamina=(0, 1, 0), ancorado=False)
    # Faixa dourada na cintura com a fivela acesa.
    esfera("Faixa", "Hips", (0, 0.01, 1.04), 0.175, DOURADO, (1.0, 1.0, 0.22))
    esfera("Fivela", "Hips", (0, -0.17, 1.04), 0.04, BRASA_CLARA, (1.0, 0.5, 1.0), brilho=0.9)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # --- Ombros e braços --------------------------------------------------------------------------------------
        esfera(f"Ombreira.{lado}", "Chest", (s * 0.22, 0.0, 1.58), 0.11, VINHO, (1.25, 1.1, 0.55), (0, -25 * s, 0))
        esfera(f"OmbreiraBorda.{lado}", "Chest", (s * 0.25, 0.0, 1.545), 0.105, DOURADO, (1.25, 1.1, 0.3),
            (0, -32 * s, 0))
        chama(f"ChamaOmbro.{lado}", "Chest", (s * 0.24, 0.02, 1.62), (s * 0.40, 0.08, 1.86), 0.065)
        chama(f"ChamaOmbro2.{lado}", "Chest", (s * 0.27, 0.06, 1.60), (s * 0.44, 0.16, 1.74), 0.045)
        # Manga em sino: abre do cotovelo até o punho, com o punho dourado e uma chama saindo dele.
        cot, pul = P[f"cotovelo.{lado}"], P[f"pulso.{lado}"]
        cone(f"Manga.{lado}", f"Forearm.{lado}", cot.lerp(pul, 0.25), pul + (pul - cot).normalized() * 0.02, 0.055, VINHO,
            VERMELHO, segmentos=10, afinar=1.9, ancorado=False)
        esfera(f"Punho.{lado}", f"Forearm.{lado}", pul + (pul - cot).normalized() * 0.02, 0.105, DOURADO, (1.0, 1.0, 0.22),
            (math.degrees(math.atan2(pul.y - cot.y, cot.z - pul.z)), 0, 0))
        chama(f"ChamaPunho.{lado}", f"Forearm.{lado}", pul + Vector((s * 0.06, 0.04, 0.02)), pul + Vector((s * 0.16, 0.14, 0.10)),
            0.04)
        # Dedos longos de carvão.
        dedo = P[f"dedos_d.{lado}"]
        for i, dx in enumerate((-0.025, 0.0, 0.025)):
            cone(f"Dedo{i}.{lado}", f"Hand.{lado}", dedo + Vector((s * dx, 0.0, 0.02)),
                dedo + Vector((s * dx * 1.5, -0.06, -0.06)), 0.015, CARVAO, CINZA_CARVAO, segmentos=6)
        # Brasa flutuante presa ao ombro por um fio de fogo (os "ornamentos simétricos" do concept).
        orbe = Vector((s * 0.44, 0.10, 1.80))
        cone(f"Fio.{lado}", "Chest", (s * 0.28, 0.06, 1.62), orbe, 0.012, BRASA, BRASA_CLARA, segmentos=5, afinar=0.8,
            brilho=0.8)
        esfera(f"Orbe.{lado}", "Chest", orbe, 0.045, BRASA, brilho=0.8)
        chama(f"ChamaOrbe.{lado}", "Chest", orbe + Vector((0, 0.0, 0.02)), orbe + Vector((s * 0.02, 0.05, 0.13)), 0.035,
            ancorado=False)
    # Batuta acesa na mão direita (o regente do coro).
    mao = P["dedos_d.R"]
    cone("Batuta", "Hand.R", mao + Vector((0.0, 0.02, 0.04)), mao + Vector((-0.02, -0.26, -0.06)), 0.014, CREME, DOURADO,
        segmentos=6, afinar=0.5, ancorado=False)
    esfera("PontaBatuta", "Hand.R", mao + Vector((-0.02, -0.27, -0.06)), 0.022, BRASA_CLARA, brilho=1.0)

    # --- Costas: tubos de órgão com anéis dourados e a boca acesa ----------------------------------------------
    for i, (x, altura) in enumerate(((-0.17, 0.34), (-0.085, 0.50), (0.0, 0.62), (0.085, 0.50), (0.17, 0.34))):
        topo = Vector((x * 1.3, 0.26, 1.40 + altura))
        base = Vector((x, 0.18, 1.36))
        cone(f"Tubo{i}", "Chest", base, topo, 0.048, CARVAO, VINHO, segmentos=8, afinar=0.85)
        esfera(f"Anel{i}", "Chest", base.lerp(topo, 0.55), 0.07, DOURADO, (1.0, 1.0, 0.4))
        esfera(f"BocaTubo{i}", "Chest", topo + Vector((0, 0, -0.01)), 0.04, BRASA_CLARA, (1.0, 1.0, 0.5), brilho=1.0)

    # --- Barra do manto: línguas de fogo em volta, viradas para baixo e para fora -------------------------------
    for i in range(10):
        a = i / 10 * math.tau + 0.3
        d = Vector((math.cos(a), math.sin(a), 0))
        base = Vector((0, 0.06, 0.45)) + d * 0.27
        chama(f"Barra{i}", "Tail5", base, base + d * 0.08 + Vector((0, 0, -0.14 - 0.04 * (i % 2))), 0.05,
            ancorado=False)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_021(t, a):
    # Coro de Brasas (área): abre os braços e os ergue devagar, num crescendo trêmulo com a cabeça para trás (0-0,5),
    # e corta o coro baixando os dois braços à frente com o corpo curvado (0,5-0,6); volta devagar.
    if t < 0.5:
        k = a.suave(t / 0.46)
        tremor = 6 * math.sin(t * math.tau * 10) * k
        return a.mescla({
            "Chest": [(a.X, -14 * k)], "Head": [(a.X, -20 * k)],
            "UpperArm.L": [(a.Y, -100 * k), (a.X, -40 * k + tremor)], "UpperArm.R": [(a.Y, 100 * k), (a.X, -40 * k - tremor)],
            "Forearm.L": [(a.X, -20 * k)], "Forearm.R": [(a.X, -20 * k)], "Hips_loc": (0, 0, 0.14 * k),
        }, a.manto(t * math.tau * 2, 6 + 6 * k))
    corte = a.mescla({
        "Spine": [(a.X, 14)], "Chest": [(a.X, 26)], "Head": [(a.X, 18)],
        "UpperArm.L": [(a.X, -50), (a.Y, -20)], "UpperArm.R": [(a.X, -50), (a.Y, 20)],
        "Forearm.L": [(a.X, -10)], "Forearm.R": [(a.X, -10)], "Hips_loc": (0, 0, -0.04),
    }, a.manto(0, 0, 30))
    alto = a.mescla({
        "Chest": [(a.X, -14)], "Head": [(a.X, -20)], "UpperArm.L": [(a.Y, -100), (a.X, -40)],
        "UpperArm.R": [(a.Y, 100), (a.X, -40)], "Forearm.L": [(a.X, -20)], "Forearm.R": [(a.X, -20)],
        "Hips_loc": (0, 0, 0.14),
    })
    if t < 0.6:
        return a.transicao(alto, corte, a.suave((t - 0.5) / 0.1))
    return a.pesar(corte, 1 - a.suave((t - 0.66) / 0.34))


def clipe_022(t, a):
    # Estrofe Ardente (projétil): ergue a batuta (braço direito) e marca dois tempos no alto, com a mão esquerda
    # aberta (0-0,5); o terceiro tempo desce apontando o alvo e solta a nota (0,5-0,65).
    if t < 0.5:
        k = a.suave(t / 0.3)
        compasso = 14 * math.sin(t / 0.5 * 2 * math.tau)
        return a.mescla({
            "Chest": [(a.X, -6 * k), (a.Z, 8 * k)], "Head": [(a.X, -8 * k)],
            "UpperArm.R": [(a.X, -140 * k + compasso * k), (a.Y, 14 * k)], "Forearm.R": [(a.X, -30 * k)],
            "UpperArm.L": [(a.Y, -50 * k), (a.X, -30 * k)], "Forearm.L": [(a.X, -20 * k)],
        }, a.manto(t * math.tau, 6))
    u = a.suave((t - 0.5) / 0.15)
    tempo = a.mescla({
        "Chest": [(a.X, -6 + 16 * u), (a.Z, 8 - 14 * u)], "Head": [(a.X, -8 + 4 * u)],
        "UpperArm.R": [(a.X, -140 + 55 * u), (a.Y, 14 - 6 * u)], "Forearm.R": [(a.X, -30 * (1 - u))],
        "UpperArm.L": [(a.Y, -50), (a.X, -30)], "Forearm.L": [(a.X, -20)],
    }, a.manto(t * math.tau, 6, -15 * u))
    return a.pesar(tempo, 1 - a.suave((t - 0.68) / 0.32))


CLIPES = {"clipe_021": (36, clipe_021), "clipe_022": (24, clipe_022)}
