"""Braseonte: colosso de minério queimado, gorila de pedra apoiado nos punhos (Cinzas, Brasa + Pedra).

Concept (docs/design-teralume.md §2): tronco de pedra muito largo, placas vulcânicas pretas, brilho de magma entre os
segmentos da armadura, punhos pesados, pernas curtas e grossas. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com o Talhuno (ereto e retangular): curvado como um gorila, cabeça baixa e para
a frente, braços que quase tocam o chão com punhos enormes, chaminés vulcânicas nas costas. A pele é rocha avermelhada
cortada por fissuras de magma acesas; as placas pretas têm o magma saindo por baixo.
Refeito em 2026-12-19 (frente H2a): rosto que se lê de frente (cabeça maior, sobrancelha de rocha, olhos de magma
fundos, boca de fornalha com presas e dois chifres curtos de obsidiana), lajes facetadas de basalto no lugar dos
caixotes (com o magma aceso nas juntas), ombreiras de pedregulho com espinhos de obsidiana, manoplas nos antebraços,
chaminés com borda acesa e lava escorrendo, veios de magma em rede e cinza clara assentada no alto do corpo.
"""
import math

from mathutils import Vector

NOME = "Braseonte"
CORPO = "gorila"

# Paleta (sRGB). O vermelho-ferrugem vem da cor do Braseonte de primitivas; o laranja, da cor_detalhe dele.
ROCHA = (0.42, 0.17, 0.13)
ROCHA_ESCURA = (0.24, 0.11, 0.09)
BASALTO = (0.13, 0.11, 0.11)
BASALTO_CLARO = (0.22, 0.19, 0.18)
MAGMA = (1.00, 0.42, 0.08)
MAGMA_CLARO = (1.00, 0.78, 0.36)
CINZA = (0.50, 0.44, 0.42)
OBSIDIANA = (0.07, 0.06, 0.08)
PRESA = (0.86, 0.80, 0.70)
PRETO = (0.04, 0.03, 0.03)

NOS = [
    # Pose de quatro apoios: tronco inclinado para a frente, punhos no chão à frente dos pés.
    ("bacia", (0, 0.42, 0.98), 0.36, None),
    ("lombo", (0, 0.16, 1.20), 0.43, "bacia"),
    ("peito", (0, -0.16, 1.40), 0.52, "lombo"),
    ("cernelha", (0, -0.40, 1.52), 0.42, "peito"),
    ("pescoco", (0, -0.60, 1.50), 0.26, "cernelha"),
    ("cabeca", (0, -0.74, 1.47), 0.30, "pescoco"),
    ("focinho", (0, -0.94, 1.40), 0.22, "cabeca"),
    ("nariz", (0, -1.04, 1.35), 0.13, "focinho"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Braços longos e grossos até o chão.
        (f"ombro.{lado}", (s * 0.66, -0.36, 1.44), 0.32, "peito"),
        (f"cotovelo.{lado}", (s * 0.80, -0.52, 0.92), 0.27, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.80, -0.70, 0.44), 0.25, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.80, -0.74, 0.28), 0.32, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.80, -0.88, 0.20), 0.24, f"pata_d.{lado}"),
        # Pernas curtas e grossas.
        (f"quadril.{lado}", (s * 0.32, 0.42, 0.90), 0.32, "bacia"),
        (f"joelho.{lado}", (s * 0.38, 0.26, 0.54), 0.28, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.38, 0.40, 0.20), 0.24, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.38, 0.32, 0.10), 0.25, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.38, 0.12, 0.09), 0.19, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _veio(p):
    """Veios de magma em rede: duas famílias de linhas tortas que se cruzam."""
    a = abs(math.sin(p.y * 8.0 + 2.4 * math.sin(p.x * 6.0 + p.z * 5.0))) < 0.085
    b = abs(math.sin(p.z * 7.0 + 2.0 * math.sin(p.x * 5.0 + p.y * 4.0))) < 0.07
    return a or b


def pintar(osso, p, n, P):
    """Rocha avermelhada, mais escura embaixo, com veios de magma acesos e cinza clara assentada no alto; nós dos
    punhos em brasa."""
    base = osso.split(".")[0]
    if base == "Hand":
        if p.y < P["dedos_d.L"].y + 0.02 and p.z > 0.12:
            return MAGMA, 1.0  # a frente dos punhos (Punho de Magma)
        return ROCHA_ESCURA
    cor = mistura(ROCHA, ROCHA_ESCURA, (0.9 - p.z) / 0.8)
    if osso == "Head":
        cor = ROCHA_ESCURA if n.z > 0.3 else ROCHA
        if p.y < P["nariz"].y - 0.04 and abs(p.z - 1.27) < 0.03:
            return MAGMA, 1.0  # boca de fornalha
        return cor
    if base in ("Hips", "Spine", "Chest", "Neck", "UpperArm", "Forearm", "Thigh", "Shin") and _veio(p) and n.z < 0.75:
        return MAGMA, 1.0
    if n.z > 0.6:
        cor = mistura(cor, CINZA, (n.z - 0.6) / 0.3)  # cinza assentada
    return cor


def _laje(cone, nome, osso, centro, normal, raio, cor=BASALTO, altura=0.10, lados=5):
    """Laje facetada de basalto, com uma laje de magma um pouco maior por baixo, acesa nas juntas."""
    centro, normal = Vector(centro), Vector(normal).normalized()
    cone(nome, osso, centro - normal * 0.06, centro + normal * altura, raio, cor, BASALTO_CLARO, segmentos=lados,
        afinar=0.68, ancorado=False)
    cone("Magma" + nome, osso, centro - normal * 0.06, centro + normal * 0.03, raio * 1.07, MAGMA, MAGMA,
        segmentos=lados, afinar=0.95, brilho=1.0, ancorado=False)


def _espinho(cone, nome, osso, base, ponta, raio):
    cone(nome, osso, base, ponta, raio, OBSIDIANA, MAGMA, segmentos=6, brilho=0.4, ancorado=False)


def pecas(cone, esfera, P, caixa):
    # Peito (voltado para a frente e para baixo) e costas (para cima e para trás) em lajes.
    _laje(cone, "Peito1", "Chest", (0, -0.60, 1.14), (0, -0.7, -0.7), 0.19)
    _laje(cone, "Peito2", "Spine", (0, -0.34, 0.98), (0, -0.6, -0.8), 0.24, BASALTO_CLARO)
    for i, (y, z, angulo, raio, osso) in enumerate(((-0.34, 1.92, 14, 0.30, "Chest"), (0.00, 1.84, 30, 0.31, "Chest"),
            (0.30, 1.62, 44, 0.29, "Spine"), (0.56, 1.34, 56, 0.25, "Hips"))):
        a = math.radians(angulo)
        for x, escala in ((0.0, 1.0),) if i % 2 == 0 else ((0.20, 0.72), (-0.20, 0.72)):
            _laje(cone, f"Costas{i}_{'E' if x > 0 else ('D' if x < 0 else 'M')}", osso, (x, y, z),
                (x * 1.2, math.sin(a), math.cos(a)), raio * escala, BASALTO if i % 2 else BASALTO_CLARO)
    # Chaminés vulcânicas nas costas: borda acesa e lava escorrendo.
    for i, (x, y, z, altura) in enumerate(((0.26, -0.20, 1.96, 0.40), (-0.28, -0.02, 1.90, 0.34), (0.0, 0.24, 1.76, 0.30))):
        topo = Vector((x * 1.2, y + 0.10, z + altura))
        cone(f"Chamine{i}", "Chest", (x, y, z - 0.1), tuple(topo), 0.14, BASALTO, BASALTO_CLARO, segmentos=7, afinar=0.55)
        esfera(f"BocaChamine{i}", "Chest", (topo.x, topo.y, topo.z - 0.01), 0.085, MAGMA_CLARO, (1.0, 1.0, 0.45),
            brilho=1.0)
        cone(f"Lava{i}", "Chest", topo + Vector((0, 0.04, -0.02)), topo + Vector((x * 0.15, 0.13, -0.24)), 0.03, MAGMA_CLARO,
            MAGMA, segmentos=5, afinar=0.5, brilho=1.0, ancorado=False)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        ombro, cotovelo, pulso, punho = (P[f"{n}.{lado}"] for n in ("ombro", "cotovelo", "pulso", "pata_d"))
        # Ombreira de pedregulho: duas lajes empilhadas e dois espinhos de obsidiana.
        topo_ombro = ombro + Vector((s * 0.12, 0.02, 0.26))
        _laje(cone, f"Ombro.{lado}", f"UpperArm.{lado}", topo_ombro, (s * 0.45, 0.1, 0.9), 0.30, BASALTO, 0.14, 6)
        _laje(cone, f"Ombro2.{lado}", f"UpperArm.{lado}", ombro + Vector((s * 0.30, -0.02, 0.02)), (s * 1.0, -0.1, 0.2), 0.22,
            BASALTO_CLARO, 0.10)
        for j, (dx, dy) in enumerate(((0.05, -0.12), (0.12, 0.12))):
            b = topo_ombro + Vector((s * dx, dy, 0.08))
            _espinho(cone, f"EspinhoOmbro{j}.{lado}", f"UpperArm.{lado}", b, b + Vector((s * 0.18, 0.06, 0.26)), 0.07)
        # Manopla no antebraço, voltada para fora e para a frente.
        meio = cotovelo.lerp(pulso, 0.5)
        _laje(cone, f"Manopla.{lado}", f"Forearm.{lado}", meio + Vector((s * 0.12, -0.12, 0)), (s * 0.6, -0.8, 0.1), 0.22)
        # Joelheira.
        _laje(cone, f"Joelho.{lado}", f"Shin.{lado}", P[f"joelho.{lado}"] + Vector((0, -0.20, 0.0)), (0, -1, 0.15), 0.16)
        # Nós dos punhos: três blocos de basalto na frente do punho, no chão, com o magma por baixo.
        for i, dx in enumerate((-0.15, 0.0, 0.15)):
            caixa(f"No{i}.{lado}", f"Hand.{lado}", punho + Vector((dx, -0.22, -0.10)), (0.13, 0.14, 0.16), BASALTO_CLARO,
                (0, 0, 0), None, 0.02, 1.0)
        # Rosto: olhos de magma fundos sob a sobrancelha de rocha, presas subindo da mandíbula, chifre curto.
        esfera(f"Orbita.{lado}", "Head", (s * 0.12, -0.99, 1.53), 0.07, PRETO, (1.2, 0.7, 0.8))
        esfera(f"Olho.{lado}", "Head", (s * 0.12, -1.02, 1.53), 0.05, MAGMA, (1.3, 0.7, 0.75), brilho=1.0)
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.02, -1.02, 1.62), (s * 0.26, -0.94, 1.58), 0.07, BASALTO, BASALTO_CLARO,
            0.6, segmentos=5, afinar=0.5, lamina=(0, 0.3, 1), ancorado=False)
        cone(f"Presa.{lado}", "Head", (s * 0.13, -0.98, 1.22), (s * 0.15, -1.03, 1.37), 0.035, PRESA, MAGMA_CLARO,
            segmentos=6, brilho=0.3, ancorado=False)
        cone(f"Chifre.{lado}", "Head", (s * 0.18, -0.86, 1.62), (s * 0.40, -0.76, 1.78), 0.06, OBSIDIANA, MAGMA,
            segmentos=6, brilho=0.4)
    # Testa de rocha entre as sobrancelhas.
    _laje(cone, "Testa", "Head", (0, -0.86, 1.70), (0, -0.4, 1.0), 0.17, BASALTO_CLARO, 0.08)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_003(t, a):
    # Levanta e recua o punho direito torcendo o tronco (0-0,5), avança em passadas com o punho armado (0,5-0,72),
    # solta o soco reto (0,72-0,85) e volta.
    tremor = 2.5 * math.sin(t * math.tau * 9)
    armado = a.mescla(a.em_pe(0.7), {
        "UpperArm.R": [(a.X, 55 + tremor), (a.Y, 12)], "Forearm.R": [(a.X, -85)],
        "UpperArm.L": [(a.X, 8), (a.Y, -10)], "Forearm.L": [(a.X, -75)],
        "Chest": [(a.Z, -26)], "Spine": [(a.Z, -10)], "Head": [(a.Z, 22)],
    })
    if t < 0.5:
        return a.pesar(armado, a.suave(t / 0.45))
    f = (t - 0.5) * 4 * math.tau
    passadas = a.mescla(a.passo_perna("L", f, 1.5), a.passo_perna("R", f + math.pi, 1.5),
        {"Hips_loc": (0, 0, -0.05 + 0.04 * abs(math.sin(f)))})
    if t < 0.72:
        return a.mescla(armado, a.pesar(passadas, a.suave((t - 0.5) / 0.06)))
    soco = a.mescla(a.em_pe(0.4), {
        "UpperArm.R": [(a.X, -74), (a.Y, -6)], "Forearm.R": [(a.X, -4)], "Hand.R": [(a.X, -10)],
        "UpperArm.L": [(a.X, 34)], "Forearm.L": [(a.X, -50)],
        "Chest": [(a.Z, 30), (a.X, 8)], "Spine": [(a.Z, 12)], "Head": [(a.Z, -24)],
        "Thigh.L": [(a.X, -24)], "Shin.L": [(a.X, 30)], "Thigh.R": [(a.X, 22)],
        "Hips_loc": (0, 0, -0.06),
    })
    if t < 0.9:
        return a.transicao(a.mescla(armado, passadas), soco, a.suave((t - 0.72) / 0.11))
    return a.pesar(soco, 1 - a.suave((t - 0.9) / 0.1))


def clipe_004(t, a):
    # Fica de pé e sobe os dois punhos (0-0,28), segura a erupção com os punhos tremendo no alto (0,28-0,42), desce os
    # dois no chão (0,42-0,5), fica cravado e se levanta (0,5-1).
    if t < 0.42:
        k = a.suave(t / 0.28)
        tremor = 5 * math.sin(t * math.tau * 14) * a.suave((t - 0.2) / 0.1)
        return a.mescla(a.em_pe(k), {
            "UpperArm.L": [(a.X, -155 * k + tremor), (a.Y, -12 * k)], "UpperArm.R": [(a.X, -155 * k - tremor), (a.Y, 12 * k)],
            "Forearm.L": [(a.X, -40 * k)], "Forearm.R": [(a.X, -40 * k)],
            "Chest": [(a.X, -10 * k)], "Hips_loc": (0, 0, 0.03 * k),
        })
    cravado = {
        "Hips": [(a.X, 10)], "Chest": [(a.X, 10)], "Head": [(a.X, -18)],
        "UpperArm.L": [(a.X, 16), (a.Y, 8)], "UpperArm.R": [(a.X, 16), (a.Y, -8)],
        "Forearm.L": [(a.X, -12)], "Forearm.R": [(a.X, -12)],
        "Thigh.L": [(a.X, -34)], "Thigh.R": [(a.X, -34)], "Shin.L": [(a.X, 50)], "Shin.R": [(a.X, 50)],
        "Hips_loc": (0, 0, -0.20),
    }
    if t < 0.5:
        alto = a.mescla(a.em_pe(1.0), {
            "UpperArm.L": [(a.X, -155), (a.Y, -12)], "UpperArm.R": [(a.X, -155), (a.Y, 12)],
            "Forearm.L": [(a.X, -40)], "Forearm.R": [(a.X, -40)], "Chest": [(a.X, -10)], "Hips_loc": (0, 0, 0.03),
        })
        k = (t - 0.42) / 0.08
        return a.transicao(alto, cravado, k * k)  # acelera até bater
    return a.pesar(cravado, 1 - a.suave((t - 0.68) / 0.32))


CLIPES = {"clipe_003": (30, clipe_003), "clipe_004": (36, clipe_004)}
