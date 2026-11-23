"""Gera as cenas do Salão da Rede (átrio, estações, núcleo) e o boneco do Explorador.

Como rodar (de qualquer pasta; os caminhos saem do lugar deste arquivo):

    python prototipo/ferramentas/gerar_salao.py            # tudo
    python prototipo/ferramentas/gerar_salao.py salao      # só uma cena (pasta, desafiar, treino, saida,
                                                           # nucleo, explorador, salao)

ATENÇÃO: regrava por cima, sem perguntar:
    prototipo/cenas/salao.tscn
    prototipo/cenas/salao/*.tscn        (estacao_pasta, estacao_desafiar, estacao_treino, estacao_saida,
                                         nucleo_rede)
    prototipo/cenas/mundo/explorador.tscn
Mudança feita à mão nessas cenas se perde na próxima geração: mude aqui e gere de novo. Depois de gerar, rode
`godot --headless --path prototipo --import` e confira com ferramentas/capturar_salao.tscn.

As cenas são só primitivas do Godot com o cel shading do projeto. Para gastar poucas chamadas de desenho, o
tscn.py junta as peças em lotes (MultiMeshInstance3D); colunas, estandartes, bancos, caixotes, postes,
canteiros, ilhas e cristais são funções daqui (não cenas próprias) justamente para caírem nos mesmos lotes.
Nada de random global: cada cena usa random.Random com semente fixa.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import Cena, T, cor, q  # noqa: E402

FONTE = "res://fontes/Cinzel-Bold.woff2"
S_ENFEITE = "res://scripts/salao/enfeite_animado.gd"
S_BRILHO = "res://scripts/salao/brilho_ativavel.gd"
S_ESTACAO = "res://scripts/salao/estacao_salao.gd"
S_HOLO = "res://scripts/salao/holograma_monstro.gd"
SH_ANEL = "res://shaders/salao_anel.gdshader"
SH_LINHA = "res://shaders/salao_linha.gdshader"
SH_PORTAL = "res://shaders/salao_portal.gdshader"
SH_HOLO = "res://shaders/salao_holograma.gdshader"
SH_FEIXE = "res://shaders/salao_feixe.gdshader"
SH_PISO = "res://shaders/salao_piso.gdshader"
SH_CEU = "res://shaders/salao_ceu.gdshader"
SH_PARTICULA = "res://shaders/salao_particula.gdshader"
PASTA = "res://cenas/salao/"

# Camada de colisão `obstaculos` (Camadas.OBSTACULOS): barra o Explorador, não a câmera.
OBSTACULOS = 8

PEDRA = (0.55, 0.57, 0.75)
PEDRA_ESC = (0.28, 0.3, 0.49)
METAL = (0.18, 0.19, 0.31)
OURO = (0.97, 0.76, 0.33)
CIANO = (0.4, 0.92, 1.0)
VERMELHO = (0.92, 0.28, 0.2)
VERDE = (0.38, 0.82, 0.5)
AZUL = (0.3, 0.52, 0.95)
ROXO = (0.62, 0.42, 0.9)
MADEIRA = (0.6, 0.42, 0.28)
MADEIRA_ESC = (0.38, 0.26, 0.22)
PALHA = (0.92, 0.8, 0.48)
ANIL = (0.2, 0.23, 0.48)
# Branco de alvo e de página: abaixo de 1 para não estourar em branco puro debaixo do sol.
BRANCO = (0.8, 0.82, 0.86)
FOLHA = (0.3, 0.68, 0.5)
LUZ_QUENTE = (1.0, 0.84, 0.52)
# Cor de luz (anel do chão e linha de energia) de cada cor de estação: mais saturada, para não lavar.
LUZ_DA_COR = {OURO: (1.0, 0.68, 0.16), VERMELHO: (1.0, 0.24, 0.14), VERDE: (0.22, 0.95, 0.5),
              CIANO: (0.25, 0.85, 1.0)}


def sen(g):
    return math.sin(math.radians(g))


def cos(g):
    return math.cos(math.radians(g))


def anel(c, cor_, raio, pos=(0, 0.03, 0), minimo=0.0, nome="Anel", pai="."):
    mat = c.shader(SH_ANEL, local=True, cor=cor(LUZ_DA_COR.get(cor_, cor_)))
    extra = {"aceso_minimo": minimo} if minimo else {}
    return c.malha(nome, pai, c.plano(raio * 2, raio * 2), mat, pos, sombra=False, script=S_BRILHO, **extra)


def rotulo(c, texto, altura, z=0.0, tamanho=124):
    """Placa da estação. O tamanho na tela é limitado pelo estacao_salao.gd (distancia_tamanho_cheio)."""
    c.no("Rotulo", "Label3D", ".", (0, altura, z), billboard=1, modulate=(0.93, 0.94, 1.0, 1.0),
         outline_modulate=(0.05, 0.04, 0.13, 1.0), text=q(texto), font=c.ext_res("FontFile", FONTE),
         font_size=tamanho, outline_size=20)


def forma_cil(c, raio, altura):
    return c.sub("CylinderShape3D", {"height": float(altura), "radius": float(raio)}, ("fcil", raio, altura))


def forma_caixa(c, x, y, z):
    return c.sub("BoxShape3D", {"size": (x, y, z)}, ("fcx", x, y, z))


def corpo(c, nome="Colisao", pai="."):
    return c.no(nome, "StaticBody3D", pai, collision_layer=OBSTACULOS, collision_mask=0)


def forma(c, corpo_, nome, forma_ref, pos=(0, 0, 0), rot=(0, 0, 0), quadro=None):
    """Forma de colisão no corpo. Com `quadro`, a posição é dada no espaço daquele quadro (o corpo fica na
    origem do nó real) e a escala do quadro não vai para a forma (a medida já vem escalada)."""
    if quadro is None:
        c.no(nome, "CollisionShape3D", corpo_, pos, rot, shape=forma_ref)
        return
    t = (c.quadros[quadro][1] * T.de(pos, rot)).sem_escala()
    c.no(quadro.replace("/", "_") + "_" + nome, "CollisionShape3D", corpo_, espacial=False, transform=t,
         shape=forma_ref)


def enfeite(c, nome, pai, pos=(0, 0, 0), rot=(0, 0, 0), esc=1.0, giro=None, amp=0.0, periodo=3.0, balanco=None,
            fase=0.0):
    p = {}
    if giro:
        p["giro_graus_s"] = tuple(float(x) for x in giro)
    if amp:
        p["amplitude"] = float(amp)
    if periodo != 3.0:
        p["periodo"] = float(periodo)
    if balanco:
        p["balanco_graus"] = tuple(float(x) for x in balanco)
    if fase:
        p["fase"] = float(fase)
    return c.no(nome, "Node3D", pai, pos, rot, esc, script=S_ENFEITE, **p)


def cristal(c, nome, pai, raio, altura, cor_, pos, rot=(0, 0, 0), fase=0.0, amp=0.12, giro=0.1, periodo=3.5,
            contorno=True):
    """Cristal (octaedro) que gira e flutua no shader; `amp` em metros."""
    c.malha(nome, pai, c.octaedro(raio, altura), c.cristal(cor_, fase, amp / altura, giro, periodo, contorno), pos,
            rot)


def omni(c, nome, pai, pos, cor_, energia, alcance):
    c.no(nome, "OmniLight3D", pai, pos, light_color=cor(cor_), light_energy=float(energia),
         omni_range=float(alcance), omni_attenuation=1.2)


def particulas(c, nome, pai, pos, tamanho, cor_, perto=(1.5, 4.0), **props):
    """CPUParticles3D de pontos redondos que somem perto da câmera (salao_particula.gdshader)."""
    mat = c.shader(SH_PARTICULA, cor=cor(cor_), perto_some=float(perto[0]), perto_inteira=float(perto[1]))[1]
    quad = c.sub("QuadMesh", {"material": mat, "size": (tamanho, tamanho)}, ("quad_part", tamanho, cor_, perto))
    rampa = c.sub("Gradient", {"offsets": "PackedFloat32Array(0, 0.2, 0.75, 1)",
                               "colors": "PackedColorArray(1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 0.8, 1, 1, 1, 0)"},
                  "rampa_sumir")
    c.no(nome, "CPUParticles3D", pai, pos, mesh=quad, color_ramp=rampa, cast_shadow=0, **props)


# ---------------------------------------------------------------- estações

def estacao_pasta():
    c = Cena("EstacaoPasta", script=S_ESTACAO, cor=cor(OURO))
    rng = random.Random(11)
    anel(c, OURO, 2.0)
    ouro = c.toon(OURO)
    ouro_liso = c.toon(OURO, contorno=False)
    anil = c.toon(ANIL)
    c.malha("Base", ".", c.cilindro(1.36, 1.36, 0.1, 32), c.toon(PEDRA_ESC, contorno=False), (0, 0.05, 0))
    c.malha("BaseFriso", ".", c.cilindro(1.12, 1.12, 0.04, 32), ouro_liso, (0, 0.115, 0))

    # Púlpito com o fichário aberto.
    c.malha("Pe", ".", c.cilindro(0.4, 0.5, 0.14, 8), anil, (0, 0.17, 0))
    c.malha("Haste", ".", c.cilindro(0.15, 0.24, 0.8, 8), anil, (0, 0.62, 0))
    c.malha("Aro", ".", c.cilindro(0.21, 0.21, 0.07, 8), ouro, (0, 0.9, 0))
    tampo = c.quadro("Tampo", ".", (0, 1.1, 0.05), (22, 0, 0))
    c.malha("Mesa", tampo, c.caixa(1.15, 0.08, 0.78), anil)
    c.malha("Borda", tampo, c.caixa(1.15, 0.1, 0.06), ouro, (0, 0.05, 0.39))
    capa = c.toon((0.78, 0.5, 0.2))
    pagina = c.toon(BRANCO)
    cores_carta = [VERMELHO, AZUL, VERDE, ROXO, OURO, CIANO, VERMELHO, VERDE]
    k = 0
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        folha = c.quadro("Folha" + lado, tampo, (sinal * 0.235, 0.07, 0), (0, 0, sinal * 7))
        c.malha("Capa", folha, c.caixa(0.46, 0.035, 0.6), capa)
        c.malha("Paginas", folha, c.caixa(0.41, 0.04, 0.53), pagina, (-sinal * 0.01, 0.035, 0))
        for ix in (-1, 1):
            for iz in (-1, 1):
                c.malha(f"Carta{k + 1}", folha, c.caixa(0.14, 0.012, 0.19),
                        c.toon(cores_carta[k], contorno=False), (ix * 0.09 - sinal * 0.01, 0.06, iz * 0.12))
                k += 1
    c.malha("Lombada", tampo, c.cilindro(0.035, 0.035, 0.6, 8), c.toon(METAL), (0, 0.08, 0), (90, 0, 0))
    for i, z in enumerate((-0.18, 0.0, 0.18)):
        c.malha(f"Argola{i + 1}", tampo, c.toro(0.04, 0.062, 16, 6), ouro_liso, (0, 0.1, z), (90, 0, 0))

    # Três cartas girando em volta de um feixe de luz.
    c.malha("Feixe", ".", c.cilindro(0.8, 0.3, 1.2, 24, tampas=False),
            c.shader(SH_FEIXE, cor=cor(OURO), altura=1.2, intensidade=0.3), (0, 1.8, 0), sombra=False)
    cartas = enfeite(c, "Cartas", ".", (0, 2.2, 0), giro=(0, 24, 0), amp=0.07, periodo=3.2)
    fundo = c.toon((0.16, 0.17, 0.36), contorno=False)
    texto = c.toon((0.82, 0.8, 0.72), contorno=False)
    for i, cor_arte in enumerate((VERMELHO, AZUL, VERDE)):
        ang = i * 120
        carta = c.quadro(f"Carta{i + 1}", cartas, (0.66 * sen(ang), 0.05 * (i - 1), 0.66 * cos(ang)),
                         (-8, ang, 4 * (i - 1)))
        c.malha("Moldura", carta, c.caixa(0.44, 0.62, 0.022), ouro, sombra=False)
        c.malha("Fundo", carta, c.caixa(0.385, 0.565, 0.03), fundo)
        c.malha("Arte", carta, c.caixa(0.32, 0.27, 0.038), c.luz(cor_arte, 0.4), (0, 0.11, 0))
        c.malha("Texto", carta, c.caixa(0.32, 0.15, 0.038), texto, (0, -0.16, 0))

    # Estante de fichários atrás.
    madeira = c.toon((0.3, 0.27, 0.5))
    z_est = -1.2
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        c.malha("Montante" + lado, ".", c.caixa(0.16, 2.7, 0.44), madeira, (sinal * 1.02, 1.35, z_est))
    c.malha("Fundo", ".", c.caixa(1.9, 2.6, 0.06), c.toon((0.16, 0.16, 0.32), contorno=False), (0, 1.35, z_est - 0.18))
    c.malha("Topo", ".", c.caixa(2.36, 0.16, 0.52), madeira, (0, 2.78, z_est))
    c.malha("Frontao", ".", c.prisma(2.36, 0.5, 0.4), ouro, (0, 3.11, z_est))
    c.malha("Gema", ".", c.octaedro(0.12, 0.3), c.luz(OURO), (0, 3.08, z_est + 0.24))
    cores_ficha = [(0.86, 0.62, 0.24), (0.7, 0.46, 0.18), (0.94, 0.8, 0.45), (0.55, 0.3, 0.22), VERMELHO, AZUL,
                   VERDE, ROXO]
    n = 0
    for ip, y in enumerate((0.22, 0.92, 1.62)):
        c.malha(f"Prateleira{ip + 1}", ".", c.caixa(1.9, 0.07, 0.4), madeira, (0, y, z_est))
        x = -0.9
        while x < 0.72:
            larg = rng.uniform(0.15, 0.24)
            alt = rng.uniform(0.42, 0.6)
            if rng.random() < 0.14:
                x += rng.uniform(0.1, 0.2)
                continue
            cor_f = cores_ficha[rng.randrange(len(cores_ficha))] if rng.random() < 0.45 else cores_ficha[rng.randrange(4)]
            inclinar = rng.uniform(-9, 9) if rng.random() < 0.2 else 0.0
            c.malha(f"Ficha{n + 1}", ".", c.caixa(round(larg, 2), round(alt, 2), 0.3), c.toon(cor_f),
                    (x + larg / 2, y + 0.035 + alt / 2, z_est + 0.02), (0, 0, inclinar))
            x += larg + 0.02
            n += 1

    col = corpo(c)
    forma(c, col, "Pulpito", forma_cil(c, 0.6, 1.5), (0, 0.75, 0))
    forma(c, col, "Estante", forma_caixa(c, 2.4, 3.0, 0.6), (0, 1.5, z_est))
    omni(c, "Luz", ".", (0, 2.1, 0.9), (1.0, 0.82, 0.5), 0.8, 5.5)
    rotulo(c, "Pasta", 3.95)
    c.salvar(PASTA + "estacao_pasta.tscn")


def estacao_desafiar():
    c = Cena("EstacaoDesafiar", script=S_ESTACAO, cor=cor(VERMELHO))
    anel(c, VERMELHO, 2.0)
    metal = c.toon(METAL)
    pedra = c.toon(PEDRA_ESC)
    rubro = c.toon(VERMELHO)
    ouro_liso = c.toon(OURO, contorno=False)

    # Pedestal do holograma.
    c.malha("Pedestal", ".", c.cilindro(0.82, 0.95, 0.26, 6), metal, (0, 0.13, 0))
    c.malha("PedestalMeio", ".", c.cilindro(0.64, 0.74, 0.22, 6), c.toon((0.5, 0.2, 0.22)), (0, 0.37, 0))
    c.malha("Lente", ".", c.cilindro(0.5, 0.5, 0.04, 24), c.luz((1.0, 0.4, 0.25)), (0, 0.5, 0))
    c.malha("Feixe", ".", c.cilindro(1.0, 0.45, 2.0, 24, tampas=False),
            c.shader(SH_FEIXE, cor=cor((1.0, 0.4, 0.25)), altura=2.0, intensidade=0.34), (0, 1.52, 0), sombra=False)
    holo = c.no("Holograma", "Node3D", ".", (0, 0.56, 0), script=S_HOLO)
    c.no("Pivo", "Node3D", holo)
    vazio = enfeite(c, "SemOponente", holo, (0, 0.95, 0), giro=(0, 40, 0), amp=0.08)
    c.malha("Marca", vazio, c.octaedro(0.35, 0.9), c.shader(SH_HOLO, cor=cor((1.0, 0.36, 0.22))), sombra=False)

    # Portão de duelo atrás.
    portao = c.quadro("Portao", ".", (0, 0, -2.0))
    c.malha("Soleira", portao, c.caixa(4.7, 0.12, 1.3), c.toon(PEDRA_ESC, contorno=False), (0, 0.06, 0))
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        x = sinal * 1.95
        c.malha("Sapata" + lado, portao, c.caixa(0.85, 0.4, 0.85), metal, (x, 0.2, 0))
        c.malha("Pilar" + lado, portao, c.caixa(0.56, 4.0, 0.56), pedra, (x, 2.2, 0))
        c.malha("Cinta" + lado, portao, c.caixa(0.64, 0.24, 0.64), rubro, (x, 3.5, 0))
        c.malha("Flamula" + lado, portao, c.caixa(0.42, 1.7, 0.04), rubro, (x, 2.35, 0.31))
        c.malha("FlamulaPonta" + lado, portao, c.prisma(0.42, 0.3, 0.04), rubro, (x, 1.35, 0.31), (0, 0, 180))
        c.malha("FlamulaMarca" + lado, portao, c.caixa(0.2, 0.2, 0.06), ouro_liso, (x, 2.6, 0.32), (0, 0, 45))
        c.malha("PontaTelhado" + lado, portao, c.caixa(0.62, 0.26, 0.76), metal, (sinal * 3.12, 4.86, 0),
                (0, 0, sinal * 24))
        # Braseiro à frente de cada pilar; a chama gira e pulsa no shader do cristal.
        c.malha("PosteBrasa" + lado, portao, c.cilindro(0.06, 0.06, 1.1, 8), metal, (x, 0.55, 1.0))
        c.malha("Taca" + lado, portao, c.cilindro(0.3, 0.14, 0.22, 10), metal, (x, 1.2, 1.0))
        fase = 0.0 if sinal < 0 else 0.4
        c.malha("Fogo" + lado, portao, c.cilindro(0.0, 0.2, 0.46, 6),
                c.cristal((1.0, 0.5, 0.2), fase, 0.04, 0.3, 0.7, contorno=False), (x, 1.5, 1.0))
        c.malha("Miolo" + lado, portao, c.cilindro(0.0, 0.11, 0.3, 6),
                c.cristal((1.0, 0.85, 0.5), fase + 0.3, 0.05, -0.4, 0.5, contorno=False), (x, 1.45, 1.0))
    c.malha("Verga", portao, c.caixa(5.0, 0.42, 0.62), rubro, (0, 4.4, 0))
    c.malha("Telhado", portao, c.caixa(5.9, 0.26, 0.76), metal, (0, 4.76, 0))
    c.malha("Veu", portao, c.quad(3.34, 4.0),
            c.shader(SH_LINHA, cor=cor((1.0, 0.3, 0.22)), brilho_base=0.07, brilho_pulso=0.2, pulsos=4.0,
                     velocidade=-0.22, miolo=1.0, sumir_pontas=0.12), (0, 2.2, 0), sombra=False)
    # Emblema: escudo com duas espadas cruzadas.
    c.malha("Escudo", portao, c.cilindro(0.66, 0.66, 0.12, 24), metal, (0, 4.5, 0.34), (90, 0, 0))
    c.malha("EscudoAro", portao, c.toro(0.6, 0.7, 24, 6), ouro_liso, (0, 4.5, 0.38), (90, 0, 0))
    aco = c.toon((0.7, 0.76, 0.88))
    for nome, giro in (("EspadaA", 42), ("EspadaB", -42)):
        esp = c.quadro(nome, portao, (0, 4.5, 0.46 if giro > 0 else 0.5), (0, 0, giro))
        c.malha("Lamina", esp, c.caixa(0.1, 1.15, 0.04), aco, (0, 0.2, 0), sombra=False)
        c.malha("Ponta", esp, c.prisma(0.1, 0.16, 0.04), aco, (0, 0.855, 0), sombra=False)
        c.malha("Guarda", esp, c.caixa(0.36, 0.07, 0.06), ouro_liso, (0, -0.4, 0))
        c.malha("Punho", esp, c.caixa(0.07, 0.24, 0.05), c.toon(MADEIRA_ESC, contorno=False), (0, -0.55, 0))

    col = corpo(c)
    forma(c, col, "Pedestal", forma_cil(c, 0.85, 0.6), (0, 0.3, 0))
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        forma(c, col, "Pilar" + lado, forma_caixa(c, 0.85, 4.4, 0.85), (sinal * 1.95, 2.2, -2.0))
        forma(c, col, "Brasa" + lado, forma_cil(c, 0.25, 1.4), (sinal * 1.95, 0.7, -1.0))
    omni(c, "Luz", ".", (0, 2.0, 0.9), (1.0, 0.5, 0.38), 0.9, 6.0)
    rotulo(c, "Desafiar", 5.75, -2.0)
    c.salvar(PASTA + "estacao_desafiar.tscn")


def alvo_de_aneis(c, pai, raio, pos, rot=(0, 0, 0), prefixo="Alvo"):
    """Alvo de anéis: discos concêntricos virados para +Z do pai."""
    alvo = c.quadro(prefixo, pai, pos, rot)
    faixas = [(1.0, BRANCO), (0.76, VERDE), (0.52, BRANCO), (0.3, VERDE), (0.13, VERMELHO)]
    for i, (fracao, cor_) in enumerate(faixas):
        c.malha(f"Anel{i + 1}", alvo, c.cilindro(raio * fracao, raio * fracao, 0.03, 24),
                c.toon(cor_, contorno=(i == 0)), (0, 0, 0.012 * i), (90, 0, 0), sombra=False)


def estacao_treino():
    c = Cena("EstacaoTreino", script=S_ESTACAO, cor=cor(VERDE))
    anel(c, VERDE, 2.0, pos=(0, 0.07, 0))
    madeira = c.toon(MADEIRA)
    madeira_esc = c.toon(MADEIRA_ESC)
    palha = c.toon(PALHA)

    # Tatame.
    zc = -0.5
    c.malha("Tatame", ".", c.caixa(3.7, 0.05, 3.7), c.toon((0.22, 0.56, 0.4), contorno=False), (0, 0.025, zc))
    escuro = c.toon((0.1, 0.3, 0.24), contorno=False)
    for i, (dx, dz, sx, sz) in enumerate(((0, 1.8, 3.9, 0.2), (0, -1.8, 3.9, 0.2), (1.85, 0, 0.2, 3.5),
                                         (-1.85, 0, 0.2, 3.5))):
        c.malha(f"Borda{i + 1}", ".", c.caixa(sx, 0.07, sz), escuro, (dx, 0.035, zc + dz))
    for i, (dx, dz, sx, sz) in enumerate(((0, 0, 3.5, 0.05), (-0.92, 0.9, 0.05, 1.75), (0.92, -0.9, 0.05, 1.75))):
        c.malha(f"Friso{i + 1}", ".", c.caixa(sx, 0.056, sz), escuro, (dx, 0.03, zc + dz))

    # Boneco de treino (balança devagar): poste, tronco de palha, braços e o alvo de anéis no peito.
    boneco = enfeite(c, "Boneco", ".", (0, 0.05, -1.1), esc=1.18, balanco=(1.5, 0, 2.5), periodo=2.8)
    c.malha("Sapata", boneco, c.cilindro(0.44, 0.44, 0.12, 12), madeira_esc, (0, 0.06, 0))
    c.malha("Poste", boneco, c.cilindro(0.075, 0.075, 1.2, 8), madeira, (0, 0.7, 0))
    c.malha("Tronco", boneco, c.cilindro(0.3, 0.22, 0.78, 12), palha, (0, 1.32, 0))
    for i, (y, raio) in enumerate(((1.02, 0.25), (1.6, 0.305))):
        c.malha(f"Corda{i + 1}", boneco, c.cilindro(raio, raio, 0.06, 12), c.toon(MADEIRA_ESC, contorno=False),
                (0, y, 0))
    c.malha("Travessa", boneco, c.cilindro(0.055, 0.055, 1.5, 8), madeira, (0, 1.55, 0), (0, 0, 90))
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        c.malha("Punho" + lado, boneco, c.cilindro(0.11, 0.11, 0.3, 8), palha, (sinal * 0.7, 1.55, 0), (0, 0, 90))
    c.malha("Cabeca", boneco, c.esfera(0.23, seg=12, aneis=6), palha, (0, 2.0, 0))
    c.malha("Faixa", boneco, c.cilindro(0.235, 0.235, 0.07, 12), c.toon(VERDE, contorno=False), (0, 2.05, 0))
    c.malha("FaixaPonta", boneco, c.caixa(0.07, 0.3, 0.03), c.toon(VERDE, contorno=False), (0.12, 1.93, 0.24),
            (20, 0, -25))
    alvo_de_aneis(c, boneco, 0.3, (0, 1.32, 0.29))

    # Alvo grande num cavalete, à esquerda.
    cav = c.quadro("Cavalete", ".", (-1.75, 0.05, -1.5), (0, 24, 0))
    for i, (x, z, rx, rz) in enumerate(((-0.42, 0.1, -8, -8), (0.42, 0.1, -8, 8), (0, -0.45, 14, 0))):
        c.malha(f"Perna{i + 1}", cav, c.caixa(0.07, 1.9, 0.07), madeira, (x, 0.92, z), (rx, 0, rz))
    alvo_de_aneis(c, cav, 0.56, (0, 1.32, 0.16), (-9, 0, 0), "AlvoGrande")

    # Suporte de armas de madeira, à direita.
    sup = c.quadro("Suporte", ".", (1.75, 0.05, -1.55), (0, -24, 0))
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        c.malha("Pe" + lado, sup, c.caixa(0.09, 1.3, 0.4), madeira_esc, (sinal * 0.6, 0.65, 0))
    for i, y in enumerate((0.42, 1.18)):
        c.malha(f"Trave{i + 1}", sup, c.caixa(1.3, 0.08, 0.1), madeira_esc, (0, y, 0.08))
    for i, (x, alt, inc) in enumerate(((-0.36, 1.5, -5), (-0.08, 1.75, 3), (0.2, 1.45, -3), (0.44, 1.6, 6))):
        c.malha(f"Arma{i + 1}", sup, c.caixa(0.07, alt, 0.05), madeira, (x, alt / 2 + 0.03, 0.17), (-7, 0, inc))
        c.malha(f"Guarda{i + 1}", sup, c.caixa(0.22, 0.05, 0.07), c.toon(VERDE if i % 2 else OURO, contorno=False),
                (x, 0.42, 0.21), (-7, 0, inc))

    # Pórtico do dojo ao fundo, com a faixa do alvo (balança) e lanternas.
    zf = zc - 2.1
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        x = sinal * 2.1
        c.malha("Coluna" + lado, ".", c.cilindro(0.1, 0.1, 3.8, 8), madeira_esc, (x, 1.9, zf))
        c.malha("Lanterna" + lado, ".", c.esfera(0.16, seg=10, aneis=5), c.luz((0.6, 1.0, 0.7)), (x, 4.0, zf))
    c.malha("Trave", ".", c.caixa(5.0, 0.18, 0.22), madeira_esc, (0, 3.62, zf))
    c.malha("TraveBaixa", ".", c.caixa(4.3, 0.1, 0.14), madeira, (0, 3.3, zf))
    faixa = enfeite(c, "Faixa", ".", (0, 3.25, zf), balanco=(3.0, 0, 0), periodo=4.2)
    c.malha("Pano", faixa, c.caixa(2.5, 1.05, 0.04), c.toon((0.2, 0.52, 0.38)), (0, -0.55, 0), sombra=False)
    c.malha("PanoBarra", faixa, c.caixa(2.5, 0.09, 0.06), c.toon(OURO, contorno=False), (0, -1.05, 0))
    alvo_de_aneis(c, faixa, 0.38, (0, -0.52, 0.03), prefixo="Emblema")

    col = corpo(c)
    forma(c, col, "Boneco", forma_cil(c, 0.48, 2.6), (0, 1.3, -1.1))
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        forma(c, col, "Portico" + lado, forma_cil(c, 0.18, 3.8), (sinal * 2.1, 1.9, zf))
    forma(c, col, "Cavalete", forma_cil(c, 0.55, 2.0), (-1.75, 1.0, -1.5))
    forma(c, col, "Suporte", forma_caixa(c, 1.5, 1.9, 0.6), (1.75, 0.95, -1.5), (0, -24, 0))
    omni(c, "Luz", ".", (0, 2.2, 0.6), (0.6, 1.0, 0.72), 0.75, 5.5)
    rotulo(c, "Treino", 4.5, -2.2)
    c.salvar(PASTA + "estacao_treino.tscn")


def estacao_saida():
    # O Nó fica mais longe da chegada: letra maior e tamanho cheio a 19 m (na tela, igual às outras placas).
    c = Cena("EstacaoSaida", script=S_ESTACAO, cor=cor(CIANO), distancia_tamanho_cheio=19.0)
    pedra_esc = c.toon(PEDRA_ESC)
    metal = c.toon(METAL)
    luz = c.luz(CIANO)

    # Degraus circulares; a colisão é um tronco de cone (rampa) para o Explorador subir sem tropeçar.
    degraus = ((3.92, 0.13), (3.32, 0.26), (2.77, 0.39))
    for i, (raio, topo) in enumerate(degraus):
        c.malha(f"Degrau{i + 1}", ".", c.cilindro(raio, raio, 0.13, 48),
                c.toon((0.36, 0.38, 0.6) if i != 1 else (0.24, 0.26, 0.45), contorno=False), (0, topo - 0.065, 0))
    c.malha("FrisoDegrau", ".", c.toro(2.42, 2.62, 48, 6), c.toon(OURO, contorno=False), (0, 0.39, 0),
            esc=(1, 0.2, 1))
    anel(c, CIANO, 1.95, pos=(0, 0.43, 0))
    pontos = []
    for raio, y in ((4.0, 0.0), (2.78, 0.39)):
        for i in range(20):
            a = i * 18
            pontos += [raio * sen(a), y, raio * cos(a)]
    rampa = c.sub("ConvexPolygonShape3D", {"points": "PackedVector3Array(" + ", ".join(f"{p:.4f}" for p in pontos) + ")"})

    # O Nó: anel grande de pé com o redemoinho dentro.
    zp = -0.95
    portal = c.quadro("Portal", ".", (0, 3.05, zp))
    c.malha("Aro", portal, c.toro(2.25, 2.85, 48, 10), pedra_esc, rot=(90, 0, 0))
    c.malha("AroLuz", portal, c.toro(2.16, 2.3, 48, 6), luz, (0, 0, 0.0), (90, 0, 0), esc=(1, 1.9, 1))
    c.malha("Redemoinho", portal, c.quad(4.5, 4.5), c.shader(SH_PORTAL, energia=1.15), (0, 0, 0), sombra=False)
    for i in range(12):
        a = i * 30 + 15
        c.malha(f"Runa{i + 1}", portal, c.caixa(0.14, 0.34, 0.08), luz, (2.56 * sen(a), 2.56 * cos(a), 0.3),
                (0, 0, -a))
    orbita = enfeite(c, "Orbita", portal, giro=(0, 0, 14))
    for i in range(6):
        a = i * 60
        c.malha(f"Segmento{i + 1}", orbita, c.caixa(1.25, 0.13, 0.13), luz, (3.2 * sen(a), 3.2 * cos(a), 0.05),
                (0, 0, -a))

    # Contrafortes que seguram o aro e obeliscos com cristais à frente.
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        x = sinal * 2.75
        c.malha("Contraforte" + lado, ".", c.caixa(1.0, 2.1, 1.2), pedra_esc, (x, 1.05, zp))
        c.malha("ContraforteTopo" + lado, ".", c.caixa(1.16, 0.2, 1.36), metal, (x, 2.2, zp))
        c.malha("Fenda" + lado, ".", c.caixa(0.14, 1.3, 0.06), luz, (x, 1.15, zp + 0.6))
        ox = sinal * 3.55
        c.malha("ObeliscoBase" + lado, ".", c.caixa(0.7, 0.3, 0.7), metal, (ox, 0.15, 1.75))
        c.malha("Obelisco" + lado, ".", c.cilindro(0.17, 0.3, 2.0, 4), pedra_esc, (ox, 1.3, 1.75), (0, 45, 0))
        c.malha("ObeliscoFaixa" + lado, ".", c.caixa(0.4, 0.1, 0.4), luz, (ox, 0.9, 1.75))
        cristal(c, "Cristal" + lado, ".", 0.2, 0.62, CIANO, (ox, 2.85, 1.75), fase=0.0 if sinal < 0 else 0.5,
                amp=0.13, giro=0.1 * sinal, periodo=2.9)

    # Fagulhas saindo do redemoinho.
    particulas(c, "Fagulhas", ".", (0, 3.05, zp + 0.15), 0.1, (0.5, 0.95, 1.0), perto=(0.8, 2.5), amount=46,
               lifetime=2.4, preprocess=2.0, emission_shape=6, emission_ring_axis=(0, 0, 1),
               emission_ring_height=0.1, emission_ring_radius=2.1, emission_ring_inner_radius=0.4,
               direction=(0, 0, 1), spread=28.0, gravity=(0, 0.5, 0), initial_velocity_min=0.5,
               initial_velocity_max=1.4, scale_amount_min=0.5, scale_amount_max=1.3)

    col = corpo(c)
    forma(c, col, "Rampa", rampa)
    forma(c, col, "Portal", forma_caixa(c, 6.2, 5.6, 0.5), (0, 2.8, zp))
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        forma(c, col, "Obelisco" + lado, forma_cil(c, 0.35, 2.4), (sinal * 3.55, 1.2, 1.75))
    omni(c, "Luz", ".", (0, 2.6, 1.2), (0.5, 0.92, 1.0), 1.2, 8.0)
    rotulo(c, "Saída (Nó)", 6.9, zp, 150)
    c.salvar(PASTA + "estacao_saida.tscn")


# ---------------------------------------------------------------- átrio

def nucleo_rede():
    """Centro do átrio: lente no piso e o emblema da Rede em holograma (dá para atravessar: sem colisão,
    para não barrar a linha reta da chegada até o Nó). No alto, o emblema grande que se vê de longe."""
    c = Cena("NucleoRede")
    anel(c, (0.45, 0.85, 1.0), 2.3, minimo=0.25, nome="Sigilo")
    c.malha("Lente", ".", c.cilindro(0.6, 0.6, 0.03, 24), c.luz(CIANO), (0, 0.02, 0))
    c.malha("LenteAro", ".", c.toro(0.6, 0.72, 32, 6), c.toon(OURO, contorno=False), (0, 0.02, 0), esc=(1, 0.4, 1))
    c.malha("Feixe", ".", c.cilindro(0.8, 0.5, 1.7, 24, tampas=False),
            c.shader(SH_FEIXE, cor=cor(CIANO), altura=1.7, intensidade=0.2), (0, 0.9, 0), sombra=False)
    holo_baixo = c.shader(SH_HOLO, cor=cor((0.4, 0.88, 1.0)), opacidade=0.42, linhas_por_metro=22.0)
    gema = enfeite(c, "Cristal", ".", (0, 1.25, 0), giro=(0, 32, 0), amp=0.07, periodo=3.6)
    c.malha("Gema", gema, c.octaedro(0.27, 0.9), holo_baixo, sombra=False)
    for i, (rot, giro) in enumerate((((25, 0, 10), (0, 40, 0)), ((-65, 30, 0), (0, -28, 0)))):
        aro = enfeite(c, f"Aro{i + 1}", ".", (0, 1.25, 0), rot, giro=giro)
        c.malha("Malha", aro, c.toro(0.54 + i * 0.11, 0.59 + i * 0.11, 32, 6), holo_baixo, sombra=False)
    orbita = enfeite(c, "Orbita", ".", (0, 1.25, 0), giro=(0, -55, 0))
    for i in range(4):
        a = i * 90
        c.malha(f"Lasca{i + 1}", orbita, c.octaedro(0.06, 0.2), holo_baixo,
                (0.86 * sen(a), 0.2 * (-1) ** i, 0.86 * cos(a)), sombra=False)

    holo = c.shader(SH_HOLO, cor=cor((0.45, 0.9, 1.0)), opacidade=0.4, linhas_por_metro=6.0)
    emblema = enfeite(c, "Emblema", ".", (0, 12.0, 0), giro=(0, 9, 0), amp=0.3, periodo=7.0)
    c.malha("AroGrande", emblema, c.toro(3.0, 3.22, 48, 6), holo, sombra=False)
    aro_b = enfeite(c, "AroInclinado", emblema, rot=(62, 0, 0), giro=(0, 22, 0))
    c.malha("Malha", aro_b, c.toro(2.3, 2.46, 40, 6), holo, sombra=False)
    aro_c = enfeite(c, "AroCruzado", emblema, rot=(-58, 40, 0), giro=(0, -17, 0))
    c.malha("Malha", aro_c, c.toro(1.75, 1.88, 36, 6), holo, sombra=False)
    c.malha("Estrela", emblema, c.octaedro(0.8, 2.6), c.luz((0.75, 1.0, 1.0), 0.65))
    c.salvar(PASTA + "nucleo_rede.tscn")


RAIO_COLUNAS = 15.2
PASSO_COLUNAS = 30.0


def coluna(c, q_, fase):
    """Coluna do anel do átrio. +Z do quadro aponta para fora; +X para a próxima coluna. Traz a viga, as
    mísulas e a mureta do vão até a próxima coluna."""
    pedra = c.toon(PEDRA)
    pedra_esc = c.toon(PEDRA_ESC)
    metal = c.toon(METAL, contorno=False)
    ouro = c.toon(OURO, contorno=False)
    luz = c.luz(CIANO)
    c.malha("Plinto", q_, c.caixa(1.3, 0.5, 1.3), pedra_esc, (0, 0.25, 0))
    c.malha("PlintoTopo", q_, c.caixa(1.06, 0.26, 1.06), metal, (0, 0.63, 0))
    c.malha("Fuste", q_, c.cilindro(0.42, 0.5, 6.4, 12), pedra, (0, 3.96, 0))
    c.malha("CintaBaixa", q_, c.cilindro(0.55, 0.55, 0.2, 12), ouro, (0, 1.5, 0))
    c.malha("Filete", q_, c.cilindro(0.505, 0.505, 0.07, 12), luz, (0, 1.78, 0))
    c.malha("CintaAlta", q_, c.cilindro(0.465, 0.465, 0.16, 12), ouro, (0, 6.5, 0))
    c.malha("Capitel", q_, c.cilindro(0.78, 0.42, 0.5, 12), pedra_esc, (0, 7.4, 0))
    c.malha("Abaco", q_, c.caixa(1.6, 0.26, 1.6), pedra_esc, (0, 7.78, 0))
    # Lanterna virada para o centro do átrio (-Z).
    c.malha("Braco", q_, c.caixa(0.08, 0.08, 0.6), metal, (0, 3.45, -0.72))
    c.malha("Lanterna", q_, c.esfera(0.17, seg=10, aneis=5), c.luz(LUZ_QUENTE), (0, 3.22, -0.98))
    c.malha("LanternaTopo", q_, c.cilindro(0.13, 0.13, 0.07, 8), metal, (0, 3.42, -0.98))
    cristal(c, "Cristal", q_, 0.27, 1.0, CIANO, (0, 9.05, 0), fase=fase, amp=0.16, giro=0.11, periodo=3.8)

    # Vão até a próxima coluna: ponto médio da corda e rumo dela.
    meio = PASSO_COLUNAS / 2
    corda = 2 * RAIO_COLUNAS * sen(meio)
    mx = corda / 2 * cos(meio)
    mz = -corda / 2 * sen(meio)
    c.malha("Viga", q_, c.caixa(corda + 0.3, 0.46, 0.52), pedra_esc, (mx, 8.14, mz), (0, meio, 0))
    c.malha("VigaFriso", q_, c.caixa(corda - 1.4, 0.07, 0.56), ouro, (mx, 7.9, mz), (0, meio, 0))
    for nome, giro_y in (("MisulaA", meio), ("MisulaB", 180 - meio)):
        c.malha(nome, q_, c.caixa(1.9, 0.22, 0.3), pedra_esc, (1.15 * cos(giro_y), 7.3, -1.15 * sen(giro_y)),
                (0, giro_y, 36))
    c.malha("Mureta", q_, c.caixa(corda - 1.2, 0.72, 0.36), pedra_esc, (mx, 0.36, mz), (0, meio, 0))
    c.malha("Corrimao", q_, c.caixa(corda - 1.1, 0.09, 0.48), metal, (mx, 0.76, mz), (0, meio, 0))
    c.malha("MuretaLuz", q_, c.caixa(corda - 2.0, 0.06, 0.4), luz, (mx, 0.42, mz), (0, meio, 0))


def estandarte(c, q_):
    """Estandarte da Rede pendurado numa viga (origem do quadro = ponto onde prende)."""
    ouro = c.toon(OURO, contorno=False)
    pano = c.toon(ANIL)
    c.malha("Vara", q_, c.cilindro(0.045, 0.045, 2.1, 8), c.toon(METAL, contorno=False), (0, -0.12, 0), (0, 0, 90))
    c.malha("Pano", q_, c.caixa(1.7, 3.0, 0.05), pano, (0, -1.62, 0))
    c.malha("Ponta", q_, c.prisma(1.7, 0.7, 0.05), pano, (0, -3.47, 0), (0, 0, 180))
    for sinal in (-1, 1):
        c.malha("Barra", q_, c.caixa(0.1, 3.0, 0.07), ouro, (sinal * 0.8, -1.62, 0))
    c.malha("BarraTopo", q_, c.caixa(1.7, 0.12, 0.07), ouro, (0, -0.18, 0))
    c.malha("Losango", q_, c.caixa(0.78, 0.78, 0.08), ouro, (0, -1.57, 0), (0, 0, 45))
    c.malha("LosangoDentro", q_, c.caixa(0.5, 0.5, 0.1), c.toon(ANIL, contorno=False), (0, -1.57, 0), (0, 0, 45))
    c.malha("Nucleo", q_, c.caixa(0.22, 0.22, 0.12), c.luz(CIANO), (0, -1.57, 0), (0, 0, 45))
    c.malha("Traco", q_, c.caixa(0.9, 0.08, 0.08), ouro, (0, -2.67, 0))


def ilha_flutuante(c, q_, fase):
    """Ilha flutuante com torre, para o horizonte do átrio. Longe demais para sombra: nada aqui projeta."""
    rocha = c.toon((0.42, 0.36, 0.6))
    rocha_esc = c.toon((0.3, 0.26, 0.48))
    relva = c.toon((0.3, 0.66, 0.6))
    pedra = c.toon((0.72, 0.72, 0.86))
    telha = c.toon((0.2, 0.24, 0.52))

    def peca(nome, mesh, mat, pos, rot=(0, 0, 0)):
        c.malha(nome, q_, mesh, mat, pos, rot, sombra=False)

    peca("Rocha", c.cilindro(6.0, 1.3, 7.0, 9), rocha, (0, -3.5, 0))
    peca("RochaPonta", c.cilindro(1.5, 0.0, 3.5, 7), rocha_esc, (0.3, -8.6, 0.2))
    peca("RochaLateral", c.cilindro(2.6, 0.4, 4.2, 7), rocha_esc, (4.6, -2.4, -1.8), (0, 30, 10))
    peca("Relva", c.cilindro(6.2, 6.0, 0.7, 9), relva, (0, 0.3, 0))
    peca("RelvaLateral", c.cilindro(2.7, 2.6, 0.5, 7), relva, (4.75, -0.1, -1.8), (0, 30, 10))
    peca("Torre", c.cilindro(1.05, 1.4, 7.0, 8), pedra, (-0.8, 4.1, 0.4))
    peca("Sacada", c.cilindro(1.5, 1.2, 0.4, 8), telha, (-0.8, 6.6, 0.4))
    peca("Telhado", c.cilindro(0.0, 1.75, 2.8, 8), telha, (-0.8, 9.0, 0.4))
    for i, (a, y) in enumerate(((0, 3.4), (120, 5.2), (240, 2.2), (60, 1.6))):
        peca(f"Janela{i + 1}", c.caixa(0.34, 0.62, 0.2), c.luz(LUZ_QUENTE),
             (-0.8 + 1.18 * sen(a), y, 0.4 + 1.18 * cos(a)), (0, a, 0))
    cristal(c, "Farol", q_, 0.45, 1.5, CIANO, (-0.8, 11.3, 0.4), fase=fase, amp=0.25, giro=0.08, periodo=4.0)
    peca("TorreMenor", c.cilindro(0.6, 0.75, 3.2, 6), pedra, (2.6, 2.2, 2.4))
    peca("TelhadoMenor", c.cilindro(0.0, 0.95, 1.5, 6), telha, (2.6, 4.55, 2.4))
    for i, (x, z, r) in enumerate(((-3.6, -2.4, 1.1), (3.4, -3.0, 0.9), (-2.6, 3.6, 0.85))):
        peca(f"Tronco{i + 1}", c.cilindro(0.18, 0.18, 1.2, 6), c.toon(MADEIRA_ESC, contorno=False), (x, 1.2, z))
        peca(f"Copa{i + 1}", c.esfera(r, seg=8, aneis=4), c.toon((0.36, 0.76, 0.62)), (x, 2.3 + r * 0.4, z))


def cristal_flutuante(c, q_, fase):
    """Grupo de cristais que flutuam juntos (mesma fase) em volta do átrio."""
    roxo = (0.72, 0.55, 1.0)
    comum = dict(fase=fase, amp=0.35, giro=0.04, periodo=5.5)
    cristal(c, "Gema", q_, 0.5, 1.9, CIANO, (0, 0, 0), **comum)
    cristal(c, "Lasca1", q_, 0.2, 0.75, roxo, (0.75, 0.35, 0.2), (0, 0, -14), **comum)
    cristal(c, "Lasca2", q_, 0.15, 0.55, CIANO, (-0.6, -0.5, -0.3), (0, 0, 18), **comum)
    cristal(c, "Lasca3", q_, 0.11, 0.4, roxo, (-0.2, 0.95, 0.55), (10, 0, 6), **comum)


def banco(c, q_, colisores):
    """Banco de praça (frente = +Z)."""
    madeira = c.toon(MADEIRA)
    pedra = c.toon(PEDRA_ESC)
    c.malha("Assento", q_, c.caixa(1.9, 0.11, 0.56), madeira, (0, 0.47, 0))
    c.malha("Encosto", q_, c.caixa(1.9, 0.42, 0.09), madeira, (0, 0.9, -0.3), (-10, 0, 0))
    for sinal in (-1, 1):
        c.malha("Pe", q_, c.caixa(0.2, 0.42, 0.56), pedra, (sinal * 0.75, 0.21, 0))
        c.malha("Apoio", q_, c.caixa(0.1, 0.62, 0.1), pedra, (sinal * 0.75, 0.75, -0.3), (-10, 0, 0))
    forma(c, colisores, "Banco", forma_caixa(c, 1.9, 1.1, 0.7), (0, 0.55, -0.05), quadro=q_)


def caixote(c, q_, colisores, esc=1.0):
    madeira = c.toon(MADEIRA)
    escuro = c.toon(MADEIRA_ESC, contorno=False)
    c.malha("Caixa", q_, c.caixa(0.8, 0.8, 0.8), madeira, (0, 0.4, 0))
    for y in (0.1, 0.7):
        c.malha("Cinta", q_, c.caixa(0.85, 0.1, 0.85), escuro, (0, y, 0))
    for x, z in ((-0.37, -0.37), (0.37, -0.37), (-0.37, 0.37), (0.37, 0.37)):
        c.malha("Quina", q_, c.caixa(0.11, 0.8, 0.11), escuro, (x, 0.4, z))
    c.malha("Selo", q_, c.caixa(0.24, 0.24, 0.03), c.toon(OURO, contorno=False), (0, 0.4, 0.41), (0, 0, 45))
    lado = round(0.85 * esc, 3)
    # Cilindro alto (sem quina para entalar e sem dar para subir em cima; playtest de 2026-11-23).
    forma(c, colisores, "Caixote", forma_cil(c, round(lado * 0.6, 3), 2.2), (0, 1.1, 0), quadro=q_)


def poste_luz(c, q_, colisores):
    metal = c.toon(METAL)
    liso = c.toon(METAL, contorno=False)
    c.malha("Base", q_, c.cilindro(0.24, 0.24, 0.3, 8), metal, (0, 0.15, 0))
    c.malha("Haste", q_, c.cilindro(0.06, 0.06, 2.9, 8), metal, (0, 1.75, 0))
    c.malha("Aro", q_, c.cilindro(0.1, 0.1, 0.08, 8), c.toon(OURO, contorno=False), (0, 1.1, 0))
    c.malha("Suporte", q_, c.cilindro(0.13, 0.13, 0.14, 8), liso, (0, 3.24, 0))
    c.malha("Globo", q_, c.esfera(0.24, seg=12, aneis=6), c.luz(LUZ_QUENTE), (0, 3.5, 0))
    c.malha("Chapeu", q_, c.cilindro(0.0, 0.32, 0.22, 8), liso, (0, 3.82, 0))
    forma(c, colisores, "Poste", forma_cil(c, 0.2, 3.0), (0, 1.5, 0), quadro=q_)


def canteiro(c, q_, colisores):
    folha = c.toon(FOLHA)
    folha_clara = c.toon((0.42, 0.8, 0.56))
    c.malha("Vaso", q_, c.cilindro(1.0, 0.85, 0.55, 8), c.toon(PEDRA_ESC), (0, 0.275, 0))
    c.malha("VasoAro", q_, c.cilindro(1.06, 1.06, 0.1, 8), c.toon(METAL, contorno=False), (0, 0.55, 0))
    c.malha("Terra", q_, c.cilindro(0.9, 0.9, 0.04, 8), c.toon(MADEIRA_ESC, contorno=False), (0, 0.6, 0))
    c.malha("Arbusto1", q_, c.esfera(0.62, seg=10, aneis=5), folha, (0.05, 1.0, 0))
    c.malha("Arbusto2", q_, c.esfera(0.45, seg=10, aneis=5), folha_clara, (-0.45, 0.85, 0.3))
    c.malha("Arbusto3", q_, c.esfera(0.4, seg=10, aneis=5), folha_clara, (0.48, 0.82, -0.28))
    c.malha("Arbusto4", q_, c.esfera(0.36, seg=10, aneis=5), folha, (0.15, 1.52, -0.05))
    for x, y, z, cor_ in ((0.45, 1.3, 0.35, (1.0, 0.6, 0.8)), (-0.35, 1.3, -0.3, LUZ_QUENTE),
                          (-0.6, 0.95, 0.62, (1.0, 0.6, 0.8)), (0.7, 0.9, 0.15, LUZ_QUENTE),
                          (0.1, 1.82, 0.2, LUZ_QUENTE)):
        c.malha("Flor", q_, c.esfera(0.08, seg=6, aneis=3), c.luz(cor_), (x, y, z))
    forma(c, colisores, "Canteiro", forma_cil(c, 1.05, 1.6), (0, 0.8, 0), quadro=q_)


# ---------------------------------------------------------------- explorador

def explorador():
    """Boneco do Explorador. Sem lotes: cada peça é um MeshInstance3D (o esqueleto de pivôs é animado pelo
    modelo_explorador.gd e a câmera troca o material das peças para deixar o boneco translúcido). Para
    poupar chamadas de desenho, só as peças grandes têm contorno e só as maiores projetam sombra."""
    c = Cena("Explorador", "CharacterBody3D", script="res://scripts/mundo/explorador.gd",
             material_em="surface_material_override/0", lotes=False)
    capsula = c.sub("CapsuleShape3D", {"radius": 0.35, "height": 1.7})
    c.no("Forma", "CollisionShape3D", ".", (0, 0.85, 0), shape=capsula)

    AZUL_JAQUETA, AZUL_ESC = (0.2, 0.56, 0.9), (0.14, 0.36, 0.68)
    CALCA, COURO, COURO_ESC = (0.22, 0.24, 0.42), (0.47, 0.3, 0.2), (0.3, 0.19, 0.15)
    PELE, CABELO = (0.9, 0.66, 0.5), (0.27, 0.17, 0.16)
    LONA, LONA_ESC, LENCO = (0.93, 0.73, 0.36), (0.68, 0.48, 0.24), (0.96, 0.38, 0.26)

    def grande(nome, pai, mesh, cor_, pos, rot=(0, 0, 0), esc=1.0, sombra=True):
        c.malha(nome, pai, mesh, c.toon(cor_), pos, rot, esc, sombra=sombra)

    def detalhe(nome, pai, mesh, cor_, pos, rot=(0, 0, 0), esc=1.0):
        c.malha(nome, pai, mesh, c.toon(cor_, contorno=False), pos, rot, esc, sombra=False)

    malha = c.no("Malha", "Node3D", ".", esc=0.9, script="res://scripts/modelos/modelo_explorador.gd")
    quadril = c.no("Quadril", "Node3D", malha, (0, 0.88, 0))
    grande("Pelve", quadril, c.caixa(0.38, 0.17, 0.25), CALCA, (0, 0.06, 0), sombra=False)
    detalhe("Cinto", quadril, c.caixa(0.4, 0.075, 0.28), COURO_ESC, (0, 0.16, 0))
    detalhe("Fivela", quadril, c.caixa(0.1, 0.09, 0.03), OURO, (0, 0.16, -0.145))
    grande("Bolsa", quadril, c.caixa(0.1, 0.17, 0.16), COURO, (0.23, 0.06, 0.0), sombra=False)

    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        perna = c.no("Perna" + lado, "Node3D", quadril, (sinal * 0.118, 0, 0))
        grande("Coxa", perna, c.capsula(0.093, 0.48), CALCA, (0, -0.2, 0))
        canela = c.no("Canela", "Node3D", perna, (0, -0.42, 0))
        grande("Perna", canela, c.capsula(0.082, 0.3), CALCA, (0, -0.1, 0), sombra=False)
        grande("Cano", canela, c.cilindro(0.105, 0.11, 0.25, 10), COURO, (0, -0.3, 0))
        detalhe("Dobra", canela, c.cilindro(0.125, 0.12, 0.07, 10), LONA, (0, -0.185, 0))
        grande("Pe", canela, c.caixa(0.2, 0.15, 0.33), COURO, (0, -0.385, -0.06), sombra=False)

    tronco = c.no("Tronco", "Node3D", quadril, (0, 0.2, 0))
    grande("Jaqueta", tronco, c.cilindro(0.235, 0.19, 0.46, 12), AZUL_JAQUETA, (0, 0.21, 0), esc=(1, 1, 0.74))
    detalhe("Barra", tronco, c.cilindro(0.2, 0.215, 0.09, 12), AZUL_ESC, (0, -0.02, 0), esc=(1, 1, 0.76))
    detalhe("Ziper", tronco, c.caixa(0.035, 0.42, 0.02), OURO, (0, 0.2, -0.156), (-5, 0, 0))
    detalhe("Emblema", tronco, c.caixa(0.08, 0.08, 0.03), OURO, (-0.11, 0.3, -0.158), (0, 0, 45))
    grande("Lenco", tronco, c.cilindro(0.13, 0.16, 0.11, 10), LENCO, (0, 0.47, 0), esc=(1, 1, 0.85), sombra=False)
    cachecol = c.no("Cachecol", "Node3D", tronco, (-0.17, 0.46, 0.1))
    grande("Ponta", cachecol, c.caixa(0.13, 0.44, 0.035), LENCO, (-0.02, -0.22, 0.03), (0, 0, -6), sombra=False)
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        grande("Ombro" + lado, tronco, c.esfera(0.108, seg=10, aneis=5), AZUL_JAQUETA, (sinal * 0.255, 0.38, 0),
               sombra=False)
        detalhe("Alca" + lado, tronco, c.caixa(0.04, 0.38, 0.02), COURO_ESC, (sinal * 0.13, 0.23, -0.157),
                (-5, 0, -sinal * 5))

    cabeca = c.no("Cabeca", "Node3D", tronco, (0, 0.5, 0))
    detalhe("Pescoco", cabeca, c.cilindro(0.065, 0.07, 0.12, 8), PELE, (0, 0.03, 0))
    grande("Rosto", cabeca, c.esfera(0.19, seg=14, aneis=7), PELE, (0, 0.22, 0))
    detalhe("Boca", cabeca, c.caixa(0.07, 0.014, 0.02), (0.5, 0.22, 0.2), (0.005, 0.125, -0.168))
    grande("Cabelo", cabeca, c.esfera(0.205, 0.205, seg=14, aneis=5, hemi=True), CABELO, (0, 0.245, 0.02),
           sombra=False)
    grande("Franja", cabeca, c.caixa(0.3, 0.07, 0.1), CABELO, (0.02, 0.335, -0.14), (0, 0, -8), sombra=False)
    grande("Rabo", cabeca, c.esfera(0.1, seg=8, aneis=4), CABELO, (0, 0.2, 0.2), esc=(1, 1.3, 1), sombra=False)
    grande("VisorAro", cabeca, c.caixa(0.35, 0.12, 0.12), METAL, (0, 0.225, -0.125), sombra=False)
    c.malha("Visor", cabeca, c.caixa(0.3, 0.075, 0.13), c.luz(CIANO, 0.6), (0, 0.225, -0.14), sombra=False)
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        detalhe("Fone" + lado, cabeca, c.cilindro(0.065, 0.065, 0.06, 10), OURO, (sinal * 0.195, 0.215, 0.01),
                (0, 0, 90))

    mochila = c.no("Mochila", "Node3D", tronco, (0, 0.22, 0.2))
    grande("Corpo", mochila, c.caixa(0.35, 0.42, 0.2), LONA, (0, 0, 0.04))
    grande("Tampa", mochila, c.caixa(0.37, 0.13, 0.22), LONA_ESC, (0, 0.17, 0.04), sombra=False)
    detalhe("Bolso", mochila, c.caixa(0.23, 0.17, 0.06), LONA_ESC, (0, -0.08, 0.16))
    detalhe("Fecho", mochila, c.caixa(0.06, 0.06, 0.03), OURO, (0, 0.11, 0.155))
    grande("Rolo", mochila, c.cilindro(0.075, 0.075, 0.42, 10), (0.45, 0.66, 0.56), (0, 0.3, 0.03), (0, 0, 90),
           sombra=False)
    antena = c.no("Antena", "Node3D", mochila, (0.12, 0.22, 0.1))
    detalhe("Haste", antena, c.cilindro(0.012, 0.014, 0.5, 6), METAL, (0, 0.25, 0))
    c.malha("Ponta", antena, c.esfera(0.038, seg=8, aneis=4), c.luz((1.0, 0.4, 0.32)), (0, 0.52, 0), sombra=False)

    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        braco = c.no("Braco" + lado, "Node3D", tronco, (sinal * 0.28, 0.37, 0))
        grande("Manga", braco, c.capsula(0.072, 0.31), AZUL_JAQUETA, (0, -0.13, 0))
        ante = c.no("Antebraco", "Node3D", braco, (0, -0.27, 0))
        grande("Punho", ante, c.capsula(0.064, 0.28), AZUL_ESC, (0, -0.11, 0), sombra=False)
        grande("Luva", ante, c.esfera(0.074, seg=10, aneis=5), COURO, (0, -0.27, 0), sombra=False)
        if sinal < 0:
            grande("Scanner", ante, c.caixa(0.08, 0.2, 0.13), METAL, (-0.075, -0.12, 0), sombra=False)
            c.malha("Tela", ante, c.caixa(0.02, 0.13, 0.085), c.luz(CIANO), (-0.122, -0.12, 0), sombra=False)
        else:
            detalhe("Bracelete", ante, c.cilindro(0.074, 0.074, 0.05, 10), OURO, (0, -0.19, 0))

    c.cru('[node name="Controle" type="Node" parent="." node_paths=PackedStringArray("explorador")]\n'
          f'script = {c.ext_res("Script", "res://scripts/mundo/controle_explorador.gd")}\n'
          'explorador = NodePath("..")')
    c.no("Scan", "Node", ".", espacial=False, script="res://scripts/mundo/scan.gd")
    c.no("Provocacao", "Node", ".", espacial=False, script="res://scripts/mundo/provocacao.gd")
    c.salvar("res://cenas/mundo/explorador.tscn")


# ---------------------------------------------------------------- salão

INICIO = (0.0, 5.5)
ESTACOES = {
    # nome: (x, z, raio onde a linha de energia termina, cor)
    "Pasta": (-7.2, 1.0, 2.0, OURO),
    "Desafiar": (6.1, -1.8, 2.0, VERMELHO),
    "Saida": (0.0, -8.0, 4.05, CIANO),
    "Treino": (-4.6, -3.95, 2.0, VERDE),
}


def rumo(de, ate):
    """Giro em Y (graus) que aponta o +Z local de `de` para `ate` (pares x, z)."""
    return math.degrees(math.atan2(ate[0] - de[0], ate[1] - de[1]))


def polar(raio, angulo):
    return (raio * sen(angulo), raio * cos(angulo))


def salao():
    c = Cena("Salao", script="res://scripts/salao.gd")
    rng = random.Random(23)
    ceu_mat = c.sub("ShaderMaterial", {"shader": c.ext_res("Shader", SH_CEU)})
    ceu = c.sub("Sky", {"sky_material": ceu_mat, "radiance_size": 1})
    ambiente = c.sub("Environment", {
        "background_mode": 2, "sky": ceu, "ambient_light_source": 2,
        "ambient_light_color": (0.5, 0.52, 0.88, 1.0), "ambient_light_energy": 0.42, "reflected_light_source": 1,
        "tonemap_mode": 2, "glow_enabled": True, "glow_intensity": 0.45, "fog_enabled": True,
        "fog_light_color": (0.5, 0.42, 0.72, 1.0), "fog_density": 0.0028, "fog_sky_affect": 0.0,
    })
    c.no("Ambiente", "WorldEnvironment", ".", espacial=False, environment=ambiente)
    c.no("Sol", "DirectionalLight3D", ".", (0, 14, 0), (-48, -35, 0), light_color=(1.0, 0.9, 0.78, 1.0),
         light_energy=0.9, shadow_enabled=True, directional_shadow_mode=0, directional_shadow_max_distance=48.0)

    # Chão (camada terreno, dada pelo salao.gd). Só recebe sombra.
    cenario = c.no("Cenario", "Node3D", ".")
    chao = c.no("Chao", "StaticBody3D", cenario, (0, -0.5, 0))
    c.malha("Malha", chao, c.cilindro(16.2, 16.2, 1.0, 72), c.shader(SH_PISO, raio_borda=14.45), sombra=False,
            gi_mode=0)
    c.no("Forma", "CollisionShape3D", chao, shape=forma_cil(c, 16.2, 1.0))

    # Estrutura e enfeites: tudo aqui cai nos mesmos lotes (poucas chamadas de desenho).
    estrutura = c.no("Estrutura", "Node3D", ".")
    colisores = c.no("Colisores", "StaticBody3D", estrutura, collision_layer=OBSTACULOS, collision_mask=0)
    c.malha("Borda", estrutura, c.cilindro(16.5, 16.5, 0.4, 72), c.toon(METAL, contorno=False), (0, -0.55, 0))
    c.malha("BordaLuz", estrutura, c.cilindro(16.55, 16.55, 0.09, 72), c.luz(CIANO), (0, -0.25, 0))
    c.malha("Casco", estrutura, c.cilindro(16.0, 6.5, 5.0, 14), c.toon((0.3, 0.27, 0.48)), (0, -3.5, 0),
            sombra=False)
    c.malha("CascoFundo", estrutura, c.cilindro(6.5, 1.6, 4.5, 10), c.toon((0.24, 0.22, 0.4)), (0, -8.2, 0),
            sombra=False)
    cristal(c, "Quilha", estrutura, 2.0, 6.5, CIANO, (0, -13.5, 0), fase=0.2, amp=0.3, giro=0.03, periodo=6.0)

    for i in range(12):
        ang = 15 + i * PASSO_COLUNAS
        x, z = polar(RAIO_COLUNAS, ang)
        coluna(c, c.quadro(f"Coluna{i + 1:02d}", estrutura, (x, 0, z), (0, ang, 0)), rng.random())
    # Barreira invisível da borda: um polígono de 12 lados por dentro da mureta.
    apotema = 14.45
    espessura = 0.8
    lado_barreira = 2 * (apotema + espessura) * math.tan(math.radians(15)) + 0.2
    caixa_barreira = forma_caixa(c, round(lado_barreira, 3), 7.0, espessura)
    for i in range(12):
        ang = i * PASSO_COLUNAS
        x, z = polar(apotema + espessura / 2, ang)
        c.no(f"Borda{i + 1:02d}", "CollisionShape3D", colisores, (x, 3.5, z), (0, ang, 0), shape=caixa_barreira)
    raio_vao = RAIO_COLUNAS * cos(15)
    for i, ang in enumerate((30, 90, 150, 210, 270, 330)):
        x, z = polar(raio_vao - 0.02, ang)
        estandarte(c, c.quadro(f"Estandarte{i + 1}", estrutura, (x, 7.9, z), (0, ang, 0)))

    def por(nome, funcao, x, z, giro=0.0, y=0.0, esc=1.0):
        q_ = c.quadro(nome, estrutura, (x, y, z), (0, giro, 0), esc)
        if funcao is caixote:
            caixote(c, q_, colisores, esc)
        else:
            funcao(c, q_, colisores)

    # Recanto à direita da chegada.
    por("BancoRecantoA", banco, 8.3, 3.3, rumo((8.3, 3.3), (5.0, 1.5)))
    por("BancoRecantoB", banco, 9.9, 0.9, rumo((9.9, 0.9), (6.5, 1.2)))
    por("CaixoteRecantoA", caixote, 10.3, 3.6, 12)
    por("CaixoteRecantoB", caixote, 11.2, 3.1, -20)
    por("CaixoteRecantoC", caixote, 10.7, 3.35, 30, y=0.8, esc=0.85)
    por("PosteRecanto", poste_luz, 9.6, 4.9)
    # Atrás da Pasta.
    por("CaixotePastaA", caixote, -10.6, -1.9, 8)
    por("CaixotePastaB", caixote, -11.4, -1.2, 40, esc=0.8)
    por("CaixotePastaC", caixote, -10.75, -1.85, -15, y=0.8, esc=0.7)
    por("PostePasta", poste_luz, -10.9, 3.4)
    # Flancos do Nó.
    for i, ang in enumerate((151, 209)):
        x, z = polar(12.6, ang)
        por(f"CanteiroNo{i + 1}", canteiro, x, z, ang)
    for i, ang in enumerate((128, 232)):
        x, z = polar(13.0, ang)
        por(f"PosteNo{i + 1}", poste_luz, x, z)
    # Laterais e fundo (atrás da chegada).
    for i, ang in enumerate((72, 288, 36, 324)):
        x, z = polar(12.5, ang)
        por(f"Canteiro{i + 1}", canteiro, x, z, ang * 2.0)
    for i, ang in enumerate((-13, 13)):
        x, z = polar(13.3, ang)
        por(f"BancoFundo{i + 1}", banco, x, z, rumo((x, z), (0, 0)))
    for i, ang in enumerate((0, 52, 308)):
        x, z = polar(13.2, ang)
        por(f"PosteFundo{i + 1}", poste_luz, x, z)
    por("CaixoteFundoA", caixote, -5.4, 12.0, 20)
    por("CaixoteFundoB", caixote, -6.3, 11.6, -10, esc=0.9)

    # Ao longe: ilhas com torres e cristais flutuando em volta do átrio.
    longe = c.no("Longe", "Node3D", ".")
    ilhas = ((-52, 4, -74, 1.7, 20), (46, 13, -92, 2.4, -35), (-96, -9, -24, 1.4, 70), (88, -4, -30, 1.6, 160),
             (14, 24, -135, 3.2, 100), (-34, -7, 78, 1.5, -60), (-120, 16, -110, 3.0, 15))
    for i, (x, y, z, esc, giro) in enumerate(ilhas):
        ilha_flutuante(c, c.quadro(f"Ilha{i + 1}", longe, (x, y, z), (0, giro, 0), esc), rng.random())
    for i in range(12):
        ang = i * 30 + rng.uniform(-9, 9)
        raio = rng.uniform(19.5, 27.0)
        x, z = polar(raio, ang)
        q_ = c.quadro(f"Cristal{i + 1:02d}", longe, (x, rng.uniform(1.5, 10.5), z), (0, rng.uniform(0, 360), 0),
                      round(rng.uniform(0.7, 1.5), 2))
        cristal_flutuante(c, q_, rng.random())

    c.no("Nucleo", "Node3D", ".", inst=PASTA + "nucleo_rede.tscn")

    # Linhas de energia do núcleo até cada estação e até o ponto de chegada.
    linhas = c.no("Linhas", "Node3D", ".")
    alvos = dict(ESTACOES)
    alvos["Chegada"] = (INICIO[0], INICIO[1], 1.45, (0.6, 0.85, 1.0))
    for nome, (x, z, folga, cor_) in alvos.items():
        dist = math.hypot(x, z)
        de, ate = 2.45, dist - folga
        comp = ate - de
        meio = (de + ate) / 2
        mat = c.shader(SH_LINHA, local=True, cor=cor(LUZ_DA_COR.get(cor_, cor_)), pulsos=round(comp / 1.6, 2))
        c.malha(nome, linhas, c.plano(0.55, round(comp, 3)), mat, (x / dist * meio, 0.025, z / dist * meio),
                (0, rumo((0, 0), (x, z)), 0), sombra=False, script=S_BRILHO)
    anel(c, (0.6, 0.85, 1.0), 1.45, pos=(INICIO[0], 0.03, INICIO[1]), minimo=0.3, nome="Chegada")

    # Poeira luminosa no ar.
    particulas(c, "Poeira", ".", (0, 3.4, 0), 0.09, (0.85, 0.95, 1.0), amount=110, lifetime=9.0, preprocess=9.0,
               emission_shape=3, emission_box_extents=(15, 3.2, 15), direction=(0, 1, 0), spread=180.0,
               gravity=(0, 0.03, 0), initial_velocity_min=0.05, initial_velocity_max=0.25, scale_amount_min=0.4,
               scale_amount_max=1.2)

    # Estações em arco à frente da chegada, viradas para ela.
    estacoes = c.no("Estacoes", "Node3D", ".")
    cenas = {"Pasta": "estacao_pasta.tscn", "Desafiar": "estacao_desafiar.tscn", "Saida": "estacao_saida.tscn",
             "Treino": "estacao_treino.tscn"}
    for nome, (x, z, _folga, _cor) in ESTACOES.items():
        giro = 0.0 if nome == "Saida" else rumo((x, z), INICIO)
        c.no(nome, "Node3D", estacoes, (x, 0, z), (0, giro, 0), inst=PASTA + cenas[nome])

    spawns = c.no("Spawns", "Node3D", ".")
    c.no("Inicio", "Marker3D", spawns, (INICIO[0], 0, INICIO[1]))
    c.no("Explorador", "Node3D", ".", (INICIO[0], 0, INICIO[1]), inst="res://cenas/mundo/explorador.tscn")
    c.no("Camera", "Node3D", ".", inst="res://cenas/camera_orbita.tscn")

    exo = c.ext_res("FontFile", "res://fontes/Exo2-Bold.woff2")
    dicas = c.ext_res("Script", "res://scripts/ui/dicas_controle.gd")
    c._gravar_lotes()
    c.cru(f'''
[node name="HUD" type="CanvasLayer" parent="."]

[node name="Aviso" type="Label" parent="HUD"]
unique_name_in_owner = true
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_left = -400.0
offset_top = -150.0
offset_right = 400.0
offset_bottom = -100.0
grow_horizontal = 2
grow_vertical = 0
theme_override_fonts/font = {exo}
theme_override_font_sizes/font_size = 30
theme_override_colors/font_color = Color(1, 0.8901961, 0.627451, 1)
theme_override_colors/font_outline_color = Color(0, 0, 0, 1)
theme_override_constants/outline_size = 8
horizontal_alignment = 1

[node name="Mensagem" type="Label" parent="HUD"]
unique_name_in_owner = true
anchors_preset = 5
anchor_left = 0.5
anchor_right = 0.5
offset_left = -600.0
offset_top = 120.0
offset_right = 600.0
offset_bottom = 180.0
grow_horizontal = 2
theme_override_fonts/font = {exo}
theme_override_font_sizes/font_size = 34
theme_override_colors/font_color = Color(1, 0.47843137, 0.4, 1)
theme_override_colors/font_outline_color = Color(0, 0, 0, 1)
theme_override_constants/outline_size = 10
horizontal_alignment = 1

[node name="TempoMensagem" type="Timer" parent="HUD"]
unique_name_in_owner = true
one_shot = true

[node name="DicasControle" type="Label" parent="HUD"]
script = {dicas}
cena = &"salao"
''')
    c.salvar("res://cenas/salao.tscn")


if __name__ == "__main__":
    alvo = sys.argv[1:] or ["tudo"]
    todas = {"pasta": estacao_pasta, "desafiar": estacao_desafiar, "treino": estacao_treino, "saida": estacao_saida,
             "nucleo": nucleo_rede, "explorador": explorador, "salao": salao}
    for nome, f in todas.items():
        if "tudo" in alvo or nome in alvo:
            f()
