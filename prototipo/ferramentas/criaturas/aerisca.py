"""Aerisca: ave de rapina das dunas que caça planando nas correntes quentes (Areia, Tempestade + Pedra).

Ficha: design/conteudo/criaturas-modelos.md. Esqueleto de ave. Ela voa sempre (o jogo a mantém a 1,6 m do chão),
então a pose de repouso já é a de planar: corpo inclinado, asas abertas e pernas recolhidas sob a cauda. As asas são
os ossos dos braços, e a superfície de cada asa é uma folha contínua que dobra com eles (duas camadas: as penas
grandes, de borda recortada, e as coberteiras claras por cima). A cauda é um leque.
"""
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
        (f"cotovelo.{lado}", (s * 0.58, -0.16, 1.00), 0.065, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.98, -0.20, 1.02), 0.045, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 1.10, -0.16, 1.01), 0.04, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 1.34, -0.04, 0.98), 0.03, f"pata_d.{lado}"),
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
    """Dorso dourado, peito e barriga creme, cabeça clara com o alto dourado, tarsos amarelos, braço da asa escuro."""
    base = osso.split(".")[0]
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        return CREME if n.z < -0.15 else DOURADO
    if osso == "Head":
        return CREME if n.z < 0.25 else DOURADO
    if base in ("Shin", "Foot", "Toe"):
        return BICO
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
        # Crista de penas atrás da cabeça.
        cone(f"Crista.{lado}", "Head", (s * 0.05, -0.52, 1.22), (s * 0.10, -0.30, 1.28), 0.05, DOURADO, TEMPESTADE, 0.25,
            lamina=(0, 0, 1))
        # Garras fechadas: três para a frente e uma para trás, curvadas para baixo.
        pe = P[f"dedos_t.{lado}"]
        for i, dx in enumerate((-0.04, 0.0, 0.04)):
            cone(f"Garra{i}.{lado}", f"Toe.{lado}", pe + Vector((dx, -0.02, 0.01)), pe + Vector((dx * 1.4, 0.04, -0.10)), 0.02,
                GARRA, PRETO, segmentos=6)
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
