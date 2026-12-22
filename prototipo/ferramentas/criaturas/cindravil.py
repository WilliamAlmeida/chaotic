"""Cindravil: predador vulcânico leve, quadrúpede baixo e comprido como um lagarto (Cinzas, Brasa + Tempestade).

Concept (docs/design-teralume.md §2): placas de armadura cor de carvão com fissuras laranja que brilham, antebraços
longos e barbatanas em forma de chama varridas para trás. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com o Fumarel: mais baixo, mais comprido, patas abertas para os lados,
cabeça achatada e cauda longa e fina com faíscas na ponta.
Refeito em 2026-12-19 (frente H2a): vela de chama contínua ao longo do dorso (carvão embaixo, brasa nas pontas), que
ondula junto com o tronco; leque de barbatanas atrás da cabeça; mandíbula com dentes, narinas e sobrancelha de
carvão; placas de carvão nos antebraços e nas canelas; raios em zigue-zague acesos nos flancos (a Tempestade) e uma
chama em três pontas no fim da cauda.
"""
import math

from mathutils import Vector

from passada import Ciclo

NOME = "Cindravil"

# Paleta (sRGB). O vermelho-laranja é a cor do Cindravil de primitivas (MonstroDados.cor).
PELE = (0.89, 0.30, 0.18)
PELE_ESCURA = (0.62, 0.17, 0.11)
BARRIGA = (1.00, 0.64, 0.40)
PLACA = (0.17, 0.13, 0.14)
FISSURA = (1.00, 0.62, 0.16)
FAISCA = (1.00, 0.86, 0.42)
FAISCA_ESCURA = (0.95, 0.40, 0.08)
RAIO = (1.00, 0.88, 0.40)
DENTE = (0.98, 0.94, 0.84)
PRETO = (0.05, 0.03, 0.03)

# Ondula o tronco para os lados ao andar e correr (lagarto), mantém a cauda mais baixa e, no Cântico, só ergue o
# peito em vez de sentar.
ANIM = {"ondulacao": 2.4, "erguer_cauda": 0.45, "sentar": 0.25}

NOS = [
    ("bacia", (0, 0.55, 0.70), 0.25, None),
    ("lombo", (0, 0.10, 0.68), 0.23, "bacia"),
    ("peito", (0, -0.38, 0.70), 0.28, "lombo"),
    ("cernelha", (0, -0.66, 0.76), 0.23, "peito"),
    ("pescoco", (0, -0.92, 0.86), 0.18, "cernelha"),
    ("cabeca", (0, -1.13, 0.93), 0.22, "pescoco"),
    ("focinho", (0, -1.40, 0.88), 0.15, "cabeca"),
    ("nariz", (0, -1.60, 0.84), 0.09, "focinho"),
    ("cauda0", (0, 0.86, 0.70), 0.16, "bacia"),
    ("cauda1", (0, 1.22, 0.64), 0.12, "cauda0"),
    ("cauda2", (0, 1.60, 0.57), 0.09, "cauda1"),
    ("cauda3", (0, 1.98, 0.53), 0.07, "cauda2"),
    ("cauda4", (0, 2.32, 0.55), 0.052, "cauda3"),
    ("cauda5", (0, 2.60, 0.63), 0.036, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Patas abertas para os lados (cotovelo e joelho para fora) e antebraços longos.
        (f"ombro.{lado}", (s * 0.24, -0.42, 0.58), 0.16, "peito"),
        (f"cotovelo.{lado}", (s * 0.40, -0.32, 0.42), 0.115, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.40, -0.48, 0.14), 0.08, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.41, -0.56, 0.07), 0.095, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.43, -0.72, 0.05), 0.075, f"pata_d.{lado}"),
        (f"quadril.{lado}", (s * 0.22, 0.55, 0.58), 0.19, "bacia"),
        (f"joelho.{lado}", (s * 0.38, 0.36, 0.42), 0.13, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.39, 0.68, 0.22), 0.08, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.39, 0.60, 0.07), 0.095, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.41, 0.44, 0.05), 0.075, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _fissura(valor, espaco, largura):
    """1 sobre uma fissura (faixa estreita que se repete a cada `espaco`), 0 fora dela."""
    fase = (valor / espaco) % 1.0
    return 1.0 if fase < largura else 0.0


def _raio(p):
    """Zigue-zague de raio ao longo do flanco, numa faixa de altura."""
    if not 0.62 < p.z < 0.80:
        return False
    zigue = abs(((p.y * 7.0) % 2.0) - 1.0)  # 0..1..0 ao longo do corpo
    return abs((p.z - 0.64) / 0.14 - zigue) < 0.22


def pintar(osso, p, n, P):
    """Pele vermelha, barriga clara, placas de carvão no dorso com fissuras de brasa e patas escuras."""
    cor = PELE
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.z < -0.2:
            cor = mistura(PELE, BARRIGA, (-n.z - 0.2) / 0.5)
            if (p.y * 9.0) % 1.0 < 0.18:
                cor = mistura(cor, PELE, 0.6)  # escamas do ventre em faixas
        elif -0.15 < n.z < 0.3 and osso != "Neck" and _raio(p):
            return RAIO, 0.7  # raio em zigue-zague no flanco (a Tempestade)
        elif n.z > 0.25:
            # Placas de carvão no dorso, cortadas por fissuras transversais em brasa.
            cor = mistura(PELE, PLACA, (n.z - 0.25) / 0.25)
            if n.z > 0.4 and _fissura(p.y + 0.05 * math.sin(p.x * 18), 0.22, 0.14):
                return FISSURA, 1.0
    elif osso == "Head":
        if n.z > 0.3:
            cor = mistura(PELE, PLACA, (n.z - 0.3) / 0.25)  # capacete de carvão
            if abs(p.x) < 0.035 and p.y > -1.45:
                return FISSURA, 1.0  # risco de brasa no meio da cabeça
        elif n.z < -0.3:
            cor = mistura(PELE, BARRIGA, (-n.z - 0.3) / 0.4)  # queixo claro
        if p.y < P["nariz"].y - 0.04:
            cor = PELE_ESCURA
    elif osso.startswith("Tail"):
        i = int(osso[4])
        cor = PLACA if (n.z > 0.2 and _fissura(p.y, 0.28, 0.5)) else PELE  # anéis de carvão
        cor = mistura(cor, FAISCA_ESCURA, (i - 3.5) / 1.5)  # a ponta esquenta
        return cor, max(0.0, min(0.8, (i - 4.0) / 1.0))
    elif osso.split(".")[0] in ("Forearm", "Hand", "Shin", "Foot", "Toe"):
        cor = mistura(PELE_ESCURA, PLACA, (0.30 - p.z) / 0.18)  # antebraços e canelas blindados
    elif osso.split(".")[0] in ("UpperArm", "Thigh"):
        cor = PELE_ESCURA if n.z < 0 else PELE
    return cor


def pecas(cone, esfera, P, caixa, folha):
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Barbatanas em chama na cabeça, varridas para trás: duas por lado, a de cima acesa.
        cone(f"BarbatanaCabeca.{lado}", "Head", (s * 0.12, -1.10, 1.06), (s * 0.32, -0.66, 1.30), 0.12,
            FISSURA, FAISCA, 0.3, brilho=0.45)
        cone(f"BarbatanaCabeca2.{lado}", "Head", (s * 0.17, -1.04, 0.94), (s * 0.42, -0.72, 0.98), 0.08,
            FAISCA_ESCURA, FISSURA, 0.3)
        # Leque de barbatanas atrás da cabeça (como um colar), carvão na base e brasa na ponta.
        for i, (dx, dy, dz) in enumerate(((0.26, 0.20, 0.20), (0.32, 0.20, 0.04), (0.26, 0.18, -0.12))):
            base = Vector((s * 0.10, -0.92, 0.92))
            cone(f"Leque{i}.{lado}", "Neck", base, base + Vector((s * dx, dy, dz)), 0.07, PLACA, FAISCA_ESCURA, 0.3,
                segmentos=6, brilho=0.4, lamina=(0, 1, 0))
        # Barbatanas nos ombros, varridas para trás e para cima.
        cone(f"BarbatanaOmbro.{lado}", "Chest", (s * 0.22, -0.52, 0.86), (s * 0.50, -0.12, 1.08), 0.14,
            FAISCA_ESCURA, FAISCA, 0.3)
        # Olhos de lagarto em brasa, com pupila em fenda, sob uma sobrancelha de carvão.
        esfera(f"Olho.{lado}", "Head", (s * 0.165, -1.27, 0.99), 0.062, FISSURA, brilho=0.75)
        esfera(f"Pupila.{lado}", "Head", (s * 0.21, -1.285, 0.993), 0.03, PRETO, (0.6, 0.45, 1.3))
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.08, -1.35, 1.04), (s * 0.25, -1.20, 1.05), 0.055, PLACA, PLACA, 0.6,
            segmentos=6, lamina=(0, 0.2, 1), ancorado=False)
        # Dentes na beira da boca.
        for i, y in enumerate((-1.34, -1.43, -1.52, -1.60)):
            x = s * (0.115 - 0.025 * i)
            cone(f"Dente{i}.{lado}", "Head", (x, y, 0.83), (x, y - 0.01, 0.765), 0.017, DENTE, DENTE, segmentos=5,
                ancorado=False)
        # Placas de carvão nos antebraços e nas canelas, com a ponta em brasa.
        cotovelo, pulso = P[f"cotovelo.{lado}"], P[f"pulso.{lado}"]
        cone(f"PlacaBraco.{lado}", f"Forearm.{lado}", cotovelo + Vector((s * 0.07, 0.02, 0.04)), pulso + Vector((s * 0.06, 0.0, 0.06)),
            0.065, PLACA, FISSURA, 0.4, segmentos=6, afinar=0.3, brilho=0.3, lamina=(s, 0, 0), ancorado=False)
        joelho, jarrete = P[f"joelho.{lado}"], P[f"jarrete.{lado}"]
        cone(f"PlacaCanela.{lado}", f"Shin.{lado}", joelho + Vector((s * 0.07, 0.0, 0.03)), jarrete + Vector((s * 0.05, 0.02, 0.04)),
            0.06, PLACA, FISSURA, 0.4, segmentos=6, afinar=0.3, brilho=0.3, lamina=(s, 0, 0), ancorado=False)
        # Garras finas e longas: três por pata.
        for i, dx in enumerate((-0.05, 0.0, 0.05)):
            d = P[f"dedos_d.{lado}"] + Vector((dx + s * 0.01, -0.04, -0.01))
            cone(f"GarraD{i}.{lado}", f"Hand.{lado}", d, d + Vector((dx * 0.5 + s * 0.02, -0.14, -0.04)), 0.02,
                FAISCA_ESCURA, FAISCA, segmentos=6, brilho=0.4)
            t = P[f"dedos_t.{lado}"] + Vector((dx + s * 0.01, -0.04, -0.01))
            cone(f"GarraT{i}.{lado}", f"Toe.{lado}", t, t + Vector((dx * 0.5 + s * 0.02, -0.12, -0.04)), 0.019,
                FAISCA_ESCURA, FAISCA, segmentos=6, brilho=0.4)
    # Vela de chama ao longo do dorso: uma folha contínua presa aos ossos do tronco (ondula com ele), com a borda de
    # cima recortada em labaredas varridas para trás.
    dorso = [("Neck", -0.86, 0.98, 0.12), ("Chest", -0.70, 0.95, 0.30), ("Chest", -0.54, 0.94, 0.17),
        ("Chest", -0.40, 0.94, 0.38), ("Spine", -0.22, 0.92, 0.20), ("Spine", -0.04, 0.88, 0.34),
        ("Spine", 0.10, 0.87, 0.18), ("Hips", 0.26, 0.88, 0.28), ("Hips", 0.42, 0.90, 0.14), ("Hips", 0.58, 0.88, 0.06)]
    baixo = [(Vector((0, y, z - 0.05)), osso) for osso, y, z, _h in dorso]
    cima = [(Vector((0, y + 0.10 + h * 0.35, z + h)), osso) for osso, y, z, h in dorso]
    folha("Vela", baixo, cima, PLACA, FAISCA, espessura=0.03, brilho=0.25)
    # Espinhos de brasa no começo da cauda.
    for i, (osso, y, z, altura, raio) in enumerate((("Tail1", 0.80, 0.84, 0.14, 0.05), ("Tail2", 1.12, 0.74, 0.11, 0.04),
            ("Tail3", 1.46, 0.66, 0.08, 0.032))):
        cone(f"Espinho{i}", osso, (0, y, z - 0.03), (0, y + altura * 0.75, z + altura), raio, FAISCA_ESCURA, FISSURA, 0.35,
            brilho=0.5)
    # Chama em três pontas no fim da cauda, com o miolo claro.
    ponta = P["cauda5"]
    for i, (dx, dz) in enumerate(((0.0, 0.42), (0.20, 0.24), (-0.20, 0.24))):
        cone(f"Faisca{i}", "Tail5", ponta + Vector((dx * 0.2, -0.02, 0)), ponta + Vector((dx, 0.30, dz)), 0.09,
            FAISCA_ESCURA, FAISCA, brilho=1.0)
    cone("FaiscaMiolo", "Tail5", ponta + Vector((0, 0.0, 0.02)), ponta + Vector((0, 0.22, 0.28)), 0.06, FAISCA, RAIO,
        brilho=1.0, ancorado=False)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
# Refeitos em 2026-12-20 (processo em assets/criaturas/_comum/processo_animacoes.md). O modelo do jogo tem uma crista
# de chamas do pescoço à bacia e o tridente de fogo na ponta da cauda: a cauda só varre para os lados e sobe pouco
# (subir muito encostaria na crista), e o pescoço não dobra para trás a ponto de levar o leque até a crista.
CAUDA = range(1, 6)


def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _pico(t, centro, largura):
    """Pulso curto (0 a 1 a 0) em volta de `centro`."""
    k = 1 - abs(t - centro) / largura
    return k * k * (3 - 2 * k) if k > 0 else 0.0


def _cauda_lado(a, graus, erguer=0.0):
    """Curva a cauda inteira para um lado (Z positivo: para a esquerda) e ergue ou baixa a ponta."""
    return {f"Tail{i}": [(a.Z, graus), (a.X, erguer)] for i in CAUDA}


def _girar_no_meio(a, graus, frente=0.55):
    """Hips_loc que faz o giro da bacia em Z acontecer em volta do meio do corpo (`frente` m à frente da bacia),
    em vez de a frente do corpo dar a volta em torno da bacia."""
    th = math.radians(graus)
    return (-frente * math.sin(th) / a.ALTURA, (-frente + frente * math.cos(th)) / a.ALTURA, 0.0)


def clipe_009(t, a):
    # Rajada de Fagulhas (projétil): recua o peso e ergue a frente, puxando o ar com o pescoço armado e a cauda
    # chicoteando (0-0,5); em 0,5 estica o pescoço e cospe três fagulhas seguidas (0,5 / 0,6 / 0,7), o corpo recuando
    # a cada uma; volta.
    armar = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.47, 1.0), (0.52, 0.0)])
    cuspir = _curva(t, [(0.46, 0.0), (0.52, 1.0), (0.74, 1.0), (0.96, 0.0)])
    tranco = _pico(t, 0.52, 0.05) + _pico(t, 0.61, 0.05) + _pico(t, 0.70, 0.05)
    return a.mescla(a.agachar(0.25 * armar, 0.2, 1.0), {
        "Hips": [(a.X, -9 * armar)], "Thigh.L": [(a.X, 9 * armar)], "Thigh.R": [(a.X, 9 * armar)],
        "Chest": [(a.X, -5 * armar + 2 * cuspir - 7 * tranco)],
        "Neck": [(a.X, -20 * armar + 14 * cuspir + 8 * tranco)],
        "Head": [(a.X, 14 * armar - 18 * cuspir - 12 * tranco)],
        "UpperArm.L": [(a.X, 6 * armar)], "UpperArm.R": [(a.X, 6 * armar)],
        "Hips_loc": (0, 0.06 * armar - 0.03 * cuspir + 0.05 * tranco, 0.01 * tranco),
    }, a.cauda(t * math.tau * 3, 14 * armar + 6 * cuspir, 14 * armar - 6 * cuspir))


def clipe_010(t, a):
    # Risco Incandescente (investida): balança o peso para trás e se enrola em S rente ao chão, a cabeça apontada
    # para o alvo (0-0,5); em 0,5 dispara serpenteando como um lagarto (0,5-0,82) e freia girando a cauda num risco
    # de fogo, o tridente varrendo rente ao chão (0,82-1).
    enrolar = _curva(t, [(0.0, 0.0), (0.42, 1.0), (0.48, 1.0), (0.54, 0.0)])
    enrolado = a.mescla(a.agachar(0.9, 1.0, 1.0), {
        "Hips": [(a.Z, 10)], "Spine": [(a.Z, 22)], "Chest": [(a.Z, -30)], "Neck": [(a.Z, 10), (a.X, 10)],
        "Head": [(a.Z, -12), (a.X, -12)], "Hips_loc": (0, 0.08, -0.14),
    }, _cauda_lado(a, 16, -2))
    if t < 0.5:
        return a.pesar(enrolado, enrolar)
    f = (t - 0.5) * 6 * math.tau
    corrida = a.mescla(a.investida((t - 0.5) * 6), {
        "Spine": [(a.Z, 14 * math.sin(f))], "Chest": [(a.Z, -16 * math.sin(f))], "Head": [(a.Z, 8 * math.sin(f))],
    }, a.cauda(f, 16, -14))
    corrida["Hips_loc"] = (0, -0.03, 0.03 + 0.02 * math.sin(f))  # o corpo do modelo novo é baixo: sem afundar as patas
    if t < 0.82:
        return a.transicao(enrolado, corrida, 1 - enrolar)
    u = (t - 0.82) / 0.18
    s = math.sin(u * math.pi)
    giro = a.mescla({"Hips": [(a.Z, -34 * s)], "Chest": [(a.Z, 18 * s)], "Neck": [(a.Z, 10 * s)],
        "Hips_loc": _girar_no_meio(a, -34 * s)}, _cauda_lado(a, 18 * s, -3 * s))
    return a.pesar(a.transicao(corrida, giro, a.suave(u / 0.3)), 1 - a.suave((u - 0.6) / 0.4))


def clipe_039(t, a):
    # Açoite de Tridente (área): agacha e torce o corpo para a esquerda, a cauda enrolada do mesmo lado e a cabeça
    # ainda no alvo (0-0,5); em 0,5 solta a mola e dá uma volta inteira no lugar, com um pulinho, a cauda esticada e
    # baixa varrendo um círculo de fogo com o tridente (0,5-0,78); assenta derrapando (0,78-1).
    armar = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.48, 1.0)])
    giro = _curva(t, [(0.48, 0.0), (0.78, 1.0)])
    assentar = _curva(t, [(0.70, 0.0), (0.80, 1.0), (1.0, 0.0)])
    angulo = 38 * armar - 398 * giro if t >= 0.48 else 38 * armar
    girando = math.sin(math.pi * giro) if 0.0 < giro < 1.0 else 0.0
    rot = angulo + 360 if angulo < -180 else angulo  # mesma pose; o quatérnio termina igual ao do descanso
    loc = _girar_no_meio(a, angulo)
    torcer = armar * (1 - giro)
    return a.mescla(a.agachar(0.55 * torcer + 0.25 * girando + 0.5 * assentar), {
        "Hips": [(a.Z, rot)], "Spine": [(a.Z, 8 * torcer - 6 * girando)], "Chest": [(a.Z, 10 * torcer - 8 * girando)],
        "Neck": [(a.Z, -22 * torcer + 10 * girando), (a.X, 6 * torcer)], "Head": [(a.Z, -14 * torcer)],
        "Hips_loc": (loc[0], loc[1], -0.10 * torcer + 0.05 * girando - 0.08 * assentar),
    }, _cauda_lado(a, 15 * torcer + 9 * girando - 5 * assentar, -2 * torcer - 5 * girando))


def clipe_040(t, a):
    # Salto de Labareda (salto): abaixa a frente como um gato, as patas de trás carregadas e a ponta da cauda
    # tremendo (0-0,5); em 0,5 salta esticado, garras da frente abertas e a cauda de chama solta atrás (0,5-0,8);
    # cai cravando as patas da frente e a cauda bate atrás no impacto (0,8), e se levanta.
    if t < 0.5:
        k = a.suave(t / 0.44)
        return a.mescla(a.agachar(0.95 * k, 1.0, 0.8), {
            "Hips": [(a.X, 8 * k)], "Neck": [(a.X, -14 * k)], "Head": [(a.X, 8 * k)],
            "Hips_loc": (0, 0.05 * k, -0.12 * k),
        }, a.cauda(t * math.tau * 5, 7 * k, 14 * k))
    if t < 0.8:
        u = (t - 0.5) / 0.3
        k = a.suave(u / 0.25)
        inclinar = -12 + 28 * a.suave(u)  # frente erguida -> nariz para baixo
        voo = {
            "Hips": [(a.X, inclinar)], "Spine": [(a.X, -6)], "Neck": [(a.X, 10)], "Head": [(a.X, -8)],
            "UpperArm.L": [(a.X, -64), (a.Y, -12)], "UpperArm.R": [(a.X, -64), (a.Y, 12)],
            "Forearm.L": [(a.X, -14)], "Forearm.R": [(a.X, -14)], "Hand.L": [(a.X, -30)], "Hand.R": [(a.X, -30)],
            "Thigh.L": [(a.X, 52)], "Thigh.R": [(a.X, 52)], "Shin.L": [(a.X, -18)], "Shin.R": [(a.X, -18)],
            "Foot.L": [(a.X, 32)], "Foot.R": [(a.X, 32)], "Hips_loc": (0, 0, 0.26 * math.sin(u * math.pi)),
        }
        agachado = a.mescla(a.agachar(0.95, 1.0, 0.8), {"Hips": [(a.X, 8)], "Neck": [(a.X, -14)],
            "Head": [(a.X, 8)], "Hips_loc": (0, 0.05, -0.12)})
        return a.mescla(a.transicao(agachado, voo, k), _cauda_lado(a, 3 * math.sin(u * math.pi * 2), 6 - 10 * u))
    u = (t - 0.8) / 0.2
    k = 1 - a.suave(u)
    bate = _pico(u, 0.2, 0.2)
    return a.mescla(a.agachar(0.9 * k, 1.0, 0.7), {
        "Hips": [(a.X, 10 * k)], "Chest": [(a.X, 6 * bate)], "Neck": [(a.X, -8 * k)],
        "Hips_loc": (0, 0, -0.12 * k),
    }, _cauda_lado(a, 0, -6 * bate * k + 2 * k))


def atacar(t, a):
    # Golpe básico: joga o peso para trás, ergue a frente e arma a pata direita aberta para o lado, a cabeça encolhida
    # (0-0,5); em 0,5 avança o peito e rasga em diagonal com as garras enquanto a cabeça dá o bote, a cauda chicoteando
    # para o outro lado; recolhe.
    armar = _curva(t, [(0.0, 0.0), (0.32, 1.0), (0.40, 1.0), (0.50, 0.0)])
    golpe = _curva(t, [(0.38, 0.0), (0.50, 1.0), (0.64, 1.0), (1.0, 0.0)])
    return a.mescla({
        "Hips": [(a.X, -13 * armar + 3 * golpe)], "Thigh.L": [(a.X, 13 * armar - 3 * golpe)],
        "Thigh.R": [(a.X, 13 * armar - 3 * golpe)],
        "Spine": [(a.Z, 6 * armar - 8 * golpe)], "Chest": [(a.Z, 14 * armar - 18 * golpe), (a.X, -4 * armar + 8 * golpe)],
        "Neck": [(a.X, -14 * armar + 16 * golpe)], "Head": [(a.X, 8 * armar - 12 * golpe), (a.Z, -8 * armar + 10 * golpe)],
        "UpperArm.R": [(a.X, -82 * armar - 34 * golpe), (a.Y, 22 * armar + 8 * golpe)],
        "Forearm.R": [(a.X, 38 * armar - 6 * golpe)], "Hand.R": [(a.X, -34 * armar + 18 * golpe)],
        "UpperArm.L": [(a.X, 8 * armar - 10 * golpe)],
        "Hips_loc": (0, 0.05 * armar - 0.05 * golpe, -0.02 * golpe),
    }, _cauda_lado(a, -9 * armar + 13 * golpe, 4 * armar))


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): desaba de barriga
    # com as quatro patas abertas para os lados, o queixo no chão de lado e a cauda caída fazendo uma curva. A crista
    # fica para cima e nenhuma pata aponta para o céu.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return a.mescla({
        "Hips": [(a.Y, 10 * k)], "Spine": [(a.Z, 6 * k)], "Chest": [(a.Z, 8 * k), (a.X, 4 * k)],
        "Neck": [(a.X, 14 * k), (a.Z, 16 * k)], "Head": [(a.X, 6 * k), (a.Y, 18 * k)],
        "UpperArm.L": [(a.Y, -62 * k), (a.X, -18 * k)], "UpperArm.R": [(a.Y, 62 * k), (a.X, -18 * k)],
        "Forearm.L": [(a.X, -14 * k)], "Forearm.R": [(a.X, -14 * k)],
        "Thigh.L": [(a.Y, -58 * k), (a.X, 28 * k)], "Thigh.R": [(a.Y, 58 * k), (a.X, 28 * k)],
        "Shin.L": [(a.X, -14 * k)], "Shin.R": [(a.X, -14 * k)],
        "Hips_loc": (0, 0, -0.40 * k),
    }, _cauda_lado(a, 10 * k, -6 * k))


CLIPES = {"clipe_009": (30, clipe_009), "clipe_010": (30, clipe_010), "clipe_039": (36, clipe_039),
    "clipe_040": (30, clipe_040)}
# Substitui clipes do corpo "quadrupede" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
# Pernas do andar e do correr, presas ao chão (passada.py). Mudou aqui: rode passada.py cindravil para a cena.
PASSADA = {
    "andar": Ciclo(0.54, 0.46, {"L": 0.25, "TR": 0.25, "R": 0.75, "TL": 0.75},
        quadros=24, alto=0.730, desce=0.05, balanco=0.015, altura=0.11, dedos=0.18, giro=28, giro_braco=26),
    "correr": Ciclo(0.66, 0.2, {"TL": 0.905, "TR": 0.975, "L": 0.305, "R": 0.385},
        quadros=20, alto=0.250, desce=0.06, balanco=0.04, altura=0.15, dedos=0.18, giro=38, giro_braco=34),
}
