"""Craguil: predador de placas minerais, quadrúpede compacto e musculoso (Rocha, Pedra + Brasa).

Concept (docs/design-teralume.md §2): chifres de pedra para a frente, placas minerais em camadas, rachaduras âmbar e
patas fortes. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com os outros quadrúpedes: atarracado como um cão de briga ou um rinoceronte,
peito mais alto que a bacia, patas retas sob o corpo, placas sobrepostas no dorso como telhas e cauda curta que
termina numa clava de pedra.
"""
import math

from mathutils import Vector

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
def clipe_013(t, a):
    # Abalo de Placas (área): empina nas patas de trás com as da frente no alto (0-0,42), desaba as duas no chão
    # (0,42-0,5), fica cravado com a cabeça baixa e se recompõe.
    alto = a.mescla({
        "Hips": [(a.X, -34)], "Thigh.L": [(a.X, 30)], "Thigh.R": [(a.X, 30)], "Shin.L": [(a.X, 14)],
        "Shin.R": [(a.X, 14)], "UpperArm.L": [(a.X, -60)], "UpperArm.R": [(a.X, -60)],
        "Forearm.L": [(a.X, 50)], "Forearm.R": [(a.X, 50)], "Neck": [(a.X, 20)], "Head": [(a.X, 10)],
    }, a.cauda(0, 0, -16))
    baque = a.mescla(a.agachar(0.8, 1.0, 0.3), {
        "Hips": [(a.X, 10)], "Neck": [(a.X, 24)], "Head": [(a.X, -6)],
        "UpperArm.L": [(a.Y, -10)], "UpperArm.R": [(a.Y, 10)], "Hips_loc": (0, 0, -0.14),
    }, a.cauda(0, 0, 10))
    if t < 0.42:
        return a.pesar(alto, a.suave(t / 0.34))
    if t < 0.5:
        k = (t - 0.42) / 0.08
        return a.transicao(alto, baque, k * k)
    tremor = 3 * math.sin(t * math.tau * 12) * (1 - a.suave((t - 0.5) / 0.2))
    return a.mescla(a.pesar(baque, 1 - a.suave((t - 0.66) / 0.34)), {"Chest": [(a.Z, tremor)]})


def clipe_014(t, a):
    # Lasca Veloz (projétil): gira o tronco para a esquerda e leva a pata direita para trás (0-0,5), varre a pata
    # para a frente e para o lado arremessando a lasca (0,5-0,7) e volta.
    if t < 0.5:
        k = a.suave(t / 0.45)
        return a.mescla({
            "Hips": [(a.X, -10 * k)], "Thigh.L": [(a.X, 10 * k)], "Thigh.R": [(a.X, 10 * k)],
            "Chest": [(a.Z, 22 * k)], "Spine": [(a.Z, 8 * k)], "Head": [(a.Z, -16 * k)],
            "UpperArm.R": [(a.X, 40 * k), (a.Y, 14 * k)], "Forearm.R": [(a.X, 30 * k)],
        }, a.cauda(0, 0, 14 * k))
    u = a.suave((t - 0.5) / 0.2)
    volta = 1 - a.suave((t - 0.7) / 0.3)
    return a.pesar(a.mescla({
        "Hips": [(a.X, -10)], "Thigh.L": [(a.X, 10)], "Thigh.R": [(a.X, 10)],
        "Chest": [(a.Z, 22 - 46 * u)], "Spine": [(a.Z, 8 - 16 * u)], "Head": [(a.Z, -16 + 26 * u)],
        "UpperArm.R": [(a.X, 40 - 110 * u), (a.Y, 14 - 30 * u)], "Forearm.R": [(a.X, 30 * (1 - u))],
        "Hand.R": [(a.X, -20 * u)],
    }, a.cauda(0, 0, 14)), volta)


CLIPES = {"clipe_013": (30, clipe_013), "clipe_014": (24, clipe_014)}
