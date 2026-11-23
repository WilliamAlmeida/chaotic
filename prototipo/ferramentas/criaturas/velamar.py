"""Velamar: caçador anfíbio de movimentos largos, bípede esguio com cauda (Marés, Maré + Tempestade).

Concept (docs/design-teralume.md §2): armadura aquática lisa, membros aerodinâmicos, antebraços em forma de barbatana,
marcas azuis e turquesa, pose atlética. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com o Sirocal (corredor de pernas de avestruz): tronco mais ereto, pernas de rã,
barbatanas grandes nos antebraços e na cabeça, crista dorsal contínua, cauda longa com nadadeira e pintas
bioluminescentes nos flancos.
"""
import math

from mathutils import Vector

NOME = "Velamar"
CORPO = "bipede"

# Paleta (sRGB). O azul é a cor do Velamar de primitivas; o turquesa-claro, a cor_detalhe dele.
AZUL = (0.20, 0.53, 0.85)
AZUL_ESCURO = (0.10, 0.27, 0.52)
VENTRE = (0.72, 0.92, 0.98)
TURQUESA = (0.36, 0.90, 0.92)
BARBATANA = (0.55, 0.88, 1.00)
BRANCO = (0.95, 0.99, 1.00)
PRETO = (0.02, 0.04, 0.08)

# Movimento em fluxo: o tronco ondula bastante ao andar e correr.
ANIM = {"ondulacao": 1.6, "erguer_cauda": 0.8}

NOS = [
    ("bacia", (0, 0.10, 1.00), 0.22, None),
    ("lombo", (0, 0.00, 1.22), 0.22, "bacia"),
    ("peito", (0, -0.10, 1.46), 0.26, "lombo"),
    ("cernelha", (0, -0.14, 1.66), 0.22, "peito"),
    ("pescoco", (0, -0.22, 1.80), 0.15, "cernelha"),
    ("cabeca", (0, -0.32, 1.92), 0.19, "pescoco"),
    ("focinho", (0, -0.52, 1.88), 0.13, "cabeca"),
    ("nariz", (0, -0.64, 1.84), 0.08, "focinho"),
    ("cauda0", (0, 0.30, 0.98), 0.15, "bacia"),
    ("cauda1", (0, 0.58, 0.88), 0.12, "cauda0"),
    ("cauda2", (0, 0.86, 0.80), 0.095, "cauda1"),
    ("cauda3", (0, 1.12, 0.76), 0.075, "cauda2"),
    ("cauda4", (0, 1.36, 0.76), 0.055, "cauda3"),
    ("cauda5", (0, 1.56, 0.80), 0.04, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.26, -0.12, 1.58), 0.11, "peito"),
        (f"cotovelo.{lado}", (s * 0.40, -0.10, 1.28), 0.09, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.44, -0.22, 1.04), 0.07, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.45, -0.26, 0.98), 0.08, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.46, -0.34, 0.92), 0.06, f"pata_d.{lado}"),
        # Pernas de rã: coxa forte, joelho para a frente, pé comprido.
        (f"quadril.{lado}", (s * 0.20, 0.08, 0.92), 0.17, "bacia"),
        (f"joelho.{lado}", (s * 0.26, -0.10, 0.58), 0.13, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.26, 0.10, 0.24), 0.09, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.26, 0.00, 0.07), 0.10, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.28, -0.22, 0.05), 0.08, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Dorso azul-escuro, ventre claro, faixas turquesa e duas fileiras de pintas que brilham nos flancos."""
    base = osso.split(".")[0]
    cor = AZUL
    if osso in ("Hips", "Spine", "Chest", "Neck") or osso.startswith("Tail"):
        if n.y < -0.35 or n.z < -0.5:
            cor = VENTRE
        elif n.y > 0.4 or n.z > 0.6:
            cor = AZUL_ESCURO
        # Pintas bioluminescentes: duas fileiras nos flancos.
        if abs(n.x) > 0.6:
            fase = (p.y * 9.0 + p.z * 9.0) % 1.0
            if fase < 0.22 and (abs(math.sin(p.z * 10.0)) > 0.85):
                return TURQUESA, 0.8
    elif osso == "Head":
        cor = AZUL_ESCURO if n.z > 0.3 else (VENTRE if n.z < -0.3 else AZUL)
    elif base in ("Forearm", "Shin"):
        # Faixas turquesa nos antebraços e canelas.
        cor = TURQUESA if (p.z * 8.0) % 1.0 < 0.25 else AZUL
    return cor


def pecas(cone, esfera, P, caixa):
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Barbatanas grandes nos antebraços, varridas para trás.
        cone(f"BarbatanaBraco.{lado}", f"Forearm.{lado}", (s * 0.44, -0.16, 1.22), (s * 0.58, 0.30, 1.02), 0.14,
            BARBATANA, BRANCO, 0.2)
        # Barbatanas da cabeça (como guelras), três por lado, em leque.
        for i, (dz, comprimento) in enumerate(((0.10, 0.34), (0.0, 0.40), (-0.10, 0.30))):
            cone(f"Guelra{i}.{lado}", "Head", (s * 0.14, -0.26, 1.92 + dz), (s * 0.30, -0.26 + comprimento, 1.96 + dz * 1.8),
                0.06, BARBATANA, TURQUESA, 0.25, brilho=0.3)
        # Olhos grandes, de bicho da água.
        esfera(f"Olho.{lado}", "Head", (s * 0.11, -0.46, 1.98), 0.05, BRANCO)
        esfera(f"Pupila.{lado}", "Head", (s * 0.125, -0.50, 1.985), 0.03, PRETO, (0.8, 0.7, 1.0))
        # Nadadeiras nos pés (pé de pato) e membrana entre os dedos das mãos.
        cone(f"Nadadeira.{lado}", f"Toe.{lado}", P[f"pata_t.{lado}"] + Vector((0, -0.06, -0.02)),
            P[f"dedos_t.{lado}"] + Vector((s * 0.02, -0.16, -0.03)), 0.09, AZUL_ESCURO, BARBATANA, 0.25)
        cone(f"Membrana.{lado}", f"Hand.{lado}", P[f"pata_d.{lado}"], P[f"dedos_d.{lado}"] + Vector((0, -0.08, -0.06)),
            0.06, BARBATANA, BRANCO, 0.3)
    # Crista dorsal contínua, da nuca até a cauda, cada vez menor.
    for i, (osso, y, z, altura) in enumerate((("Neck", -0.20, 1.86, 0.16), ("Chest", -0.08, 1.66, 0.20), ("Chest", 0.04, 1.50, 0.20),
            ("Spine", 0.12, 1.30, 0.18), ("Hips", 0.22, 1.12, 0.16), ("Tail1", 0.46, 1.02, 0.14), ("Tail2", 0.74, 0.92, 0.12),
            ("Tail3", 1.00, 0.86, 0.10))):
        cone(f"Crista{i}", osso, (0, y - 0.04, z - 0.04), (0, y + altura * 0.9, z + altura), 0.08, BARBATANA, TURQUESA, 0.2)
    # Nadadeira da cauda: duas lâminas em V, na vertical.
    ponta = P["cauda5"]
    for i, dz in enumerate((0.26, -0.18)):
        cone(f"NadadeiraCauda{i}", "Tail5", ponta + Vector((0, -0.06, 0)), ponta + Vector((0, 0.26, dz)), 0.10,
            BARBATANA, TURQUESA, 0.2, brilho=0.3)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def _agachar_b(a, k):
    """Bípede: dobra as duas pernas (k de 0 a 1) para o corpo descer sem os pés afundarem."""
    return {"Thigh.L": [(a.X, -50 * k)], "Thigh.R": [(a.X, -50 * k)], "Shin.L": [(a.X, 85 * k)],
        "Shin.R": [(a.X, 85 * k)], "Foot.L": [(a.X, -35 * k)], "Foot.R": [(a.X, -35 * k)], "Hips_loc": (0, 0, -0.22 * k)}


def clipe_029(t, a):
    # Borrifo em Leque (área): torce o corpo para a direita com os braços abertos (0-0,3), gira uma volta inteira
    # espalhando a água, com a cauda aberta (0,3-0,5), e volta à guarda.
    abertos = {"UpperArm.L": [(a.Y, -85), (a.X, -10)], "UpperArm.R": [(a.Y, 85), (a.X, -10)],
        "Forearm.L": [(a.X, -10)], "Forearm.R": [(a.X, -10)]}
    if t < 0.3:
        k = a.suave(t / 0.3)
        return a.mescla(a.pesar(_agachar_b(a, 0.3), k), a.pesar(abertos, k), {
            "Chest": [(a.Z, -36 * k)], "Spine": [(a.Z, -18 * k)], "Head": [(a.Z, 24 * k)],
        }, a.cauda(0, 0, 10 * k))
    if t < 0.5:
        u = a.suave((t - 0.3) / 0.2)
        return a.mescla(_agachar_b(a, 0.3), abertos, {
            "Hips": [(a.Z, 360 * u)], "Chest": [(a.Z, -36 + 36 * u)], "Spine": [(a.Z, -18 + 18 * u)],
            "Head": [(a.Z, 24 - 24 * u)],
        }, a.cauda(u * math.pi, 22, 14))
    return a.pesar(a.mescla(_agachar_b(a, 0.3), abertos, a.cauda(0, 0, 14)), 1 - a.suave((t - 0.55) / 0.45))


def clipe_030(t, a):
    # Corte de Corrente (investida): agacha de lado como quem surfa, braço esquerdo à frente (0-0,5), desliza sem
    # passos subindo e descendo numa onda (0,5-0,8) e corta com a nadadeira do braço direito (0,8-1).
    def surfe(onda):
        return a.mescla(_agachar_b(a, 0.8), {
            "Hips": [(a.Z, 32)], "Spine": [(a.X, 12)], "Chest": [(a.Z, -24), (a.X, 18)], "Head": [(a.Z, -12), (a.X, -14)],
            "Thigh.L": [(a.X, -14)], "Thigh.R": [(a.X, 18)],
            "UpperArm.L": [(a.X, -80), (a.Y, -30)], "UpperArm.R": [(a.X, 50), (a.Y, 40)],
            "Forearm.L": [(a.X, -20)], "Forearm.R": [(a.X, -30)],
            "Hips_loc": (0, 0, -0.10 + 0.07 * onda),
        }, a.cauda(onda * 2, 16, -8))
    if t < 0.5:
        return a.pesar(surfe(0.0), a.suave(t / 0.42))
    if t < 0.8:
        return surfe(math.sin((t - 0.5) / 0.3 * math.tau))
    u = (t - 0.8) / 0.2
    risco = a.suave(u / 0.45)
    corte = surfe(0.0)
    corte["UpperArm.R"] = [(a.X, 40 - 150 * risco), (a.Y, 20 + 30 * risco)]
    corte["Forearm.R"] = [(a.X, -30 + 30 * risco)]
    corte["Chest"] = [(a.Z, -22 + 50 * risco), (a.X, 14)]
    return a.pesar(corte, 1 - a.suave((u - 0.55) / 0.45))


CLIPES = {"clipe_029": (30, clipe_029), "clipe_030": (30, clipe_030)}
