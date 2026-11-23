"""Cinzalar: serpe vulcânica que mergulha do céu envolta em brasas (Cinzas, Brasa + Tempestade).

Ficha: design/conteudo/criaturas-modelos.md. Esqueleto de serpente alada. Ela voa sempre, e a pose de repouso é um S
na vertical, como um dragão oriental: a cabeça no alto e à frente, o corpo desce para trás e a cauda longa (9 ossos)
sobe na ponta. As asas são de membrana contínua (uma folha que dobra com os ossos do braço), com os dedos marcados.
"""
import math

from mathutils import Vector

NOME = "Cinzalar"
CORPO = "serpente"

# Paleta (sRGB). O vermelho-brasa é a cor do Cinzalar de primitivas; o laranja, a cor_detalhe dele.
ESCAMA = (0.77, 0.23, 0.14)
ESCAMA_ESCURA = (0.30, 0.10, 0.09)
VENTRE = (1.00, 0.70, 0.28)
MEMBRANA = (0.50, 0.12, 0.09)
MEMBRANA_BORDA = (0.95, 0.42, 0.10)
BRASA = (1.00, 0.52, 0.12)
BRASA_CLARA = (1.00, 0.84, 0.36)
CHIFRE = (0.18, 0.13, 0.12)
PRETO = (0.04, 0.03, 0.03)

# O S do corpo, no plano de perfil (y para trás, z para cima).
NOS = [
    ("bacia", (0, 0.06, 0.78), 0.150, None),
    ("lombo", (0, -0.14, 0.94), 0.165, "bacia"),
    ("peito", (0, -0.28, 1.16), 0.180, "lombo"),
    ("cernelha", (0, -0.36, 1.38), 0.150, "peito"),
    ("pescoco", (0, -0.48, 1.58), 0.115, "cernelha"),
    ("cabeca", (0, -0.66, 1.70), 0.140, "pescoco"),
    ("focinho", (0, -0.86, 1.66), 0.095, "cabeca"),
    ("nariz", (0, -0.98, 1.62), 0.055, "focinho"),
    ("cauda0", (0, 0.30, 0.68), 0.135, "bacia"),
    ("cauda1", (0, 0.56, 0.63), 0.120, "cauda0"),
    ("cauda2", (0, 0.82, 0.64), 0.105, "cauda1"),
    ("cauda3", (0, 1.06, 0.72), 0.090, "cauda2"),
    ("cauda4", (0, 1.26, 0.86), 0.075, "cauda3"),
    ("cauda5", (0, 1.40, 1.04), 0.062, "cauda4"),
    ("cauda6", (0, 1.47, 1.24), 0.050, "cauda5"),
    ("cauda7", (0, 1.46, 1.43), 0.040, "cauda6"),
    ("cauda8", (0, 1.38, 1.59), 0.032, "cauda7"),
    ("cauda9", (0, 1.25, 1.69), 0.024, "cauda8"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Asas grandes de membrana: braço curto, antebraço e dedo longos.
        (f"ombro.{lado}", (s * 0.15, -0.28, 1.26), 0.080, "peito"),
        (f"cotovelo.{lado}", (s * 0.52, -0.22, 1.52), 0.055, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.98, -0.14, 1.60), 0.042, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 1.12, -0.08, 1.57), 0.034, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 1.42, 0.06, 1.46), 0.022, f"pata_d.{lado}"),
    ]


def pintar(osso, p, n, P):
    """Escamas vermelhas com anéis escuros ao longo do corpo, ventre laranja aceso e a ponta da cauda em brasa."""
    base = osso.split(".")[0]
    if base in ("UpperArm", "Forearm", "Hand"):
        return ESCAMA_ESCURA
    if osso == "Head":
        return ESCAMA_ESCURA if n.z > 0.4 else ESCAMA
    if osso.startswith("Tail") and int(osso[4:]) >= 8:
        return BRASA, 0.8
    # Ventre: o lado de dentro das curvas do S (para a frente no tronco, para baixo na cauda).
    if (osso in ("Hips", "Spine", "Chest", "Neck") and n.y < -0.45) or (osso.startswith("Tail") and n.z < -0.45):
        return VENTRE, 0.35
    if ((p.y + p.z) * 5.0) % 1.0 < 0.16:
        return ESCAMA_ESCURA
    return ESCAMA


def pecas(cone, esfera, P, caixa, folha):
    for lado, s in (("L", 1.0), ("R", -1.0)):
        ombro, cotovelo, pulso, mao, dedo = (P[f"{n}.{lado}"] for n in ("ombro", "cotovelo", "pulso", "pata_d", "dedos_d"))
        # Pontas dos dedos da asa, na borda de trás (a membrana estica entre elas, em arcos).
        dedo2 = Vector((s * 1.16, 0.44, 1.34))
        dedo3 = Vector((s * 0.80, 0.56, 1.20))
        raiz = Vector((s * 0.12, -0.04, 1.00))  # onde a membrana prende no corpo
        meio = cotovelo.lerp(pulso, 0.5)
        frente = [(ombro, f"UpperArm.{lado}"), (cotovelo, f"UpperArm.{lado}"), (meio, f"Forearm.{lado}"),
            (pulso, f"Forearm.{lado}"), (mao, f"Hand.{lado}"), (dedo, f"Hand.{lado}")]
        tras = [(raiz, "Spine"), (raiz.lerp(dedo3, 0.55) + Vector((0, -0.06, 0.02)), f"UpperArm.{lado}"),
            (dedo3, f"Forearm.{lado}"), (dedo3.lerp(dedo2, 0.5) + Vector((0, -0.08, 0.02)), f"Forearm.{lado}"),
            (dedo2, f"Hand.{lado}"), (dedo + Vector((-s * 0.02, 0.03, -0.01)), f"Hand.{lado}")]
        folha(f"Membrana.{lado}", frente, tras, MEMBRANA, MEMBRANA_BORDA, brilho=0.12)
        # Dedos da asa: hastes escuras do punho até as pontas, por cima da membrana.
        for i, (ponta, osso) in enumerate(((dedo2, f"Hand.{lado}"), (dedo3, f"Forearm.{lado}"))):
            cone(f"Dedo{i}.{lado}", osso, pulso + Vector((0, 0, 0.012)), ponta + Vector((0, 0, 0.012)), 0.022, ESCAMA_ESCURA,
                CHIFRE, segmentos=6, ancorado=False)
        # Garra na dobra da asa.
        cone(f"GarraAsa.{lado}", f"Hand.{lado}", pulso, pulso + Vector((s * 0.04, -0.12, 0.06)), 0.026, CHIFRE, PRETO,
            segmentos=6, ancorado=False)
        # Chifres para trás e olhos em brasa.
        cone(f"Chifre.{lado}", "Head", (s * 0.08, -0.62, 1.80), (s * 0.17, -0.34, 1.96), 0.05, CHIFRE, BRASA, brilho=0.3)
        esfera(f"Olho.{lado}", "Head", (s * 0.085, -0.79, 1.74), 0.03, BRASA_CLARA, (1.3, 0.7, 0.8), brilho=1.0)
    # Crista de brasa nas costas (o lado de fora da curva): do pescoço à cauda, cada vez menor.
    costas = [("Neck", "pescoco", (0, 0.5, 0.6)), ("Chest", "cernelha", (0, 0.9, 0.3)), ("Chest", "peito", (0, 1.0, 0.0)),
        ("Spine", "lombo", (0, 0.8, 0.5)), ("Hips", "bacia", (0, 0.5, 0.8)), ("Tail1", "cauda0", (0, 0.2, 1.0)),
        ("Tail2", "cauda1", (0, 0.0, 1.0)), ("Tail3", "cauda2", (0, -0.2, 1.0)), ("Tail4", "cauda3", (0, -0.5, 0.8)),
        ("Tail5", "cauda4", (0, -0.8, 0.5))]
    for i, (osso, no, fora) in enumerate(costas):
        direcao = Vector(fora).normalized()
        altura = 0.20 - i * 0.012
        cone(f"Crista{i}", osso, P[no], P[no] + direcao * (altura + 0.12) + Vector((0, 0.05, 0)), 0.05, BRASA, BRASA_CLARA,
            0.3, brilho=0.5, lamina=(1, 0, 0))
    # Ponta da cauda: chama em leque.
    ponta = P["cauda9"]
    for i, (dx, dz) in enumerate(((0.0, 0.16), (0.08, 0.10), (-0.08, 0.10))):
        cone(f"ChamaCauda{i}", "Tail9", ponta + Vector((0, 0.03, -0.03)), ponta + Vector((dx, -0.16, dz)), 0.05, BRASA,
            BRASA_CLARA, brilho=1.0, ancorado=False)

# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_011(t, a):
    # Mergulho em Brasa (salto): sobe com as asas no alto e enrola a cauda (0-0,5), cai de bico em espiral com as
    # asas fechadas (0,5-0,89) e abre as asas no impacto (0,89-1).
    alto = a.mescla(a.serpentear(0, 0, 0, 0.4, 7), a.bater(0, 0, 52), {
        "Hips": [(a.X, -24)], "Neck": [(a.X, -14)], "Head": [(a.X, 26)], "Hips_loc": (0, 0, 0.24),
    })
    if t < 0.5:
        k = a.suave(t / 0.45)
        return a.mescla(a.pesar(alto, k), a.bater(t * math.tau * 4, 10 * k, 0))
    if t < 0.89:
        u = (t - 0.5) / 0.39
        espiral = a.mescla(a.serpentear(0, 0, 0, 0.4, -3), a.bater(0, 0, 8, 16, 46), {
            "Hips": [(a.Y, 360 * a.suave(u)), (a.X, 54)], "Neck": [(a.X, -18)], "Head": [(a.X, -22)],
        })
        return a.transicao(alto, espiral, a.suave(u / 0.2))
    impacto = a.mescla(a.serpentear(0, 0, 0, 0.4, 4), a.bater(0, 0, 34, 0, -18), {
        "Hips": [(a.X, -18)], "Neck": [(a.X, 10)], "Head": [(a.X, 10)], "Hips_loc": (0, 0, -0.10),
    })
    return a.pesar(impacto, 1 - a.suave((t - 0.92) / 0.08))


def clipe_012(t, a):
    # Pena Cadente (projétil): ergue as asas e as sacode, soltando brasas (0-0,5), dá uma batida forte para a frente
    # que lança a pena (0,5-0,68) e volta a pairar.
    if t < 0.5:
        k = a.suave(t / 0.35)
        return a.mescla(a.serpentear(t * math.tau, 6, 2, 0.4, 3 * k), a.bater(t * math.tau * 8, 9 * k, 46 * k), {
            "Hips": [(a.X, -14 * k)], "Neck": [(a.X, -12 * k)], "Head": [(a.X, 12 * k)],
        })
    u = a.suave((t - 0.5) / 0.18)
    golpe = a.mescla(a.serpentear(0, 0, 0, 0.4, 3), a.bater(0, 0, 46 - 66 * u, 0, -40 * u), {
        "Hips": [(a.X, -14 + 20 * u)], "Neck": [(a.X, -12 + 22 * u)], "Head": [(a.X, 12 - 20 * u)],
    })
    return a.pesar(golpe, 1 - a.suave((t - 0.68) / 0.32))


CLIPES = {"clipe_011": (36, clipe_011), "clipe_012": (24, clipe_012)}
