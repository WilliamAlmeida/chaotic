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
# Refeitos em 2026-12-20 para o modelo novo do jogo (v2), em que a cauda pende em gancho sob a bacia (descanso novo de
# Tail1..Tail9, assets/criaturas/cinzalar/v2/build/00b_esqueleto.py): as chaves da cauda são relativas a esse descanso,
# então os clipes quase não dobram a cauda (só a onda do "parado" e o que a bacia leva) e ela não desce até o chão.
# Conferido com o menor z da malha por quadro no GLB do jogo.
def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


def _somar(*poses):
    """Junta poses: as rotações de cada osso em sequência e os deslocamentos do corpo somados."""
    saida, loc = {}, [0.0, 0.0, 0.0]
    for pose in poses:
        for nome, valor in pose.items():
            if nome == "Hips_loc":
                loc = [x + y for x, y in zip(loc, valor)]
            else:
                saida.setdefault(nome, []).extend(valor)
    saida["Hips_loc"] = tuple(loc)
    return saida


def _cauda_onda(a, t, amp=6.0, voltas=1):
    """Só a onda lateral leve da cauda (sem dobrar o gancho), que fecha o ciclo em t = 1."""
    return a.serpentear(t * math.tau * voltas, amp, 0, 0.4)


def clipe_011(t, a):
    # Mergulho em Brasa (salto): se encolhe no ar com as quatro asas no alto e a cabeça recolhida (0-0,5); em 0,5 dá
    # uma batida forte para baixo e sobe; vira de bico para baixo e cai girando como uma broca
    # (0,62-0,86), as asas varridas e niveladas; abre as asas no impacto e volta a pairar.
    prep = _curva(t, [(0.0, 0.0), (0.42, 1.0), (0.5, 1.0), (0.58, 0.0)])
    bate = _curva(t, [(0.46, 0.0), (0.54, 1.0), (0.6, 1.0), (0.68, 0.0)])
    cai = _curva(t, [(0.58, 0.0), (0.68, 1.0), (0.84, 1.0), (0.9, 0.0)])
    abre = _curva(t, [(0.84, 0.0), (0.9, 1.0), (0.94, 1.0), (1.0, 0.0)])
    gira = 360 * _curva(t, [(0.64, 0.0), (0.86, 1.0)])
    vibra = math.sin(t * math.tau * 5) * 8 * prep
    return _somar(
        {"Hips": [(a.Z, gira * cai)]},
        _cauda_onda(a, t, 6, 2),
        a.bater(0, 0, 54 * prep + vibra - 34 * bate - 8 * cai + 30 * abre, 10 * prep + 24 * cai,
            8 * prep + 46 * cai - 18 * abre),
        {"UpperArm.L": [(a.X, -56 * cai)], "UpperArm.R": [(a.X, -56 * cai)]},
        {"Hips": [(a.X, -18 * prep - 6 * bate + 64 * cai - 14 * abre)], "Chest": [(a.X, -6 * prep)],
            "Neck": [(a.X, -18 * prep - 14 * cai + 8 * abre)], "Head": [(a.X, 28 * prep - 22 * cai + 6 * abre)],
            "Hips_loc": (0, 0.04 * prep, -0.05 * prep + 0.10 * bate + 0.45 * cai - 0.06 * abre)},
    )


def clipe_012(t, a):
    # Pena Cadente (projétil): empina e arma as asas para cima e para trás, sacudindo as penas soltas (0-0,5); em 0,5
    # chicoteia as asas para a frente, na horizontal, lançando a pena, com o corpo indo junto; volta a pairar.
    arma = _curva(t, [(0.0, 0.0), (0.4, 1.0), (0.48, 1.0), (0.56, 0.0)])
    lanca = _curva(t, [(0.46, 0.0), (0.56, 1.0), (0.66, 1.0), (1.0, 0.0)])
    sacode = math.sin(t * math.tau * 8) * 6 * arma
    return _somar(
        _cauda_onda(a, t, 6),
        a.bater(0, 0, 52 * arma + sacode + 6 * lanca, 12 * arma, 34 * arma - 46 * lanca),
        {"Hips": [(a.X, -14 * arma + 14 * lanca)], "Chest": [(a.X, -8 * arma + 10 * lanca)],
            "Neck": [(a.X, -14 * arma + 18 * lanca)], "Head": [(a.X, 18 * arma - 22 * lanca)],
            "Hips_loc": (0, 0.06 * arma - 0.14 * lanca, 0.05 * arma)},
    )


def clipe_041(t, a):
    # Rajada de Cinzas (área): sobe batendo as asas cada vez mais forte e as ergue todas no alto, empinada, com a cabeça
    # para trás (0-0,5); em 0,5 desce as quatro numa batida só, enorme, até embaixo do corpo, a cabeça olhando o chão, e
    # a cinza em brasa se espalha em volta; segura tremendo e desce de volta.
    sobe = _curva(t, [(0.0, 0.0), (0.4, 1.0), (0.5, 1.0), (0.6, 0.6), (1.0, 0.0)])
    ergue = _curva(t, [(0.2, 0.0), (0.42, 1.0), (0.48, 1.0), (0.54, 0.0)])
    bate = _curva(t, [(0.46, 0.0), (0.54, 1.0), (0.74, 1.0), (1.0, 0.0)])
    voo = 24 * _curva(t, [(0.0, 0.3), (0.3, 1.0), (0.42, 0.0)])
    tremor = 4 * math.sin(t * 80) * _curva(t, [(0.52, 0.0), (0.56, 1.0), (0.72, 1.0), (0.78, 0.0)])
    return _somar(
        _cauda_onda(a, t, 6),
        a.bater(t * math.tau * 4, voo, 66 * ergue - 50 * bate + tremor, 4 * bate, 8 * ergue - 6 * bate),
        {"Hips": [(a.X, -16 * ergue + 4 * bate)], "Chest": [(a.X, -6 * ergue + 6 * bate + tremor)],
            "Neck": [(a.X, -16 * ergue + 10 * bate)], "Head": [(a.X, 20 * ergue + 16 * bate)],
            "Hips_loc": (0, 0.04 * ergue, 0.30 * sobe)},
    )


def clipe_042(t, a):
    # Cometa de Brasa (investida): recua enrolando o S, com as asas armadas para trás e a cabeça recolhida (0-0,5); em
    # 0,5 dispara deitada como um cometa, asas abertas varridas para trás e niveladas (o braço desfaz a inclinação do
    # corpo, senão as penas apontariam para cima) e a cauda atrás; no fim empina abrindo as asas para
    # frear e volta a pairar.
    arma = _curva(t, [(0.0, 0.0), (0.4, 1.0), (0.48, 1.0), (0.56, 0.0)])
    voa = _curva(t, [(0.48, 0.0), (0.56, 1.0), (0.82, 1.0), (0.9, 0.0)])
    freia = _curva(t, [(0.82, 0.0), (0.9, 1.0), (0.94, 1.0), (1.0, 0.0)])
    return _somar(
        _cauda_onda(a, t, 6, 2),
        a.bater(0, 0, 40 * arma - 4 * voa + 28 * freia, 10 * arma + 14 * voa, 30 * arma + 34 * voa - 16 * freia),
        {"UpperArm.L": [(a.X, -62 * voa)], "UpperArm.R": [(a.X, -62 * voa)]},
        {"Hips": [(a.X, -18 * arma + 70 * voa - 16 * freia)], "Chest": [(a.X, -10 * arma)],
            "Neck": [(a.X, -20 * arma - 18 * voa + 8 * freia)], "Head": [(a.X, 32 * arma - 40 * voa + 8 * freia)],
            "Hips_loc": (0, 0.10 * arma - 0.10 * voa, 0.05 * voa - 0.04 * freia)},
    )


def atacar(t, a):
    # Golpe básico (bote): recolhe o pescoço em S com as asas armadas no alto (0-0,45) e dá o bote para a frente e para
    # baixo em 0,5, com uma batida das asas empurrando o corpo; volta devagar.
    arma = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.44, 1.0), (0.52, 0.0)])
    bote = _curva(t, [(0.42, 0.0), (0.52, 1.0), (0.64, 1.0), (1.0, 0.0)])
    return _somar(
        _cauda_onda(a, t, 5),
        a.bater(0, 0, 34 * arma - 14 * bote, 10 * arma, 18 * arma - 22 * bote),
        {"Hips": [(a.X, -10 * arma + 16 * bote)], "Chest": [(a.X, -16 * arma + 18 * bote)],
            "Neck": [(a.X, -30 * arma + 28 * bote)], "Head": [(a.X, 40 * arma - 34 * bote)],
            "Hips_loc": (0, 0.08 * arma - 0.24 * bote, 0.04 * arma - 0.04 * bote)},
    )


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): as asas amolecem, o
    # corpo tomba para a frente, de barriga, e a cabeça deita no chão. Sem rolar de lado: assim as asas (as de cima e
    # as de baixo) ficam deitadas para os lados, nenhuma apontando para cima.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return _somar(
        a.serpentear(0, 0, 0, 0.4, -5 * k),
        a.bater(0, 0, -12 * k, 30 * k, 26 * k),
        {"UpperArm.L": [(a.X, -48 * k)], "UpperArm.R": [(a.X, -48 * k)],
            "Hips": [(a.X, 58 * k), (a.Y, 10 * k)], "Neck": [(a.X, -6 * k)], "Head": [(a.X, 10 * k)],
            "Hips_loc": (0, -0.10 * k, -0.26 * k)},
    )


CLIPES = {"clipe_011": (36, clipe_011), "clipe_012": (24, clipe_012), "clipe_041": (36, clipe_041),
    "clipe_042": (30, clipe_042)}
# Substitui clipes do corpo "serpente" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
