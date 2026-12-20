"""Fumarel: felino caçador das encostas de cinza, quadrúpede (Cinzas, Brasa + Pedra).

Ficha: design/conteudo/criaturas-modelos.md. "Some na fumaça e volta com as garras em brasa."
Silhueta (refeita em 2026-12-19, frente H2a; segunda passada no corpo): um gato grande de peito largo e cintura fina,
ombros e ancas marcados, patas grossas com dedos, gola de nuvens de fumaça em volta do pescoço e tufos nas bochechas, orelhas pontudas com o miolo em brasa, chifres curtos de obsidiana varridos para trás,
espinhos baixos de obsidiana no dorso, tufos de fumaça nos pulsos e na cauda, e a chama na ponta da cauda. O corpo é
cinza com listras de carvão (algumas com uma fresta de brasa acesa), barriga cor de cinza clara, máscara clara no
focinho, marcas de lágrima escuras sob os olhos e "meias" de carvão. Garras e presas em brasa.
"""
import math

from mathutils import Vector

NOME = "Fumarel"

# Paleta (sRGB). O cinza é a cor do Fumarel de primitivas; a brasa vem da cor_detalhe dele.
CINZA = (0.53, 0.51, 0.57)
CARVAO = (0.13, 0.12, 0.16)
CLARO = (0.70, 0.68, 0.72)
FUMACA = (0.50, 0.49, 0.56)
FUMACA_CLARA = (0.69, 0.68, 0.75)
OBSIDIANA = (0.10, 0.09, 0.12)
BRASA = (1.00, 0.52, 0.12)
BRASA_CLARA = (1.00, 0.84, 0.30)
BRASA_ESCURA = (0.78, 0.24, 0.08)
OSSO = (0.95, 0.91, 0.82)
PRETO = (0.05, 0.04, 0.06)

NOS = [
    ("bacia", (0, 0.50, 0.95), 0.34, None),
    ("lombo", (0, 0.06, 0.98), 0.215, "bacia"),
    ("peito", (0, -0.40, 0.98), 0.48, "lombo"),
    ("cernelha", (0, -0.70, 1.10), 0.40, "peito"),
    ("pescoco", (0, -0.95, 1.26), 0.27, "cernelha"),
    ("cabeca", (0, -1.17, 1.42), 0.36, "pescoco"),
    ("focinho", (0, -1.41, 1.33), 0.19, "cabeca"),
    ("nariz", (0, -1.54, 1.29), 0.11, "focinho"),
    ("cauda0", (0, 0.85, 1.02), 0.17, "bacia"),
    ("cauda1", (0, 1.12, 1.00), 0.155, "cauda0"),
    ("cauda2", (0, 1.38, 1.08), 0.145, "cauda1"),
    ("cauda3", (0, 1.56, 1.26), 0.135, "cauda2"),
    ("cauda4", (0, 1.62, 1.50), 0.12, "cauda3"),
    ("cauda5", (0, 1.55, 1.72), 0.10, "cauda4"),
]
for lado, s in (("L", 1.0), ("R", -1.0)):
    NOS += [
        (f"ombro.{lado}", (s * 0.28, -0.48, 0.80), 0.27, "peito"),
        (f"cotovelo.{lado}", (s * 0.29, -0.36, 0.52), 0.18, f"ombro.{lado}"),
        (f"pulso.{lado}", (s * 0.29, -0.48, 0.22), 0.13, f"cotovelo.{lado}"),
        (f"pata_d.{lado}", (s * 0.29, -0.58, 0.11), 0.17, f"pulso.{lado}"),
        (f"dedos_d.{lado}", (s * 0.29, -0.74, 0.09), 0.135, f"pata_d.{lado}"),
        (f"quadril.{lado}", (s * 0.27, 0.50, 0.80), 0.32, "bacia"),
        (f"joelho.{lado}", (s * 0.31, 0.26, 0.50), 0.20, f"quadril.{lado}"),
        (f"jarrete.{lado}", (s * 0.30, 0.62, 0.33), 0.11, f"joelho.{lado}"),
        (f"pata_t.{lado}", (s * 0.30, 0.52, 0.11), 0.16, f"jarrete.{lado}"),
        (f"dedos_t.{lado}", (s * 0.30, 0.36, 0.09), 0.13, f"pata_t.{lado}"),
    ]


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def _listra(p):
    """Listras de tigre que descem pelos flancos: 0 fora, 1 no meio da listra."""
    v = math.sin(p.y * 11.0 + 1.1 * math.sin(p.z * 5.0) + 0.5 * math.sin(p.x * 8.0))
    return max(0.0, (v - 0.35) / 0.65)


def pintar(osso, p, n, P):
    """Cinza com listras de carvão (algumas com fresta de brasa), barriga clara, máscara clara no focinho, lágrimas
    escuras sob os olhos, meias de carvão e anéis na cauda."""
    base = osso.split(".")[0]
    cor = CINZA
    if osso in ("Hips", "Spine", "Chest", "Neck"):
        if n.z < -0.3:
            return mistura(CINZA, CLARO, (-n.z - 0.3) / 0.35)  # barriga cor de cinza clara
        if n.z > 0.55 and abs(p.x) < 0.2:
            cor = CARVAO  # faixa de carvão no dorso
        listra = _listra(p)
        if listra > 0.0 and n.z > -0.3:
            if listra > 0.82 and n.z > 0.25 and osso != "Neck":
                return BRASA, 0.85  # fresta de brasa no meio das listras (só no alto do dorso)
            return CARVAO  # listra de carvão: cor chapada, sem degradê, para a borda ficar nítida
        return cor
    if osso == "Head":
        frente = -1.37 - p.y
        if n.z > 0.45 and abs(p.x) < 0.15:
            cor = CARVAO  # testa escura
        if frente > 0.0 and p.z < 1.38:
            cor = mistura(CINZA, CLARO, frente / 0.06)  # máscara clara no focinho e no queixo
        if n.z < -0.35:
            cor = CLARO
        # Marca de lágrima: do canto do olho até o canto da boca.
        if 0.08 < abs(p.x) < 0.17 and -1.46 < p.y < -1.30 and 1.30 < p.z < 1.47 and n.y < -0.2:
            if abs(abs(p.x) - (0.12 + (p.z - 1.30) * 0.25)) < 0.03:
                cor = CARVAO
        if p.y < P["nariz"].y - 0.03 and p.z > P["nariz"].z - 0.01:
            cor = PRETO  # ponta do nariz
        if p.y < -1.47 and abs(p.z - 1.225) < 0.018:
            cor = PRETO  # linha da boca
        return cor
    if osso.startswith("Tail"):
        i = int(osso[4])
        anel = math.sin((p.y + p.z) * 10.0) > 0.2
        cor = CARVAO if anel else CINZA
        if i >= 4:
            cor = mistura(cor, BRASA_ESCURA, (p.z - 1.50) / 0.20)  # a ponta esquenta
            return cor, max(0.0, min(1.0, (p.z - 1.58) / 0.12))
        return cor
    if base in ("Forearm", "Hand", "Shin", "Foot", "Toe", "UpperArm", "Thigh"):
        cor = mistura(CINZA, CARVAO, (0.44 - p.z) / 0.18)  # meias de carvão
        if base in ("UpperArm", "Thigh") and _listra(p) > 0.0 and n.z > -0.3:
            cor = CARVAO
        if base in ("Hand", "Toe") and n.z < -0.55:
            return BRASA, 0.9  # almofadas das patas em brasa
        return cor
    return cor


def _tufo(cone, nome, osso, base, ponta, raio, cor_base=FUMACA_CLARA, cor_ponta=FUMACA, ancorado=True, lamina=None,
        achatar=0.55):
    """Tufo de fumaça: cone achatado, deitado rente ao corpo (fino na direção `lamina`; por padrão, para cima)."""
    base, ponta = Vector(base), Vector(ponta)
    eixo = (ponta - base).normalized()
    lado = eixo.cross(Vector((0, 0, 1)))
    normal = Vector(lamina) if lamina else (lado.cross(eixo) if lado.length > 1e-3 else Vector((1, 0, 0)))
    cone(nome, osso, base, ponta, raio, cor_base, cor_ponta, achatar, segmentos=6, lamina=normal, ancorado=ancorado)


def pecas(cone, esfera, P, caixa=None):
    for lado, s in (("L", 1.0), ("R", -1.0)):
        # Orelhas pontudas de felino, com o miolo em brasa voltado para a frente.
        cone(f"Orelha.{lado}", "Head", (s * 0.14, -1.10, 1.58), (s * 0.27, -1.04, 1.93), 0.095, CARVAO, BRASA, 0.5,
            segmentos=6, lamina=(0, 1, 0), brilho=0.45)
        cone(f"MioloOrelha.{lado}", "Head", (s * 0.145, -1.16, 1.63), (s * 0.255, -1.10, 1.87), 0.06, BRASA_ESCURA,
            BRASA, 0.3, segmentos=6, lamina=(0, 1, 0), brilho=0.6, ancorado=False)
        # Chifres curtos de obsidiana atrás das orelhas, curvados para trás, com a ponta em brasa.
        cone(f"Chifre.{lado}", "Head", (s * 0.08, -1.02, 1.58), (s * 0.15, -0.86, 1.80), 0.07, OBSIDIANA, CARVAO,
            segmentos=7, afinar=0.6)
        cone(f"ChifrePonta.{lado}", "Head", (s * 0.15, -0.86, 1.80), (s * 0.19, -0.64, 1.92), 0.042, CARVAO, BRASA,
            segmentos=7, brilho=0.6, ancorado=False)
        # Olhos amendoados em brasa: órbita escura, olho aceso e pupila em fenda; sobrancelha de carvão (cara de caçador).
        esfera(f"Orbita.{lado}", "Head", (s * 0.150, -1.365, 1.50), 0.075, CARVAO, (1.35, 0.55, 0.85), (0, s * -18, 0))
        esfera(f"Olho.{lado}", "Head", (s * 0.158, -1.39, 1.505), 0.06, BRASA_CLARA, (1.25, 0.6, 0.72), (0, s * -18, 0),
            brilho=1.0)
        esfera(f"Pupila.{lado}", "Head", (s * 0.165, -1.418, 1.505), 0.03, PRETO, (0.38, 0.5, 1.25))
        cone(f"Sobrancelha.{lado}", "Head", (s * 0.06, -1.39, 1.59), (s * 0.24, -1.34, 1.56), 0.035, CARVAO, OBSIDIANA,
            0.45, segmentos=6, lamina=(0, 0.3, 1), ancorado=False)
        # Presas em brasa no canto da boca.
        cone(f"Presa.{lado}", "Head", (s * 0.055, -1.53, 1.24), (s * 0.06, -1.545, 1.14), 0.02, OSSO, BRASA_CLARA,
            segmentos=6, brilho=0.4, ancorado=False)
        # Bochechas de fumaça: dois tufos por lado, varridos para trás.
        _tufo(cone, f"Bochecha0.{lado}", "Head", (s * 0.18, -1.24, 1.36), (s * 0.44, -1.06, 1.30), 0.10)
        _tufo(cone, f"Bochecha1.{lado}", "Head", (s * 0.16, -1.20, 1.27), (s * 0.38, -1.02, 1.14), 0.08)
        # Lâmina de obsidiana no ombro, varrida para trás, com a aresta em brasa.
        cone(f"LaminaOmbro.{lado}", "Chest", (s * 0.26, -0.58, 1.18), (s * 0.44, -0.20, 1.48), 0.13, OBSIDIANA, BRASA,
            0.3, segmentos=6, brilho=0.5, lamina=(1, 0, 0.3))
        # Tufos de fumaça nos pulsos e nos jarretes.
        _tufo(cone, f"TufoPulso.{lado}", f"Forearm.{lado}", P[f"pulso.{lado}"] + Vector((s * 0.02, 0.0, 0.10)),
            P[f"pulso.{lado}"] + Vector((s * 0.12, 0.22, 0.12)), 0.07)
        _tufo(cone, f"TufoJarrete.{lado}", f"Shin.{lado}", P[f"jarrete.{lado}"] + Vector((s * 0.02, -0.02, 0.06)),
            P[f"jarrete.{lado}"] + Vector((s * 0.10, 0.20, 0.10)), 0.065)
        # Garras em brasa, compridas e curvas: três por pata.
        for i, dx in enumerate((-0.07, 0.0, 0.07)):
            d = P[f"dedos_d.{lado}"] + Vector((dx, -0.10, 0.0))
            cone(f"GarraD{i}.{lado}", f"Hand.{lado}", d, d + Vector((dx * 0.3, -0.13, -0.07)), 0.026, BRASA_ESCURA,
                BRASA_CLARA, segmentos=6, brilho=0.8)
            t = P[f"dedos_t.{lado}"] + Vector((dx, -0.09, 0.0))
            cone(f"GarraT{i}.{lado}", f"Toe.{lado}", t, t + Vector((dx * 0.3, -0.11, -0.06)), 0.022, BRASA_ESCURA,
                BRASA_CLARA, segmentos=6, brilho=0.8)
    # Nariz escuro e largo de felino.
    esfera("Nariz", "Head", (0, -1.58, 1.335), 0.04, PRETO, (1.5, 0.9, 0.7), (-25, 0, 0))
    # Gola de fumaça: nuvens grandes e redondas em volta do pescoço (a de cima mais escura), com brasa por baixo.
    for i, (x, y, z, raio, cor) in enumerate(((0.0, -0.80, 1.52, 0.20, FUMACA), (0.24, -0.86, 1.40, 0.19, FUMACA_CLARA),
            (-0.24, -0.86, 1.40, 0.19, FUMACA_CLARA), (0.30, -0.92, 1.18, 0.17, FUMACA_CLARA),
            (-0.30, -0.92, 1.18, 0.17, FUMACA_CLARA), (0.18, -0.98, 0.98, 0.15, FUMACA_CLARA),
            (-0.18, -0.98, 0.98, 0.15, FUMACA_CLARA), (0.16, -0.62, 1.50, 0.16, FUMACA), (-0.16, -0.62, 1.50, 0.16, FUMACA))):
        esfera(f"Gola{i}", "Neck" if y < -0.75 else "Chest", (x, y, z), raio, cor, (1.0, 0.8, 0.85))
    for s, lado in ((1.0, "L"), (-1.0, "R")):
        esfera(f"BrasaGola.{lado}", "Neck", (s * 0.22, -0.80, 1.30), 0.11, BRASA_ESCURA, (1.0, 0.7, 0.8), brilho=0.8)
        # Ombros e ancas marcados: massa de músculo por cima da pata, com a listra de carvão.
        esfera(f"Ombro.{lado}", f"UpperArm.{lado}", (s * 0.30, -0.50, 0.86), 0.17, CINZA, (0.75, 1.15, 1.25), (12, 0, 0))
        esfera(f"Anca.{lado}", f"Thigh.{lado}", (s * 0.29, 0.46, 0.84), 0.20, CINZA, (0.75, 1.2, 1.15), (-10, 0, 0))
        cone(f"ListraAnca.{lado}", f"Thigh.{lado}", (s * 0.30, 0.38, 1.02), (s * 0.40, 0.52, 0.66), 0.05, CARVAO, CARVAO,
            0.35, segmentos=5, afinar=0.3, lamina=(s, 0, 0))
        cone(f"ListraOmbro.{lado}", f"UpperArm.{lado}", (s * 0.31, -0.56, 1.04), (s * 0.41, -0.44, 0.70), 0.045, CARVAO,
            CARVAO, 0.35, segmentos=5, afinar=0.3, lamina=(s, 0, 0))
        # Dedos: três por pata, gordos e curtos, na frente da pata.
        for i, dx in enumerate((-0.07, 0.0, 0.07)):
            for osso, no, comp in ((f"Hand.{lado}", f"dedos_d.{lado}", 0.08), (f"Toe.{lado}", f"dedos_t.{lado}", 0.07)):
                d = P[no] + Vector((dx, -0.02, 0.0))
                cone(f"Dedo{i}{osso[0]}.{lado}", osso, d, d + Vector((dx * 0.2, -comp, -0.01)), 0.05, CINZA, CARVAO,
                    segmentos=6, afinar=0.7)
    # Espinhos baixos de obsidiana no dorso, cada vez menores, com a ponta em brasa.
    for i, (osso, y, z, altura) in enumerate((("Chest", -0.52, 1.30, 0.22), ("Chest", -0.30, 1.30, 0.19),
            ("Spine", -0.06, 1.18, 0.16), ("Spine", 0.16, 1.18, 0.14), ("Hips", 0.38, 1.24, 0.12))):
        cone(f"Espinho{i}", osso, (0, y - 0.04, z - 0.12), (0, y + 0.10, z + altura), 0.075, OBSIDIANA, BRASA, 0.35,
            segmentos=6, brilho=0.55, lamina=(1, 0, 0))
    # Nuvens de fumaça na cauda, logo abaixo da chama.
    for i, (osso, no, raio) in enumerate((("Tail4", "cauda4", 0.15), ("Tail5", "cauda5", 0.13))):
        esfera(f"FumacaCauda{i}", osso, tuple(P[no] + Vector((0, 0.02, 0))), raio, FUMACA, (1.0, 1.0, 0.85))
    topo = P["cauda5"]
    cone("ChamaCauda", "Tail5", topo + Vector((0, 0.02, -0.06)), topo + Vector((0, -0.10, 0.42)), 0.13, BRASA_ESCURA,
        BRASA, segmentos=8, brilho=1.0)
    cone("ChamaCaudaMiolo", "Tail5", topo + Vector((0, -0.04, 0.0)), topo + Vector((0, -0.10, 0.30)), 0.085, BRASA,
        BRASA_CLARA, segmentos=8, brilho=1.0, ancorado=False)
    for s in (1.0, -1.0):
        cone(f"ChamaCaudaLado.{'L' if s > 0 else 'R'}", "Tail5", topo + Vector((0, 0.02, 0.02)),
            topo + Vector((s * 0.14, 0.06, 0.26)), 0.07, BRASA_ESCURA, BRASA, segmentos=6, brilho=1.0, ancorado=False)


# --- Clipes próprios de habilidade (ids em design/conteudo/criaturas-modelos.md) -----------------------------------


def _curva(t, pontos):
    """Valor em `t` numa curva por pontos (t, v), com passagem suave entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * k * k * (3 - 2 * k)
    return pontos[-1][1]


# Modelo do jogo (v3): patas da frente juntas sob o peito (x ±0,21) e as de trás abertas (até ±0,45). Calibrado no
# GLB do jogo: quanto a pata sobe (m) quando a pata da frente dobra g graus (braço +g, antebraço -2g, mão +g). A de
# trás (coxa -g, canela +2g, pé -g) sobe 0,0116 m por grau. Antebraço dobrando muito para trás (X positivo) encosta
# na coxa traseira: nestes clipes a dobra para trás fica pequena.
_SOBE_FRENTE = [0.0, 0.023, 0.051, 0.082, 0.117, 0.156, 0.197, 0.242, 0.289, 0.339, 0.390, 0.443, 0.496, 0.551, 0.605]


def _graus_frente(m):
    if m <= 0.0:
        return 0.0
    for i in range(1, len(_SOBE_FRENTE)):
        if m <= _SOBE_FRENTE[i]:
            a0, a1 = _SOBE_FRENTE[i - 1], _SOBE_FRENTE[i]
            return 5.0 * (i - 1 + (m - a0) / (a1 - a0))
    return 70.0


def _apoio(a, desce=0.0, inclinar=0.0, frente=True, tras=True):
    """Corpo desce `desce` (m) e inclina `inclinar` graus (positivo: focinho para baixo) com as patas no chão: as
    patas dobram o quanto o ombro e a anca descem e giram de volta a inclinação (ficam na vertical). Se o ombro sobe
    (focinho para cima), as patas da frente saem do chão (empinar)."""
    saida = {"Hips": [(a.X, inclinar)], "Hips_loc": (0, 0, -desce)}
    gf = _graus_frente(desce + 0.98 * math.sin(math.radians(inclinar))) if frente else 0.0
    gt = max(0.0, desce) / 0.0116 if tras else 0.0
    for lado in ("L", "R"):
        saida[f"UpperArm.{lado}"] = [(a.X, gf - inclinar)]
        saida[f"Forearm.{lado}"] = [(a.X, -2 * gf)]
        saida[f"Hand.{lado}"] = [(a.X, gf)]
        saida[f"Thigh.{lado}"] = [(a.X, -gt - inclinar)]
        saida[f"Shin.{lado}"] = [(a.X, 2 * gt)]
        saida[f"Foot.{lado}"] = [(a.X, -gt)]
    return saida



def _bote(a, k, rebolar=0.0):
    """Encolhido para o bote: frente rente ao chão, garupa mais alta, patas apoiadas no chão."""
    return a.mescla(_apoio(a, 0.20 * k, 8 * k), {"Hips": [(a.Z, rebolar)], "Neck": [(a.X, -16 * k)],
        "Head": [(a.X, -6 * k)]})


def _disparada(a, u):
    """Corrida baixa da investida: corpo esticado e rente, patas da frente lançadas e as de trás empurrando."""
    p = math.sin(u * math.tau * 2)
    return a.mescla(_apoio(a, 0.0, 4, frente=False, tras=False), {
        "Spine": [(a.X, -6 - 3 * p)], "Neck": [(a.X, 16)], "Head": [(a.X, -12)],
        "UpperArm.L": [(a.X, -44 - 12 * p)], "UpperArm.R": [(a.X, -36 + 12 * p)],
        "Forearm.L": [(a.X, -10)], "Forearm.R": [(a.X, -10)], "Hand.L": [(a.X, 14)], "Hand.R": [(a.X, 14)],
        "Thigh.L": [(a.X, 34 - 10 * p)], "Thigh.R": [(a.X, 40 + 10 * p)],
        "Foot.L": [(a.X, 10)], "Foot.R": [(a.X, 10)],
    })


def clipe_001(t, a):
    # Garra Cinzenta (investida): espreita rente ao chão com a pata direita erguida e recolhida junto ao peito e a
    # ponta da cauda estalando (0-0,5); em 0,5 dispara rente ao chão; no meio da corrida ergue a pata direita
    # (0,58-0,7) e risca de cima para baixo na diagonal, com o tronco girando junto (0,69-0,84), sem frear; volta.
    recolher = {"UpperArm.R": [(a.X, -26), (a.Y, 8)], "Forearm.R": [(a.X, -22)], "Hand.R": [(a.X, -6)],
        "Chest": [(a.Z, -6)], "Head": [(a.X, 4)]}
    if t < 0.5:
        k = a.suave(t / 0.4)
        estalo = math.sin(t * math.tau * 6)
        return a.mescla(_bote(a, k), a.pesar(recolher, k), a.cauda(t * math.tau * 3, 5 * k + 6 * k * estalo, 16 * k))
    armado = a.mescla(_bote(a, 1.0), recolher)
    entrar = a.suave((t - 0.5) / 0.06)
    sair = 1 - a.suave((t - 0.84) / 0.16)
    pose = a.transicao(armado, a.pesar(_disparada(a, (t - 0.5) * 2), sair), entrar)
    erguer = _curva(t, [(0.58, 0.0), (0.66, 1.0), (0.70, 1.0), (0.77, 0.0)])
    riscar = _curva(t, [(0.69, 0.0), (0.77, 1.0), (0.84, 1.0), (0.98, 0.0)])
    golpe = {
        "UpperArm.R": [(a.X, -42 * erguer + 52 * riscar), (a.Y, 18 * erguer + 12 * riscar)],
        "Forearm.R": [(a.X, 18 * erguer - 8 * riscar)], "Hand.R": [(a.X, -30 * erguer - 10 * riscar)],
        "Chest": [(a.Z, 6 * erguer - 10 * riscar)], "Spine": [(a.Z, 3 * erguer - 4 * riscar)],
        "Head": [(a.Z, -8 * erguer + 12 * riscar)],
    }
    return a.mescla(pose, golpe, a.cauda(t * math.tau, 8 * sair, -14 * sair))


def clipe_002(t, a):
    # Bote na Fumaça (salto): rebola encolhido como um gato, cauda chicoteando (0-0,5); em 0,5 as patas de trás
    # esticam e ele sobe com a frente pouco erguida e as quatro garras abertas; no alto nivela, depois mergulha de
    # focinho com as patas da frente esticadas para prender a presa e as de trás recolhidas (0,5-0,88); cai
    # prendendo o chão com as patas da frente e amortece (0,88-1).
    if t < 0.5:
        k = a.suave(t / 0.3)
        f = t * math.tau * 5
        return a.mescla(_bote(a, k, 7 * k * math.sin(f)), a.cauda(f, 16 * k, 22 * k))
    if t < 0.88:
        u = (t - 0.5) / 0.38
        abrir = 22 * math.sin(u * math.pi)
        inclinar = _curva(u, [(0.0, -22.0), (0.45, -4.0), (1.0, 18.0)])  # sobe, nivela e mergulha de focinho
        alcance = a.suave((u - 0.45) / 0.55)  # patas da frente esticando para baixo e à frente no mergulho
        recolher = a.suave((u - 0.35) / 0.5)  # patas de trás saem esticadas e recolhem para a queda
        ar = a.mescla({
            "Hips": [(a.X, inclinar)], "Spine": [(a.X, -8)], "Neck": [(a.X, 12 - 6 * alcance)], "Head": [(a.X, -8)],
            "UpperArm.L": [(a.X, -70 + 12 * alcance), (a.Y, -abrir)],
            "UpperArm.R": [(a.X, -70 + 12 * alcance), (a.Y, abrir)],
            "Forearm.L": [(a.X, -8)], "Forearm.R": [(a.X, -8)],
            "Hand.L": [(a.X, -38 + 20 * alcance)], "Hand.R": [(a.X, -38 + 20 * alcance)],
            "Thigh.L": [(a.X, 56 - 46 * recolher), (a.Y, -abrir * 0.5)],
            "Thigh.R": [(a.X, 56 - 46 * recolher), (a.Y, abrir * 0.5)],
            "Shin.L": [(a.X, -18 + 30 * recolher)], "Shin.R": [(a.X, -18 + 30 * recolher)],
            "Foot.L": [(a.X, 30 - 30 * recolher)], "Foot.R": [(a.X, 30 - 30 * recolher)],
            "Hips_loc": (0, 0, 0.06),
        }, a.cauda(0, 0, 30 - 20 * alcance))
        return a.transicao(a.mescla(_bote(a, 1.0), a.cauda(0, 0, 22)), ar, a.suave(u / 0.14))
    k = 1 - a.suave((t - 0.88) / 0.12)
    return a.mescla(_apoio(a, 0.18 * k, 8 * k), {"Neck": [(a.X, -6 * k)], "Head": [(a.X, -6 * k)]},
        a.cauda(0, 0, 12 * k))


def clipe_045(t, a):
    # Sopro de Fuligem (projétil): recua o peso, ergue a cabeça e puxa o ar, o peito tremendo (0-0,5); em 0,5
    # estica o pescoço para a frente e cospe a bola de brasa com um tranco do corpo inteiro, as patas da frente
    # firmes no chão; volta devagar.
    armar = _curva(t, [(0.0, 0.0), (0.34, 1.0), (0.46, 1.0), (0.54, 0.0)])
    cuspir = _curva(t, [(0.44, 0.0), (0.54, 1.0), (0.70, 1.0), (1.0, 0.0)])
    puxar = 4.0 * math.sin(t * math.tau * 9) * armar * a.suave((t - 0.2) / 0.1)
    desce = 0.05 * armar + 0.08 * cuspir
    return a.mescla(_apoio(a, desce, -3 * armar + 6 * cuspir), {
        "Chest": [(a.X, -8 * armar + 8 * cuspir + puxar)],
        "Neck": [(a.X, -26 * armar + 22 * cuspir)], "Head": [(a.X, -16 * armar - 14 * cuspir)],
        "Hips_loc": (0, 0.06 * armar - 0.08 * cuspir, -desce),
    }, a.cauda(t * math.tau * 2, 8 + 6 * cuspir, 26 * armar + 6 * cuspir))


def clipe_046(t, a):
    # Patada de Cinzas (área): empina nas patas de trás com as da frente erguidas e as garras curvadas, a cauda
    # erguida para não raspar no chão (0-0,5); em 0,5 desaba e crava as duas patas da frente no chão, o corpo
    # baixo e a cabeça erguida num rugido enquanto o anel de fumaça se abre; o tranco treme e ele se levanta.
    erguer = _curva(t, [(0.0, 0.0), (0.38, 1.0), (0.46, 1.0), (0.52, 0.0)])
    bater = _curva(t, [(0.46, 0.0), (0.52, 1.0), (0.78, 1.0), (1.0, 0.0)])
    tremor = 3.0 * math.sin(t * 90) * (1 - abs(t - 0.62) / 0.12) if 0.50 < t < 0.74 else 0.0
    return a.mescla(_apoio(a, 0.08 * erguer + 0.10 * bater, -34 * erguer + 8 * bater), {
        "Spine": [(a.X, -6 * erguer)], "Chest": [(a.X, -6 * erguer + 6 * bater + tremor)],
        "Neck": [(a.X, 14 * erguer + 10 * bater)], "Head": [(a.X, 12 * erguer - 26 * bater)],
        "UpperArm.L": [(a.X, -50 * erguer - 14 * bater), (a.Y, -8 * erguer)],
        "UpperArm.R": [(a.X, -50 * erguer - 14 * bater), (a.Y, 8 * erguer)],
        "Forearm.L": [(a.X, 22 * erguer)], "Forearm.R": [(a.X, 22 * erguer)],
        "Hand.L": [(a.X, 24 * erguer)], "Hand.R": [(a.X, 24 * erguer)],
    }, a.cauda(t * math.tau * 2, 6 + 8 * bater, 110 * erguer + 10 * bater))


def atacar(t, a):
    # Patada básica: senta o peso nas patas de trás, empina um pouco a frente e ergue a pata direita bem alta com as
    # garras abertas (0-0,44); em 0,5 risca para baixo e para a frente na diagonal, o tronco gira e avança junto e a
    # frente desce; recolhe (0,68-1).
    armar = _curva(t, [(0.0, 0.0), (0.36, 1.0), (0.44, 1.0), (0.54, 0.0)])
    riscar = _curva(t, [(0.44, 0.0), (0.56, 1.0), (0.68, 1.0), (1.0, 0.0)])
    desce = 0.05 * armar + 0.08 * riscar
    return a.mescla(_apoio(a, desce, -8 * armar + 6 * riscar), {
        "Spine": [(a.Z, 4 * armar - 4 * riscar)], "Chest": [(a.Z, 8 * armar - 10 * riscar), (a.X, 3 * riscar)],
        "Neck": [(a.X, 10 * armar - 4 * riscar)], "Head": [(a.X, 6 * armar), (a.Z, -8 * armar + 12 * riscar)],
        "UpperArm.R": [(a.X, -95 * armar - 22 * riscar), (a.Y, 22 * armar + 8 * riscar)],
        "Forearm.R": [(a.X, 20 * armar - 10 * riscar)], "Hand.R": [(a.X, -30 * armar - 10 * riscar)],
        "Hips_loc": (0, 0.03 * armar - 0.07 * riscar, -desce),
    }, a.cauda(t * math.tau, 10, 18 * armar + 6 * riscar))


# Derrota: ajuste fino medido no GLB do jogo (nada afundando deitado de lado).
DERROTA_ALTURA = -0.48


def derrota(t, a):
    # Derrota base (a revisão de animacoes_vida põe o cambaleio, a queda acelerada e o quique): tomba de lado e se
    # enrola como gato dormindo, patas dobradas junto à barriga (deitadas, nunca para cima) e a cabeça caída. As
    # patas de baixo encostam nas de cima (para dentro), senão afundam no chão.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    d = k  # rolar
    k = min(1.0, d * 1.6)  # as patas dobram antes de o corpo terminar de tombar (desabam)
    return a.mescla({
        "Hips": [(a.Y, 84 * d)], "Hips_loc": (0, 0, DERROTA_ALTURA * d ** 2.5),
        "Spine": [(a.Z, -6 * k), (a.X, 6 * k)], "Chest": [(a.X, 6 * k)],
        "Neck": [(a.X, 20 * k), (a.Z, -12 * k)], "Head": [(a.X, 14 * k), (a.Z, -6 * k)],
        "UpperArm.L": [(a.X, -28 * k), (a.Y, 14 * k)], "UpperArm.R": [(a.X, -18 * k), (a.Y, -4 * k)],
        "Forearm.L": [(a.X, 24 * k)], "Forearm.R": [(a.X, 22 * k)], "Hand.L": [(a.X, 12 * k)], "Hand.R": [(a.X, 12 * k)],
        "Thigh.L": [(a.X, -26 * k), (a.Y, 20 * k)], "Thigh.R": [(a.X, -34 * k), (a.Y, -6 * k)],
        "Shin.L": [(a.X, 34 * k)], "Shin.R": [(a.X, 40 * k)],
        "Foot.L": [(a.X, -10 * k)], "Foot.R": [(a.X, -12 * k)],
    }, a.cauda(0, 0, -20 * k))


CLIPES = {"clipe_001": (30, clipe_001), "clipe_002": (36, clipe_002), "clipe_045": (27, clipe_045),
    "clipe_046": (36, clipe_046)}
# Substitui clipes do corpo "quadrupede" antes das revisões de animacoes_vida (a derrota ganha cambaleio e quique).
CLIPES_BASE = {"atacar": (18, atacar), "derrota": (36, derrota)}
