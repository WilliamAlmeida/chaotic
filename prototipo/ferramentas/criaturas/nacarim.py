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
# Modelo do jogo (v2, Blender): a concha de vieira (atrás da cabeça e dos ombros) e a pérola (à frente do peito) são
# rígidas no Chest; o véu desce do sino até o meio das costas (em cima segue a Head, embaixo o Chest); os 9 tentáculos
# seguem juntos a cadeia Hips/Tail1..Tail5. Por isso: os braços trabalham à frente e dos lados, nunca atrás (véu e
# concha); o peito inclina pouco (a concha tomba sobre a cabeça); a pérola "vai" para onde o peito aponta.
def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _somar_loc(*locs):
    return tuple(sum(l[i] for l in locs) for i in range(3))


def _perola(a, k):
    """Mãos em concha em volta da pérola, à frente do peito, sem tocá-la (por baixo e dos lados)."""
    return a.pesar({
        "UpperArm.L": [(a.X, -12), (a.Y, 14)], "UpperArm.R": [(a.X, -12), (a.Y, -14)],
        "Forearm.L": [(a.X, -88)], "Forearm.R": [(a.X, -88)],
        "Hand.L": [(a.X, -25)], "Hand.R": [(a.X, -25)],
    }, k)


def clipe_019(t, a):
    # Concha Ecoante (área): sobe devagar se contraindo como uma água-viva, mãos em concha em volta da pérola e os
    # tentáculos puxados para a frente, tremendo (0-0,5); em 0,5 dá um pulso para baixo: abre os braços para os lados,
    # os tentáculos chicoteiam para trás e o corpo desce com o eco; volta a boiar.
    junta = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.48, 1.0), (0.54, 0.0)])
    abre = _curva(t, [(0.46, 0.0), (0.54, 1.0), (0.72, 1.0), (1.0, 0.0)])
    tremor = 2.5 * math.sin(t * 80) * _curva(t, [(0.15, 0.0), (0.40, 1.0), (0.48, 0.0)])
    pose = a.mescla(_perola(a, junta), {
        "Spine": [(a.X, -4 * junta + 6 * abre)], "Chest": [(a.X, -6 * junta + 10 * abre), (a.Y, tremor)],
        "Head": [(a.X, 8 * junta - 8 * abre)],
        "UpperArm.L": [(a.X, -25 * abre), (a.Y, -78 * abre)], "UpperArm.R": [(a.X, -25 * abre), (a.Y, 78 * abre)],
        "Forearm.L": [(a.X, -12 * abre)], "Forearm.R": [(a.X, -12 * abre)],
        "Hand.L": [(a.X, 15 * abre)], "Hand.R": [(a.X, 15 * abre)],
        "Hips_loc": (0, 0, 0.10 * junta - 0.07 * abre),
    }, a.manto(t * math.tau * 2, 3 + 6 * abre, -35 * junta + 55 * abre))
    return pose


def clipe_020(t, a):
    # Pérola Guia (projétil): gira o peito para a direita com as mãos em concha em volta da pérola, armando (0-0,5);
    # em 0,5 desgira e se inclina para a frente empurrando a pérola com o peito, o braço direito aponta o alvo e o
    # esquerdo se abre; os tentáculos dão o coice para trás.
    armar = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.46, 1.0), (0.54, 0.0)])
    lancar = _curva(t, [(0.44, 0.0), (0.54, 1.0), (0.70, 1.0), (1.0, 0.0)])
    return a.mescla(_perola(a, armar), {
        "Spine": [(a.Z, 14 * armar - 10 * lancar), (a.X, 6 * lancar)],
        "Chest": [(a.Z, 18 * armar - 14 * lancar), (a.X, -5 * armar + 10 * lancar)],
        "Head": [(a.Z, -14 * armar + 10 * lancar)],
        "UpperArm.R": [(a.X, -80 * lancar), (a.Y, 12 * lancar)], "Forearm.R": [(a.X, -6 * lancar)],
        "UpperArm.L": [(a.X, -10 * lancar), (a.Y, -52 * lancar)], "Forearm.L": [(a.X, 2 * lancar)],
        "Hips_loc": (0, 0.05 * armar - 0.08 * lancar, 0.04 * armar),
    }, a.manto(t * math.tau * 2, 3, -20 * armar + 45 * lancar))


def clipe_049(t, a):
    # Jato de Medusa (investida): se contrai como o sino de uma água-viva, inclinado para trás, os tentáculos puxados
    # para a frente e as mãos guardando a pérola (0-0,5); em 0,5 solta o jato e dispara deitado, de sino à frente,
    # com os braços esticados para a frente dos dois lados da pérola e os tentáculos esticados atrás, pulsando
    # (0,5-0,82); freia empinando, os tentáculos chicoteiam para a frente, e volta a boiar.
    contrai = _curva(t, [(0.0, 0.0), (0.42, 1.0), (0.48, 1.0), (0.54, 0.0)])
    jato = _curva(t, [(0.46, 0.0), (0.54, 1.0), (0.80, 1.0), (0.90, 0.0)])
    freia = _curva(t, [(0.78, 0.0), (0.88, 1.0), (1.0, 0.0)])
    pulso = math.sin((t - 0.5) * math.tau * 4) if 0.5 < t < 0.82 else 0.0
    tremor = 2.0 * math.sin(t * 90) * _curva(t, [(0.2, 0.0), (0.42, 1.0), (0.5, 0.0)])
    return a.mescla(_perola(a, contrai), {
        "Hips": [(a.X, -14 * contrai + 58 * jato - 18 * freia)],
        "Spine": [(a.X, 6 * jato)], "Chest": [(a.X, -6 * contrai + 4 * jato + tremor)],
        "Head": [(a.X, 10 * contrai - 34 * jato + 10 * freia)],
        "UpperArm.L": [(a.X, -125 * jato - 30 * freia), (a.Y, 10 * jato - 30 * freia)],
        "UpperArm.R": [(a.X, -125 * jato - 30 * freia), (a.Y, -10 * jato + 30 * freia)],
        "Forearm.L": [(a.X, -8 * jato)], "Forearm.R": [(a.X, -8 * jato)],
        "Hips_loc": (0, 0.06 * contrai - 0.10 * jato, 0.08 * contrai + 0.05 * jato),
    }, a.manto(t * math.tau * 3, 2 + 5 * abs(pulso) * jato, -40 * contrai + 20 * jato - 70 * freia))


def clipe_050(t, a):
    # Medusa Cadente (salto): afunda encolhida com as mãos na pérola e os tentáculos recolhidos (0-0,5); em 0,5 sobe
    # num pulso, os braços se erguendo à frente e os tentáculos esticados embaixo (0,5-0,74); cai sobre o alvo
    # batendo os braços à frente e para baixo, e os tentáculos chicoteiam para a frente como uma rede (0,74-0,84),
    # com o tranco do impacto passando pelo corpo; se recompõe.
    encolhe = _curva(t, [(0.0, 0.0), (0.42, 1.0), (0.48, 1.0), (0.56, 0.0)])
    sobe = _curva(t, [(0.48, 0.0), (0.62, 1.0), (0.72, 1.0), (0.80, 0.0)])
    bate = _curva(t, [(0.72, 0.0), (0.80, 1.0), (0.88, 1.0), (1.0, 0.0)])
    onda = 5.0 * math.sin((t - 0.8) * 60) * (1 - (t - 0.8) / 0.2) if t > 0.8 else 0.0
    return a.mescla(_perola(a, encolhe), {
        "Spine": [(a.X, 6 * encolhe - 6 * sobe + 12 * bate)],
        "Chest": [(a.X, 8 * encolhe - 8 * sobe + 12 * bate + onda)],
        "Head": [(a.X, 10 * encolhe - 10 * sobe - 6 * bate)],
        "UpperArm.L": [(a.X, -140 * sobe - 70 * bate), (a.Y, -10 * sobe - 30 * bate)],
        "UpperArm.R": [(a.X, -140 * sobe - 70 * bate), (a.Y, 10 * sobe + 30 * bate)],
        "Forearm.L": [(a.X, -15 * sobe - 10 * bate)], "Forearm.R": [(a.X, -15 * sobe - 10 * bate)],
        "Hips_loc": (0, 0, -0.10 * encolhe + 0.30 * sobe - 0.06 * bate),
    }, a.manto(t * math.tau * 2, 2 + 4 * sobe, -25 * encolhe + 10 * sobe - 75 * bate))


def atacar(t, a):
    # Golpe básico: ferroada de tentáculos. Joga os tentáculos para trás, sobe e inclina o corpo para a frente com o
    # braço direito recolhido diante do peito (0-0,42); em 0,5 empina para trás e chicoteia os tentáculos para a
    # frente, no alvo, com o braço direito varrendo junto; volta a boiar.
    armar = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.44, 1.0), (0.52, 0.0)])
    acoite = _curva(t, [(0.42, 0.0), (0.52, 1.0), (0.64, 1.0), (1.0, 0.0)])
    return a.mescla({
        "Hips": [(a.X, 14 * armar - 22 * acoite)],
        "Chest": [(a.X, -4 * armar + 12 * acoite), (a.Z, 10 * armar - 12 * acoite)],
        "Head": [(a.X, -6 * armar + 10 * acoite)],
        "UpperArm.R": [(a.X, -45 * armar - 50 * acoite), (a.Y, -25 * armar + 20 * acoite)],
        "Forearm.R": [(a.X, -70 * armar + 50 * acoite)],
        "UpperArm.L": [(a.X, -15 * armar - 20 * acoite), (a.Y, -20 * acoite)], "Forearm.L": [(a.X, -25 * armar)],
        "Hips_loc": (0, 0.04 * armar - 0.06 * acoite, 0.06 * armar + 0.03 * acoite),
    }, a.manto(t * math.tau, 2, 45 * armar - 95 * acoite))


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): o sino murcha, o corpo
    # perde o ar e tomba de costas, deitado sobre a própria concha (ela fica entre o corpo e o chão). Braços largados
    # dos lados, tentáculos estendidos no chão; nada apontando para cima.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return a.mescla({
        "Hips": [(a.X, -80 * k)], "Spine": [(a.X, 6 * k)], "Chest": [(a.X, 6 * k)], "Head": [(a.X, 12 * k), (a.Z, 20 * k)],
        "UpperArm.L": [(a.Y, -30 * k), (a.X, 8 * k)], "UpperArm.R": [(a.Y, 30 * k), (a.X, 8 * k)],
        "Forearm.L": [(a.X, -15 * k)], "Forearm.R": [(a.X, -15 * k)],
        "Hips_loc": (0, 0.0, -0.71 * k),
    }, a.manto(0, 0, -6 * k, 10 * k))


CLIPES = {"clipe_019": (30, clipe_019), "clipe_020": (24, clipe_020), "clipe_049": (30, clipe_049),
    "clipe_050": (36, clipe_050)}
# Substitui clipes do corpo "mistico" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
