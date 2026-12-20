"""Nacarim: oráculo marinho, místico flutuante como uma água-viva (Marés, Maré + Tempestade).

Concept (docs/design-teralume.md §2): corpo esguio flutuando, armadura de nácar, nós de pérola, apêndices em forma de
barbatana que ondulam, brilho ciano-claro. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta de água-viva (versão 2, frente H2b, 2026-12-19): sino de nácar sobre a cabeça com a borda recortada e pintas
acesas, rosto claro de olhos grandes, concha em leque no peito com a pérola guia no meio, ombreiras de concha,
barbatanas de membrana nos antebraços e nas têmporas, saia de pétalas de nácar na cintura e, por baixo, oito véus
finos que acompanham os ossos do manto (ondulam com ele) e terminam numa pérola acesa.
"""
import math

from mathutils import Vector

NOME = "Nacarim"
CORPO = "mistico"

# Paleta (sRGB). O azul-mar é a cor do Nacarim de primitivas; o branco-gelo, a cor_detalhe dele.
MAR = (0.30, 0.66, 0.78)
MAR_ESCURO = (0.15, 0.38, 0.52)
MAR_FUNDO = (0.10, 0.22, 0.36)
NACAR = (0.90, 0.88, 0.95)
NACAR_ROSA = (0.95, 0.72, 0.84)
NACAR_AZUL = (0.70, 0.86, 0.98)
LILAS = (0.74, 0.66, 0.90)
CIANO = (0.55, 0.96, 1.00)
BRANCO = (1.00, 1.00, 1.00)
PRETO = (0.02, 0.05, 0.10)

NOS = [
    ("bacia", (0, 0.02, 1.02), 0.15, None),
    ("lombo", (0, 0.00, 1.20), 0.12, "bacia"),
    ("peito", (0, -0.02, 1.40), 0.19, "lombo"),
    ("cernelha", (0, 0.00, 1.58), 0.14, "peito"),
    ("pescoco", (0, -0.02, 1.70), 0.075, "cernelha"),
    ("cabeca", (0, -0.03, 1.85), 0.17, "pescoco"),
    ("focinho", (0, -0.12, 1.82), 0.125, "cabeca"),
    ("nariz", (0, -0.17, 1.80), 0.07, "focinho"),
    # Corpo de baixo: um sino curto que afina; os véus (peças) caem por fora dele.
    ("cauda0", (0, 0.02, 0.90), 0.16, "bacia"),
    ("cauda1", (0, 0.03, 0.78), 0.15, "cauda0"),
    ("cauda2", (0, 0.04, 0.66), 0.12, "cauda1"),
    ("cauda3", (0, 0.05, 0.55), 0.09, "cauda2"),
    ("cauda4", (0, 0.06, 0.46), 0.06, "cauda3"),
    ("cauda5", (0, 0.07, 0.39), 0.035, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.20, 0.00, 1.52), 0.07, "peito"),
        (f"cotovelo.{lado}", (s * 0.34, 0.02, 1.30), 0.055, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.40, -0.06, 1.10), 0.045, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.41, -0.08, 1.04), 0.055, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.42, -0.12, 0.98), 0.035, f"pata_d.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _nacar(p):
    """Brilho de madrepérola: o tom gira entre branco, rosa e azul conforme a posição."""
    k = 0.5 + 0.5 * math.sin(p.x * 9.0 + p.z * 7.0)
    return mistura(NACAR_ROSA, NACAR_AZUL, k)


def _osso_manto(z):
    """Osso do manto na altura z (o véu acompanha o trecho do corpo em que está)."""
    for i, limite in enumerate((0.90, 0.78, 0.66, 0.55, 0.46)):
        if z > limite:
            return "Hips" if i == 0 else f"Tail{i}"
    return "Tail5"


def pintar(osso, p, n, P):
    """Rosto claro de nácar, nuca azul-funda; tronco de nácar com emendas lilás (armadura em gomos); braços azul-mar
    com o lado de dentro claro; corpo de baixo azul que clareia até o ciano aceso na ponta."""
    base = osso.split(".")[0]
    if osso == "Neck":
        return MAR_ESCURO
    if osso == "Head":
        if n.y < -0.25 and p.z < 1.95 and p.z > 1.74:
            return mistura(NACAR_AZUL, NACAR, (-n.y - 0.25) / 0.5)  # rosto
        return MAR_ESCURO if p.z > 1.70 else MAR_FUNDO
    if base in ("UpperArm", "Forearm", "Hand"):
        if base == "Hand":
            return NACAR_AZUL
        return mistura(MAR, NACAR_AZUL, 0.55) if n.x * (1 if p.x > 0 else -1) < -0.3 else MAR
    if osso.startswith("Tail"):
        i = int(osso[4])
        cor = mistura(MAR_ESCURO, CIANO, i / 5.0)
        if (p.z * 14.0) % 1.0 < 0.18:
            cor = mistura(cor, BRANCO, 0.35)  # anéis claros, como o corpo de uma água-viva
        return cor, max(0.0, min(0.6, (i - 2) / 4.0))
    # Tronco: nácar com emendas lilás horizontais (gomos da armadura) e barriga mais rosada.
    if abs(((p.z - 1.0) * 9.0) % 1.0 - 0.5) > 0.44:
        return LILAS
    cor = _nacar(p)
    if n.y > 0.4:
        cor = mistura(cor, NACAR_AZUL, 0.4)  # costas mais frias
    return cor


def _leque(raiz_a, raiz_b, borda, osso):
    """Barbatana em leque: a raiz é a reta raiz_a-raiz_b (presa ao corpo) e a borda é o arco de fora (lista de pontos).
    Devolve as duas bordas no formato da `folha`."""
    n = len(borda)
    raiz = [raiz_a.lerp(raiz_b, i / (n - 1)) for i in range(n)]
    return [(p, osso) for p in raiz], [(p, osso) for p in borda]


def pecas(cone, esfera, P, caixa, folha):
    def ponto(nome, osso, centro, normal, raio, cor, brilho=0.0, altura=0.012):
        """Pinta em relevo baixo (disco curto) virada para `normal`: mais barata que uma esfera."""
        centro, normal = Vector(centro), Vector(normal).normalized()
        cone(nome, osso, centro - normal * 0.008, centro + normal * altura, raio, cor, cor, segmentos=8, afinar=0.6,
            brilho=brilho, ancorado=False)

    # --- Cabeça -------------------------------------------------------------------------------------------------
    # Sino de nácar sobre a cabeça, com o fundo escuro (dá sombra à aba) e uma franja que cai da borda, acesa na ponta.
    topo = Vector((0, 0.05, 2.02))
    esfera("Sino", "Head", topo, 0.29, NACAR, (1.0, 1.0, 0.62))
    esfera("SinoFundo", "Head", topo + Vector((0, 0, -0.04)), 0.275, MAR_FUNDO, (1.0, 1.0, 0.42))
    esfera("PerolaCoroa", "Head", topo + Vector((0, 0, 0.175)), 0.045, NACAR_ROSA, brilho=0.3)
    # Borda do sino acesa (a "aba" da água-viva) e uma calota rosada no alto: o sino tem dois tons.
    esfera("BordaSino", "Head", topo + Vector((0, 0, -0.05)), 0.30, CIANO, (1.0, 1.0, 0.16), brilho=0.45)
    esfera("Calota", "Head", topo + Vector((0, 0, 0.09)), 0.19, NACAR_ROSA, (1.0, 1.0, 0.55))
    # Pintas acesas no sino (bioluminescência), em relevo baixo.
    for i, (a, alt) in enumerate(((0.3, 0.45), (1.5, 0.5), (2.6, 0.42), (3.7, 0.5), (4.9, 0.45), (5.9, 0.5),
            (1.0, 0.82), (3.2, 0.82), (5.3, 0.82))):
        r = math.sqrt(1 - alt * alt)
        normal = Vector((math.cos(a) * r, math.sin(a) * r, alt / 0.62)).normalized()
        centro = topo + Vector((math.cos(a) * r * 0.29, math.sin(a) * r * 0.29, alt * 0.29 * 0.62))
        ponto(f"Pinta{i}", "Head", centro, normal, 0.03 if i < 6 else 0.024, CIANO, 0.85)
    # Gota acesa na testa, sob a aba.
    cone("Gota", "Head", (0, -0.20, 1.96), (0, -0.215, 1.905), 0.022, CIANO, BRANCO, segmentos=6, brilho=0.9,
        ancorado=False)
    # Rosto: olhos grandes e calmos (íris ciano acesa, pupila e reflexo) e boca pequena.
    for lado, s in (("L", 1.0), ("R", -1.0)):
        olho = Vector((s * 0.07, -0.198, 1.855))
        esfera(f"Olho.{lado}", "Head", olho, 0.042, MAR_FUNDO, (1.0, 0.5, 1.2))
        esfera(f"Iris.{lado}", "Head", olho + Vector((0, -0.012, -0.003)), 0.032, (0.25, 0.80, 0.95), (1.0, 0.5, 1.15), brilho=0.35)
        esfera(f"Pupila.{lado}", "Head", olho + Vector((0, -0.022, -0.006)), 0.018, PRETO, (0.9, 0.5, 1.2))
        ponto(f"Reflexo.{lado}", "Head", olho + Vector((s * 0.012, -0.030, 0.016)), (0, -1, 0), 0.008, BRANCO, 1.0, 0.006)
        ponto(f"Bochecha.{lado}", "Head", (s * 0.11, -0.185, 1.795), (s * 0.5, -1, 0), 0.02, NACAR_ROSA, 0.3, 0.006)
        # Barbatanas das têmporas em leque, varridas para trás (como as de um peixe-leão).
        raiz, borda = _leque(Vector((s * 0.13, -0.10, 1.91)), Vector((s * 0.14, -0.06, 1.78)),
            [Vector((s * 0.17, 0.04, 1.95)), Vector((s * 0.22, 0.16, 1.93)), Vector((s * 0.23, 0.22, 1.85)),
             Vector((s * 0.20, 0.18, 1.76)), Vector((s * 0.15, 0.06, 1.73))], "Head")
        folha(f"Tempora.{lado}", raiz, borda, NACAR_ROSA, CIANO, 0.012, 0.15)
    esfera("Boca", "Head", (0, -0.215, 1.775), 0.016, MAR_FUNDO, (1.6, 0.5, 0.55))
    # Gargantilha: aro lilás com três pérolas na frente.
    esfera("Gargantilha", "Neck", (0, -0.01, 1.665), 0.09, LILAS, (1.0, 1.0, 0.28))
    for i, a in enumerate((-0.5, 0.0, 0.5)):
        esfera(f"PerolaGarganta{i}", "Neck", (math.sin(a) * 0.09, -math.cos(a) * 0.09, 1.655), 0.024, NACAR, brilho=0.3)

    # --- Tronco -------------------------------------------------------------------------------------------------
    # Concha de vieira no peito: placa rosada com costelas claras em leque e a Pérola Guia acesa na base.
    base_concha = Vector((0, -0.175, 1.30))
    esfera("Concha", "Chest", base_concha + Vector((0, 0.01, 0.10)), 0.13, NACAR_ROSA, (1.0, 0.32, 0.95))
    for i in range(5):
        a = (i - 2) * 0.36
        ponta = base_concha + Vector((math.sin(a) * 0.13, -0.035, 0.04 + math.cos(a) * 0.15))
        cone(f"Costela{i}", "Chest", base_concha + Vector((0, -0.03, 0.02)), ponta, 0.022, NACAR, BRANCO, 0.5, segmentos=6,
            lamina=(0, 1, 0), afinar=0.7, ancorado=False)
    esfera("PerolaGuia", "Chest", base_concha + Vector((0, -0.045, 0.0)), 0.045, BRANCO, brilho=0.6)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Ombreiras de concha em duas camadas, com uma pérola em cima.
        esfera(f"Ombreira.{lado}", "Chest", (s * 0.21, 0.0, 1.57), 0.10, NACAR, (1.25, 1.05, 0.55), (0, -28 * s, 0))
        esfera(f"Ombreira2.{lado}", "Chest", (s * 0.26, 0.0, 1.52), 0.085, NACAR_ROSA, (1.2, 1.0, 0.5), (0, -40 * s, 0))
        ponto(f"PerolaOmbro.{lado}", "Chest", (s * 0.225, 0.0, 1.625), (s * 0.3, 0, 1), 0.03, NACAR_AZUL, 0.4, 0.02)
        # Antebraço: barbatana em leque presa do cotovelo ao pulso, caindo para trás e para fora.
        cot, pul = P[f"cotovelo.{lado}"], P[f"pulso.{lado}"]
        raiz, borda = _leque(cot + Vector((s * 0.03, 0.02, -0.02)), pul + Vector((s * 0.03, 0.03, 0.04)),
            [cot + Vector((s * 0.07, 0.08, 0.02)), cot.lerp(pul, 0.35) + Vector((s * 0.15, 0.20, -0.02)),
             cot.lerp(pul, 0.7) + Vector((s * 0.17, 0.26, -0.10)), pul + Vector((s * 0.12, 0.22, -0.16)),
             pul + Vector((s * 0.05, 0.08, -0.06))], f"Forearm.{lado}")
        folha(f"Barbatana.{lado}", raiz, borda, MAR, CIANO, 0.012, 0.15)
        # Pulseira de nácar e dedos finos.
        esfera(f"Pulseira.{lado}", f"Forearm.{lado}", pul + Vector((0, 0.0, 0.03)), 0.05, LILAS, (1.0, 1.0, 0.35),
            (20, 0, 0))
        dedo = P[f"dedos_d.{lado}"]
        for i, dx in enumerate((-0.025, 0.0, 0.025)):
            cone(f"Dedo{i}.{lado}", f"Hand.{lado}", dedo + Vector((s * dx, 0.0, 0.02)), dedo + Vector((s * dx * 1.6, -0.05, -0.06)),
                0.014, NACAR_AZUL, CIANO, segmentos=6, brilho=0.3)
    # Faixa lilás na cintura com uma pérola na frente.
    esfera("Cinta", "Hips", (0, 0.01, 1.06), 0.16, LILAS, (1.0, 1.0, 0.22))
    esfera("PerolaCinta", "Hips", (0, -0.165, 1.06), 0.03, NACAR, brilho=0.4)

    # --- Corpo de baixo -----------------------------------------------------------------------------------------
    # Saia de pétalas de nácar abrindo para baixo (o "sino" de baixo da água-viva).
    for i in range(8):
        a = i / 8 * math.tau + math.pi / 8
        d = Vector((math.cos(a), math.sin(a), 0))
        cone(f"Petala{i}", "Hips", Vector((0, 0.02, 1.02)) + d * 0.10, Vector((0, 0.02, 0.80)) + d * 0.29, 0.10,
            NACAR_ROSA if i % 2 else NACAR_AZUL, LILAS if i % 2 else MAR, 0.30, segmentos=8, lamina=tuple(d), afinar=0.35)
    # Véus: oito fitas que acompanham os ossos do manto (ondulam com ele). Cada uma em dois trechos: o de cima de
    # nácar e o de baixo ciano aceso, afinando até a ponta.
    for i in range(8):
        a = i / 8 * math.tau
        frente, tras = [], []
        for k in range(8):
            z = 0.92 - k * 0.09
            r = 0.15 + 0.09 * math.sin(k / 7 * math.pi * 0.9)
            ang = a + 0.22 * math.sin(k * 1.1 + i)
            centro = Vector((math.cos(ang) * r, math.sin(ang) * r + 0.03, z))
            tangente = Vector((-math.sin(ang), math.cos(ang), 0))
            largura = 0.045 * (1 - k / 7.6)
            osso = _osso_manto(z)
            frente.append((centro + tangente * largura, osso))
            tras.append((centro - tangente * largura, osso))
        claro = NACAR_AZUL if i % 2 else NACAR_ROSA
        folha(f"Veu{i}", frente[:5], tras[:5], claro, claro, 0.012, 0.15)
        folha(f"PontaVeu{i}", frente[4:], tras[4:], CIANO, CIANO, 0.012, 0.5)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_019(t, a):
    # Concha Ecoante (área): fecha os véus e os braços na frente do corpo como uma concha, encolhido (0-0,5), e se
    # abre de uma vez soltando a onda, braços e véus esticados para fora (0,5-0,62); volta a boiar.
    concha = a.mescla({
        "Spine": [(a.X, 16)], "Chest": [(a.X, 26)], "Head": [(a.X, 20)],
        "UpperArm.L": [(a.X, -55), (a.Y, 26)], "UpperArm.R": [(a.X, -55), (a.Y, -26)],
        "Forearm.L": [(a.X, -80)], "Forearm.R": [(a.X, -80)], "Hips_loc": (0, 0, -0.06),
    }, a.manto(0, 0, -50))
    aberto = a.mescla({
        "Chest": [(a.X, -14)], "Head": [(a.X, -12)],
        "UpperArm.L": [(a.X, -20), (a.Y, -110)], "UpperArm.R": [(a.X, -20), (a.Y, 110)],
        "Forearm.L": [(a.X, -6)], "Forearm.R": [(a.X, -6)], "Hips_loc": (0, 0, 0.12),
    }, a.manto(0, 12, 40))
    if t < 0.5:
        k = a.suave(t / 0.42)
        return a.mescla(a.pesar(concha, k), {"Chest": [(a.Y, 3 * k * math.sin(t * math.tau * 6))]})
    if t < 0.62:
        return a.transicao(concha, aberto, a.suave((t - 0.5) / 0.12))
    return a.mescla(a.pesar(aberto, 1 - a.suave((t - 0.66) / 0.34)), a.manto(t * math.tau * 2, 6))


def clipe_020(t, a):
    # Pérola Guia (projétil): junta as mãos em concha diante do peito (0-0,5) e estende a mão direita para o alvo,
    # soltando a pérola, enquanto a esquerda se abre (0,5-0,7).
    if t < 0.5:
        k = a.suave(t / 0.45)
        return a.mescla({
            "Chest": [(a.X, 10 * k)], "Head": [(a.X, 14 * k)],
            "UpperArm.L": [(a.X, -40 * k), (a.Y, 18 * k)], "UpperArm.R": [(a.X, -40 * k), (a.Y, -18 * k)],
            "Forearm.L": [(a.X, -80 * k)], "Forearm.R": [(a.X, -80 * k)],
        }, a.manto(t * math.tau, 5))
    u = a.suave((t - 0.5) / 0.2)
    solta = a.mescla({
        "Chest": [(a.X, 10 - 14 * u), (a.Z, 10 * u)], "Head": [(a.X, 14 - 18 * u)],
        "UpperArm.L": [(a.X, -40 + 20 * u), (a.Y, 18 - 70 * u)], "UpperArm.R": [(a.X, -40 - 55 * u), (a.Y, -18 + 26 * u)],
        "Forearm.L": [(a.X, -80 + 60 * u)], "Forearm.R": [(a.X, -80 + 80 * u)],
    }, a.manto(t * math.tau, 5, -15 * u))
    return a.pesar(solta, 1 - a.suave((t - 0.72) / 0.28))


CLIPES = {"clipe_019": (30, clipe_019), "clipe_020": (24, clipe_020)}
