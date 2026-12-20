"""Miralume: entidade do horizonte quente, místico flutuante e esguio (Areia, Tempestade + Brasa).

Concept (docs/design-teralume.md §2): corpo esguio pairando, barbatanas translúcidas em camadas como ondas de calor,
olhos e nós turquesa que brilham, armadura dourada do deserto. Ficha: design/conteudo/criaturas-modelos.md.
Corpo de gênio: tronco fino com armadura dourada e o corpo afinando para baixo numa ponta que não toca o chão. As
"lâminas" do Miralume de primitivas viram barbatanas de calor em leque nos dois lados, e a auréola vira uma coroa de
lâminas presa à cabeça (nada solto no ar, para não parecer peça descolada).
"""
import math

from mathutils import Vector

NOME = "Miralume"
CORPO = "mistico"

# Paleta (sRGB). O dourado-areia é a cor do Miralume de primitivas; o turquesa, a cor_detalhe dele.
OURO = (0.79, 0.57, 0.29)
OURO_ESCURO = (0.52, 0.34, 0.14)
OURO_CLARO = (0.98, 0.85, 0.56)
PELE = (0.93, 0.78, 0.58)
TURQUESA = (0.49, 0.91, 0.88)
CALOR = (1.00, 0.62, 0.30)
PRETO = (0.05, 0.04, 0.03)
TURQUESA_ESCURA = (0.10, 0.42, 0.45)
OCO = (0.22, 0.12, 0.06)

NOS = [
    ("bacia", (0, 0.02, 1.00), 0.19, None),
    ("lombo", (0, 0.00, 1.18), 0.16, "bacia"),
    ("peito", (0, -0.02, 1.40), 0.21, "lombo"),
    ("cernelha", (0, 0.00, 1.60), 0.17, "peito"),
    ("pescoco", (0, -0.02, 1.72), 0.09, "cernelha"),
    ("cabeca", (0, -0.06, 1.86), 0.16, "pescoco"),
    ("focinho", (0, -0.19, 1.83), 0.10, "cabeca"),
    ("nariz", (0, -0.26, 1.80), 0.05, "focinho"),
    # Corpo de gênio: afina para baixo numa ponta que flutua.
    ("cauda0", (0, 0.02, 0.88), 0.19, "bacia"),
    ("cauda1", (0, 0.05, 0.74), 0.15, "cauda0"),
    ("cauda2", (0, 0.09, 0.61), 0.11, "cauda1"),
    ("cauda3", (0, 0.13, 0.50), 0.08, "cauda2"),
    ("cauda4", (0, 0.17, 0.41), 0.05, "cauda3"),
    ("cauda5", (0, 0.20, 0.34), 0.025, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.22, 0.00, 1.54), 0.08, "peito"),
        (f"cotovelo.{lado}", (s * 0.36, 0.02, 1.30), 0.06, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.42, -0.06, 1.08), 0.05, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.43, -0.08, 1.02), 0.06, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.44, -0.13, 0.96), 0.04, f"pata_d.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Armadura dourada em faixas, pele clara no rosto e nas mãos, e a ponta do corpo esquentando até o laranja."""
    base = osso.split(".")[0]
    if osso == "Head":
        return OURO_ESCURO if n.z > 0.35 else PELE
    if base in ("Hand", "Forearm"):
        return PELE if base == "Hand" else OURO
    if osso.startswith("Tail"):
        i = int(osso[4])
        cor = OURO if (p.z * 7.0) % 1.0 > 0.25 else OURO_ESCURO
        cor = mistura(cor, CALOR, (i - 2) / 3.0)
        return cor, max(0.0, min(0.7, (i - 3) / 3.0))
    # Tronco: armadura em faixas douradas, com um nó turquesa aceso no peito.
    if (p.z * 6.0) % 1.0 < 0.18:
        cor = OURO_ESCURO
    else:
        cor = mistura(OURO, OURO_CLARO, max(0.0, n.z) * 0.4)
    return cor


def pecas(cone, esfera, P, caixa=None):
    # Nó turquesa no peito e na testa.
    # Brilho moderado: com brilho 1 o turquesa estourava em branco e os nós pareciam bolinhas soltas.
    esfera("AroPeito", "Chest", (0, -0.19, 1.44), 0.085, OURO_ESCURO, (1.0, 0.5, 1.0))
    esfera("NoPeito", "Chest", (0, -0.22, 1.44), 0.055, TURQUESA, brilho=0.5)
    esfera("NoTesta", "Head", (0, -0.165, 1.945), 0.028, TURQUESA, brilho=0.5)
    # Boca pequena, de canto erguido (curiosa).
    esfera("Boca", "Head", (0, -0.215, 1.795), 0.022, OCO, (1.8, 0.6, 0.6), (0, 0, 0))
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Olhos amendoados: órbita escura, íris turquesa acesa e pupila; sobrancelha fina erguida (curiosa).
        esfera(f"Orbita.{lado}", "Head", (s * 0.07, -0.18, 1.88), 0.04, OCO, (1.45, 0.6, 0.95), (0, 0, s * -12))
        esfera(f"Olho.{lado}", "Head", (s * 0.07, -0.20, 1.88), 0.03, TURQUESA, (1.2, 0.6, 1.0), brilho=0.5)
        esfera(f"Pupila.{lado}", "Head", (s * 0.065, -0.222, 1.88), 0.014, PRETO)
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.035, -0.19, 1.935), (s * 0.12, -0.17, 1.965), 0.014, OURO_ESCURO,
            OURO_ESCURO, 1.0, afinar=0.5, ancorado=False)
        # Barbatanas de calor em camadas, saindo das costas para os lados (três por lado, em leque).
        for i, (dz, comprimento, raio) in enumerate(((0.18, 0.62, 0.12), (0.02, 0.70, 0.13), (-0.16, 0.54, 0.11))):
            base = (s * 0.10, 0.12, 1.42 + dz)
            ponta = (s * (0.10 + comprimento), 0.30, 1.50 + dz * 1.6)
            # Largas e deitadas de frente para a câmera (lamina): de frente viram um leque, não espinhos.
            cone(f"Barbatana{i}.{lado}", "Chest", base, ponta, raio * 1.8, CALOR, TURQUESA, 0.14, brilho=0.3,
                lamina=(0, 1, 0.25))
        # Ombreiras douradas em lâmina.
        cone(f"Ombreira.{lado}", "Chest", (s * 0.20, 0.0, 1.58), (s * 0.40, 0.04, 1.72), 0.09, OURO, OURO_CLARO, 0.4)
        # Braçadeira com nó turquesa e a lâmina de miragem do antebraço (as "lâminas" dos clipes 017 e 018).
        esfera(f"Bracadeira.{lado}", f"Forearm.{lado}", (s * 0.395, -0.03, 1.17), 0.058, OURO_ESCURO, (1.0, 1.0, 0.7))
        esfera(f"NoBraco.{lado}", f"Forearm.{lado}", (s * 0.40, -0.08, 1.18), 0.03, TURQUESA, brilho=0.5)
        cone(f"Lamina.{lado}", f"Forearm.{lado}", (s * 0.42, 0.02, 1.24), (s * 0.60, 0.16, 0.98), 0.085, OURO_CLARO,
            TURQUESA, 0.22, brilho=0.2, lamina=(0, 1, 0))
        # Faixa de seda de calor que sai da cintura e flutua para trás.
        cone(f"Faixa.{lado}", "Tail1", (s * 0.13, 0.08, 0.92), (s * 0.34, 0.50, 0.50), 0.075, CALOR, OURO_CLARO, 0.18,
            brilho=0.25, ancorado=False, lamina=(1, 0, 0))
    # Coroa de lâminas na cabeça (o lugar da auréola do Miralume de primitivas).
    for i, (x, dy, altura) in enumerate(((0.0, 0.0, 0.26), (0.08, 0.02, 0.20), (-0.08, 0.02, 0.20), (0.14, 0.06, 0.14),
            (-0.14, 0.06, 0.14))):
        cone(f"Coroa{i}", "Head", (x, -0.02 + dy, 1.95), (x * 1.6, 0.06 + dy, 1.95 + altura), 0.05, OURO, OURO_CLARO, 0.4)
    # Ponta do corpo: uma lâmina de calor acesa.
    ponta = P["cauda5"]
    cone("PontaCorpo", "Tail5", ponta + Vector((0, -0.02, 0.06)), ponta + Vector((0, 0.06, -0.16)), 0.05, CALOR, TURQUESA,
        brilho=0.8)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
# Corpo do modelo novo (assets/criaturas/miralume/v2): três asas de cristal por lado presas ao peito, atrás e para os
# lados; auréola de sol atrás da cabeça; cachecol e cauda de chama (Tail1..Tail5). Por isso os braços nunca vão para
# trás (UpperArm X positivo bate nas asas) e, no alto, ficam à frente da cabeça e um pouco abertos (longe da auréola).
def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _somar(a, *pesadas):
    """Soma poses pesadas [(pose, peso)], somando também o deslocamento do corpo (a.mescla ficaria só com o último)."""
    saida, loc = {}, [0.0, 0.0, 0.0]
    for pose, peso in pesadas:
        p = a.pesar(pose, peso)
        for i, v in enumerate(p.pop("Hips_loc", (0, 0, 0))):
            loc[i] += v
        saida = a.mescla(saida, p)
    saida["Hips_loc"] = tuple(loc)
    return saida


def _bracos(a, frente, abrir, dobra, cruzar=0.0):
    """Os dois braços espelhados: `frente` < 0 leva à frente, `abrir` > 0 abre para fora (com o braço abaixo da
    horizontal; com o braço erguido o mesmo giro o leva para dentro, por cima da cabeça, então lá se usa `abrir` < 0),
    `dobra` < 0 dobra o cotovelo e `cruzar` > 0 vira os braços esticados à frente para dentro, um sobre o outro."""
    return {"UpperArm.L": [(a.X, frente), (a.Y, -abrir), (a.Z, -cruzar)],
        "UpperArm.R": [(a.X, frente), (a.Y, abrir), (a.Z, cruzar)],
        "Forearm.L": [(a.X, dobra)], "Forearm.R": [(a.X, dobra)]}


def clipe_017(t, a):
    # Miragem Cortante (salto): afunda no ar tremulando como miragem, braços baixos e abertos, a cauda enrolando
    # para a frente (0-0,5); em 0,5 dispara para cima dando uma volta inteira com os braços abertos no alto, longe da auréola
    # e, na descida, cruza as duas mãos num corte em X à frente do corpo (0,78-0,9), e volta.
    afunda = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.50, 1.0), (0.58, 0.0)])
    voo = _curva(t, [(0.48, 0.0), (0.58, 1.0), (0.74, 1.0), (0.82, 0.0)])
    corte = _curva(t, [(0.74, 0.0), (0.84, 1.0), (0.90, 1.0), (1.0, 0.0)])
    treme = math.sin(t * 70.0) * a.suave(t / 0.4) * (1 - a.suave((t - 0.5) / 0.06))
    preparo = a.mescla(_bracos(a, -25, 38, -35), {
        "Spine": [(a.X, 12)], "Chest": [(a.X, 14)], "Head": [(a.X, -12)],
        "Hips_loc": (0, 0, -0.10)}, a.manto(t * math.tau * 3, 5, -35))
    subida = a.mescla(_bracos(a, -110, -38, -20), {
        "Chest": [(a.X, -10)], "Head": [(a.X, -8)], "Hips_loc": (0, 0, 0.14)}, a.manto(0, 0, 45))
    cruza = a.mescla(_bracos(a, -60, 0, -10, 38), {
        "Spine": [(a.X, 10)], "Chest": [(a.X, 20)], "Head": [(a.X, -10)], "Hips_loc": (0, -0.04, -0.04)},
        a.manto(0, 0, 20))
    pose = _somar(a, (preparo, afunda), (subida, voo), (cruza, corte))
    giro = 360 * a.suave((t - 0.5) / 0.28)
    pose = a.mescla(pose, {"Hips": [(a.Z, giro + 6 * treme)]})
    x, y, z = pose["Hips_loc"]
    pose["Hips_loc"] = (x + 0.025 * treme, y, z)
    return pose


def clipe_018(t, a):
    # Reflexo Solar (projétil): ergue as mãos abertas em V à frente da testa, juntando a luz do sol com o tronco para trás e o
    # olhar para cima, as mãos tremendo de calor (0-0,5); em 0,5 empurra as duas palmas para o alvo e o coice leva o
    # corpo para trás (0,5-0,68), e volta.
    junta = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.50, 1.0), (0.56, 0.0)])
    solta = _curva(t, [(0.46, 0.0), (0.54, 1.0), (0.68, 1.0), (1.0, 0.0)])
    treme = 4 * math.sin(t * 80.0) * a.suave((t - 0.2) / 0.2)
    erguer = a.mescla(_bracos(a, -145 + treme, -14, -45), {
        "Spine": [(a.X, -6)], "Chest": [(a.X, -12)], "Head": [(a.X, -18)], "Hips_loc": (0, 0, 0.06)},
        a.manto(t * math.tau * 2, 6, -10))
    empurra = a.mescla(_bracos(a, -88, -8, -5), {
        "Spine": [(a.X, 6)], "Chest": [(a.X, 14)], "Head": [(a.X, -8)], "Hand.L": [(a.X, -30)],
        "Hand.R": [(a.X, -30)], "Hips_loc": (0, 0.07, 0)}, a.manto(0, 0, 30))
    return _somar(a, (erguer, junta), (empurra, solta))


def clipe_047(t, a):
    # Coroa Ardente (área): sobe se fechando, braços cruzados à frente do peito e a cabeça baixa, a auréola
    # inclinada sobre a testa e a cauda enrolando para a frente, tremendo (0-0,5); em 0,5 se abre de uma vez,
    # braços escancarados para os lados, peito e rosto para o céu e a cauda jogada para trás, a onda de calor
    # saindo da auréola (0,5-0,72), e desce de volta.
    fecha = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.48, 1.0), (0.54, 0.0)])
    abre = _curva(t, [(0.46, 0.0), (0.54, 1.0), (0.72, 1.0), (1.0, 0.0)])
    treme = 3 * math.sin(t * 90.0) * a.suave((t - 0.25) / 0.15) * (1 - a.suave((t - 0.48) / 0.04))
    fechado = a.mescla(_bracos(a, -60, -20, -85, 28), {
        "Spine": [(a.X, 14)], "Chest": [(a.X, 20 + treme)], "Neck": [(a.X, 10)], "Head": [(a.X, 20)],
        "Hips_loc": (0, 0, 0.10)}, a.manto(t * math.tau * 4, 4, -40))
    aberto = a.mescla(_bracos(a, -28, 85, -10), {
        "Spine": [(a.X, -8)], "Chest": [(a.X, -16)], "Neck": [(a.X, -6)], "Head": [(a.X, -20)],
        "Hand.L": [(a.Y, -25)], "Hand.R": [(a.Y, 25)], "Hips_loc": (0, 0, 0.05)}, a.manto(0, 0, 35))
    return _somar(a, (fechado, fecha), (aberto, abre))


def clipe_048(t, a):
    # Lampejo de Miragem (investida): recua tremulando como miragem, as mãos recolhidas à frente do peito e a cauda
    # enrolada (0-0,5); em 0,5 dispara deitada para a frente com os dois braços esticados à frente como uma lança e a
    # cauda esticada atrás (0,5-0,82), e freia se endireitando de braços abertos.
    recua = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.48, 1.0), (0.56, 0.0)])
    dispara = _curva(t, [(0.48, 0.0), (0.56, 1.0), (0.80, 1.0), (0.88, 0.0)])
    freia = _curva(t, [(0.80, 0.0), (0.88, 1.0), (1.0, 0.0)])
    treme = math.sin(t * 75.0) * a.suave(t / 0.35) * (1 - a.suave((t - 0.48) / 0.06))
    preparo = a.mescla(_bracos(a, -35, 18, -85), {
        "Spine": [(a.X, -8)], "Chest": [(a.X, -12)], "Head": [(a.X, 10)], "Hips_loc": (0, 0.10, 0.04)},
        a.manto(t * math.tau * 3, 4, -30))
    lanca = a.mescla(_bracos(a, -150, 10, 0), {
        "Spine": [(a.X, 38)], "Chest": [(a.X, 24)], "Neck": [(a.X, -14)], "Head": [(a.X, -30)],
        "Hips_loc": (0, -0.04, 0)}, a.manto(t * math.tau * 3, 3, 70))
    freio = a.mescla(_bracos(a, -30, 60, -20), {
        "Spine": [(a.X, -8)], "Chest": [(a.X, -10)], "Head": [(a.X, 6)], "Hips_loc": (0, 0.05, 0.03)},
        a.manto(0, 0, -25))
    pose = _somar(a, (preparo, recua), (lanca, dispara), (freio, freia))
    pose = a.mescla(pose, {"Hips": [(a.Z, 6 * treme)]})
    x, y, z = pose["Hips_loc"]
    pose["Hips_loc"] = (x + 0.025 * treme, y, z)
    return pose


def atacar(t, a):
    # Golpe básico: arma a mão direita alta e aberta para fora, o tronco virado para a direita e a mão esquerda à
    # frente (0-0,44); em 0,5 corta na diagonal, de cima para baixo e atravessando o corpo, com o tronco girando e
    # avançando, e recolhe. O braço não vai para trás (asas) nem passa por cima da cabeça (auréola).
    arma = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.44, 1.0), (0.52, 0.0)])
    corta = _curva(t, [(0.42, 0.0), (0.52, 1.0), (0.64, 1.0), (1.0, 0.0)])
    armado = a.mescla({
        "UpperArm.R": [(a.X, -118), (a.Y, -35)], "Forearm.R": [(a.X, -22)], "Hand.R": [(a.X, 20)],
        "UpperArm.L": [(a.X, -45), (a.Y, -28)], "Forearm.L": [(a.X, -30)],
        "Spine": [(a.Z, -10)], "Chest": [(a.Z, -20), (a.X, -6)], "Head": [(a.Z, 18)]}, a.manto(0, 0, -10, 15))
    cortado = a.mescla({
        "UpperArm.R": [(a.X, -72), (a.Z, 42)], "Forearm.R": [(a.X, -12)], "Hand.R": [(a.X, -15)],
        "UpperArm.L": [(a.X, -15), (a.Y, -35)], "Forearm.L": [(a.X, -20)],
        "Spine": [(a.Z, 12), (a.X, 6)], "Chest": [(a.Z, 26), (a.X, 12)], "Head": [(a.Z, -22)],
        "Hips_loc": (0, -0.07, 0)}, a.manto(0, 0, 25, -20))
    return _somar(a, (armado, arma), (cortado, corta))


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique). Como ela flutua,
    # a queda tem de ler: perde a força e desaba de bruços no chão, as asas e a auréola por cima das costas, a
    # cabeça de lado com o rosto à vista, os braços largados ao longo do corpo e a cauda caída atrás.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return a.pesar(a.mescla({
        "Hips": [(a.X, 82)], "Spine": [(a.X, -4)], "Chest": [(a.X, -6)], "Neck": [(a.X, -18)],
        "Head": [(a.X, -22), (a.Z, 38)],
        "UpperArm.L": [(a.X, 26), (a.Y, 4)], "UpperArm.R": [(a.X, 26), (a.Y, -4)],
        "Forearm.L": [(a.X, 6)], "Forearm.R": [(a.X, 6)],
        "Hips_loc": (0, 0, -0.78)}, a.manto(0, 0, -40)), k)


CLIPES = {"clipe_017": (36, clipe_017), "clipe_018": (24, clipe_018), "clipe_047": (36, clipe_047),
    "clipe_048": (30, clipe_048)}
# Substitui clipes do corpo "mistico" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
