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

from passada import Ciclo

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
# Refeitos em 2026-12-20 para o modelo v2 (ombreiras hexagonais presas ao ombro, manoplas e três vulcões nas costas):
# os braços nunca sobem acima da cabeça (acima disso o braço entra na ombreira e os punhos passam pelos vulcões), e
# os golpes erguem os punhos à frente da cabeça, abertos para fora.
def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _agachar_g(a, k):
    """Gorila: dobra as duas pernas (k de 0 a 1) para o corpo descer sem os pés afundarem."""
    return {"Thigh.L": [(a.X, -40 * k)], "Thigh.R": [(a.X, -40 * k)], "Shin.L": [(a.X, 62 * k)],
        "Shin.R": [(a.X, 62 * k)], "Foot.L": [(a.X, -22 * k)], "Foot.R": [(a.X, -22 * k)], "Hips_loc": (0, 0, -0.16 * k)}


def _bracos_no_alto(a, k):
    """Os dois punhos erguidos à frente da cabeça, cotovelos abertos para fora (longe das ombreiras e dos vulcões)."""
    return {"UpperArm.L": [(a.X, -60 * k), (a.Y, -26 * k)], "UpperArm.R": [(a.X, -60 * k), (a.Y, 26 * k)],
        "Forearm.L": [(a.X, -72 * k)], "Forearm.R": [(a.X, -72 * k)], "Hand.L": [(a.X, -15 * k)],
        "Hand.R": [(a.X, -15 * k)]}


def clipe_003(t, a):
    # Punho de Magma (investida): finca o punho esquerdo, torce o tronco e recolhe o punho direito em brasa junto à
    # cintura, tremendo de calor (0-0,5); em 0,5 arranca num galope baixo em três apoios com o punho guardado
    # (0,5-0,76), sobe no fim e solta o soco reto com o corpo todo (0,76-0,86) e volta à pose de quatro apoios.
    armar = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.52, 1.0), (0.80, 0.4), (0.90, 0.0)])
    tremor = 3.0 * math.sin(t * 95) * _curva(t, [(0.2, 0.0), (0.4, 1.0), (0.5, 0.0)])
    corrida = _curva(t, [(0.46, 0.0), (0.54, 1.0), (0.74, 1.0), (0.80, 0.0)])
    soco = _curva(t, [(0.74, 0.0), (0.82, 1.0), (0.88, 1.0), (1.0, 0.0)])
    f = (t - 0.5) * 5 * math.tau
    galope = a.mescla(a.passo_perna("L", f, 1.7), a.passo_perna("R", f + 0.5, 1.7), a.passo_braco("L", f + math.pi, 1.6))
    pose = a.mescla(a.em_pe(0.25 * armar + 0.3 * soco), a.pesar(_agachar_g(a, 0.35), armar), a.pesar(galope, corrida), {
        "Chest": [(a.Z, -26 * armar + 30 * soco), (a.X, 8 * corrida + 6 * soco + tremor)],
        "Spine": [(a.Z, -10 * armar + 12 * soco)], "Neck": [(a.X, -6 * corrida)],
        "Head": [(a.Z, 20 * armar - 22 * soco), (a.X, -10 * corrida)],
        # Punho guardado: braço para trás, antebraço dobrado à frente (punho na cintura, por baixo da ombreira).
        "UpperArm.R": [(a.X, 42 * armar - 64 * soco + tremor), (a.Y, 10 * armar)],
        "Forearm.R": [(a.X, -80 * armar - 4 * soco)], "Hand.R": [(a.X, -20 * armar - 8 * soco)],
        "UpperArm.L": [(a.X, -14 * armar + 36 * soco), (a.Y, -8 * armar)], "Forearm.L": [(a.X, -30 * soco)],
        "Thigh.L": [(a.X, -26 * soco)], "Shin.L": [(a.X, 30 * soco)], "Thigh.R": [(a.X, 20 * soco)],
    })
    pose["Hips_loc"] = (0, -0.10 * soco, pose.get("Hips_loc", (0, 0, 0))[2] - 0.05 * corrida - 0.04 * soco)
    return pose


def clipe_004(t, a):
    # Erupção Contida (área): fica de pé e ergue os dois punhos à frente da cabeça (0-0,3), segura a erupção com os
    # punhos tremendo (0,3-0,43), desce os dois no chão acelerando (0,43-0,5), fica cravado enquanto o chão treme
    # (0,5-0,7) e se levanta.
    erguer = _curva(t, [(0.0, 0.0), (0.30, 1.0), (0.43, 1.0), (0.50, 0.0)])
    if 0.43 < t < 0.5:
        u = (t - 0.43) / 0.07
        erguer = 1 - u * u  # acelera até bater
    cravar = 1 - erguer if t < 0.5 else _curva(t, [(0.5, 1.0), (0.70, 1.0), (1.0, 0.0)])
    tremor = 5 * math.sin(t * 110) * _curva(t, [(0.22, 0.0), (0.32, 1.0), (0.43, 1.0), (0.44, 0.0)])
    abalo = 3.5 * math.sin(t * 80) * _curva(t, [(0.5, 1.0), (0.7, 0.0)])
    return a.mescla(a.em_pe(0.9 * erguer), _bracos_no_alto(a, erguer), _agachar_g(a, 0.75 * cravar), {
        "UpperArm.L": [(a.X, tremor - 30 * cravar), (a.Y, -12 * cravar)],
        "UpperArm.R": [(a.X, -tremor - 30 * cravar), (a.Y, 12 * cravar)],
        "Forearm.L": [(a.X, -8 * cravar)], "Forearm.R": [(a.X, -8 * cravar)],
        "Chest": [(a.X, -8 * erguer + 18 * cravar + abalo)], "Spine": [(a.X, 8 * cravar)],
        "Head": [(a.X, -10 * erguer - 14 * cravar)],
    })


def clipe_037(t, a):
    # Morteiro Vulcânico (projétil): finca os punhos abertos, abaixa a cabeça e corcova as costas até os três vulcões
    # apontarem para a frente, tremendo enquanto a lava sobe (0-0,5); em 0,5 os vulcões disparam e o coice joga o
    # tronco para cima e o corpo para trás, com a cabeça rugindo; assenta (0,5-0,75) e volta.
    corcova = _curva(t, [(0.0, 0.0), (0.40, 1.0), (0.47, 1.12), (0.52, -0.55), (0.66, -0.2), (0.78, 0.1), (1.0, 0.0)])
    plantar = _curva(t, [(0.0, 0.0), (0.25, 1.0), (0.75, 1.0), (1.0, 0.0)])
    tremor = 2.5 * math.sin(t * 120) * _curva(t, [(0.18, 0.0), (0.36, 1.0), (0.48, 1.0), (0.5, 0.0)])
    coice = _curva(t, [(0.48, 0.0), (0.52, 1.0), (0.62, 0.6), (0.85, 0.0)])
    return a.mescla(_agachar_g(a, 0.35 * plantar), {
        "Spine": [(a.X, 14 * corcova)], "Chest": [(a.X, 24 * corcova + tremor)],
        "Neck": [(a.X, -10 * corcova)], "Head": [(a.X, -14 * corcova - 18 * coice)],
        "UpperArm.L": [(a.X, -12 * plantar), (a.Y, -14 * plantar)],
        "UpperArm.R": [(a.X, -12 * plantar), (a.Y, 14 * plantar)],
        "Forearm.L": [(a.X, -14 * plantar)], "Forearm.R": [(a.X, -14 * plantar)],
        "Hips_loc": (0, 0.10 * coice, -0.06 * plantar + 0.05 * coice),
    })


def clipe_038(t, a):
    # Meteoro de Basalto (salto): agacha fundo com os braços jogados para trás e os punhos em brasa (0-0,5); em 0,5
    # salta erguendo os dois punhos à frente da cabeça e encolhendo as pernas (0,5-0,78), desce os punhos com o corpo
    # todo e cai de punhos no chão (0,8), com o tranco do impacto, e se levanta.
    if t < 0.5:
        k = a.suave(t / 0.44)
        return a.mescla(_agachar_g(a, 1.0 * k), {
            "Chest": [(a.X, 18 * k)], "Spine": [(a.X, 8 * k)], "Head": [(a.X, -22 * k)],
            "UpperArm.L": [(a.X, 48 * k), (a.Y, -10 * k)], "UpperArm.R": [(a.X, 48 * k), (a.Y, 10 * k)],
            "Forearm.L": [(a.X, -24 * k)], "Forearm.R": [(a.X, -24 * k)],
        })
    if t < 0.8:
        u = (t - 0.5) / 0.3
        alto = _curva(u, [(0.0, 0.0), (0.3, 1.0), (0.72, 1.0), (1.0, 0.0)])
        encolher = _curva(u, [(0.0, 0.0), (0.35, 1.0), (0.8, 1.0), (1.0, 0.4)])
        descer = _curva(u, [(0.72, 0.0), (1.0, 1.0)])
        return a.mescla(a.em_pe(0.55 * alto), _bracos_no_alto(a, alto), {
            "Thigh.L": [(a.X, -55 * encolher)], "Thigh.R": [(a.X, -55 * encolher)],
            "Shin.L": [(a.X, 75 * encolher)], "Shin.R": [(a.X, 75 * encolher)],
            "Chest": [(a.X, -6 * alto + 16 * descer)], "Head": [(a.X, -10 * alto)],
            "UpperArm.L": [(a.X, -30 * descer)], "UpperArm.R": [(a.X, -30 * descer)],
        })
    u = (t - 0.8) / 0.2
    impacto = 1 - a.suave(u)
    onda = math.sin(u * math.pi * 3) * (1 - u) * 6
    return a.mescla(_agachar_g(a, 0.8 * impacto), {
        "Chest": [(a.X, 16 * impacto + onda)], "Spine": [(a.X, 6 * impacto)], "Head": [(a.X, -14 * impacto)],
        "UpperArm.L": [(a.X, -30 * impacto), (a.Y, -12 * impacto)],
        "UpperArm.R": [(a.X, -30 * impacto), (a.Y, 12 * impacto)],
        "Forearm.L": [(a.X, -8 * impacto)], "Forearm.R": [(a.X, -8 * impacto)],
    })


def atacar(t, a):
    # Golpe básico: meio de pé, torce o tronco e arma o punho direito em brasa ao lado da cabeça, cotovelo aberto
    # (0-0,4); desce o punho num gancho por cima, de cima para baixo e à frente, com o peso do corpo (0,4-0,5); o
    # punho fica cravado no chão um instante e o corpo volta aos quatro apoios devagar.
    erguer = _curva(t, [(0.0, 0.0), (0.34, 1.0), (0.42, 1.0), (0.50, 0.0)])
    bater = _curva(t, [(0.42, 0.0), (0.50, 1.0), (0.64, 1.0), (1.0, 0.0)])
    return a.mescla(a.em_pe(0.55 * erguer), _agachar_g(a, 0.3 * bater), {
        "Chest": [(a.Z, -24 * erguer + 16 * bater), (a.X, -4 * erguer + 18 * bater)],
        "Spine": [(a.Z, -8 * erguer + 6 * bater), (a.X, 6 * bater)],
        "Head": [(a.Z, 18 * erguer - 10 * bater), (a.X, -12 * bater)],
        "UpperArm.R": [(a.X, -64 * erguer - 40 * bater), (a.Y, 30 * erguer + 6 * bater)],
        "Forearm.R": [(a.X, -105 * erguer - 6 * bater)], "Hand.R": [(a.X, -10 * erguer)],
        "UpperArm.L": [(a.X, 22 * erguer - 10 * bater), (a.Y, -8 * erguer)], "Forearm.L": [(a.X, -40 * erguer)],
    })


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): os joelhos cedem e o
    # colosso desaba de barriga, cotovelos abertos e antebraços no chão à frente, cabeça virada de lado e pernas
    # esticadas para trás (nada apontando para cima; os vulcões ficam nas costas, para o alto e para trás).
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    joelhos = _curva(k, [(0.0, 0.0), (0.45, 1.0), (1.0, 0.0)])
    deitar = _curva(k, [(0.25, 0.0), (1.0, 1.0)])
    return a.mescla(_agachar_g(a, 0.8 * joelhos), {
        "Hips": [(a.X, 40 * deitar), (a.Y, 6 * deitar)], "Spine": [(a.X, 6 * deitar)], "Chest": [(a.X, 4 * deitar)],
        "Neck": [(a.X, -20 * deitar)], "Head": [(a.Z, 34 * deitar), (a.X, -14 * deitar)],
        "UpperArm.L": [(a.X, -44 * deitar), (a.Y, -50 * deitar)], "UpperArm.R": [(a.X, -44 * deitar), (a.Y, 50 * deitar)],
        "Forearm.L": [(a.X, -70 * deitar)], "Forearm.R": [(a.X, -70 * deitar)],
        "Thigh.L": [(a.X, 36 * deitar), (a.Y, -8 * deitar)], "Thigh.R": [(a.X, 36 * deitar), (a.Y, 8 * deitar)],
        "Shin.L": [(a.X, -6 * deitar)], "Shin.R": [(a.X, -6 * deitar)],
        "Foot.L": [(a.X, 40 * deitar)], "Foot.R": [(a.X, 40 * deitar)],
        "Hips_loc": (0, -0.16 * deitar, -0.16 * 0.8 * joelhos - 0.50 * deitar),
    })


CLIPES = {"clipe_003": (30, clipe_003), "clipe_004": (36, clipe_004), "clipe_037": (30, clipe_037),
    "clipe_038": (36, clipe_038)}
# Substitui clipes do corpo "gorila" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
# Pernas do andar e do correr, presas ao chão (passada.py). Mudou aqui: rode passada.py braseonte para a cena.
PASSADA = {
    "andar": Ciclo(0.74, 0.5, {"L": 0.25, "TR": 0.25, "R": 0.75, "TL": 0.75},
        quadros=24, alto=0.750, desce=0.07, balanco=0.02, altura=0.14, dedos=0.06, giro=28, giro_braco=10),
    "correr": Ciclo(0.9, 0.25, {"TL": 0.905, "TR": 0.965, "L": 0.305, "R": 0.365},
        quadros=20, alto=0.250, desce=0.1, balanco=0.06, altura=0.22, dedos=0.06, giro=36, giro_braco=14),
}
