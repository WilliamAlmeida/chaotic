"""
Clipes de vida das criaturas (frente G4, 2026-12-19), compartilhados por tipo de corpo e somados aos 12 clipes base
de gerar_criatura.py. Usa só os ossos e os eixos que já existem, então nomes de ossos, encaixes e escala não mudam.

Clipes novos:
  - recuo: reação a golpe que joga o corpo para trás (impulso em 2 quadros, volta com um repique). O jogo alterna
    "dano" e "recuo" a cada golpe recebido (ModeloGlb.reagir_dano).
  - vitoria: comemoração em loop quando o oponente cai (pose orgulhosa e o gesto do tipo de corpo).
  - espera_olhar e espera_sacudir: variações do parado, tocadas de vez em quando por quem fica parado (no mundo, na
    tela inicial e na luta): olhar em volta e farejar; sacudir, espreguiçar, coçar, rodopiar ou ajeitar as penas.
Clipes base revistos (mesmo nome):
  - dano: o mesmo gesto de antes, mas com impulso (chega ao pico logo e volta devagar, com um pequeno repique).
  - derrota: cambaleia, desaba acelerando (gravidade), quica no chão e assenta com um último suspiro.
  - andar: peso (a bacia rola sobre a perna de apoio, com as pernas compensando), cabeça estável e cauda atrasada.

Uso (em gerar_criatura.py): ANIMACOES = animacoes_vida.aplicar(ANIMACOES, AJUDA, CORPO). `a` é o namespace do
gerador (a.X, a.mescla, a.cauda, a.bater...). Design: design/conteudo/criaturas-modelos.md, "Clipes de vida".
"""
import math

TAU = math.tau

# Quadros de cada clipe novo (30 por segundo).
QUADROS = {"recuo": 14, "vitoria": 48, "espera_olhar": 120, "espera_sacudir": 120}
QUADROS_DERROTA = 54


# ---------------------------------------------------------------------------------------------------------------
# Ajudantes
# ---------------------------------------------------------------------------------------------------------------
def somar(*poses):
    """Junta poses somando as rotações de cada osso e o deslocamento do corpo (Hips_loc)."""
    saida, loc = {}, [0.0, 0.0, 0.0]
    for pose in poses:
        for osso, valor in pose.items():
            if osso == "Hips_loc":
                loc = [loc[i] + valor[i] for i in range(3)]
            else:
                saida.setdefault(osso, []).extend(valor)
    saida["Hips_loc"] = tuple(loc)
    return saida


def curva(t, pontos):
    """Valor em `t` de uma curva por pontos (t, valor), com passagem suave (smoothstep) entre eles."""
    if t <= pontos[0][0]:
        return pontos[0][1]
    for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
        if t <= t1:
            k = (t - t0) / max(1e-6, t1 - t0)
            k = k * k * (3 - 2 * k)
            return v0 + (v1 - v0) * k
    return pontos[-1][1]


def janela(t, inicio, fim, borda=0.08):
    """0 fora de [inicio, fim], 1 dentro, com subida e descida suaves de `borda`."""
    return curva(t, [(inicio, 0.0), (inicio + borda, 1.0), (fim - borda, 1.0), (fim, 0.0)])


def impulso(t, pico=0.14):
    """Reação a golpe: sobe até 1 em `pico` e volta a 0 com um repique pequeno para o outro lado."""
    if t < pico:
        k = t / pico
        return k * k * (3 - 2 * k)
    u = (t - pico) / (1 - pico)
    return (1 - u) ** 2 * math.cos(1.2 * math.pi * u)


def pose_k(funcao_t, k):
    """Pose de um clipe base em que tudo cresce com sin(t·π) (dano), na intensidade k (pode ser negativa)."""
    k = max(-1.0, min(1.0, k))
    return funcao_t(math.asin(k) / math.pi)


def pose_derrota(funcao_t, k):
    """Pose da derrota base (k = 1 - (1 - t/0,7)³) na fração k de 0 a 1."""
    k = max(0.0, min(1.0, k))
    return funcao_t(0.7 * (1 - (1 - k) ** (1 / 3)))


def pernas_compensam(a, rolar):
    """Desfaz nas coxas o rolamento da bacia, para os pés não escorregarem de lado."""
    return {"Thigh.L": [(a.Y, -rolar)], "Thigh.R": [(a.Y, -rolar)]}


def joelhos(a, descer):
    """Dobra coxa, canela e pé para a bacia descer `descer` metros (bípedes) sem os pés afundarem."""
    k = descer / 0.1
    return {f"{osso}.{lado}": [(a.X, ang * k)] for lado in ("L", "R")
        for osso, ang in (("Thigh", -22), ("Shin", 34), ("Foot", -12))}


# ---------------------------------------------------------------------------------------------------------------
# Andar revisto: somado ao andar base
# ---------------------------------------------------------------------------------------------------------------
def andar_extra(a, corpo, t):
    f = t * TAU
    s = math.sin(f)
    if corpo == "quadrupede":
        rolar = 2.5 * s
        return somar({
            "Hips": [(a.Y, rolar)], "Chest": [(a.Y, -rolar), (a.X, 1.5 * math.sin(2 * f))],
            "Neck": [(a.X, -1.5 * math.sin(2 * f))], "Head": [(a.X, -2.0 * math.sin(2 * f + 0.4)), (a.Z, -2.0 * s)],
        }, pernas_compensam(a, rolar), a.cauda(f - 1.2, 5, 4))
    if corpo == "bipede":
        rolar = -3.0 * math.sin(f + 1.2)
        return somar({
            "Hips": [(a.Y, rolar)], "Chest": [(a.Y, -0.8 * rolar)],
            "Neck": [(a.X, 1.5 * math.sin(2 * f))], "Head": [(a.X, -2.5 * math.sin(2 * f + 0.3)), (a.Z, 2.0 * s)],
            "Forearm.R": [(a.X, -14 * max(0.0, math.sin(f - 0.6)))],
            "Forearm.L": [(a.X, -14 * max(0.0, -math.sin(f - 0.6)))],
        }, pernas_compensam(a, rolar), a.cauda(f - 1.2, 7, 0))
    if corpo == "raptor":
        rolar = -2.5 * math.sin(f + 1.0)
        return somar({
            "Hips": [(a.Y, rolar)], "Neck": [(a.X, 4 * math.sin(2 * f))], "Head": [(a.X, -5 * math.sin(2 * f + 0.2))],
            "UpperArm.L": [(a.X, 6 * s)], "UpperArm.R": [(a.X, -6 * s)],
        }, pernas_compensam(a, rolar), a.cauda(f + math.pi - 1.0, 5, 0))
    if corpo == "gorila":
        rolar = 3.0 * s
        return {
            "Chest": [(a.Y, rolar)], "UpperArm.L": [(a.Y, -rolar)], "UpperArm.R": [(a.Y, -rolar)],
            "Neck": [(a.X, 2.5 * math.sin(2 * f))], "Head": [(a.X, -3 * math.sin(2 * f + 0.3)), (a.Z, 3 * s)],
        }
    if corpo == "mistico":
        return somar({
            "Head": [(a.Z, 4 * s), (a.X, 2 * math.sin(2 * f))],
            "UpperArm.R": [(a.X, 7 * math.sin(2 * f - 1.0))], "UpperArm.L": [(a.X, 7 * math.sin(2 * f - 1.0 + math.pi))],
            "Forearm.R": [(a.X, -8 * max(0.0, math.sin(2 * f - 1.6)))],
            "Forearm.L": [(a.X, -8 * max(0.0, math.sin(2 * f - 1.6 + math.pi)))],
        }, a.manto(f * 2 - 1.2, 3))
    # ave e serpente: voo; a cabeça fica firme e a cauda vem atrasada.
    return somar({"Head": [(a.Z, 3 * s), (a.X, -2 * math.sin(2 * f))]}, a.cauda(f * 2 - 1.4, 3, 0))


# ---------------------------------------------------------------------------------------------------------------
# Recuo: reação a golpe que joga para trás (mais forte que o "dano")
# ---------------------------------------------------------------------------------------------------------------
def recuo_extra(a, corpo, k):
    if corpo == "quadrupede":
        # A frente é jogada para cima e para trás; as patas da frente saem do chão.
        return somar(a.agachar(0.45 * max(0.0, k), 0.2, 1.0), {
            "Hips": [(a.X, -14 * k)], "Thigh.L": [(a.X, 10 * k)], "Thigh.R": [(a.X, 10 * k)],
            "Neck": [(a.X, -14 * k)], "Head": [(a.X, -12 * k), (a.Z, 10 * k)],
            "UpperArm.L": [(a.X, -34 * k)], "UpperArm.R": [(a.X, -40 * k)],
            "Forearm.L": [(a.X, 30 * k)], "Forearm.R": [(a.X, 36 * k)],
            "Hips_loc": (0, 0.24 * k, -0.02 * k)}, a.cauda(0, 0, 28 * k))
    if corpo in ("bipede", "mistico"):
        return somar({
            "Spine": [(a.X, -10 * k)], "Chest": [(a.X, -10 * k), (a.Z, 8 * k)], "Neck": [(a.X, -8 * k)],
            "Head": [(a.X, -14 * k), (a.Z, -10 * k)],
            "UpperArm.R": [(a.X, -50 * k), (a.Y, 22 * k)], "UpperArm.L": [(a.X, -40 * k), (a.Y, -22 * k)],
            "Forearm.R": [(a.X, -36 * k)], "Forearm.L": [(a.X, -36 * k)],
            "Hips_loc": (0, 0.26 * k, 0.0)}, joelhos(a, 0.07 * max(0.0, k)) if corpo == "bipede" else {},
            a.cauda(0, 0, 14 * k) if corpo == "bipede" else a.manto(0, 0, -40 * k))
    if corpo == "raptor":
        return somar({
            "Hips": [(a.X, -16 * k)], "Neck": [(a.X, -22 * k)], "Head": [(a.X, 14 * k), (a.Z, 12 * k)],
            "Thigh.L": [(a.X, 16 * k)], "Thigh.R": [(a.X, 16 * k)],
            "Hips_loc": (0, 0.26 * k, -0.02 * k)}, a.bracos_raptor(1.0 * k), a.cauda(0, 0, 20 * k))
    if corpo == "gorila":
        return somar(a.em_pe(0.5 * max(0.0, k)), {
            "Head": [(a.X, -18 * k), (a.Z, 12 * k)], "UpperArm.L": [(a.X, -36 * k)], "UpperArm.R": [(a.X, -44 * k)],
            "Forearm.L": [(a.X, -30 * k)], "Forearm.R": [(a.X, -30 * k)], "Hips_loc": (0, 0.24 * k, 0.0)})
    # ave e serpente: o golpe joga o corpo para trás e para cima, asas abertas freando.
    return somar(a.bater(0, 0, 30 * k, 14 * k, -24 * k), {
        "Hips": [(a.X, -26 * k)], "Head": [(a.X, 22 * k), (a.Z, 12 * k)], "Hips_loc": (0, 0.30 * k, 0.06 * k)})


VOADORES = ("ave", "serpente")


def dano(corpo, dano_base, parado, quadros, t):
    """Dano com impulso. Nos voadores, somado ao parado (pairando): sem isso o corpo voltava à pose de montagem
    (deitada) no fim do clipe."""
    k = impulso(t, 0.16)
    if corpo in VOADORES:
        return somar(parado(t * quadros / 60.0), pose_k(dano_base, 0.6 * k))
    return pose_k(dano_base, k)


def recuo(a, corpo, dano_base, parado, t):
    k = impulso(t, 0.12)
    if corpo in VOADORES:
        return somar(parado(t * QUADROS["recuo"] / 60.0), pose_k(dano_base, 0.5 * k), recuo_extra(a, corpo, k))
    return somar(pose_k(dano_base, 0.9 * k), recuo_extra(a, corpo, k))


# ---------------------------------------------------------------------------------------------------------------
# Vitória (loop): pose orgulhosa e o gesto do tipo de corpo
# ---------------------------------------------------------------------------------------------------------------
def vitoria(a, corpo, t):
    f = t * TAU
    if corpo == "quadrupede":
        # Empina nas patas de trás, as da frente remando no ar, a cabeça alta e a cauda abanando.
        empina = 24 + 6 * math.sin(2 * f)
        return somar({
            "Hips": [(a.X, -empina)], "Thigh.L": [(a.X, empina - 4)], "Thigh.R": [(a.X, empina - 4)],
            "Shin.L": [(a.X, 10)], "Shin.R": [(a.X, 10)], "Foot.L": [(a.X, -6)], "Foot.R": [(a.X, -6)],
            "UpperArm.L": [(a.X, -40 - 22 * math.sin(2 * f))], "UpperArm.R": [(a.X, -40 - 22 * math.sin(2 * f + math.pi))],
            "Forearm.L": [(a.X, 40 + 25 * max(0.0, math.cos(2 * f)))],
            "Forearm.R": [(a.X, 40 + 25 * max(0.0, -math.cos(2 * f)))],
            "Neck": [(a.X, -6)], "Head": [(a.X, 4 + 6 * math.sin(2 * f + 0.6)), (a.Z, 10 * math.sin(f))],
            "Hips_loc": (0, 0, 0.02 * math.sin(2 * f))}, a.cauda(f * 3, 22, 34))
    if corpo == "bipede":
        # Braços para o alto, socando o ar alternados, com o joelho marcando o ritmo.
        soco = 0.5 + 0.5 * math.sin(2 * f)
        balanco = 0.5 + 0.5 * math.cos(4 * f)
        return somar({
            # Em "V", abertos para os lados: no alto e longe da cabeça (as nadadeiras e blocos dos antebraços não
            # atravessam o rosto). Com o braço erguido, o Y negativo abre o direito (o oposto do braço caído).
            "UpperArm.R": [(a.X, -128 - 18 * soco), (a.Y, -34)], "Forearm.R": [(a.X, -26 * soco)],
            "UpperArm.L": [(a.X, -128 - 18 * (1 - soco)), (a.Y, 34)], "Forearm.L": [(a.X, -26 * (1 - soco))],
            "Chest": [(a.X, -8), (a.Z, 5 * math.sin(2 * f))], "Neck": [(a.X, -6)],
            "Head": [(a.X, -10), (a.Z, 8 * math.sin(f))],
            "Hips_loc": (0, 0, -0.05 * balanco)}, joelhos(a, 0.05 * balanco), a.cauda(f * 2, 18, 14))
    if corpo == "gorila":
        # De pé, os dois punhos no alto sacudindo, rugindo.
        return somar(a.em_pe(1.0), {
            "UpperArm.L": [(a.X, -150 - 8 * math.sin(4 * f)), (a.Y, -16)],
            "UpperArm.R": [(a.X, -150 - 8 * math.sin(4 * f + math.pi)), (a.Y, 16)],
            "Forearm.L": [(a.X, -40 - 22 * math.sin(4 * f))], "Forearm.R": [(a.X, -40 - 22 * math.sin(4 * f + math.pi))],
            "Neck": [(a.X, -6)], "Head": [(a.X, -18), (a.Z, 6 * math.sin(2 * f))], "Chest": [(a.Z, 6 * math.sin(2 * f))],
            "Hips_loc": (0, 0, 0.02 * math.sin(4 * f))})
    if corpo == "raptor":
        # Grito para o alto com os braços abertos; a cauda sobe e abana; saltinho no lugar.
        pulo = max(0.0, math.sin(2 * f))
        return somar(a.bracos_raptor(0.9 + 0.1 * math.sin(4 * f)), {
            "Hips": [(a.X, -16)], "Thigh.L": [(a.X, 16 - 10 * (1 - pulo))], "Thigh.R": [(a.X, 16 - 10 * (1 - pulo))],
            "Shin.L": [(a.X, 16 * (1 - pulo))], "Shin.R": [(a.X, 16 * (1 - pulo))],
            "Neck": [(a.X, -24 + 4 * math.sin(4 * f))], "Head": [(a.X, -16), (a.Z, 10 * math.sin(f))],
            "Hips_loc": (0, 0, 0.07 * pulo - 0.04)}, a.cauda(f * 3, 14, 18))
    if corpo == "mistico":
        # Sobe e rodopia uma volta com os braços abertos para o alto, o manto aberto.
        return somar({
            "Hips": [(a.Z, 360 * t)],
            "UpperArm.R": [(a.Y, 100), (a.X, -45 - 12 * math.sin(2 * f))],
            "UpperArm.L": [(a.Y, -100), (a.X, -45 + 12 * math.sin(2 * f))],
            "Forearm.R": [(a.X, -15)], "Forearm.L": [(a.X, -15)], "Chest": [(a.X, -10)], "Head": [(a.X, -14)],
            "Hips_loc": (0, 0, 0.14 + 0.05 * math.sin(2 * f))}, a.manto(f * 2, 12, -15))
    if corpo == "ave":
        # Paira alto e empinada, batidas largas, a cabeça para o céu e a cauda aberta.
        return somar(a.bater(f * 4, 36, 22), a.garras(0.9), {
            "Hips": [(a.X, -30)], "Neck": [(a.X, 6)], "Head": [(a.X, -14), (a.Z, 12 * math.sin(f))],
            "Hips_loc": (0, 0, 0.10 + 0.06 * math.sin(f * 2))}, a.cauda(f, 5, -28))
    # serpente: enrola a cauda, ergue a cabeça e abre as asas batendo.
    return somar(a.serpentear(f * 2, 14, 4, 0.8, 6), a.bater(f * 4, 30, 28), {
        "Hips": [(a.X, -20)], "Neck": [(a.X, -16)], "Head": [(a.X, -4), (a.Z, 12 * math.sin(f))],
        "Hips_loc": (0, 0, 0.10 + 0.05 * math.sin(f * 2))})


# ---------------------------------------------------------------------------------------------------------------
# Esperas: variações do parado (começam e terminam na pose do parado)
# ---------------------------------------------------------------------------------------------------------------
def _base_parado(parado, t):
    """Duas voltas do parado em 120 quadros: começo e fim batem com o parado."""
    return parado((2 * t) % 1.0)


def espera_olhar(a, corpo, parado, t):
    # Olha para um lado, para o outro, fareja o chão e volta.
    virar = curva(t, [(0.0, 0), (0.10, 0), (0.24, 38), (0.40, 38), (0.54, -38), (0.66, -38), (0.78, 0), (1.0, 0)])
    farejar = janela(t, 0.70, 0.92, 0.05)
    baixar = 16 * farejar
    fareja = 6 * farejar * math.sin(t * TAU * 14)
    extra = {
        "Chest": [(a.Z, 0.15 * virar)], "Neck": [(a.Z, 0.40 * virar), (a.X, 0.5 * baixar)],
        "Head": [(a.Z, 0.45 * virar), (a.X, 0.5 * baixar + fareja)],
    }
    if corpo in ("bipede", "mistico"):
        # Mão na testa, fazendo sombra para enxergar longe, enquanto olha em volta.
        mao = janela(t, 0.16, 0.66, 0.08)
        extra = somar(extra, {"UpperArm.R": [(a.X, -95 * mao), (a.Y, -20 * mao)], "Forearm.R": [(a.X, -100 * mao)]})
    elif corpo == "quadrupede":
        extra = somar(extra, a.cauda(t * TAU * 6, 10 * janela(t, 0.2, 0.6), 0))
    elif corpo == "raptor":
        # Movimentos de ave: a cabeça para de estalo em cada lado (o giro chega rápido e segura).
        extra = somar(extra, {"Neck": [(a.X, -10 * janela(t, 0.15, 0.68))]})
    return somar(_base_parado(parado, t), extra)


def espera_sacudir(a, corpo, parado, t):
    base = _base_parado(parado, t)
    if corpo == "quadrupede":
        # Espreguiça abaixando a frente (reverência de cachorro) e depois sacode o corpo inteiro.
        reverencia = janela(t, 0.06, 0.40, 0.12)
        sacode = janela(t, 0.48, 0.80, 0.05)
        vibra = math.sin(t * TAU * 18)
        return somar(base, a.agachar(0.75 * reverencia, 1.0, 0.0), {
            "Hips": [(a.X, 9 * reverencia)], "Neck": [(a.X, -14 * reverencia)], "Head": [(a.X, -10 * reverencia)],
            "Spine": [(a.Y, 10 * sacode * vibra)], "Chest": [(a.Y, -14 * sacode * vibra)],
        }, {"Head": [(a.Z, 16 * sacode * math.sin(t * TAU * 18 + 0.6))]},
            a.cauda(t * TAU * 18, 22 * sacode, 20 * reverencia))
    if corpo == "bipede":
        # Espreguiça os braços para o alto e para trás, depois sacode a cabeça e solta os ombros.
        estica = janela(t, 0.06, 0.46, 0.14)
        sacode = janela(t, 0.52, 0.82, 0.05)
        vibra = math.sin(t * TAU * 16)
        return somar(base, {
            "UpperArm.R": [(a.X, -160 * estica), (a.Y, 25 * estica)], "UpperArm.L": [(a.X, -160 * estica), (a.Y, -25 * estica)],
            "Forearm.R": [(a.X, -20 * estica)], "Forearm.L": [(a.X, -20 * estica)],
            "Chest": [(a.X, -12 * estica), (a.Y, 6 * sacode * vibra)], "Spine": [(a.X, -6 * estica)],
            "Head": [(a.X, -14 * estica), (a.Z, 18 * sacode * math.sin(t * TAU * 16 + 0.5))],
        }, a.cauda(t * TAU * 16, 16 * sacode, 10 * estica))
    if corpo == "gorila":
        # Senta um pouco e coça a cabeça com a mão direita, a cabeça inclinada.
        coca = janela(t, 0.08, 0.78, 0.12)
        vai_vem = math.sin(t * TAU * 12)
        return somar(base, a.em_pe(0.35 * coca), {
            "UpperArm.R": [(a.X, -125 * coca), (a.Y, 25 * coca)], "Forearm.R": [(a.X, (-105 + 12 * vai_vem) * coca)],
            "Head": [(a.Z, -14 * coca), (a.Y, -10 * coca)], "Chest": [(a.Z, 4 * coca * vai_vem)],
        })
    if corpo == "raptor":
        # Arrepia: o corpo treme rápido, a cauda chicoteia e a cabeça sacode no fim.
        sacode = janela(t, 0.30, 0.62, 0.05)
        cabeca = janela(t, 0.62, 0.80, 0.04)
        vibra = math.sin(t * TAU * 20)
        return somar(base, {
            "Hips": [(a.Y, 8 * sacode * vibra)], "Chest": [(a.Y, -10 * sacode * vibra)],
            "Head": [(a.Z, 20 * cabeca * math.sin(t * TAU * 18))], "Neck": [(a.X, -10 * janela(t, 0.25, 0.85))],
        }, pernas_compensam(a, 8 * sacode * vibra), a.bracos_raptor(0.6 * sacode), a.cauda(t * TAU * 20, 18 * sacode, 0))
    if corpo == "mistico":
        # Rodopia devagar com os braços abertos; o manto abre e fecha.
        gira = curva(t, [(0.0, 0.0), (0.15, 0.0), (0.80, 1.0), (1.0, 1.0)])
        abre = janela(t, 0.12, 0.86, 0.14)
        return somar(base, {
            "Hips": [(a.Z, 360 * gira)],
            "UpperArm.R": [(a.Y, 60 * abre), (a.X, -20 * abre)], "UpperArm.L": [(a.Y, -60 * abre), (a.X, -20 * abre)],
            "Head": [(a.X, -10 * abre)], "Hips_loc": (0, 0, 0.08 * abre)}, a.manto(t * TAU * 3, 10 * abre, -25 * abre))
    if corpo == "ave":
        # Ajeita as penas: vira a cabeça para a asa e bica; depois estica as asas bem abertas.
        bica = janela(t, 0.10, 0.52, 0.10)
        estica = janela(t, 0.58, 0.88, 0.08)
        return somar(base, {
            "Neck": [(a.Z, 55 * bica), (a.X, 10 * bica)],
            "Head": [(a.Z, 35 * bica), (a.X, (24 + 8 * math.sin(t * TAU * 16)) * bica)],
        }, a.bater(0, 0, 30 * estica, 0, -20 * estica))
    # serpente: enrola a cauda devagar, sacode a cabeça e estica as asas.
    enrola = janela(t, 0.08, 0.60, 0.14)
    sacode = janela(t, 0.60, 0.80, 0.05)
    return somar(base, a.serpentear(0, 0, 0, 0.4, 12 * enrola), a.bater(0, 0, 26 * enrola, 0, -14 * enrola), {
        "Head": [(a.Z, 22 * sacode * math.sin(t * TAU * 16)), (a.X, -10 * enrola)]})


# ---------------------------------------------------------------------------------------------------------------
# Derrota com peso
# ---------------------------------------------------------------------------------------------------------------
def derrota(a, corpo, derrota_base, dano_base, t):
    cambaleio = somar(pose_k(dano_base, 0.8), recuo_extra(a, corpo, 0.6))
    suspiro = 0.0
    if t < 0.18:
        c, k = a.suave(t / 0.18), 0.0
    elif t < 0.50:
        u = (t - 0.18) / 0.32
        c, k = 1 - a.suave(u), u * u  # cai acelerando, como peso de verdade
    elif t < 0.68:
        u = (t - 0.50) / 0.18
        c, k = 0.0, 1 - 0.08 * math.sin(u * math.pi)  # quica no chão
    else:
        u = (t - 0.68) / 0.32
        c, k = 0.0, 1.0
        suspiro = math.sin(u * math.pi) * (1 - u)  # último fôlego
    return somar(pose_derrota(derrota_base, k), a.pesar(cambaleio, c), {
        "Chest": [(a.X, -5 * suspiro)], "Head": [(a.X, -6 * suspiro)]})


# ---------------------------------------------------------------------------------------------------------------
def aplicar(animacoes, a, corpo):
    """Recebe a lista [(nome, quadros, funcao)] dos clipes base e devolve a lista com as revisões e os clipes novos."""
    base = {nome: (quadros, funcao) for nome, quadros, funcao in animacoes}
    andar_base = base["andar"][1]
    dano_base = base["dano"][1]
    derrota_base = base["derrota"][1]
    parado = base["parado"][1]
    revistos = {
        "andar": (base["andar"][0], lambda t: somar(andar_base(t), andar_extra(a, corpo, t))),
        "dano": (base["dano"][0], lambda t: dano(corpo, dano_base, parado, base["dano"][0], t)),
        "derrota": (QUADROS_DERROTA, lambda t: derrota(a, corpo, derrota_base, dano_base, t)),
    }
    saida = [(nome, *revistos.get(nome, (quadros, funcao))) for nome, quadros, funcao in animacoes]
    saida += [
        ("recuo", QUADROS["recuo"], lambda t: recuo(a, corpo, dano_base, parado, t)),
        ("vitoria", QUADROS["vitoria"], lambda t: vitoria(a, corpo, t)),
        ("espera_olhar", QUADROS["espera_olhar"], lambda t: espera_olhar(a, corpo, parado, t)),
        ("espera_sacudir", QUADROS["espera_sacudir"], lambda t: espera_sacudir(a, corpo, parado, t)),
    ]
    return saida
