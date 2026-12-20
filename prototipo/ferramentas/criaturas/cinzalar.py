"""Cinzalar: serpe vulcânica que mergulha do céu envolta em brasas (Cinzas, Brasa + Tempestade).

Ficha: design/conteudo/criaturas-modelos.md. Esqueleto de serpente alada. Ela voa sempre, e a pose de repouso é um S
na vertical, como um dragão oriental: a cabeça no alto e à frente, o corpo desce para trás e a cauda longa (9 ossos)
sobe na ponta. As asas são de membrana contínua (uma folha que dobra com os ossos do braço), com os dedos marcados.
Refeita em 2026-12-19 (frente H2a): a membrana virou três painéis (do corpo ao último dedo e entre os dedos), sem a
face torta que aparecia preta; dorso de cinza escura com rachaduras de brasa e ventre em placas acesas; cabeça de
dragão com sobrancelha, quatro chifres, dentes e dois bigodes de chama; crista de labaredas (por fora brasa, por dentro
clara) da nuca à cauda; chama da cauda maior, com miolo claro.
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
CINZA = (0.26, 0.22, 0.22)
DENTE = (0.98, 0.92, 0.80)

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


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _racha(p):
    """Rachaduras de brasa na cinza do dorso."""
    return abs(math.sin(p.y * 10.0 + 2.2 * math.sin(p.x * 9.0 + p.z * 7.0))) < 0.09


def pintar(osso, p, n, P):
    """Escamas vermelhas nos flancos, dorso de cinza escura com rachaduras de brasa, ventre em placas acesas e a ponta
    da cauda em brasa."""
    base = osso.split(".")[0]
    if base in ("UpperArm", "Forearm", "Hand"):
        return ESCAMA_ESCURA
    if osso == "Head":
        if n.z > 0.45:
            return CINZA
        return ESCAMA if n.z > -0.35 else VENTRE
    if osso.startswith("Tail") and int(osso[4:]) >= 8:
        return BRASA, 0.8
    # Ventre: o lado de dentro das curvas do S (para a frente no tronco, para baixo na cauda), em placas.
    ventre = (osso in ("Hips", "Spine", "Chest", "Neck") and n.y < -0.45) or (osso.startswith("Tail") and n.z < -0.45)
    if ventre:
        if ((p.y + p.z) * 9.0) % 1.0 < 0.2:
            return mistura(VENTRE, ESCAMA, 0.5), 0.1  # junta entre as placas
        return VENTRE, 0.35
    # Dorso (o lado de fora das curvas): cinza escura com rachaduras de brasa.
    dorso = (osso in ("Hips", "Spine", "Chest", "Neck") and n.y > 0.35) or (osso.startswith("Tail") and n.z > 0.4)
    if dorso:
        return (BRASA, 0.7) if _racha(p) else CINZA
    if ((p.y + p.z) * 5.0) % 1.0 < 0.16:
        return ESCAMA_ESCURA
    return ESCAMA


def _chama(cone, nome, osso, base, ponta, raio, brilho=0.6, miolo=True):
    """Labareda: cone achatado de brasa com um miolo claro mais curto."""
    base, ponta = Vector(base), Vector(ponta)
    cone(nome, osso, base, ponta, raio, BRASA, BRASA_CLARA, 0.3, brilho=brilho, lamina=(1, 0, 0), ancorado=False)
    if not miolo:
        return
    cone(nome + "Miolo", osso, base, base.lerp(ponta, 0.6), raio * 0.6, BRASA_CLARA, (1.0, 0.95, 0.7), 0.5,
        brilho=1.0, lamina=(1, 0, 0), ancorado=False)


def _raio(a, b, n):
    return [a.lerp(b, i / (n - 1)) for i in range(n)]


def pecas(cone, esfera, P, caixa, folha):
    for lado, s in (("L", 1.0), ("R", -1.0)):
        ombro, cotovelo, pulso, mao, dedo = (P[f"{n}.{lado}"] for n in ("ombro", "cotovelo", "pulso", "pata_d", "dedos_d"))
        # Pontas dos dedos da asa, na borda de trás.
        dedo2 = Vector((s * 1.16, 0.44, 1.34))
        dedo3 = Vector((s * 0.80, 0.56, 1.20))
        raiz = Vector((s * 0.12, -0.04, 1.00))  # onde a membrana prende no corpo
        # Painel de dentro: do braço até o último dedo, preso no corpo.
        meio = cotovelo.lerp(pulso, 0.5)
        frente = [(ombro, f"UpperArm.{lado}"), (cotovelo, f"UpperArm.{lado}"), (meio, f"Forearm.{lado}"),
            (pulso, f"Forearm.{lado}")]
        tras = [(raiz, "Spine"), (raiz.lerp(dedo3, 0.45) + Vector((0, -0.10, 0.02)), f"UpperArm.{lado}"),
            (raiz.lerp(dedo3, 0.8) + Vector((0, -0.04, 0.01)), f"Forearm.{lado}"), (dedo3, f"Forearm.{lado}")]
        folha(f"Membrana.{lado}", frente, tras, MEMBRANA, MEMBRANA_BORDA, espessura=0.07)
        # Painéis entre os dedos: leques que saem do punho (cada um com quatro trechos, sem quadriláteros tortos).
        for j, (a, osso_a, b, osso_b, cores) in enumerate(((dedo3, f"Forearm.{lado}", dedo2, f"Hand.{lado}",
                (MEMBRANA_BORDA, MEMBRANA)), (dedo2, f"Hand.{lado}", dedo, f"Hand.{lado}", (MEMBRANA, MEMBRANA_BORDA)))):
            pa, pb = _raio(pulso, a, 4), _raio(pulso, b, 4)
            folha(f"Membrana{j + 1}.{lado}", [(p, osso_a if i else f"Forearm.{lado}") for i, p in enumerate(pa)],
                [(p, osso_b if i else f"Forearm.{lado}") for i, p in enumerate(pb)], cores[0], cores[1])
        # Dedos da asa: hastes escuras do punho até as pontas, por cima da membrana.
        for i, (ponta, osso) in enumerate(((dedo2, f"Hand.{lado}"), (dedo3, f"Forearm.{lado}"))):
            cone(f"Dedo{i}.{lado}", osso, pulso + Vector((0, 0, 0.012)), ponta + Vector((0, 0, 0.012)), 0.022, ESCAMA_ESCURA,
                CHIFRE, segmentos=6, ancorado=False)
        # Garra na dobra da asa.
        cone(f"GarraAsa.{lado}", f"Hand.{lado}", pulso, pulso + Vector((s * 0.04, -0.14, 0.07)), 0.03, CHIFRE, PRETO,
            segmentos=6, ancorado=False)
        # Chifres: um grande varrido para trás e um menor embaixo; sobrancelha; olhos em brasa com pupila em fenda.
        cone(f"Chifre.{lado}", "Head", (s * 0.08, -0.62, 1.80), (s * 0.18, -0.30, 1.98), 0.055, CHIFRE, BRASA, brilho=0.3)
        cone(f"Chifre2.{lado}", "Head", (s * 0.11, -0.62, 1.72), (s * 0.24, -0.40, 1.74), 0.035, CHIFRE, BRASA, brilho=0.3)
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.03, -0.82, 1.79), (s * 0.13, -0.70, 1.80), 0.03, CINZA, CHIFRE, 0.55,
            segmentos=6, lamina=(0, 0.2, 1), ancorado=False)
        esfera(f"Olho.{lado}", "Head", (s * 0.085, -0.79, 1.74), 0.032, BRASA_CLARA, (1.3, 0.7, 0.8), brilho=1.0)
        esfera(f"Pupila.{lado}", "Head", (s * 0.10, -0.81, 1.742), 0.014, PRETO, (0.6, 0.5, 1.3))
        # Dentes na beira da boca e bigodes de chama saindo do focinho.
        for i, y in enumerate((-0.84, -0.90, -0.96)):
            x = s * (0.065 - 0.012 * i)
            cone(f"Dente{i}.{lado}", "Head", (x, y, 1.62), (x, y - 0.005, 1.58), 0.012, DENTE, DENTE, segmentos=5,
                ancorado=False)
        cone(f"Bigode.{lado}", "Head", (s * 0.05, -0.97, 1.64), (s * 0.30, -0.70, 1.48), 0.016, BRASA, BRASA_CLARA,
            segmentos=5, afinar=0.2, brilho=0.8, ancorado=False)
    # Crista de labaredas nas costas (o lado de fora da curva): da nuca à cauda, cada vez menor.
    costas = [("Neck", "pescoco", (0, 0.5, 0.6)), ("Chest", "cernelha", (0, 0.9, 0.3)), ("Chest", "peito", (0, 1.0, 0.0)),
        ("Spine", "lombo", (0, 0.8, 0.5)), ("Hips", "bacia", (0, 0.5, 0.8)), ("Tail1", "cauda0", (0, 0.2, 1.0)),
        ("Tail2", "cauda1", (0, 0.0, 1.0)), ("Tail3", "cauda2", (0, -0.2, 1.0)), ("Tail4", "cauda3", (0, -0.5, 0.8)),
        ("Tail5", "cauda4", (0, -0.8, 0.5))]
    for i, (osso, no, fora) in enumerate(costas):
        direcao = Vector(fora).normalized()
        altura = 0.22 - i * 0.012
        _chama(cone, f"Crista{i}", osso, P[no], P[no] + direcao * (altura + 0.12) + Vector((0, 0.06, 0)), 0.055,
            miolo=i < 6)
    # Ponta da cauda: chama em leque, com o miolo claro.
    ponta = P["cauda9"]
    for i, (dx, dz) in enumerate(((0.0, 0.24), (0.12, 0.14), (-0.12, 0.14))):
        cone(f"ChamaCauda{i}", "Tail9", ponta + Vector((0, 0.03, -0.03)), ponta + Vector((dx, -0.22, dz)), 0.065, BRASA,
            BRASA_CLARA, brilho=1.0, ancorado=False)
    cone("ChamaCaudaMiolo", "Tail9", ponta + Vector((0, 0.0, 0.0)), ponta + Vector((0, -0.14, 0.16)), 0.04, BRASA_CLARA,
        (1.0, 0.95, 0.7), brilho=1.0, ancorado=False)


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
