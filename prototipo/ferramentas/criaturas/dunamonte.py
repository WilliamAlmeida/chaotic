"""Dunamonte: massa ambulante de placas arenosas, bípede robusto em forma de duna (Areia, Pedra + Tempestade).

Concept (docs/design-teralume.md §2): armadura de duna em camadas, peito largo, membros grossos e arredondados, placas
de arenito deslizando umas sobre as outras, dourado apagado e marrom. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com o Talhuno nem com o Braseonte: base larga e ombros caídos (um monte de areia
de pé), corpo arredondado sem arestas e placas curvas sobrepostas como escamas.
"""
import math


NOME = "Dunamonte"
CORPO = "bipede"

# Paleta (sRGB). O dourado apagado é a cor do Dunamonte de primitivas; o areia clara, a cor_detalhe dele.
AREIA = (0.66, 0.48, 0.22)
AREIA_ESCURA = (0.47, 0.33, 0.15)
AREIA_CLARA = (0.91, 0.81, 0.55)
PLACA = (0.78, 0.62, 0.36)
PLACA_ESCURA = (0.56, 0.42, 0.22)
VENTO = (0.70, 0.90, 0.95)
VENTO_FORTE = (0.45, 0.85, 0.95)
PRETO = (0.05, 0.04, 0.02)
OCO = (0.24, 0.15, 0.06)

# Passo arrastado: tronco balança devagar.
ANIM = {"ondulacao": 0.6}

NOS = [
    ("bacia", (0, 0.02, 0.90), 0.52, None),
    ("lombo", (0, 0.02, 1.20), 0.50, "bacia"),
    ("peito", (0, -0.04, 1.48), 0.44, "lombo"),
    ("cernelha", (0, -0.02, 1.72), 0.34, "peito"),
    ("pescoco", (0, -0.10, 1.84), 0.22, "cernelha"),
    ("cabeca", (0, -0.18, 1.94), 0.25, "pescoco"),
    ("focinho", (0, -0.34, 1.90), 0.15, "cabeca"),
    ("nariz", (0, -0.42, 1.86), 0.07, "focinho"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Ombros caídos e antebraços que engrossam para baixo, como areia escorrendo.
        (f"ombro.{lado}", (s * 0.52, -0.02, 1.62), 0.26, "peito"),
        (f"cotovelo.{lado}", (s * 0.70, -0.06, 1.22), 0.24, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.76, -0.12, 0.84), 0.28, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.78, -0.14, 0.64), 0.31, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.78, -0.20, 0.50), 0.22, f"pata_d.{lado}"),
        # Pernas curtas, quase escondidas na base larga.
        (f"quadril.{lado}", (s * 0.34, 0.02, 0.78), 0.34, "bacia"),
        (f"joelho.{lado}", (s * 0.40, -0.04, 0.46), 0.30, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.40, 0.04, 0.18), 0.27, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.40, -0.02, 0.10), 0.28, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.40, -0.20, 0.09), 0.20, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Areia com ondulações de duna (faixas onduladas claras e escuras), mais escura perto do chão."""
    onda = math.sin(p.z * 14.0 + 1.5 * math.sin(p.x * 4.0 + p.y * 3.0))
    cor = mistura(AREIA, AREIA_CLARA, 0.35) if onda > 0.55 else (AREIA_ESCURA if onda < -0.75 else AREIA)
    cor = mistura(cor, AREIA_ESCURA, (0.45 - p.z) / 0.45)
    if osso == "Head":
        # Máscara clara na frente do rosto (lê os olhos e a boca de longe); o alto da cabeça fica escuro.
        return mistura(AREIA_ESCURA, AREIA_CLARA, (-n.y - 0.15) / 0.5) if n.z < 0.6 else AREIA_ESCURA
    if osso in ("Spine", "Hips", "Chest") and n.y < -0.55 and p.z > 0.7:
        cor = mistura(cor, AREIA_CLARA, 0.45)  # barriga mais clara: frente e costas se distinguem
    if osso.startswith("Forearm") or osso.startswith("Hand"):
        # Areia escorrendo pelos braços: filetes escuros verticais.
        if math.sin(math.atan2(p.y, p.x - math.copysign(0.76, p.x)) * 5.0) > 0.7:
            cor = mistura(cor, AREIA_ESCURA, 0.6)
    return cor


def pecas(cone, esfera, P, caixa):
    # Placas curvas de arenito sobrepostas como escamas, deitadas rente às costas e ao peito (meio afundadas no corpo,
    # para não parecerem discos soltos).
    escamas = [("Chest", (0, 0.26, 1.74), 0.26, (1.3, 0.6, 0.28), (40, 0, 0)), ("Chest", (0, 0.32, 1.52), 0.28, (1.4, 0.6, 0.28), (55, 0, 0)),
        ("Spine", (0, 0.36, 1.28), 0.30, (1.4, 0.6, 0.28), (65, 0, 0)), ("Hips", (0, 0.40, 1.02), 0.30, (1.4, 0.6, 0.28), (72, 0, 0)),
        ("Chest", (0, -0.30, 1.62), 0.24, (1.3, 0.5, 0.28), (-55, 0, 0)), ("Spine", (0, -0.36, 1.36), 0.26, (1.4, 0.5, 0.28), (-65, 0, 0))]
    for i, (osso, centro, raio, escala, rotacao) in enumerate(escamas):
        esfera(f"Escama{i}", osso, centro, raio, PLACA if i % 2 else PLACA_ESCURA, escala, rotacao)
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Ombreira arredondada, rente ao ombro.
        esfera(f"Ombro.{lado}", f"UpperArm.{lado}", (s * 0.56, -0.02, 1.74), 0.28, PLACA, (1.0, 1.1, 0.5), (0, -30 * s, 0))
        # Rosto: órbitas fundas com olhos de vento acesos e sobrancelhas de arenito caídas para dentro (cara de
        # bravo: é territorial).
        esfera(f"Orbita.{lado}", "Head", (s * 0.11, -0.41, 1.96), 0.08, OCO, (1.25, 0.55, 0.85))
        esfera(f"Olho.{lado}", "Head", (s * 0.11, -0.45, 1.96), 0.05, VENTO_FORTE, (1.2, 0.6, 0.8), brilho=0.7)
        esfera(f"Sobrancelha.{lado}", "Head", (s * 0.12, -0.42, 2.06), 0.10, PLACA_ESCURA, (1.35, 0.8, 0.32),
            (-20, s * 22, 0))
        # Bracelete de arenito no pulso, onde o braço engrossa.
        esfera(f"Bracelete.{lado}", f"Forearm.{lado}", (s * 0.75, -0.11, 0.90), 0.29, PLACA_ESCURA, (1.06, 1.06, 0.45))
        # Crista lateral de duna, varrida pelo vento para trás do ombro.
        cone(f"CristaLado.{lado}", "Chest", (s * 0.30, 0.18, 1.66), (s * 0.58, 0.66, 2.04), 0.20, PLACA, AREIA_CLARA,
            0.30, lamina=(0, -1, 0.4))
        # Dedos grossos de areia compactada.
        for i, dx in enumerate((-0.12, 0.0, 0.12)):
            esfera(f"Dedo{i}.{lado}", f"Hand.{lado}", (s * 0.78 + dx, -0.28, 0.50), 0.09, AREIA_ESCURA, (1.0, 1.3, 1.0))
    # Aba de arenito sobre os olhos, encostada na testa.
    esfera("Aba", "Head", (0, -0.26, 2.06), 0.18, PLACA, (1.2, 1.0, 0.35), (-25, 0, 0))
    # Boca: um rasgo escuro largo.
    esfera("Boca", "Head", (0, -0.42, 1.85), 0.065, OCO, (2.0, 0.6, 0.35))
    # Crista de duna nas costas: a silhueta de uma duna com a crista varrida pelo vento, que nenhum outro tem.
    esfera("Crista", "Chest", (0, 0.36, 1.92), 0.30, PLACA, (0.40, 1.25, 0.80), (-32, 0, 0))
    cone("CristaPonta", "Chest", (0, 0.50, 2.08), (0, 0.86, 2.26), 0.13, PLACA, AREIA_CLARA, 0.35, lamina=(1, 0, 0))
    # Pedra de vento no peito (o elemento Tempestade), num engaste de arenito.
    esfera("Engaste", "Chest", (0, -0.40, 1.50), 0.13, PLACA_ESCURA, (1.0, 0.45, 1.0))
    esfera("PedraVento", "Chest", (0, -0.45, 1.50), 0.08, VENTO_FORTE, (1.0, 0.6, 1.0), brilho=0.6)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def _agachar_b(a, k):
    """Bípede: dobra as duas pernas (k de 0 a 1) para o corpo descer sem os pés afundarem."""
    return {"Thigh.L": [(a.X, -50 * k)], "Thigh.R": [(a.X, -50 * k)], "Shin.L": [(a.X, 85 * k)],
        "Shin.R": [(a.X, 85 * k)], "Foot.L": [(a.X, -35 * k)], "Foot.R": [(a.X, -35 * k)], "Hips_loc": (0, 0, -0.22 * k)}


def clipe_015(t, a):
    # Areia Movediça (área): afunda os joelhos e mexe a areia com os dois braços em círculos (0-0,5), bate as duas
    # mãos no chão (0,5) e fica afundado até a areia assentar.
    if t < 0.5:
        k = a.suave(t / 0.25)
        f = t / 0.5 * 2 * math.tau
        return a.pesar(a.mescla(_agachar_b(a, 0.8), {
            "Chest": [(a.X, 22), (a.Z, 10 * math.sin(f))], "Spine": [(a.Z, 6 * math.sin(f))],
            "UpperArm.L": [(a.X, -50 + 20 * math.cos(f)), (a.Y, -30 - 20 * math.sin(f))],
            "UpperArm.R": [(a.X, -50 + 20 * math.cos(f + math.pi)), (a.Y, 30 + 20 * math.sin(f + math.pi))],
            "Forearm.L": [(a.X, -30)], "Forearm.R": [(a.X, -30)],
        }), k)
    bate = a.mescla(_agachar_b(a, 1.0), {
        "Chest": [(a.X, 40)], "Head": [(a.X, -20)], "UpperArm.L": [(a.X, -30), (a.Y, -14)],
        "UpperArm.R": [(a.X, -30), (a.Y, 14)], "Forearm.L": [(a.X, -6)], "Forearm.R": [(a.X, -6)],
    })
    return a.pesar(bate, 1 - a.suave((t - 0.62) / 0.38))


def clipe_016(t, a):
    # Duna Rolante (investida): se enrola numa bola de areia (0-0,5), rola duas voltas para a frente (0,5-0,86) e se
    # desenrola em pé (0,86-1).
    bola = a.mescla(_agachar_b(a, 1.0), {
        "Thigh.L": [(a.X, -95)], "Thigh.R": [(a.X, -95)], "Shin.L": [(a.X, 125)], "Shin.R": [(a.X, 125)],
        "Spine": [(a.X, 34)], "Chest": [(a.X, 38)], "Neck": [(a.X, 20)], "Head": [(a.X, 18)],
        "UpperArm.L": [(a.X, -50), (a.Y, 20)], "UpperArm.R": [(a.X, -50), (a.Y, -20)],
        "Forearm.L": [(a.X, -100)], "Forearm.R": [(a.X, -100)], "Hips_loc": (0, 0, -0.30),
    })
    if t < 0.5:
        return a.pesar(bola, a.suave(t / 0.4))
    if t < 0.86:
        u = a.suave((t - 0.5) / 0.36)
        return a.mescla(bola, {"Hips": [(a.X, 720 * u)]})
    return a.pesar(bola, 1 - a.suave((t - 0.86) / 0.14))


CLIPES = {"clipe_015": (36, clipe_015), "clipe_016": (30, clipe_016)}
