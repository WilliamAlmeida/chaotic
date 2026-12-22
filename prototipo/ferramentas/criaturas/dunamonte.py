"""Dunamonte: massa ambulante de placas arenosas, bípede robusto em forma de duna (Areia, Pedra + Tempestade).

Concept (docs/design-teralume.md §2): armadura de duna em camadas, peito largo, membros grossos e arredondados, placas
de arenito deslizando umas sobre as outras, dourado apagado e marrom. Ficha: design/conteudo/criaturas-modelos.md.
Silhueta pensada para não confundir com o Talhuno nem com o Braseonte: base larga e ombros caídos (um monte de areia
de pé), corpo arredondado sem arestas e placas curvas sobrepostas como escamas.
"""
import math

from passada import Ciclo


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


def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _bola(a, k=1.0):
    """Enrolado no casco: joelhos no peito, tronco e cabeça dobrados, braços cruzados à frente."""
    return a.pesar(a.mescla(_agachar_b(a, 1.0), {
        "Thigh.L": [(a.X, -95)], "Thigh.R": [(a.X, -95)], "Shin.L": [(a.X, 125)], "Shin.R": [(a.X, 125)],
        "Spine": [(a.X, 34)], "Chest": [(a.X, 38)], "Neck": [(a.X, 20)], "Head": [(a.X, 18)],
        "UpperArm.L": [(a.X, -50), (a.Y, 20)], "UpperArm.R": [(a.X, -50), (a.Y, -20)],
        "Forearm.L": [(a.X, -100)], "Forearm.R": [(a.X, -100)], "Hips_loc": (0, 0, -0.30),
    }), k)


def clipe_015(t, a):
    # Areia Movediça (área): agacha erguendo os dois punhos bem acima da cabeça, com o tronco para trás (0-0,5);
    # em 0,5 desce o corpo todo e afunda os punhos no chão à frente; o corpo treme enquanto a areia afunda e volta.
    erguer = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.46, 1.0), (0.52, 0.0)])
    bater = _curva(t, [(0.44, 0.0), (0.52, 1.0), (0.78, 1.0), (1.0, 0.0)])
    tremor = 3.0 * math.sin(t * 90) * (1 - abs(t - 0.62) / 0.14) if 0.48 < t < 0.76 else 0.0
    agacha = max(erguer * 0.5, bater)
    pose = a.mescla(_agachar_b(a, 0.9 * agacha), {
        "Spine": [(a.X, -8 * erguer + 22 * bater)], "Chest": [(a.X, -14 * erguer + 32 * bater + tremor)],
        "Neck": [(a.X, 10 * erguer - 12 * bater)], "Head": [(a.X, -18 * erguer - 10 * bater)],
        "UpperArm.L": [(a.X, -165 * erguer - 75 * bater), (a.Y, -12 * erguer - 18 * bater)],
        "UpperArm.R": [(a.X, -165 * erguer - 75 * bater), (a.Y, 12 * erguer + 18 * bater)],
        "Forearm.L": [(a.X, -35 * erguer - 8 * bater)], "Forearm.R": [(a.X, -35 * erguer - 8 * bater)],
        "Hand.L": [(a.X, 25 * bater)], "Hand.R": [(a.X, 25 * bater)],
    })
    return pose


def clipe_016(t, a):
    # Duna Rolante (investida): recua o peso e ginga para trás (0-0,2), mergulha e se enrola na bola (0,2-0,5),
    # rola duas voltas e meia para a frente (0,5-0,86) quicando no chão, e se desenrola com um tranco (0,86-1).
    if t < 0.2:
        k = a.suave(t / 0.2)
        return a.mescla(_agachar_b(a, 0.5 * k), {
            "Spine": [(a.X, -10 * k)], "Chest": [(a.X, -12 * k)], "Head": [(a.X, -10 * k)],
            "UpperArm.L": [(a.X, 35 * k), (a.Y, -10 * k)], "UpperArm.R": [(a.X, 35 * k), (a.Y, 10 * k)],
            "Forearm.L": [(a.X, -40 * k)], "Forearm.R": [(a.X, -40 * k)],
        })
    if t < 0.5:
        return _bola(a, a.suave((t - 0.2) / 0.25))
    if t < 0.86:
        u = (t - 0.5) / 0.36
        quique = 0.10 * abs(math.sin(u * math.pi * 2.5))
        bola = _bola(a)
        # Rolando, o casco passa por baixo do corpo: a bacia fica mais alta para a bola não afundar no chão.
        bola["Hips_loc"] = (0, 0, -0.30 + 0.20 * math.sin(min(u * 8, 1.0) * math.pi / 2) + quique)
        return a.mescla(bola, {"Hips": [(a.X, 900 * a.suave(u))]})
    u = (t - 0.86) / 0.14
    k = 1 - a.suave(u)
    tranco = math.sin(u * math.pi) * 0.6
    return a.mescla(_bola(a, k), {"Chest": [(a.X, -14 * tranco)], "Head": [(a.X, -12 * tranco)],
        "UpperArm.L": [(a.Y, -30 * tranco)], "UpperArm.R": [(a.Y, 30 * tranco)]})


def clipe_031(t, a):
    # Pedra de Carapaça (projétil): leva a mão direita por cima do ombro até o casco e arranca uma placa (0-0,5),
    # gira o tronco e arremessa por cima da cabeça com um passo à frente (0,5), e volta.
    armar = _curva(t, [(0.0, 0.0), (0.32, 1.0), (0.46, 1.0), (0.54, 0.0)])
    lancar = _curva(t, [(0.44, 0.0), (0.56, 1.0), (0.72, 1.0), (1.0, 0.0)])
    puxao = 6.0 * math.sin(min(max((t - 0.32) / 0.14, 0.0), 1.0) * math.pi)
    return a.mescla(_agachar_b(a, 0.25 * armar + 0.35 * lancar), {
        "Spine": [(a.Z, 18 * armar - 22 * lancar), (a.X, -6 * armar + 14 * lancar)],
        "Chest": [(a.Z, 22 * armar - 28 * lancar), (a.X, -8 * armar + 16 * lancar + puxao)],
        "Head": [(a.Z, -20 * armar + 18 * lancar)],
        "UpperArm.R": [(a.X, -175 * armar - 70 * lancar), (a.Y, 25 * armar + 10 * lancar)],
        "Forearm.R": [(a.X, -115 * armar - 5 * lancar)], "Hand.R": [(a.X, -30 * armar + 20 * lancar)],
        "UpperArm.L": [(a.X, -55 * armar + 30 * lancar), (a.Y, -25 * armar - 20 * lancar)],
        "Forearm.L": [(a.X, -40 * armar)],
        "Thigh.L": [(a.X, -30 * lancar)], "Shin.L": [(a.X, 20 * lancar)],
        "Thigh.R": [(a.X, 18 * lancar)],
    })


def clipe_032(t, a):
    # Queda de Duna (salto): agacha fundo com os braços para trás (0-0,5), sobe enrolado no casco (0,5-0,8) e
    # cai sentado com os punhos abertos, o tranco do impacto passando pelo corpo (0,8), e se levanta.
    if t < 0.5:
        k = a.suave(t / 0.42)
        return a.mescla(_agachar_b(a, 1.0 * k), {
            "Chest": [(a.X, 26 * k)], "Spine": [(a.X, 10 * k)], "Head": [(a.X, -20 * k)],
            "UpperArm.L": [(a.X, 55 * k), (a.Y, -15 * k)], "UpperArm.R": [(a.X, 55 * k), (a.Y, 15 * k)],
            "Forearm.L": [(a.X, -20 * k)], "Forearm.R": [(a.X, -20 * k)],
        })
    if t < 0.8:
        return _bola(a, a.suave((t - 0.5) / 0.14))
    u = (t - 0.8) / 0.2
    impacto = 1 - a.suave(u)
    onda = math.sin(u * math.pi * 3) * (1 - u) * 6
    return a.mescla(_agachar_b(a, 1.0 * impacto), {
        "Chest": [(a.X, 20 * impacto + onda)], "Head": [(a.X, -14 * impacto)],
        "UpperArm.L": [(a.X, -60 * impacto), (a.Y, -55 * impacto)],
        "UpperArm.R": [(a.X, -60 * impacto), (a.Y, 55 * impacto)],
        "Forearm.L": [(a.X, -15 * impacto)], "Forearm.R": [(a.X, -15 * impacto)],
    })


def atacar(t, a):
    # Golpe básico: ergue os dois punhos juntos acima da cabeça (0-0,4), martela para baixo e à frente com o
    # tronco inteiro (0,4-0,55) e recolhe devagar, como um bicho pesado.
    erguer = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.44, 1.0), (0.54, 0.0)])
    bater = _curva(t, [(0.42, 0.0), (0.54, 1.0), (0.66, 1.0), (1.0, 0.0)])
    return a.mescla(_agachar_b(a, 0.3 * erguer + 0.45 * bater), {
        "Spine": [(a.X, -6 * erguer + 14 * bater)], "Chest": [(a.X, -12 * erguer + 26 * bater)],
        "Head": [(a.X, -14 * erguer - 6 * bater)],
        "UpperArm.L": [(a.X, -160 * erguer - 85 * bater), (a.Y, 14 * erguer + 10 * bater)],
        "UpperArm.R": [(a.X, -160 * erguer - 85 * bater), (a.Y, -14 * erguer - 10 * bater)],
        "Forearm.L": [(a.X, -60 * erguer - 20 * bater)], "Forearm.R": [(a.X, -60 * erguer - 20 * bater)],
        "Thigh.L": [(a.X, -18 * bater)], "Thigh.R": [(a.X, 10 * bater)],
    })


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): se recolhe no casco
    # e tomba de lado, braços e pernas guardados, sem membro apontando para cima.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    bola = _bola(a, k)
    # Braços colados ao corpo (sem abrir para o lado, senão o de cima aponta para o céu depois de tombar).
    return a.mescla(bola, {"Hips": [(a.Y, 80 * k)], "UpperArm.L": [(a.Y, -32 * k), (a.X, 20 * k)],
        "UpperArm.R": [(a.Y, 32 * k), (a.X, 20 * k)], "Hips_loc": (0, 0, -0.52 * k)})


CLIPES = {"clipe_015": (36, clipe_015), "clipe_016": (30, clipe_016), "clipe_031": (27, clipe_031),
    "clipe_032": (36, clipe_032)}
# Substitui clipes do corpo "bipede" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
# Pernas do andar e do correr, presas ao chão (passada.py). Mudou aqui: rode passada.py dunamonte para a cena.
PASSADA = {
    "andar": Ciclo(0.58, 0.52, {"TR": 0.25, "TL": 0.75},
        quadros=24, alto=0.510, desce=0.06, balanco=0.02, altura=0.11, giro=32),
    "correr": Ciclo(0.7, 0.27, {"TR": 0.25, "TL": 0.75},
        quadros=20, alto=0.635, desce=0.09, balanco=0.04, altura=0.18, giro=44),
}
