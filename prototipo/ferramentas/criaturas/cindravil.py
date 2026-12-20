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
def clipe_009(t, a):
    # Rajada de Fagulhas (projétil): puxa o ar com o pescoço para trás e o peito cheio (0-0,5), cospe três vezes
    # seguidas com o corpo recuando a cada uma (0,5-0,8) e volta.
    if t < 0.5:
        k = a.suave(t / 0.45)
        return a.mescla(a.agachar(0.35 * k, 0.3, 1.0), {
            "Hips": [(a.X, -10 * k)], "Neck": [(a.X, -24 * k)], "Head": [(a.X, 18 * k)],
            "Hips_loc": (0, 0.05 * k, 0),
        }, a.cauda(t * math.tau * 3, 10 * k, 24 * k))
    u = min(1.0, (t - 0.5) / 0.3)
    pulso = abs(math.sin(u * math.pi * 3)) * (1.0 if t < 0.8 else 0.0)
    fim = 1 - a.suave((t - 0.8) / 0.2)
    return a.pesar(a.mescla({
        "Hips": [(a.X, 4)], "Neck": [(a.X, 10 + 8 * pulso)], "Head": [(a.X, -18 - 10 * pulso)],
        "Chest": [(a.X, 4 * pulso)], "Hips_loc": (0, 0.04 * pulso, 0),
    }, a.cauda(t * math.tau * 4, 14, 10)), fim if t >= 0.8 else 1.0)


def clipe_010(t, a):
    # Risco Incandescente (investida): enrola o corpo em S, rente ao chão (0-0,5), dispara serpenteando como um
    # lagarto (0,5-0,82) e termina girando a cauda num risco de fogo (0,82-1).
    enrolado = a.mescla(a.agachar(0.9, 1.0, 0.9), {
        "Spine": [(a.Z, 18)], "Chest": [(a.Z, -22)], "Neck": [(a.Z, 14), (a.X, -10)], "Head": [(a.Z, -10)],
        "Hips_loc": (0, 0, -0.18),
    }, a.cauda(1.5, 18, 6))
    if t < 0.5:
        return a.pesar(enrolado, a.suave(t / 0.42))
    f = (t - 0.5) * 6 * math.tau
    corrida = a.mescla(a.investida((t - 0.5) * 6), {
        "Spine": [(a.Z, 14 * math.sin(f))], "Chest": [(a.Z, -16 * math.sin(f))], "Head": [(a.Z, 8 * math.sin(f))],
    }, a.cauda(f, 16, -14))
    if t < 0.82:
        return a.transicao(enrolado, corrida, a.suave((t - 0.5) / 0.08))
    u = (t - 0.82) / 0.18
    giro = a.mescla({"Hips": [(a.Z, -40 * math.sin(u * math.pi))], "Chest": [(a.Z, 20 * math.sin(u * math.pi))],
        "Hips_loc": (0, 0, -0.10)}, a.cauda(0, 0, 0),
        {f"Tail{i}": [(a.Z, 16 * math.sin(u * math.pi))] for i in range(1, 9)})
    return a.pesar(a.transicao(corrida, giro, a.suave(u / 0.3)), 1 - a.suave((u - 0.6) / 0.4))


CLIPES = {"clipe_009": (30, clipe_009), "clipe_010": (30, clipe_010)}
