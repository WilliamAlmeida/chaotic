"""Aerisca: ave de rapina das dunas que caça planando nas correntes quentes (Areia, Tempestade + Pedra).

Ficha: design/conteudo/criaturas-modelos.md. Esqueleto de ave. Ela voa sempre (o jogo a mantém a 1,6 m do chão),
então a pose de repouso já é a de planar: corpo inclinado, asas abertas e pernas recolhidas sob a cauda. As asas são
os ossos dos braços, e a superfície de cada asa é uma folha contínua que dobra com eles (duas camadas: as penas
grandes, de borda recortada, e as coberteiras claras por cima). A cauda é um leque.
Refeita em 2026-12-19 (frente H2a): asa em três faixas (rêmiges douradas, faixa escura e coberteiras creme) com cinco
rêmiges primárias abertas como dedos e pontas azul-tempestade acesas; rosto de falcão (bochecha clara, "bigode" escuro
sob o olho, sobrancelha, bico amarelo com gancho de pedra); crista de penas com pontas de tempestade; peito creme
com pintas em gota; dorso escamado de penas; calças de penas nas coxas, tarsos com escamas e garras de pedra; leque
da cauda com faixa escura e ponta clara.
"""
import math

from mathutils import Vector

NOME = "Aerisca"
CORPO = "ave"

# Paleta (sRGB). O dourado é a cor da Aerisca de primitivas; o creme, a cor_detalhe dela.
DOURADO = (0.85, 0.64, 0.25)
DOURADO_ESCURO = (0.55, 0.38, 0.14)
CREME = (1.00, 0.95, 0.69)
PENA_ESCURA = (0.30, 0.21, 0.11)
TEMPESTADE = (0.42, 0.62, 0.86)
BICO = (0.98, 0.80, 0.30)
GARRA = (0.20, 0.16, 0.12)
PRETO = (0.04, 0.03, 0.02)
PEDRA = (0.46, 0.44, 0.42)
TEMPESTADE_CLARA = (0.62, 0.86, 1.00)

NOS = [
    ("bacia", (0, 0.28, 0.62), 0.17, None),
    ("lombo", (0, 0.08, 0.70), 0.20, "bacia"),
    ("peito", (0, -0.14, 0.80), 0.23, "lombo"),
    ("cernelha", (0, -0.32, 0.92), 0.18, "peito"),
    ("pescoco", (0, -0.46, 1.04), 0.12, "cernelha"),
    ("cabeca", (0, -0.58, 1.14), 0.135, "pescoco"),
    ("focinho", (0, -0.72, 1.12), 0.08, "cabeca"),
    ("nariz", (0, -0.79, 1.09), 0.045, "focinho"),
    ("cauda0", (0, 0.44, 0.56), 0.11, "bacia"),
    ("cauda1", (0, 0.58, 0.52), 0.09, "cauda0"),
    ("cauda2", (0, 0.70, 0.49), 0.07, "cauda1"),
    ("cauda3", (0, 0.82, 0.47), 0.055, "cauda2"),
    ("cauda4", (0, 0.92, 0.45), 0.04, "cauda3"),
    ("cauda5", (0, 1.00, 0.44), 0.03, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        # Asas abertas (pose de planar).
        (f"ombro.{lado}", (s * 0.20, -0.22, 0.94), 0.09, "peito"),
        (f"cotovelo.{lado}", (s * 0.58, -0.16, 1.04), 0.065, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.98, -0.20, 1.12), 0.045, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 1.10, -0.16, 1.14), 0.04, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 1.34, -0.04, 1.16), 0.03, f"pata_d.{lado}"),
        # Pernas recolhidas: coxa para a frente e para baixo, tarso dobrado para trás, garras fechadas.
        (f"quadril.{lado}", (s * 0.13, 0.22, 0.54), 0.10, "bacia"),
        (f"joelho.{lado}", (s * 0.15, 0.14, 0.44), 0.075, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.15, 0.34, 0.43), 0.04, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.15, 0.46, 0.41), 0.045, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.15, 0.54, 0.38), 0.03, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def pintar(osso, p, n, P):
    """Dorso dourado escamado de penas, peito creme com pintas em gota, rosto de falcão, tarsos amarelos com
    escamas, braço da asa escuro."""
    base = osso.split(".")[0]
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.z < -0.15:
            # Peito creme com pintas em gota (mais densas embaixo).
            gota = math.sin(p.x * 40.0) * math.sin(p.y * 30.0 + p.z * 26.0) > 0.6 and osso != "Neck"
            return mistura(CREME, DOURADO_ESCURO, 0.55) if gota else CREME
        escama = (p.y * 11.0 + 0.6 * abs(math.sin(p.x * 18.0))) % 1.0 < 0.22  # borda escura de cada pena
        return mistura(DOURADO, DOURADO_ESCURO, 0.6) if escama else DOURADO
    if osso == "Head":
        if n.z > 0.35:
            return DOURADO_ESCURO  # boné escuro
        bochecha = n.y < 0.2 and abs(n.x) > 0.25
        if bochecha and p.z < 1.13 and p.y < -0.56 and abs(abs(p.x) - 0.09) < 0.022:
            return PENA_ESCURA  # "bigode" de falcão sob o olho
        return CREME if n.z < 0.25 else DOURADO
    if base in ("Shin", "Foot", "Toe"):
        return mistura(BICO, DOURADO_ESCURO, 0.5) if (p.z * 40.0) % 1.0 < 0.2 else BICO
    if base in ("UpperArm", "Forearm", "Hand"):
        return DOURADO_ESCURO
    if osso.startswith("Tail"):
        return DOURADO_ESCURO
    return DOURADO


def _asa(P, lado, s, corda, recorte, avanco=0.0, subir=0.0):
    """Bordas da asa: a da frente segue os ossos; a de trás fica uma `corda` atrás, mais curta na ponta, com a borda
    recortada em penas (`recorte`). Devolve (frente, tras) para a folha."""
    trechos = [(f"ombro.{lado}", f"cotovelo.{lado}", f"UpperArm.{lado}"), (f"cotovelo.{lado}", f"pulso.{lado}", f"Forearm.{lado}"),
        (f"pulso.{lado}", f"dedos_d.{lado}", f"Hand.{lado}")]
    frente, tras = [], []
    total = len(trechos) * 4
    indice = 0
    for a, b, osso in trechos:
        for passo in range(4 if b != f"dedos_d.{lado}" else 5):
            k = indice / total  # 0 na raiz, 1 na ponta
            ponto = P[a].lerp(P[b], passo / 4) + Vector((0, -avanco, subir))
            comprimento = corda * (1.0 - 0.55 * k * k) * (1.0 - recorte * (indice % 2))
            direcao = Vector((s * 0.55 * k * k, 1.0, -0.10)).normalized()
            frente.append((ponto, osso))
            tras.append((ponto + direcao * comprimento, osso))
            indice += 1
    return frente, tras


def pecas(cone, esfera, P, caixa, folha):
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Penas grandes (rêmiges): douradas, escurecendo na borda de trás, recortadas.
        frente, tras = _asa(P, lado, s, 0.62, 0.16)
        folha(f"Remiges.{lado}", frente, tras, DOURADO, PENA_ESCURA)
        # Coberteiras: camada mais curta e clara por cima, com a borda azul-tempestade.
        frente, tras = _asa(P, lado, s, 0.30, 0.10, 0.02, 0.022)
        folha(f"Coberteiras.{lado}", frente, tras, CREME, TEMPESTADE)
        # Olhos de águia sob uma sobrancelha escura.
        esfera(f"Olho.{lado}", "Head", (s * 0.085, -0.66, 1.18), 0.03, BICO, brilho=0.4)
        esfera(f"Pupila.{lado}", "Head", (s * 0.097, -0.68, 1.182), 0.016, PRETO)
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.04, -0.66, 1.24), (s * 0.13, -0.58, 1.22), 0.03, DOURADO_ESCURO,
            PENA_ESCURA, 0.4)
        # Garras fechadas: três para a frente e uma para trás, curvadas para baixo.
        pe = P[f"dedos_t.{lado}"]
        for i, dx in enumerate((-0.04, 0.0, 0.04)):
            cone(f"Garra{i}.{lado}", f"Toe.{lado}", pe + Vector((dx, -0.02, 0.01)), pe + Vector((dx * 1.4, 0.04, -0.11)), 0.022,
                PEDRA, PRETO, segmentos=6)
        calcanhar = P[f"pata_t.{lado}"]
        cone(f"GarraTras.{lado}", f"Foot.{lado}", calcanhar, calcanhar + Vector((0, -0.05, -0.08)), 0.018, GARRA, PRETO,
            segmentos=6)
    # Bico curvo de rapina.
    cone("Bico", "Head", P["focinho"] + Vector((0, 0.0, 0.02)), P["nariz"] + Vector((0, -0.09, -0.07)), 0.06, BICO,
        PENA_ESCURA, segmentos=8)
    # Cauda em leque: uma folha larga com a borda recortada e a ponta azul-tempestade.
    raiz, fim = P["cauda2"], P["cauda5"]
    frente, tras = [], []
    for i in range(9):
        k = i / 8 - 0.5  # -0.5 a 0.5
        osso = "Tail3" if abs(k) > 0.2 else "Tail4"
        frente.append((raiz + Vector((k * 0.14, 0, 0.02)), "Tail2"))
        comprimento = 0.46 * (1.0 - 0.5 * k * k) * (1.0 - 0.12 * (i % 2))
        tras.append((fim + Vector((k * 0.70, comprimento - 0.24, -0.04)), osso))
    folha("LequeCauda", frente, tras, DOURADO, TEMPESTADE)
    # Faixa escura no meio da asa (entre as rêmiges e as coberteiras): asa listrada, como a de um falcão.
    for lado, s in (("L", 1.0), ("R", -1.0)):
        frente, tras = _asa(P, lado, s, 0.44, 0.12, 0.01, 0.011)
        folha(f"Faixa.{lado}", frente, tras, DOURADO_ESCURO, PENA_ESCURA)
        # Cinco rêmiges primárias abertas como dedos na ponta da asa, com a ponta de tempestade acesa.
        mao, ponta = P[f"pata_d.{lado}"], P[f"dedos_d.{lado}"]
        for i in range(5):
            k = i / 4
            base = mao.lerp(ponta, 0.25 + 0.75 * (1 - k)) + Vector((0, 0.03, -0.004))
            direcao = Vector((s * (1.0 - 0.55 * k), 0.15 + 0.85 * k, -0.06)).normalized()
            comprimento = 0.40 - 0.07 * k
            cone(f"Primaria{i}.{lado}", f"Hand.{lado}", base, base + direcao * comprimento, 0.055, DOURADO_ESCURO,
                TEMPESTADE_CLARA, 0.28, segmentos=6, afinar=0.25, brilho=0.25, lamina=(0, 0, 1), ancorado=False)
        # Calças de penas nas coxas, cobrindo o alto da perna.
        quadril, joelho = P[f"quadril.{lado}"], P[f"joelho.{lado}"]
        cone(f"Calca.{lado}", f"Thigh.{lado}", quadril + Vector((s * 0.02, -0.02, 0.04)), joelho + Vector((s * 0.03, 0.06, -0.06)),
            0.085, CREME, DOURADO, 0.8, segmentos=7, afinar=0.55)
        # Penas da crista: três por lado, cada vez mais curtas, com ponta de tempestade.
        for j, (dy, dz) in enumerate(((0.24, 0.05), (0.19, 0.0), (0.14, -0.05))):
            b = Vector((s * 0.05, -0.56 + 0.03 * j, 1.21 - 0.03 * j))
            cone(f"Crista{j}.{lado}", "Head", b, b + Vector((s * 0.07, dy, dz)), 0.06, DOURADO_ESCURO, TEMPESTADE, 0.4,
                segmentos=6, afinar=0.15, brilho=0.25, lamina=(0, -0.2, 1), ancorado=False)
        # Órbita escura atrás do olho (olhar de rapina).
        esfera(f"Orbita.{lado}", "Head", (s * 0.08, -0.65, 1.18), 0.04, PENA_ESCURA, (1.0, 1.0, 0.8))
    # Gancho de pedra na ponta do bico.
    cone("GanchoBico", "Head", P["nariz"] + Vector((0, -0.085, -0.055)), P["nariz"] + Vector((0, -0.07, -0.12)), 0.02, PEDRA,
        PRETO, segmentos=6, ancorado=False)
    # Faixa escura e ponta clara no leque da cauda.
    raiz, fim = P["cauda2"], P["cauda5"]
    frente, tras = [], []
    for i in range(9):
        k = i / 8 - 0.5
        osso = "Tail3" if abs(k) > 0.2 else "Tail4"
        comprimento = 0.46 * (1.0 - 0.5 * k * k) * (1.0 - 0.12 * (i % 2))
        frente.append((fim + Vector((k * 0.46, comprimento * 0.45 - 0.24, -0.032)), osso))
        tras.append((fim + Vector((k * 0.56, comprimento * 0.72 - 0.24, -0.034)), osso))
    folha("FaixaCauda", frente, tras, PENA_ESCURA, CREME)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------
def clipe_005(t, a):
    # Sobe com as asas no alto (0-0,32), fecha as asas e vira o bico para baixo (0,32-0,5), mergulha em flecha quase
    # até o chão (0,5-0,72), abre as garras no fim do mergulho e arremete para cima de asas abertas (0,72-1).
    alto = a.mescla(a.bater(0, 0, 58), a.garras(0.6), {
        "Hips": [(a.X, -38)], "Neck": [(a.X, 18)], "Head": [(a.X, 14)], "Hips_loc": (0, 0, 0.30),
    }, a.cauda(0, 0, -26))
    flecha = a.mescla(a.bater(0, 0, 8, 22, 52), a.garras(0.0), {
        "Hips": [(a.X, 46)], "Neck": [(a.X, -16)], "Head": [(a.X, -14)],
    }, a.cauda(0, 0, 8))
    if t < 0.32:
        return a.pesar(alto, a.suave(t / 0.32))
    if t < 0.5:
        return a.transicao(alto, a.mescla(flecha, {"Hips_loc": (0, 0, 0.22)}), a.suave((t - 0.32) / 0.18))
    if t < 0.72:
        k = (t - 0.5) / 0.22
        return a.mescla(flecha, a.garras(0.0, a.suave((k - 0.5) / 0.5)), {"Hips_loc": (0, 0, 0.22 - 0.72 * k)})
    arremete = a.mescla(a.bater(0, 0, 34, 0, -14), a.garras(0.2, 1.0), {
        "Hips": [(a.X, -34)], "Neck": [(a.X, 16)], "Head": [(a.X, 12)], "Hips_loc": (0, 0, -0.50),
    }, a.cauda(0, 0, -30))
    if t < 0.84:
        return a.transicao(a.mescla(flecha, a.garras(0.0, 1.0), {"Hips_loc": (0, 0, -0.50)}), arremete,
            a.suave((t - 0.72) / 0.12))
    return a.pesar(arremete, 1 - a.suave((t - 0.84) / 0.16))


def clipe_006(t, a):
    # Paira em pé e dá três batidas de asa para a frente, cada uma mais forte (0-0,5): a terceira fecha em t = 0,5 e
    # derruba os seixos. Depois abre as asas e volta a pairar.
    if t < 0.5:
        entra = a.suave(t / 0.08)
        f = t / 0.5 * 3 * math.tau - math.pi / 2  # três batidas terminando embaixo
        batida = int(t / 0.5 * 3)
        forca = (0.6, 0.8, 1.0)[min(batida, 2)]
        frente = max(0.0, -math.sin(f)) * forca  # 1 quando a asa está embaixo e à frente
        return a.pesar(a.mescla(a.bater(f + math.pi, 44 * forca, 14, 0, -18 - 34 * frente), a.garras(0.9), {
            "Hips": [(a.X, -46 + 12 * frente)], "Neck": [(a.X, 20 - 14 * frente)], "Head": [(a.X, 16 - 16 * frente)],
            "Hips_loc": (0, 0, 0.10 - 0.08 * frente),
        }, a.cauda(0, 0, -30 + 14 * frente)), entra)
    k = 1 - a.suave((t - 0.56) / 0.34)
    fim = a.mescla(a.bater(0, 0, -18, 0, -34), a.garras(0.9), {
        "Hips": [(a.X, -34)], "Neck": [(a.X, 6)], "Head": [(a.X, 0)], "Hips_loc": (0, 0, 0.02),
    }, a.cauda(0, 0, -16))
    return a.pesar(fim, k)


CLIPES = {"clipe_005": (30, clipe_005), "clipe_006": (36, clipe_006)}
