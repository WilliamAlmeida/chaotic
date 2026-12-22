"""Craguil: predador de placas minerais, quadrúpede compacto e musculoso (Rocha, Pedra + Brasa).

Concept (docs/design-teralume.md §2): chifres de pedra para a frente, placas minerais em camadas, rachaduras âmbar e
patas fortes. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com os outros quadrúpedes: atarracado como um cão de briga ou um rinoceronte,
peito mais alto que a bacia, patas retas sob o corpo, placas sobrepostas no dorso como telhas e cauda curta que
termina numa clava de pedra.
"""
import math

from mathutils import Vector

from passada import Ciclo

NOME = "Craguil"

# Paleta (sRGB). O arenito é a cor do Craguil de primitivas (MonstroDados.cor); o âmbar, a cor_detalhe dele.
PEDRA = (0.64, 0.52, 0.36)
PEDRA_ESCURA = (0.36, 0.29, 0.21)
PEDRA_CLARA = (0.82, 0.71, 0.53)
PLACA = (0.27, 0.25, 0.26)
PLACA_CLARA = (0.36, 0.33, 0.33)
CHIFRE = (0.86, 0.78, 0.60)
AMBAR = (1.00, 0.66, 0.22)
AMBAR_CLARO = (1.00, 0.86, 0.50)
PRETO = (0.06, 0.04, 0.03)

# Cão de briga: tronco quase sem ondular, cauda curta e baixa; senta no Cântico.
ANIM = {"ondulacao": 0.7, "erguer_cauda": 0.5, "sentar": 1.0}

NOS = [
    ("bacia", (0, 0.42, 0.90), 0.32, None),
    ("lombo", (0, 0.02, 0.94), 0.31, "bacia"),
    ("peito", (0, -0.38, 0.97), 0.41, "lombo"),
    ("cernelha", (0, -0.64, 1.07), 0.35, "peito"),
    ("pescoco", (0, -0.86, 1.10), 0.28, "cernelha"),
    ("cabeca", (0, -1.06, 1.10), 0.27, "pescoco"),
    ("focinho", (0, -1.30, 1.00), 0.19, "cabeca"),
    ("nariz", (0, -1.45, 0.94), 0.13, "focinho"),
    ("cauda0", (0, 0.72, 0.96), 0.15, "bacia"),
    ("cauda1", (0, 0.92, 0.98), 0.12, "cauda0"),
    ("cauda2", (0, 1.10, 0.97), 0.10, "cauda1"),
    ("cauda3", (0, 1.26, 0.93), 0.09, "cauda2"),
    ("cauda4", (0, 1.38, 0.88), 0.085, "cauda3"),
    ("cauda5", (0, 1.48, 0.82), 0.08, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Patas grossas e retas, embaixo do corpo.
        (f"ombro.{lado}", (s * 0.30, -0.44, 0.74), 0.22, "peito"),
        (f"cotovelo.{lado}", (s * 0.32, -0.36, 0.48), 0.165, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.31, -0.46, 0.20), 0.125, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.31, -0.54, 0.10), 0.145, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.31, -0.68, 0.08), 0.115, f"pata_d.{lado}"),
        (f"quadril.{lado}", (s * 0.28, 0.42, 0.72), 0.25, "bacia"),
        (f"joelho.{lado}", (s * 0.32, 0.20, 0.46), 0.175, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.31, 0.52, 0.28), 0.115, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.31, 0.44, 0.10), 0.135, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.31, 0.30, 0.08), 0.11, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _rachadura(p):
    """Rachaduras âmbar: linhas finas e tortas onde uma onda dupla passa perto de zero."""
    return abs(math.sin(p.y * 9.0 + 2.6 * math.sin(p.x * 7.0 + p.z * 5.0))) < 0.075


def pintar(osso, p, n, P):
    """Arenito, barriga clara, patas escuras embaixo e rachaduras âmbar nas laterais."""
    base = osso.split(".")[0]
    cor = PEDRA
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.z < -0.25:
            cor = mistura(PEDRA, PEDRA_CLARA, (-n.z - 0.25) / 0.45)
        elif n.z > 0.5:
            cor = mistura(PEDRA, PEDRA_ESCURA, (n.z - 0.5) / 0.3)  # dorso escuro sob as placas
        if -0.2 < n.z < 0.55 and _rachadura(p):
            return AMBAR, 1.0
    elif osso == "Head":
        if n.z < -0.3:
            cor = mistura(PEDRA, PEDRA_CLARA, (-n.z - 0.3) / 0.4)  # queixo claro
        if p.y < P["nariz"].y - 0.05:
            cor = PRETO  # ponta do focinho
    elif osso.startswith("Tail"):
        cor = mistura(PEDRA, PEDRA_ESCURA, (int(osso[4]) - 1) / 4.0)
    elif base in ("Forearm", "Hand", "Shin", "Foot", "Toe", "UpperArm", "Thigh"):
        cor = mistura(PEDRA, PEDRA_ESCURA, (0.40 - p.z) / 0.25)
        if base in ("UpperArm", "Thigh") and _rachadura(p):
            return AMBAR, 1.0
    return cor


def _osso_do_dorso(y):
    return "Chest" if y < -0.2 else ("Spine" if y < 0.24 else "Hips")


def pecas(cone, esfera, P, caixa=None):
    # Placas do dorso, sobrepostas como telhas (cada uma inclinada para trás), da nuca até a bacia.
    for i, (y, z, raio) in enumerate(((-0.80, 1.34, 0.20), (-0.60, 1.40, 0.25), (-0.38, 1.38, 0.27),
            (-0.14, 1.27, 0.26), (0.10, 1.24, 0.25), (0.32, 1.22, 0.24), (0.52, 1.17, 0.20))):
        osso = "Neck" if y < -0.7 else _osso_do_dorso(y)
        esfera(f"PlacaDorso{i}", osso, (0, y, z), raio, PLACA if i % 2 else PLACA_CLARA, (1.25, 1.0, 0.26), (-22, 0, 0))
        # Brilho âmbar saindo por baixo de cada placa (o calor entre as placas).
        esfera(f"BrilhoDorso{i}", osso, (0, y + 0.03, z - 0.05), raio * 1.04, AMBAR, (1.18, 1.0, 0.18), (-22, 0, 0),
            brilho=1.0)
    # Crista de placas em pé ao longo da espinha, alternadas, com a ponta acesa: de frente e de lado é a silhueta do
    # "predador de placas" (antes, só as telhas deitadas, e de frente ele era um bloco liso).
    for i, (y, z, altura, raio) in enumerate(((-0.62, 1.44, 0.30, 0.17), (-0.36, 1.44, 0.40, 0.21),
            (-0.10, 1.34, 0.38, 0.20), (0.16, 1.30, 0.32, 0.18), (0.40, 1.26, 0.24, 0.15))):
        osso = _osso_do_dorso(y)
        dx = 0.05 * (1 if i % 2 else -1)
        cone(f"CristaPlaca{i}", osso, (dx, y, z - 0.04), (dx * 2.2, y + 0.10, z + altura), raio, PLACA_CLARA, AMBAR,
            0.22, brilho=0.5, lamina=(1, 0, 0))
    # Testa: arco de placa grossa sobre os olhos (cara fechada de predador).
    esfera("Testa", "Head", (0, -1.16, 1.27), 0.17, PLACA, (1.55, 0.9, 0.42), (-25, 0, 0))
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Espinhos de bochecha para os lados: alargam a silhueta da cabeça de frente.
        cone(f"Bochecha.{lado}", "Head", (s * 0.18, -1.08, 1.04), (s * 0.44, -1.00, 1.08), 0.07, PLACA, CHIFRE, 0.6)
        # Placas laterais nos ombros e nas ancas: alongadas, deitadas para fora e para trás, com brilho por baixo.
        for nome, osso, centro, raio in (("PlacaOmbro", "Chest", (s * 0.36, -0.46, 1.10), 0.21),
                ("PlacaAnca", "Hips", (s * 0.31, 0.38, 1.04), 0.18)):
            esfera(f"{nome}.{lado}", osso, centro, raio, PLACA, (0.22, 1.45, 0.62), (-18, -48 * s, 0))
            esfera(f"Brilho{nome}.{lado}", osso, (centro[0] - s * 0.02, centro[1] + 0.03, centro[2] - 0.03), raio * 1.03,
                AMBAR, (0.16, 1.38, 0.58), (-18, -48 * s, 0), brilho=1.0)
        # Chifres de pedra apontados para a frente, saindo da testa.
        cone(f"Chifre.{lado}", "Head", (s * 0.13, -1.10, 1.28), (s * 0.26, -1.62, 1.44), 0.09, CHIFRE, AMBAR_CLARO)
        # Olhos âmbar, fundos sob a testa.
        esfera(f"Olho.{lado}", "Head", (s * 0.15, -1.22, 1.16), 0.052, AMBAR, brilho=1.0)
        esfera(f"Pupila.{lado}", "Head", (s * 0.165, -1.262, 1.162), 0.026, PRETO, (0.7, 0.6, 1.0))
        # Garras curtas e grossas de pedra: três por pata.
        for i, dx in enumerate((-0.06, 0.0, 0.06)):
            d = P[f"dedos_d.{lado}"] + Vector((dx, -0.07, -0.02))
            cone(f"GarraD{i}.{lado}", f"Hand.{lado}", d, d + Vector((dx * 0.3, -0.08, -0.03)), 0.03, CHIFRE, AMBAR_CLARO,
                segmentos=6)
            t = P[f"dedos_t.{lado}"] + Vector((dx, -0.07, -0.02))
            cone(f"GarraT{i}.{lado}", f"Toe.{lado}", t, t + Vector((dx * 0.3, -0.07, -0.03)), 0.028, CHIFRE, AMBAR_CLARO,
                segmentos=6)
    # Chifre pequeno no focinho.
    cone("ChifreFocinho", "Head", (0, -1.36, 1.10), (0, -1.50, 1.24), 0.06, CHIFRE, AMBAR_CLARO)
    # Clava de pedra na ponta da cauda, com dois espinhos âmbar.
    ponta = P["cauda5"]
    esfera("Clava", "Tail5", ponta + Vector((0, 0.06, 0)), 0.16, PLACA, (1.0, 1.3, 0.85))
    for i, (dx, dz) in enumerate(((0.12, 0.08), (-0.12, 0.08))):
        cone(f"EspinhoClava{i}", "Tail5", ponta + Vector((dx * 0.5, 0.08, dz * 0.5)), ponta + Vector((dx * 1.6, 0.14, dz * 1.8)),
            0.04, CHIFRE, AMBAR, brilho=0.6)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
# Regra dos clipes: a primeira metade (0 a 0,5) é o preparo; em t = 0,5 o golpe sai; t = 1 volta à pose de t = 0.
# A cauda sai por baixo da beira da carapaça: ela sobe pouco na base (Tail1) e dobra mais na ponta, senão entra nas
# placas do dorso.
def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _cauda(a, erguer=0.0, lado=0.0):
    """Ergue (erguer > 0) ou baixa a clava em graus somados, mais na ponta que na base; `lado` varre para o lado."""
    pesos = (0.08, 0.14, 0.20, 0.26, 0.32)
    return {f"Tail{i + 1}": [(a.X, erguer * w), (a.Z, lado * w)] for i, w in enumerate(pesos)}


def _tremor(t, inicio, fim, graus=3.0, freq=90.0):
    """Tremor que some entre `inicio` e `fim` (o baque passando pelas placas)."""
    if not inicio < t < fim:
        return 0.0
    return graus * math.sin(t * freq) * (1 - (t - inicio) / (fim - inicio))


def clipe_013(t, a):
    # Abalo de Placas (área): empina nas patas de trás com as da frente dobradas no alto e a clava erguida
    # (0-0,42), desaba a frente e bate a clava no chão juntos (0,5), as placas tremem e ele se recompõe.
    alto = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.43, 1.0), (0.5, 0.0)])
    baque = _curva(t, [(0.43, 0.0), (0.5, 1.0), (0.72, 1.0), (1.0, 0.0)])
    treme = _tremor(t, 0.5, 0.74, 4.0)
    return a.mescla(a.agachar(0.35 * alto, 0.0, 1.0), a.agachar(0.75 * baque, 1.0, 0.4), {
        "Hips": [(a.X, -30 * alto + 6 * baque)], "Thigh.L": [(a.X, 26 * alto)], "Thigh.R": [(a.X, 26 * alto)],
        "UpperArm.L": [(a.X, -55 * alto), (a.Y, -12 * baque)], "UpperArm.R": [(a.X, -55 * alto), (a.Y, 12 * baque)],
        "Forearm.L": [(a.X, 70 * alto)], "Forearm.R": [(a.X, 70 * alto)],
        "Chest": [(a.X, 8 * baque + treme), (a.Z, treme)], "Neck": [(a.X, -12 * alto + 18 * baque)],
        "Head": [(a.X, -16 * alto - 4 * baque)], "Hips_loc": (0, 0, -0.10 * baque),
    }, _cauda(a, 45 * alto - 30 * baque))


def clipe_014(t, a):
    # Lasca Veloz (projétil): torce o pescoço e o peito para a esquerda, cabeça baixa e chifres raspando o chão, com
    # o peso nas patas de trás (0-0,46); em 0,5 varre a cabeça de lado para a frente num tranco, soltando a lasca dos
    # chifres, a pata dianteira direita pisa firme e a clava compensa para o outro lado; e volta.
    armar = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.46, 1.0), (0.53, 0.0)])
    lancar = _curva(t, [(0.45, 0.0), (0.53, 1.0), (0.68, 1.0), (1.0, 0.0)])
    return a.mescla(a.agachar(0.4 * armar + 0.2 * lancar, 1.0, 0.5), {
        "Chest": [(a.Z, 16 * armar - 14 * lancar), (a.X, 6 * armar)],
        "Neck": [(a.Z, 22 * armar - 20 * lancar), (a.X, 18 * armar - 6 * lancar)],
        "Head": [(a.Z, 16 * armar - 22 * lancar), (a.X, 12 * armar - 10 * lancar)],
        "UpperArm.R": [(a.X, 12 * armar - 22 * lancar)], "Forearm.R": [(a.X, 26 * armar)],
        "Hips_loc": (0, 0.05 * armar - 0.07 * lancar, -0.04 * armar),
    }, _cauda(a, 10 * armar, -22 * armar + 18 * lancar))


def clipe_043(t, a):
    # Arremetida de Chifres (investida): raspa a pata direita no chão duas vezes com a cabeça baixa e os chifres
    # apontados (0-0,5); em 0,5 arranca num galope baixo, chifres à frente e clava esticada para trás
    # (0,5-0,86), e freia (0,86-1).
    baixar = _curva(t, [(0.0, 0.0), (0.16, 1.0), (0.86, 1.0), (1.0, 0.0)])
    raspar = math.sin(min(t / 0.46, 1.0) * math.tau * 2) if t < 0.46 else 0.0
    pose = {
        "Hips": [(a.X, 4 * baixar)], "Neck": [(a.X, 24 * baixar)], "Head": [(a.X, 10 * baixar)],
        "UpperArm.R": [(a.X, 18 * max(raspar, 0.0) - 10 * max(-raspar, 0.0))],
        "Forearm.R": [(a.X, 40 * max(raspar, 0.0))],
        "Hips_loc": (0, 0, -0.06 * baixar),
    }
    if 0.5 <= t < 0.86:
        u = (t - 0.5) / 0.36
        f = u * math.tau * 3
        galope = math.sin(min(u * 6, 1.0) * math.pi / 2) * (1 - a.suave((u - 0.8) / 0.2))
        pose = a.mescla(pose, a.pesar(a.mescla(
            a.pata_dianteira("L", f, 1.3), a.pata_dianteira("R", f + 0.5, 1.3),
            a.pata_traseira("L", f + math.pi, 1.3), a.pata_traseira("R", f + math.pi + 0.5, 1.3),
            {"Spine": [(a.X, 5 * math.sin(f))], "Chest": [(a.X, -4 * math.sin(f))]}), galope))
        pose["Hips_loc"] = (0, 0, -0.06 + 0.04 * abs(math.sin(f)) * galope)
    return a.mescla(pose, _cauda(a, 8 * baixar, 6 * math.sin(t * math.tau * 4) * baixar))


def clipe_044(t, a):
    # Clava Sísmica (salto): agacha fundo e enrola a clava para o alto (0-0,5), sobe girando uma volta inteira no ar
    # com a clava esticada como um mangual (0,5-0,8) e cai batendo a clava no chão, o tranco passando pelas placas
    # (0,8), e se levanta.
    if t < 0.5:
        k = a.suave(t / 0.44)
        return a.mescla(a.agachar(0.9 * k), {
            "Hips": [(a.X, 6 * k)], "Chest": [(a.Z, -10 * k)], "Neck": [(a.X, 10 * k)], "Head": [(a.X, -10 * k)],
            "Hips_loc": (0, 0, -0.16 * k),
        }, _cauda(a, 55 * k, 30 * k))
    if t < 0.8:
        u = (t - 0.5) / 0.3
        esticar = a.suave(u / 0.3)
        # Patas encolhidas no ar; perto do chão (u > 0,7) já dobram para amortecer a queda.
        encolher = esticar * (1 - a.suave((u - 0.7) / 0.3))
        dobrar = 0.9 * (1 - esticar) + 0.8 * a.suave((u - 0.7) / 0.3)
        return a.mescla(a.agachar(dobrar), a.pesar({
            "UpperArm.L": [(a.X, -30)], "UpperArm.R": [(a.X, -30)], "Forearm.L": [(a.X, 40)], "Forearm.R": [(a.X, 40)],
            "Thigh.L": [(a.X, 30)], "Thigh.R": [(a.X, 30)], "Shin.L": [(a.X, -10)], "Shin.R": [(a.X, -10)],
        }, encolher), {
            "Hips": [(a.Z, 360 * a.suave(u / 0.85))], "Neck": [(a.X, -6)], "Head": [(a.X, -8)],
            "Hips_loc": (0, 0, -0.16 * (1 - esticar) - 0.14 * a.suave((u - 0.7) / 0.3)),
        }, _cauda(a, 55 * (1 - esticar) + 25 * esticar - 53 * a.suave((u - 0.75) / 0.25), 30 * (1 - esticar)))
    u = (t - 0.8) / 0.2
    impacto = 1 - a.suave(u)
    treme = _tremor(t, 0.8, 0.95, 5.0)
    return a.mescla(a.agachar(0.8 * impacto), {
        "Chest": [(a.X, 6 * impacto + treme)], "Neck": [(a.X, 14 * impacto)], "Head": [(a.X, -8 * impacto)],
        "Hips_loc": (0, 0, -0.14 * impacto),
    }, _cauda(a, -28 * impacto))


def atacar(t, a):
    # Golpe básico: chifrada. Recua o peso e baixa a cabeça com os chifres apontados (0-0,45), avança o corpo e
    # engancha os chifres de baixo para cima (0,5-0,6) e volta devagar.
    armar = _curva(t, [(0.0, 0.0), (0.4, 1.0), (0.46, 1.0), (0.54, 0.0)])
    golpe = _curva(t, [(0.44, 0.0), (0.54, 1.0), (0.66, 1.0), (1.0, 0.0)])
    return a.mescla(a.agachar(0.4 * armar, 1.0, 0.6), {
        "Hips": [(a.X, 4 * armar - 3 * golpe)], "Chest": [(a.X, 6 * armar - 4 * golpe)],
        "Neck": [(a.X, 22 * armar - 8 * golpe)], "Head": [(a.X, 14 * armar - 20 * golpe)],
        "UpperArm.L": [(a.X, -16 * golpe)], "UpperArm.R": [(a.X, -10 * golpe)],
        "Thigh.L": [(a.X, 14 * golpe)], "Thigh.R": [(a.X, 10 * golpe)],
        "Hips_loc": (0, 0.06 * armar - 0.09 * golpe, -0.04 * armar),
    }, _cauda(a, 10 * armar - 6 * golpe))


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): as patas cedem e se
    # abrem para os lados, ele desaba de barriga com a carapaça por cima, o queixo e a clava batem no chão; nada
    # aponta para cima (a carapaça é larga demais para ele tombar de lado).
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return a.mescla(a.agachar(0.9 * k), {
        "UpperArm.L": [(a.Y, -55 * k)], "UpperArm.R": [(a.Y, 55 * k)],
        "Forearm.L": [(a.Y, 25 * k)], "Forearm.R": [(a.Y, -25 * k)],
        "Thigh.L": [(a.Y, -50 * k)], "Thigh.R": [(a.Y, 50 * k)],
        "Shin.L": [(a.Y, 22 * k)], "Shin.R": [(a.Y, -22 * k)],
        "Hips": [(a.X, 3 * k), (a.Y, 5 * k)], "Neck": [(a.X, 26 * k), (a.Z, -12 * k)],
        "Head": [(a.X, -4 * k), (a.Y, 10 * k)], "Hips_loc": (0, 0, -0.40 * k),
    }, _cauda(a, -16 * k, 14 * k))


CLIPES = {"clipe_013": (30, clipe_013), "clipe_014": (24, clipe_014), "clipe_043": (30, clipe_043),
    "clipe_044": (36, clipe_044)}
# Substitui clipes do corpo "quadrupede" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
# Pernas do andar e do correr, presas ao chão (passada.py). Mudou aqui: rode passada.py craguil para a cena.
PASSADA = {
    "andar": Ciclo(0.58, 0.48, {"L": 0.25, "TR": 0.25, "R": 0.75, "TL": 0.75},
        quadros=24, alto=0.740, desce=0.06, balanco=0.015, altura=0.1, dedos=0.16, giro=26, giro_braco=26),
    "correr": Ciclo(0.7, 0.21, {"TL": 0.905, "TR": 0.975, "L": 0.305, "R": 0.385},
        quadros=20, alto=0.250, desce=0.08, balanco=0.045, altura=0.15, dedos=0.16, giro=36, giro_braco=34),
}
