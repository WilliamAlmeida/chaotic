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
# Refeitos em 2026-12-20 (assets/criaturas/_comum/processo_animacoes.md): preparo até 0,5, golpe em t = 0,5. O
# Pirocanto é um regente: os golpes saem da batuta (mão direita) e dos braços do coro, sem dobrar o tronco a ponto de
# os tubos das costas cobrirem a cabeça.
def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def clipe_021(t, a):
    # Coro de Brasas (área): crescendo trêmulo, abrindo e erguendo os braços com a cabeça para trás e o corpo subindo
    # (0-0,46); em 0,5 corta o coro: os braços descem num leque baixo à frente, o corpo cai e o peito projeta o canto
    # (o tranco da onda passa pelo peito); segura e volta devagar.
    subir = _curva(t, [(0.0, 0.0), (0.42, 1.0), (0.46, 1.0), (0.52, 0.0)])
    corte = _curva(t, [(0.45, 0.0), (0.52, 1.0), (0.72, 1.0), (1.0, 0.0)])
    tremor = 6 * math.sin(t * math.tau * 10) * subir
    eco = 4 * math.sin((t - 0.52) * 70) * (1 - (t - 0.52) / 0.2) if 0.52 < t < 0.72 else 0.0
    return a.mescla({
        "Spine": [(a.X, -4 * subir + 6 * corte)], "Chest": [(a.X, -14 * subir + 10 * corte + eco)],
        "Head": [(a.X, -20 * subir - 6 * corte)],
        "UpperArm.L": [(a.Y, -100 * subir - 45 * corte), (a.X, -40 * subir + tremor - 55 * corte)],
        "UpperArm.R": [(a.Y, 100 * subir + 45 * corte), (a.X, -40 * subir - tremor - 55 * corte)],
        "Forearm.L": [(a.X, -20 * subir - 5 * corte)], "Forearm.R": [(a.X, -20 * subir - 5 * corte)],
        "Hips_loc": (0, 0, 0.14 * subir - 0.06 * corte),
    }, a.manto(t * math.tau * 2, 5 + 6 * subir + 3 * corte, -12 * corte))


def clipe_022(t, a):
    # Estrofe Ardente (projétil): gira o ombro direito para trás e ergue a batuta, marcando dois tempos no alto com a
    # mão esquerda aberta (0-0,46); em 0,5 o terceiro tempo desce num estalo apontando o alvo, o tronco gira de volta
    # e o corpo recua com o coice da nota; volta.
    armar = _curva(t, [(0.0, 0.0), (0.3, 1.0), (0.46, 1.0), (0.52, 0.0)])
    soltar = _curva(t, [(0.46, 0.0), (0.52, 1.0), (0.68, 1.0), (1.0, 0.0)])
    coice = _curva(t, [(0.5, 0.0), (0.56, 1.0), (0.74, 0.0)])
    compasso = 14 * math.sin(t / 0.46 * 2 * math.tau) * armar if t < 0.46 else 0.0
    return a.mescla({
        "Spine": [(a.X, -4 * armar + 6 * soltar)],
        "Chest": [(a.X, -8 * armar + 12 * soltar), (a.Z, 16 * armar - 12 * soltar)],
        "Head": [(a.X, -8 * armar - 4 * soltar), (a.Z, -10 * armar + 8 * soltar)],
        "UpperArm.R": [(a.X, -150 * armar - 85 * soltar + compasso), (a.Y, 18 * armar + 6 * soltar)],
        "Forearm.R": [(a.X, -35 * armar - 5 * soltar)],
        "UpperArm.L": [(a.X, -40 * armar + 25 * soltar), (a.Y, -45 * armar - 30 * soltar)],
        "Forearm.L": [(a.X, -25 * armar)],
        "Hips_loc": (0, 0.05 * coice, 0.03 * armar),
    }, a.manto(t * math.tau, 6, -6 * armar + 12 * coice))


def clipe_051(t, a):
    # Glissando Ígneo (investida): recolhe o corpo para trás, girando o ombro direito e levando a batuta para trás
    # como uma lança, com a mão esquerda à frente (0-0,46); em 0,5 dispara deitado para a frente com a batuta
    # apontada, a mão esquerda para trás e o manto esticado como a cauda de um cometa, vibrando a nota (0,5-0,82);
    # freia erguendo o tronco e volta.
    recolher = _curva(t, [(0.0, 0.0), (0.4, 1.0), (0.46, 1.0), (0.53, 0.0)])
    voar = _curva(t, [(0.46, 0.0), (0.54, 1.0), (0.8, 1.0), (1.0, 0.0)])
    frear = _curva(t, [(0.78, 0.0), (0.86, 1.0), (1.0, 0.0)])
    vibrato = 3 * math.sin(t * 80) * voar
    return a.mescla({
        "Spine": [(a.X, -8 * recolher + 30 * voar - 12 * frear)],
        "Chest": [(a.X, -14 * recolher + 16 * voar + vibrato), (a.Z, 22 * recolher - 4 * voar)],
        "Head": [(a.X, -6 * recolher - 30 * voar + 12 * frear), (a.Z, -10 * recolher)],
        "UpperArm.R": [(a.X, 40 * recolher - 130 * voar), (a.Y, 20 * recolher + 6 * voar)],
        "Forearm.R": [(a.X, -20 * recolher - 5 * voar)],
        "UpperArm.L": [(a.X, -45 * recolher + 45 * voar), (a.Y, -20 * recolher - 18 * voar)],
        "Forearm.L": [(a.X, -30 * recolher - 10 * voar)],
        "Hips_loc": (0, 0.12 * recolher - 0.05 * voar, -0.05 * recolher + 0.04 * voar),
    }, a.manto(t * math.tau * 3, 4 + 3 * voar, 10 * recolher + 65 * voar))


def clipe_052(t, a):
    # Fortíssimo Solar (salto): encolhe o corpo e junta as mãos diante do núcleo do peito, acumulando o fogo
    # (0-0,46); em 0,5 sobe abrindo os braços em V para o alto com a cabeça para trás; no fim da queda (0,8) bate os
    # braços para baixo num leque aberto, o corpo afunda com o tranco e volta.
    encolher = _curva(t, [(0.0, 0.0), (0.4, 1.0), (0.46, 1.0), (0.53, 0.0)])
    subir = _curva(t, [(0.47, 0.0), (0.56, 1.0), (0.72, 1.0), (0.82, 0.0)])
    impacto = _curva(t, [(0.76, 0.0), (0.83, 1.0), (0.9, 1.0), (1.0, 0.0)])
    tranco = 4 * math.sin((t - 0.82) * 60) * (1 - (t - 0.82) / 0.18) if 0.82 < t < 1.0 else 0.0
    return a.mescla({
        "Spine": [(a.X, 10 * encolher - 6 * subir + 8 * impacto)],
        "Chest": [(a.X, 16 * encolher - 14 * subir + 14 * impacto + tranco)],
        "Head": [(a.X, -8 * encolher - 18 * subir - 4 * impacto)],
        "UpperArm.R": [(a.Y, -15 * encolher + 125 * subir + 50 * impacto), (a.X, -40 * encolher - 25 * subir - 45 * impacto)],
        "UpperArm.L": [(a.Y, 15 * encolher - 125 * subir - 50 * impacto), (a.X, -40 * encolher - 25 * subir - 45 * impacto)],
        "Forearm.R": [(a.X, -70 * encolher - 10 * subir)], "Forearm.L": [(a.X, -70 * encolher - 10 * subir)],
        "Hips_loc": (0, 0, -0.10 * encolher + 0.22 * subir - 0.07 * impacto),
    }, a.manto(t * math.tau * 2, 5 + 4 * subir, 10 * encolher - 30 * subir + 20 * impacto))


def atacar(t, a):
    # Golpe básico do regente: gira o ombro direito para trás e ergue a batuta por cima da cabeça, inclinando para
    # trás (0-0,44); em 0,5 chicoteia a batuta para baixo e à frente com o tronco, a mão esquerda abrindo para o lado;
    # recolhe devagar.
    armar = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.44, 1.0), (0.52, 0.0)])
    golpe = _curva(t, [(0.44, 0.0), (0.52, 1.0), (0.64, 1.0), (1.0, 0.0)])
    return a.mescla({
        "Spine": [(a.X, -5 * armar + 10 * golpe)],
        "Chest": [(a.X, -10 * armar + 16 * golpe), (a.Z, 22 * armar - 18 * golpe)],
        "Head": [(a.X, -6 * armar - 8 * golpe), (a.Z, -12 * armar + 10 * golpe)],
        "UpperArm.R": [(a.X, -165 * armar - 70 * golpe), (a.Y, 38 * armar + 10 * golpe)],
        "Forearm.R": [(a.X, -35 * armar - 10 * golpe)],
        "UpperArm.L": [(a.X, -30 * armar + 20 * golpe), (a.Y, -35 * armar - 30 * golpe)],
        "Forearm.L": [(a.X, -30 * armar)],
        "Hips_loc": (0, 0.03 * armar - 0.06 * golpe, 0.04 * armar - 0.02 * golpe),
    }, a.manto(t * math.tau, 5, -10 * armar + 20 * golpe))


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): perde a força, curva a
    # cabeça sobre o peito e tomba de lado com os braços caídos rentes ao corpo (o braço de cima, o da batuta, fica
    # colado ao flanco e não aponta para o céu).
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return a.mescla({
        "Hips": [(a.Y, 75 * k)], "Spine": [(a.X, 8 * k)], "Chest": [(a.X, 14 * k)], "Head": [(a.X, 24 * k)],
        "UpperArm.R": [(a.X, -18 * k), (a.Y, -22 * k)], "UpperArm.L": [(a.X, -18 * k), (a.Y, 22 * k)],
        "Forearm.R": [(a.X, -40 * k)], "Forearm.L": [(a.X, -40 * k)],
        "Hips_loc": (0, 0, -a.P["cauda0"].z * 0.8 * k),
    }, a.manto(0, 0, 40 * k))


CLIPES = {"clipe_021": (36, clipe_021), "clipe_022": (24, clipe_022), "clipe_051": (30, clipe_051),
    "clipe_052": (36, clipe_052)}
# Substitui clipes do corpo "mistico" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
