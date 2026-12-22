"""Abissarca: guardião oceânico de casco, quadrúpede pesado como uma tartaruga (Marés, Maré + Pedra).

Concept (docs/design-teralume.md §2): tronco enorme coberto por casco, armadura aquática pesada, ombros largos,
patas curtas e fortes, placas do casco azul-escuras com bordas turquesa. Ficha: design/conteudo/criaturas-modelos.md.
Refeita em 2026-12-19 (frente H2a), no jeito de uma tartaruga-aligátor guardiã: o casco é feito de escudos
hexagonais em relevo com as juntas acesas em turquesa, três quilhas de espinhos ao longo do alto, uma saia de escudos
marginais em volta e a borda de trás serrilhada; corais e algas presos no casco; cabeça grande com bico em gancho,
sobrancelhas de casco, olhos acesos e barbilhões; escamas em placa nas patas da frente, unhas grossas e espinhos na
cauda. A pele é azul-acinzentada com pintas escuras em rede, o ventre (plastrão) é claro com sulcos.
"""
import math

from mathutils import Vector

from passada import Ciclo

NOME = "Abissarca"

# Paleta (sRGB). O azul é a cor da Abissarca de primitivas; a borda turquesa, a cor_detalhe dela.
PELE = (0.27, 0.44, 0.58)
PELE_ESCURA = (0.15, 0.26, 0.38)
PELE_CLARA = (0.58, 0.74, 0.80)
PLASTRAO = (0.80, 0.84, 0.74)
CASCO = (0.08, 0.17, 0.40)
CASCO_MEDIO = (0.12, 0.26, 0.55)
CASCO_CLARO = (0.20, 0.38, 0.70)
TURQUESA = (0.40, 0.92, 0.95)
CRACA = (0.86, 0.90, 0.86)
CORAL = (0.93, 0.50, 0.48)
CORAL_CLARO = (1.00, 0.74, 0.64)
ALGA = (0.10, 0.42, 0.38)
ALGA_CLARA = (0.30, 0.66, 0.52)
BICO = (0.62, 0.66, 0.62)
PRETO = (0.02, 0.04, 0.08)

# Tanque pesado: tronco firme, cauda curta e baixa; no Cântico só ergue a frente (o casco não deixa sentar).
ANIM = {"ondulacao": 0.4, "erguer_cauda": 0.3, "sentar": 0.3}

NOS = [
    ("bacia", (0, 0.45, 0.75), 0.42, None),
    ("lombo", (0, 0.05, 0.78), 0.45, "bacia"),
    ("peito", (0, -0.40, 0.78), 0.45, "lombo"),
    ("cernelha", (0, -0.72, 0.82), 0.36, "peito"),
    ("pescoco", (0, -0.98, 0.86), 0.27, "cernelha"),
    ("cabeca", (0, -1.20, 0.93), 0.30, "pescoco"),
    ("focinho", (0, -1.42, 0.87), 0.21, "cabeca"),
    ("nariz", (0, -1.56, 0.83), 0.14, "focinho"),
    ("cauda0", (0, 0.86, 0.70), 0.20, "bacia"),
    ("cauda1", (0, 1.04, 0.64), 0.16, "cauda0"),
    ("cauda2", (0, 1.18, 0.58), 0.13, "cauda1"),
    ("cauda3", (0, 1.29, 0.53), 0.10, "cauda2"),
    ("cauda4", (0, 1.37, 0.49), 0.08, "cauda3"),
    ("cauda5", (0, 1.43, 0.46), 0.06, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Patas curtas, grossas e bem afastadas (o casco é largo).
        (f"ombro.{lado}", (s * 0.46, -0.48, 0.56), 0.27, "peito"),
        (f"cotovelo.{lado}", (s * 0.56, -0.44, 0.36), 0.22, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.56, -0.52, 0.16), 0.18, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.57, -0.58, 0.09), 0.21, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.58, -0.73, 0.08), 0.16, f"pata_d.{lado}"),
        (f"quadril.{lado}", (s * 0.42, 0.45, 0.56), 0.28, "bacia"),
        (f"joelho.{lado}", (s * 0.53, 0.30, 0.38), 0.22, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.53, 0.56, 0.22), 0.17, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.53, 0.50, 0.09), 0.19, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.54, 0.36, 0.08), 0.15, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _pinta(p):
    """Rede de pintas escuras na pele (escamas de réptil): 1 no meio da pinta."""
    v = math.sin(p.x * 23.0 + 1.3 * math.sin(p.y * 9.0)) * math.sin(p.y * 21.0 + p.z * 17.0)
    return v > 0.55


def pintar(osso, p, n, P):
    """Pele azul-acinzentada com pintas em rede, plastrão claro com sulcos, cabeça mais escura no alto com o rosto
    claro e o bico escuro, patas escuras embaixo e com faixas."""
    base = osso.split(".")[0]
    cor = PELE
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.z < -0.2 and osso != "Neck":
            # Plastrão (ventre) claro, com sulcos transversais e uma costura no meio.
            sulco = (abs(p.y) % 0.24) < 0.035 or abs(p.x) < 0.02
            return PELE if sulco else PLASTRAO
        if osso == "Neck":
            cor = mistura(PELE, PELE_CLARA, (-n.z - 0.1) / 0.5)  # garganta clara
        if _pinta(p) and n.z > -0.3:
            cor = mistura(cor, PELE_ESCURA, 0.75)
        return cor
    if osso == "Head":
        cor = mistura(PELE, PELE_ESCURA, (n.z - 0.3) / 0.4)  # alto da cabeça mais escuro
        if n.z < -0.3:
            cor = mistura(PELE, PELE_CLARA, (-n.z - 0.3) / 0.4)
        if n.z > 0.2 and _pinta(p):
            cor = mistura(cor, PELE_CLARA, 0.45)  # pintas claras no alto da cabeça
        if p.y < P["nariz"].y - 0.06:
            cor = PELE_ESCURA
        if abs(p.z - 0.80) < 0.018 and p.y < -1.40:
            cor = PRETO  # linha da boca
        return cor
    if osso.startswith("Tail"):
        cor = mistura(PELE, PELE_ESCURA, (int(osso[4]) - 1) / 4.0)
        return mistura(cor, PELE_ESCURA, 0.6) if _pinta(p) else cor
    if base in ("Forearm", "Hand", "Shin", "Foot", "Toe", "UpperArm", "Thigh"):
        cor = mistura(PELE, PELE_ESCURA, (0.34 - p.z) / 0.22)
        if base in ("Forearm", "Shin") and (p.z * 14.0) % 1.0 < 0.22:
            cor = mistura(cor, PELE_ESCURA, 0.6)  # faixas de escama
        if base in ("UpperArm", "Thigh") and _pinta(p):
            cor = mistura(cor, PELE_ESCURA, 0.7)
        return cor
    return cor


# Cúpula do casco (elipsoide): centro, raio e achatamento.
CENTRO_CASCO = Vector((0, 0.02, 1.00))
RAIO_CASCO = 0.96
ESCALA_CASCO = (0.84, 1.0, 0.52)
RAIOS = Vector(tuple(RAIO_CASCO * e for e in ESCALA_CASCO))


def _superficie(x, y):
    """Ponto da superfície do casco acima de (x, y) e a normal ali."""
    resto = 1 - (x / RAIOS.x) ** 2 - ((y - CENTRO_CASCO.y) / RAIOS.y) ** 2
    z = CENTRO_CASCO.z + RAIOS.z * math.sqrt(max(0.0, resto))
    ponto = Vector((x, y, z))
    d = ponto - CENTRO_CASCO
    normal = Vector((d.x / RAIOS.x ** 2, d.y / RAIOS.y ** 2, d.z / RAIOS.z ** 2)).normalized()
    return ponto, normal


def _escudo(cone, nome, ponto, normal, raio, cor_lado, cor_topo, altura=0.07, junta=True):
    """Escudo hexagonal em relevo sobre o casco; por baixo, um hexágono turquesa um pouco maior, que aparece aceso
    nas juntas entre os escudos."""
    cone(nome, "Spine", ponto - normal * 0.03, ponto + normal * altura, raio, cor_lado, cor_topo, segmentos=6,
        afinar=0.78, ancorado=False)
    if junta:
        cone("Junta" + nome, "Spine", ponto - normal * 0.03, ponto + normal * 0.022, raio * 1.13, TURQUESA, TURQUESA,
            segmentos=6, afinar=0.95, brilho=0.85, ancorado=False)


def _espinho(cone, nome, osso, base, ponta, raio, cor_base=CASCO_MEDIO, cor_ponta=TURQUESA, brilho=0.35):
    cone(nome, osso, base, ponta, raio, cor_base, cor_ponta, 0.4, segmentos=6, brilho=brilho, lamina=(1, 0, 0),
        ancorado=False)


def pecas(cone, esfera, P, caixa=None):
    # Casco: cúpula larga sobre o dorso e um friso turquesa fino na borda.
    esfera("Casco", "Spine", tuple(CENTRO_CASCO), RAIO_CASCO, CASCO, ESCALA_CASCO)
    esfera("BordaCasco", "Spine", (0, 0.02, 0.95), 0.975, TURQUESA, (0.865, 1.015, 0.07), brilho=0.8)
    # Escudos: três vertebrais no meio (com uma quilha de espinho cada) e quatro costais de cada lado.
    for i, y in enumerate((-0.50, -0.06, 0.38)):
        ponto, normal = _superficie(0.0, y)
        _escudo(cone, f"Vertebral{i}", ponto, normal, 0.23, CASCO, CASCO_CLARO)
        topo = ponto + normal * 0.07
        _espinho(cone, f"Quilha{i}", "Spine", topo - normal * 0.02 - Vector((0, 0.06, 0)),
            topo + normal * 0.24 + Vector((0, 0.10, 0)), 0.09)
    for i, (x, y) in enumerate(((0.40, -0.40), (0.47, -0.02), (0.44, 0.36), (0.30, 0.66))):
        for s, lado in ((1.0, "L"), (-1.0, "R")):
            ponto, normal = _superficie(s * x, y)
            _escudo(cone, f"Costal{i}.{lado}", ponto, normal, 0.20 if i < 3 else 0.15, CASCO, CASCO_MEDIO)
            if i < 3:
                topo = ponto + normal * 0.07
                _espinho(cone, f"QuilhaLado{i}.{lado}", "Spine", topo - normal * 0.02,
                    topo + normal * 0.13 + Vector((0, 0.06, 0)), 0.055)
    # Saia de escudos marginais em volta do casco, inclinados para fora e para baixo; atrás, a borda é serrilhada.
    for i in range(20):
        t = i / 20 * math.tau
        if abs(math.atan2(math.sin(t + math.pi / 2), math.cos(t + math.pi / 2))) < 0.5:
            continue  # deixa livre a saída do pescoço
        x, y = 0.99 * RAIOS.x * math.cos(t), CENTRO_CASCO.y + 0.99 * RAIOS.y * math.sin(t)
        fora = Vector((math.cos(t) / RAIOS.x, math.sin(t) / RAIOS.y, 0)).normalized()
        ponto = Vector((x, y, 0.985))
        if math.sin(t) > 0.55:
            cone(f"Serra{i}", "Spine", ponto - fora * 0.10 + Vector((0, 0, 0.02)), ponto + fora * 0.20 - Vector((0, 0, 0.06)),
                0.085, CASCO, CASCO_CLARO, 0.45, segmentos=5, lamina=(0, 0, 1), ancorado=False)
        else:
            inclinada = (fora * 0.82 - Vector((0, 0, 0.57))).normalized()
            cone(f"Marginal{i}", "Spine", ponto - inclinada * 0.05, ponto + inclinada * 0.05, 0.12, CASCO, CASCO_MEDIO,
                0.55, segmentos=6, afinar=0.75, lamina=inclinada, ancorado=False)
    # Corais e algas presos no casco; cracas em grupinhos.
    for i, (x, y, galhos) in enumerate(((0.36, 0.56, ((0.12, 0.05, 0.30), (-0.08, 0.10, 0.24), (0.03, -0.10, 0.20))),
            (-0.50, -0.18, ((0.10, 0.0, 0.25), (-0.10, 0.07, 0.20))))):
        ponto, normal = _superficie(x, y)
        for j, (dx, dy, altura) in enumerate(galhos):
            ponta = ponto + Vector((dx, dy, 0)) + normal * altura
            cone(f"Coral{i}_{j}", "Spine", ponto - normal * 0.03, ponta, 0.045, CORAL, CORAL_CLARO, segmentos=6,
                afinar=0.5, ancorado=False)
            if j == 0:
                esfera(f"PontaCoral{i}", "Spine", tuple(ponta), 0.04, CORAL_CLARO)
    for i, (x, y) in enumerate(((0.52, -0.12), (0.58, -0.02), (-0.26, 0.52), (-0.18, 0.60), (0.12, -0.70))):
        ponto, normal = _superficie(x, y)
        cone(f"Craca{i}", "Spine", ponto - normal * 0.02, ponto + normal * 0.08, 0.05, CRACA, TURQUESA, segmentos=6,
            afinar=0.55, ancorado=False)
    for i, (t, comprimento) in enumerate(((math.radians(205), 0.34), (math.radians(222), 0.26), (math.radians(-25), 0.30),
            (math.radians(-40), 0.22), (math.radians(150), 0.24))):
        x, y = 0.97 * RAIOS.x * math.cos(t), CENTRO_CASCO.y + 0.97 * RAIOS.y * math.sin(t)
        fora = Vector((math.cos(t), math.sin(t), 0)) * 0.06
        topo = Vector((x, y, 0.96))
        cone(f"Alga{i}", "Spine", topo, topo + fora - Vector((0, 0, comprimento)), 0.04, ALGA, ALGA_CLARA, 0.35, segmentos=5,
            afinar=0.2, lamina=(-math.sin(t), math.cos(t), 0), ancorado=False)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Ombreira: escudo hexagonal no alto da pata da frente, com a junta acesa.
        ombro = Vector((s * 0.60, -0.50, 0.66))
        normal = Vector((s * 0.75, -0.30, 0.6)).normalized()
        cone(f"Ombreira.{lado}", f"UpperArm.{lado}", ombro - normal * 0.06, ombro + normal * 0.06, 0.18, CASCO, CASCO_MEDIO,
            segmentos=6, afinar=0.8, ancorado=False)
        cone(f"JuntaOmbreira.{lado}", f"UpperArm.{lado}", ombro - normal * 0.06, ombro + normal * 0.02, 0.205, TURQUESA,
            TURQUESA, segmentos=6, afinar=0.95, brilho=0.85, ancorado=False)
        _espinho(cone, f"EspinhoOmbro.{lado}", f"UpperArm.{lado}", ombro + normal * 0.04,
            ombro + normal * 0.18 + Vector((s * 0.06, 0.10, 0.04)), 0.05)
        # Escamas em placa na frente da pata da frente.
        for i, z in enumerate((0.40, 0.25)):
            centro = Vector((s * 0.58, -0.62 + 0.04 * i, z))
            cone(f"EscamaPata{i}.{lado}", f"Forearm.{lado}", centro + Vector((0, 0.08, 0)), centro - Vector((0, 0.05, 0)),
                0.085, PELE_ESCURA, CASCO_MEDIO, 0.55, segmentos=6, afinar=0.8, lamina=(0, 0, 1))
        # Rosto: órbita escura, olho aceso e pupila; sobrancelha de casco por cima; barbilhão no queixo.
        esfera(f"Orbita.{lado}", "Head", (s * 0.18, -1.33, 0.99), 0.07, PRETO, (1.0, 0.7, 0.85))
        esfera(f"Olho.{lado}", "Head", (s * 0.19, -1.355, 0.995), 0.055, TURQUESA, (1.0, 0.75, 0.85), brilho=0.6)
        esfera(f"Pupila.{lado}", "Head", (s * 0.205, -1.39, 0.995), 0.026, PRETO)
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.06, -1.36, 1.10), (s * 0.30, -1.28, 1.06), 0.05, CASCO, CASCO_MEDIO,
            0.5, segmentos=6, lamina=(0, 0.2, 1), ancorado=False)
        cone(f"Barbilhao.{lado}", "Head", (s * 0.08, -1.46, 0.76), (s * 0.10, -1.48, 0.62), 0.03, PELE_CLARA, PELE,
            segmentos=6)
        # Espinhos curtos atrás da cabeça.
        _espinho(cone, f"EspinhoNuca.{lado}", "Neck", (s * 0.14, -0.98, 1.06), (s * 0.24, -0.86, 1.20), 0.05,
            PELE_ESCURA, TURQUESA)
        # Unhas grossas: três por pata.
        for i, dx in enumerate((-0.08, 0.0, 0.08)):
            d = P[f"dedos_d.{lado}"] + Vector((dx, -0.10, -0.03))
            cone(f"UnhaD{i}.{lado}", f"Hand.{lado}", d, d + Vector((dx * 0.2, -0.09, -0.03)), 0.045, CRACA, TURQUESA,
                segmentos=6)
            t = P[f"dedos_t.{lado}"] + Vector((dx, -0.10, -0.03))
            cone(f"UnhaT{i}.{lado}", f"Toe.{lado}", t, t + Vector((dx * 0.2, -0.07, -0.02)), 0.04, CRACA, TURQUESA,
                segmentos=6)
    # Elmo: escudo de casco no alto da cabeça, com a junta acesa e uma quilha.
    elmo, normal = Vector((0, -1.20, 1.12)), Vector((0, -0.25, 1)).normalized()
    cone("Elmo", "Head", elmo - normal * 0.05, elmo + normal * 0.06, 0.20, CASCO, CASCO_MEDIO, segmentos=6, afinar=0.8,
        ancorado=False)
    cone("JuntaElmo", "Head", elmo - normal * 0.05, elmo + normal * 0.02, 0.225, TURQUESA, TURQUESA, segmentos=6,
        afinar=0.95, brilho=0.85, ancorado=False)
    _espinho(cone, "QuilhaElmo", "Head", elmo + normal * 0.03, elmo + normal * 0.16 + Vector((0, 0.12, 0)), 0.06)
    # Bico em gancho de tartaruga-aligátor.
    cone("Bico", "Head", (0, -1.56, 0.90), (0, -1.70, 0.74), 0.075, BICO, PELE_ESCURA, 0.75, segmentos=6, lamina=(1, 0, 0))
    # Espinhos na cauda.
    for i, no in enumerate(("cauda1", "cauda2", "cauda3")):
        osso = f"Tail{i + 2}"
        _espinho(cone, f"EspinhoCauda{i}", osso, P[no] + Vector((0, 0, 0.02)), P[no] + Vector((0, 0.10, 0.17 - i * 0.03)),
            0.05 - i * 0.008, PELE_ESCURA, TURQUESA)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
# Revistos em 2026-12-20 para o modelo v2 (casco rígido no Spine): o tronco dobra pouco (Chest e Spine mexem o corpo
# por baixo do casco) e quem inclina o bicho inteiro é o Hips; as patas abrem para os lados por baixo da aba, nunca
# para cima, e a cabeça "entra no casco" abaixando o pescoço com o focinho nivelado.
def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _patas_abertas(a, k, frente=1.0, tras=1.0):
    """Abre as quatro patas para os lados (k de 0 a 1), por baixo da aba do casco, com as mãos e pés de volta ao chão."""
    return {
        "UpperArm.L": [(a.Y, -38 * k * frente)], "UpperArm.R": [(a.Y, 38 * k * frente)],
        "Forearm.L": [(a.Y, 18 * k * frente)], "Forearm.R": [(a.Y, -18 * k * frente)],
        "Thigh.L": [(a.Y, -30 * k * tras)], "Thigh.R": [(a.Y, 30 * k * tras)],
        "Shin.L": [(a.Y, 14 * k * tras)], "Shin.R": [(a.Y, -14 * k * tras)],
    }


def _recolher_cabeca(a, k):
    """Cabeça para dentro do casco: o pescoço desce e o focinho fica nivelado, olhando para a frente."""
    return {"Neck": [(a.X, 26 * k)], "Head": [(a.X, -20 * k)]}


def clipe_007(t, a):
    # Âncora Viva (salto): afunda o corpo nas quatro patas e recolhe a cabeça, a frente um pouco erguida (0-0,5);
    # sobe com as patas encolhidas sob o casco e o nariz descendo (0,5-0,84) e cai de barriga como uma âncora, patas
    # abertas e o tranco passando pelo corpo (0,84-0,92); levanta devagar.
    agacha = _curva(t, [(0.0, 0.0), (0.42, 1.0), (0.5, 1.0), (0.56, 0.0)])
    ar = _curva(t, [(0.5, 0.0), (0.58, 1.0), (0.82, 1.0), (0.88, 0.0)])
    impacto = _curva(t, [(0.82, 0.0), (0.88, 1.0), (0.93, 1.0), (1.0, 0.0)])
    nariz = _curva(t, [(0.0, 0.0), (0.42, -10.0), (0.5, -12.0), (0.6, -22.0), (0.82, 20.0), (0.9, 0.0)])
    tranco = math.sin((t - 0.88) / 0.12 * math.pi * 3) * (1 - (t - 0.88) / 0.12) * 5 if t > 0.88 else 0.0
    return a.mescla(
        a.agachar(0.95 * agacha + 1.15 * ar + 0.9 * impacto),
        _patas_abertas(a, impacto),
        _recolher_cabeca(a, max(agacha, 0.8 * ar, impacto)), {
            "Hips": [(a.X, nariz)], "Chest": [(a.X, tranco)],
            # No ar, as patas da frente vão para a frente e as de trás para trás, prontas para a queda.
            "UpperArm.L": [(a.X, -22 * ar)], "UpperArm.R": [(a.X, -22 * ar)],
            "Thigh.L": [(a.X, 26 * ar)], "Thigh.R": [(a.X, 26 * ar)],
            "Hips_loc": (0, 0.03 * agacha, -0.18 * agacha - 0.04 * ar - 0.26 * impacto),
        }, a.cauda(0, 0, -12 * agacha + 14 * ar - 10 * impacto))


def clipe_008(t, a):
    # Maré Baixa (área): empina a frente sobre as patas de trás, patas da frente erguidas e cabeça para o alto
    # (0-0,5); em 0,5 desaba a frente, crava as patas abertas e afunda o casco, com o corpo tremendo enquanto a onda
    # sai (0,5-0,75); volta devagar.
    empina = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.46, 1.0), (0.52, 0.0)])
    bate = _curva(t, [(0.46, 0.0), (0.53, 1.0), (0.74, 1.0), (1.0, 0.0)])
    tremor = 3.0 * math.sin(t * 95) * (1 - abs(t - 0.62) / 0.12) if 0.50 < t < 0.74 else 0.0
    return a.mescla(
        a.agachar(0.75 * bate),
        _patas_abertas(a, bate, 1.0, 0.4), {
            "Hips": [(a.X, -24 * empina + 6 * bate)],
            "Thigh.L": [(a.X, 24 * empina)], "Thigh.R": [(a.X, 24 * empina)],
            "Shin.L": [(a.X, -8 * empina)], "Shin.R": [(a.X, -8 * empina)],
            "UpperArm.L": [(a.X, -38 * empina)], "UpperArm.R": [(a.X, -38 * empina)],
            "Forearm.L": [(a.X, 55 * empina)], "Forearm.R": [(a.X, 55 * empina)],
            "Hand.L": [(a.X, 30 * empina)], "Hand.R": [(a.X, 30 * empina)],
            "Chest": [(a.X, tremor)],
            "Neck": [(a.X, -14 * empina + 18 * bate)], "Head": [(a.X, -18 * empina - 12 * bate)],
            "Hips_loc": (0, 0.04 * empina, 0.05 * empina - 0.16 * bate),
        }, a.cauda(0, 0, 26 * empina - 10 * bate))


def clipe_033(t, a):
    # Jato Abissal (projétil): firma as patas da frente, ergue a cabeça e puxa a água com o corpo indo para trás
    # (0-0,5); em 0,5 abaixa o focinho de uma vez e solta o jato, o corpo recuando com o coice e a cabeça vibrando
    # enquanto a água sai (0,5-0,72); volta.
    puxar = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.47, 1.0), (0.53, 0.0)])
    jato = _curva(t, [(0.46, 0.0), (0.53, 1.0), (0.72, 1.0), (1.0, 0.0)])
    vibra = 3.5 * math.sin(t * 120) if 0.52 < t < 0.72 else 0.0
    return a.mescla(a.agachar(0.25 * puxar + 0.45 * jato, 1.0, 0.5), {
        "Hips": [(a.X, -6 * puxar + 4 * jato)],
        "Neck": [(a.X, -24 * puxar + 6 * jato)], "Head": [(a.X, -22 * puxar + 10 * jato + vibra)],
        "Chest": [(a.X, -3 * puxar)],
        "UpperArm.L": [(a.X, -16 * puxar - 10 * jato), (a.Y, -10 * jato)],
        "UpperArm.R": [(a.X, -16 * puxar - 10 * jato), (a.Y, 10 * jato)],
        "Hips_loc": (0, 0.05 * puxar + 0.09 * jato, 0.02 * puxar),
    }, a.cauda(0, 0, -8 * jato))


def clipe_034(t, a):
    # Casco Aríete (investida): baixa a cabeça com o elmo para a frente, joga o peso para trás e cava o chão com a
    # pata da frente direita, como um touro (0-0,5); em 0,5 arranca baixo, de elmo na frente, com as patas
    # galopando curtas (0,5-0,86), e freia com o tranco do choque subindo pelo pescoço (0,86-1).
    baixa = _curva(t, [(0.0, 0.0), (0.22, 1.0), (0.86, 1.0), (1.0, 0.0)])
    recua = _curva(t, [(0.0, 0.0), (0.25, 1.0), (0.46, 1.0), (0.54, 0.0)])
    corre = _curva(t, [(0.48, 0.0), (0.54, 1.0), (0.82, 1.0), (0.88, 0.0)])
    cavar = math.sin((t - 0.16) / 0.30 * math.tau * 2) * a.suave((t - 0.16) / 0.06) * (1 - a.suave((t - 0.40) / 0.06)) \
        if 0.16 < t < 0.46 else 0.0
    choque = math.sin((t - 0.86) / 0.14 * math.pi) if t > 0.86 else 0.0
    f = (t - 0.5) / 0.36 * math.tau * 3
    galope = a.mescla(a.pata_dianteira("L", f, 1.3), a.pata_dianteira("R", f + math.pi, 1.3),
        a.pata_traseira("L", f + math.pi + 0.4, 1.3), a.pata_traseira("R", f + 0.4, 1.3))
    return a.mescla(
        a.agachar(0.35 * baixa + 0.25 * recua, 0.6, 1.0),
        a.pesar(galope, corre), {
            "Hips": [(a.X, 7 * baixa + 3 * corre)],
            "Neck": [(a.X, 24 * baixa - 30 * choque)], "Head": [(a.X, 12 * baixa + 10 * choque)],
            "UpperArm.R": [(a.X, 28 * cavar * (1 if cavar > 0 else 0.5))], "Forearm.R": [(a.X, 30 * max(cavar, 0))],
            "Thigh.L": [(a.X, 10 * recua)], "Thigh.R": [(a.X, 10 * recua)],
            "Hips_loc": (0, 0.07 * recua - 0.04 * corre + 0.05 * choque,
                -0.05 * baixa - 0.03 * recua + 0.03 * abs(math.sin(f)) * corre),
        }, a.cauda(t * math.tau * 3, 8 * corre, -10 * baixa))


def atacar(t, a):
    # Golpe básico, a mordida de tartaruga-aligátor: recua o corpo e encolhe a cabeça sob a aba do casco
    # (0-0,42), dispara o pescoço para a frente e fecha o bico com um tranco da cabeça (0,42-0,54) e recolhe
    # devagar, com a pata da frente firmando o bote.
    armar = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.44, 1.0), (0.52, 0.0)])
    bote = _curva(t, [(0.42, 0.0), (0.52, 1.0), (0.66, 1.0), (1.0, 0.0)])
    estalo = math.sin(min(max((t - 0.48) / 0.12, 0.0), 1.0) * math.pi)
    return a.mescla(a.agachar(0.35 * armar + 0.3 * bote, 1.0, 0.5), _recolher_cabeca(a, armar), {
        "Hips": [(a.X, -6 * armar + 11 * bote)], "Spine": [(a.Z, 4 * armar - 6 * bote)],
        "Neck": [(a.X, -26 * bote)], "Head": [(a.X, 20 * bote + 18 * estalo)],
        "UpperArm.L": [(a.X, -22 * bote)], "Forearm.L": [(a.X, -10 * bote)],
        "UpperArm.R": [(a.X, 10 * armar - 8 * bote)],
        "Hips_loc": (0, 0.10 * armar - 0.16 * bote, -0.04 * armar - 0.03 * bote),
    }, a.cauda(0, 0, -8 * armar + 6 * bote))


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): as patas cedem e se
    # abrem para os lados, o casco desaba de barriga no chão e o pescoço cai com o queixo no chão; nada aponta para
    # cima (o casco é pesado demais para tombar de lado).
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return a.mescla(a.agachar(0.9 * k), {
        "UpperArm.L": [(a.Y, -62 * k)], "UpperArm.R": [(a.Y, 62 * k)],
        "Forearm.L": [(a.Y, 30 * k)], "Forearm.R": [(a.Y, -30 * k)],
        "Thigh.L": [(a.Y, -55 * k)], "Thigh.R": [(a.Y, 55 * k)],
        "Shin.L": [(a.Y, 26 * k)], "Shin.R": [(a.Y, -26 * k)],
        "Hips": [(a.X, 3 * k), (a.Y, 4 * k)], "Neck": [(a.X, 30 * k), (a.Z, -10 * k)], "Head": [(a.X, -6 * k), (a.Y, 10 * k)],
        "Hips_loc": (0, 0, -0.46 * k),
    }, a.cauda(0, 0, -24 * k))


CLIPES = {"clipe_007": (36, clipe_007), "clipe_008": (30, clipe_008), "clipe_033": (27, clipe_033),
    "clipe_034": (30, clipe_034)}
# Substitui clipes do corpo "quadrupede" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
# Pernas do andar e do correr, presas ao chão (passada.py). Mudou aqui: rode passada.py abissarca para a cena.
PASSADA = {
    "andar": Ciclo(0.46, 0.5, {"L": 0.25, "TR": 0.25, "R": 0.75, "TL": 0.75},
        quadros=24, alto=0.750, desce=0.07, balanco=0.012, altura=0.09, dedos=0.17, giro=24, giro_braco=24),
    "correr": Ciclo(0.52, 0.24, {"TL": 0.905, "TR": 0.975, "L": 0.305, "R": 0.385},
        quadros=20, alto=0.250, desce=0.09, balanco=0.035, altura=0.12, dedos=0.17, giro=32, giro_braco=30),
}
