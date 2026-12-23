"""Gera as cenas do Salão da Rede (átrio, estações, núcleo) e o boneco do Explorador.

Como rodar (de qualquer pasta; os caminhos saem do lugar deste arquivo):

    python prototipo/ferramentas/gerar_salao.py            # tudo
    python prototipo/ferramentas/gerar_salao.py salao      # só uma cena (pasta, portoes, saida, nucleo,
                                                           # explorador, salao, arena, observatorio, anexo, claustro)

ATENÇÃO: regrava por cima, sem perguntar:
    prototipo/cenas/salao.tscn
    prototipo/cenas/salao/*.tscn        (estacao_pasta, estacao_saida, portao_*, nucleo_rede,
                                         arena_desafios, observatorio, anexo_treino,
                                         claustro_acervo)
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
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import Cena, T, cor, q  # noqa: E402

FONTE = "res://fontes/Cinzel-Bold.woff2"
S_ENFEITE = "res://scripts/salao/enfeite_animado.gd"
S_BRILHO = "res://scripts/salao/brilho_ativavel.gd"
S_ESTACAO = "res://scripts/salao/estacao_salao.gd"
S_EXPOSICAO = "res://scripts/salao/exposicao_equipamentos.gd"
S_HOLO = "res://scripts/salao/holograma_monstro.gd"
S_NPC = "res://scripts/salao/npc_salao.gd"
SH_ANEL = "res://shaders/salao_anel.gdshader"
SH_LINHA = "res://shaders/salao_linha.gdshader"
SH_PORTAL = "res://shaders/salao_portal.gdshader"
SH_HOLO = "res://shaders/salao_holograma.gdshader"
SH_FEIXE = "res://shaders/salao_feixe.gdshader"
SH_PISO = "res://shaders/salao_piso.gdshader"
SH_CEU = "res://shaders/salao_ceu.gdshader"
SH_CHAMA = "res://shaders/salao_chama.gdshader"
SH_PARTICULA = "res://shaders/salao_particula.gdshader"
PASTA = "res://cenas/salao/"

# Camada de colisão `obstaculos` (Camadas.OBSTACULOS): barra o Explorador, não a câmera.
OBSTACULOS = 8
# Camada `terreno` (Camadas.TERRENO): chão que se pisa. O chão do átrio a recebe do salao.gd; o das extensões
# já sai gravado com ela.
TERRENO = 1

PEDRA = (0.55, 0.57, 0.75)
PEDRA_ESC = (0.28, 0.3, 0.49)
# Pedra das extensões: mais clara que a do átrio, para cada ilha se destacar do núcleo de longe.
PEDRA_CLARA = (0.63, 0.6, 0.81)
PEDRA_MEDIA = (0.5, 0.47, 0.69)
ROCHA_ILHA = (0.56, 0.45, 0.78)
RELVA = (0.3, 0.68, 0.56)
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


def rotulo(c, texto, altura, z=0.0, tamanho=124, pai="."):
    """Placa da estação. O tamanho na tela é limitado pelo estacao_salao.gd (distancia_tamanho_cheio)."""
    c.no("Rotulo", "Label3D", pai, (0, altura, z), billboard=1, modulate=(0.93, 0.94, 1.0, 1.0),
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


def chama(c, pai, nome, pos, larg, alto, cor_=(1.0, 0.5, 0.2)):
    """Labareda animada (salao_chama.gdshader); `pos` é o meio dela."""
    meio = tuple(min(1.0, v * 0.75 + 0.3) for v in cor_)
    dentro = tuple(0.6 + v * 0.4 for v in cor_)
    c.malha(nome, pai, c.quad(larg, alto), c.shader(SH_CHAMA, cor_fora=cor(tuple(v * 0.92 for v in cor_)),
            cor_meio=cor(meio), cor_dentro=cor(dentro)), pos, sombra=False)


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
    rotulo(c, "Acervo", 3.95)
    c.salvar(PASTA + "estacao_pasta.tscn")


def portao(arquivo, texto, cor_, fogo, emblema):
    """Portão de uma extensão, na boca da ponte (nasceu como o portão de duelo do Desafiar; o William pediu o mesmo
    nas outras em 2026-12-22): dois pilares com flâmulas e braseiros, telhado, véu de luz que se atravessa, um
    emblema no alto e a placa. Origem no meio do vão; +Z para o centro do átrio. `emblema(c, portao)` desenha em
    volta de (0; 4,5; 0,4). Usa o EstacaoSalao só pela placa (não é estação: não se interage com ele)."""
    c = Cena("Portao" + arquivo.capitalize(), script=S_ESTACAO, cor=cor(cor_))
    metal = c.toon(METAL)
    pedra = c.toon(PEDRA_ESC)
    pano = c.toon(cor_)
    ouro_liso = c.toon(OURO, contorno=False)
    portao_ = c.quadro("Portao", ".")
    c.malha("Soleira", portao_, c.caixa(4.7, 0.05, 1.3), c.toon(PEDRA_ESC, contorno=False), (0, 0.025, 0))
    col = corpo(c)
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        x = sinal * 1.95
        c.malha("Sapata" + lado, portao_, c.caixa(0.85, 0.4, 0.85), metal, (x, 0.2, 0))
        c.malha("Pilar" + lado, portao_, c.caixa(0.56, 4.0, 0.56), pedra, (x, 2.2, 0))
        c.malha("Cinta" + lado, portao_, c.caixa(0.64, 0.24, 0.64), pano, (x, 3.5, 0))
        c.malha("Flamula" + lado, portao_, c.caixa(0.42, 1.7, 0.04), pano, (x, 2.35, 0.31))
        c.malha("FlamulaPonta" + lado, portao_, c.prisma(0.42, 0.3, 0.04), pano, (x, 1.35, 0.31), (0, 0, 180))
        c.malha("FlamulaMarca" + lado, portao_, c.caixa(0.2, 0.2, 0.06), ouro_liso, (x, 2.6, 0.32), (0, 0, 45))
        c.malha("PontaTelhado" + lado, portao_, c.caixa(0.62, 0.26, 0.76), metal, (sinal * 3.12, 4.86, 0),
                (0, 0, sinal * 24))
        # Braseiro à frente de cada pilar; a chama é o salao_chama.gdshader.
        c.malha("PosteBrasa" + lado, portao_, c.cilindro(0.06, 0.06, 1.1, 8), metal, (x, 0.55, 1.0))
        c.malha("Taca" + lado, portao_, c.cilindro(0.3, 0.14, 0.22, 10), metal, (x, 1.2, 1.0))
        chama(c, portao_, "Fogo" + lado, (x, 1.72, 1.0), 0.62, 0.95, fogo)
        forma(c, col, "Pilar" + lado, forma_caixa(c, 0.85, 4.4, 0.85), (x, 2.2, 0))
        forma(c, col, "Brasa" + lado, forma_cil(c, 0.25, 1.4), (x, 0.7, 1.0))
    c.malha("Verga", portao_, c.caixa(5.0, 0.42, 0.62), pano, (0, 4.4, 0))
    c.malha("Telhado", portao_, c.caixa(5.9, 0.26, 0.76), metal, (0, 4.76, 0))
    c.malha("Veu", portao_, c.quad(3.34, 4.0),
            c.shader(SH_LINHA, cor=cor(LUZ_DA_COR.get(cor_, cor_)), brilho_base=0.07, brilho_pulso=0.2, pulsos=4.0,
                     velocidade=-0.22, miolo=1.0, sumir_pontas=0.12), (0, 2.2, 0), sombra=False)
    c.malha("Escudo", portao_, c.cilindro(0.66, 0.66, 0.12, 24), metal, (0, 4.5, 0.34), (90, 0, 0))
    c.malha("EscudoAro", portao_, c.toro(0.6, 0.7, 24, 6), ouro_liso, (0, 4.5, 0.38), (90, 0, 0))
    emblema(c, portao_)
    omni(c, "Luz", ".", (0, 2.0, 1.6), tuple(0.35 + v * 0.65 for v in fogo), 0.9, 6.0)
    rotulo(c, texto, 5.75)
    c.salvar(PASTA + f"portao_{arquivo}.tscn")


def emblema_espadas(c, portao_):
    """Duas espadas cruzadas (Desafiar)."""
    aco = c.toon((0.7, 0.76, 0.88))
    ouro_liso = c.toon(OURO, contorno=False)
    for nome, giro in (("EspadaA", 42), ("EspadaB", -42)):
        esp = c.quadro(nome, portao_, (0, 4.5, 0.46 if giro > 0 else 0.5), (0, 0, giro))
        c.malha("Lamina", esp, c.caixa(0.1, 1.15, 0.04), aco, (0, 0.2, 0), sombra=False)
        c.malha("Ponta", esp, c.prisma(0.1, 0.16, 0.04), aco, (0, 0.855, 0), sombra=False)
        c.malha("Guarda", esp, c.caixa(0.36, 0.07, 0.06), ouro_liso, (0, -0.4, 0))
        c.malha("Punho", esp, c.caixa(0.07, 0.24, 0.05), c.toon(MADEIRA_ESC, contorno=False), (0, -0.55, 0))


def emblema_alvo(c, portao_):
    """Alvo de anéis com uma flecha cravada (Treino)."""
    alvo_de_aneis(c, portao_, 0.52, (0, 4.5, 0.42), prefixo="Emblema")
    flecha = c.quadro("Flecha", portao_, (0.0, 4.5, 0.52), (0, 0, -40))
    c.malha("Haste", flecha, c.caixa(0.06, 1.1, 0.04), c.toon(MADEIRA), (0, 0.5, 0), sombra=False)
    for sinal in (-1, 1):
        c.malha("Pena", flecha, c.caixa(0.05, 0.3, 0.03), c.toon(VERDE, contorno=False), (sinal * 0.07, 0.95, 0),
                (0, 0, sinal * -24))


def emblema_cartas(c, portao_):
    """Leque de três cartas (Acervo)."""
    ouro = c.toon(OURO)
    fundo = c.toon((0.16, 0.17, 0.36), contorno=False)
    for i, cor_arte in enumerate((VERMELHO, AZUL, VERDE)):
        carta = c.quadro(f"CartaEmblema{i + 1}", portao_, (0, 4.05, 0.44 + 0.05 * i), (0, 0, 24 - 24 * i))
        c.malha("Moldura", carta, c.caixa(0.44, 0.66, 0.03), ouro, (0, 0.62, 0), sombra=False)
        c.malha("Fundo", carta, c.caixa(0.36, 0.58, 0.036), fundo, (0, 0.62, 0))
        c.malha("Arte", carta, c.caixa(0.28, 0.28, 0.044), c.luz(cor_arte, 0.4), (0, 0.72, 0))


def emblema_portal(c, portao_):
    """Portal pequeno com o redemoinho girando (Portal)."""
    c.malha("Redemoinho", portao_, c.quad(1.16, 1.16), c.shader(SH_PORTAL, energia=1.15), (0, 4.5, 0.42),
            sombra=False)
    orbita = enfeite(c, "OrbitaEmblema", ".", (0, 4.5, 0.42), giro=(0, 0, 24))
    for i in range(4):
        a = i * 90
        c.malha(f"Gema{i + 1}", orbita, c.octaedro(0.09, 0.26), c.luz(CIANO), (0.8 * sen(a), 0.8 * cos(a), 0),
                (0, 0, -a))


def portoes():
    portao("desafiar", "Desafiar", VERMELHO, (1.0, 0.5, 0.2), emblema_espadas)
    portao("portal", "Portal", AZUL, (0.35, 0.85, 1.0), emblema_portal)
    portao("treino", "Treino", VERDE, (0.35, 1.0, 0.5), emblema_alvo)
    portao("acervo", "Acervo", OURO, (1.0, 0.8, 0.3), emblema_cartas)


def alvo_de_aneis(c, pai, raio, pos, rot=(0, 0, 0), prefixo="Alvo"):
    """Alvo de anéis: discos concêntricos virados para +Z do pai."""
    alvo = c.quadro(prefixo, pai, pos, rot)
    faixas = [(1.0, BRANCO), (0.76, VERDE), (0.52, BRANCO), (0.3, VERDE), (0.13, VERMELHO)]
    for i, (fracao, cor_) in enumerate(faixas):
        c.malha(f"Anel{i + 1}", alvo, c.cilindro(raio * fracao, raio * fracao, 0.03, 24),
                c.toon(cor_, contorno=(i == 0)), (0, 0, 0.012 * i), (90, 0, 0), sombra=False)


def estacao_saida():
    """O Portal de pé: usado nas regiões (cenas/mundo/no_teralume.tscn). No Salão, a saída é a mesa do Observatório."""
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
    rotulo(c, "Portal", 6.9, zp, 150)
    c.salvar(PASTA + "estacao_saida.tscn")


# ---------------------------------------------------------------- átrio

def nucleo_rede():
    """Centro do átrio: lente no piso e o emblema da Rede em holograma (dá para atravessar: sem colisão,
    para não barrar a linha reta da chegada até o Nó). No alto, o emblema grande que se vê de longe."""
    c = Cena("NucleoRede", script="res://scripts/salao/nucleo_rede.gd")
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
    # As seis luzes da escada, da primeira à última: a cor de cada uma é a do lugar do rival. Quem acende é o
    # nucleo_rede.gd; o raio sobe até o emblema.
    luzes = enfeite(c, "Luzes", ".", (0, 2.35, 0), giro=(0, 6, 0), amp=0.05, periodo=5.0)
    for i, tom in enumerate(((0.35, 0.8, 1.0), (1.0, 0.66, 0.2), (1.0, 0.85, 0.5), (0.35, 0.95, 0.5),
                             (0.3, 0.5, 1.0), (1.0, 0.36, 0.18))):
        luz = c.no(f"Luz{i + 1}", "Node3D", luzes, (1.5 * sen(i * 60), 0, 1.5 * cos(i * 60)))
        c.malha("Gema", luz, c.octaedro(0.17, 0.66), c.shader(SH_HOLO, cor=cor(tom), opacidade=0.3, presenca=0.28,
                                                             linhas_por_metro=9.0), sombra=False)
        c.malha("Raio", luz, c.cilindro(0.1, 0.05, 9.0, 8, tampas=False),
                c.shader(SH_FEIXE, cor=cor(tom), altura=9.0, intensidade=0.0, queda=0.8), (0, 4.6, 0), sombra=False)

    # A sétima, acima das seis: só nasce no final.
    setima = enfeite(c, "Setima", ".", (0, 3.75, 0), giro=(0, -14, 0), amp=0.06, periodo=4.2)
    c.malha("Gema", setima, c.octaedro(0.26, 1.0), c.shader(SH_HOLO, cor=cor((1.0, 0.98, 0.92)), opacidade=0.95, energia=1.7,
                                                          linhas_por_metro=7.0), sombra=False)
    c.malha("Raio", setima, c.cilindro(0.16, 0.08, 7.6, 10, tampas=False),
            c.shader(SH_FEIXE, cor=cor((1.0, 0.98, 0.92)), altura=7.6, intensidade=0.6, queda=0.8), (0, 4.1, 0), sombra=False)
    # Riscos no piso que viram o nome antigo do mundo.
    c.no("Anel", "Node3D", ".", script="res://scripts/salao/anel_aetheris.gd")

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


def coluna(c, q_, fase, mureta=True):
    """Coluna do anel do átrio. +Z do quadro aponta para fora; +X para a próxima coluna. Traz a viga, as
    mísulas e a mureta do vão até a próxima coluna (sem `mureta`, o vão fica aberto para uma ponte)."""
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
    if not mureta:
        return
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
    c.no("Sonar", "MeshInstance3D", ".", script="res://scripts/mundo/sonar_ruido.gd")
    c.no("Scan", "Node", ".", espacial=False, script="res://scripts/mundo/scan.gd")
    c.no("Provocacao", "Node", ".", espacial=False, script="res://scripts/mundo/provocacao.gd")
    c.salvar("res://cenas/mundo/explorador.tscn")


# ---------------------------------------------------------------- salão

# Chegada perto da borda sul: daqui os quatro portões cabem na primeira vista (2026-12-22; antes, z = 5,5).
INICIO = (0.0, 10.5)
# Extensões do Salão (greybox; production/planos/salao-expandido.md): cada uma é uma plataforma redonda ligada ao
# átrio por uma ponte que sai pelo vão entre duas colunas (a mureta desse vão não é gerada). Nome do nó e da cena:
# (ângulo da ponte em graus, no `polar`: 0° = sul, 90° = leste, 180° = norte, onde fica o Portal; distância (m) do
# centro do átrio ao centro da plataforma; raio (m); altura do piso (m), alcançada por uma escada).
# A Arena fica a 120° (e não a 90°) para o portão do Desafiar entrar inteiro na vista da chegada; as outras seguem de
# 60° em 60°: o Observatório atrás do Portal, o Anexo atrás do Treino e o Claustro atrás do Acervo.
EXTENSOES = {
    "ArenaDesafios": (120.0, 33.0, 9.0, 0.0),
    "Observatorio": (180.0, 34.0, 7.5, 3.0),
    "AnexoTreino": (240.0, 33.0, 8.5, 0.0),
    "ClaustroAcervo": (300.0, 33.0, 9.0, 0.0),
}
# Extensões de piso quadrado: o raio é a metade do lado (as outras são redondas).
QUADRADAS = {"AnexoTreino"}
ANGULOS_PONTES = [e[0] for e in EXTENSOES.values()]
ANG_PONTE = EXTENSOES["ArenaDesafios"][0]
LARGURA_PONTE = 4.0
# Inclinação (graus) da escada de uma extensão mais alta que o átrio (a rampa de colisão por baixo dos degraus).
INCLINACAO_ESCADA = 24.0
# Portões do átrio, na boca de cada ponte: nome do nó e da linha de energia -> (extensão, cena, cor da linha). As
# estações ficam dentro das extensões (William, 2026-12-22: sem Acervo, Treino e Portal repetidos no meio).
PORTOES = {
    "Desafiar": ("ArenaDesafios", "portao_desafiar.tscn", VERMELHO),
    "Portal": ("Observatorio", "portao_portal.tscn", CIANO),
    "Treino": ("AnexoTreino", "portao_treino.tscn", VERDE),
    "Acervo": ("ClaustroAcervo", "portao_acervo.tscn", OURO),
}
RAIO_PORTOES = 11.2


def rumo(de, ate):
    """Giro em Y (graus) que aponta o +Z local de `de` para `ate` (pares x, z)."""
    return math.degrees(math.atan2(ate[0] - de[0], ate[1] - de[1]))


def polar(raio, angulo):
    return (raio * sen(angulo), raio * cos(angulo))


def polar_xyz(raio, angulo, y=0.0):
    x, z = polar(raio, angulo)
    return (x, y, z)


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
        coluna(c, c.quadro(f"Coluna{i + 1:02d}", estrutura, (x, 0, z), (0, ang, 0)), rng.random(),
               mureta=ang + PASSO_COLUNAS / 2 not in ANGULOS_PONTES)
    # Barreira invisível da borda: um polígono de 12 lados por dentro da mureta. O lado de cada ponte vira dois
    # pedaços, um de cada lado do tabuleiro (as muretas da ponte, na cena da extensão, fecham o resto).
    apotema = 14.45
    espessura = 0.8
    lado_barreira = 2 * (apotema + espessura) * math.tan(math.radians(15)) + 0.2
    caixa_barreira = forma_caixa(c, round(lado_barreira, 3), 7.0, espessura)
    meia_ponte = LARGURA_PONTE / 2
    lado_pedaco = round(lado_barreira / 2 - meia_ponte, 3)
    caixa_pedaco = forma_caixa(c, lado_pedaco, 7.0, espessura)
    for i in range(12):
        ang = i * PASSO_COLUNAS
        if ang not in ANGULOS_PONTES:
            x, z = polar(apotema + espessura / 2, ang)
            c.no(f"Borda{i + 1:02d}", "CollisionShape3D", colisores, (x, 3.5, z), (0, ang, 0), shape=caixa_barreira)
            continue
        q_ = c.quadro(f"VaoPonte{i + 1:02d}", estrutura, polar_xyz(apotema + espessura / 2, ang), (0, ang, 0))
        for sufixo, sinal in (("A", -1), ("B", 1)):
            forma(c, colisores, f"Borda{i + 1:02d}{sufixo}", caixa_pedaco,
                  (sinal * (meia_ponte + lado_pedaco / 2), 3.5, 0), quadro=q_)
    raio_vao = RAIO_COLUNAS * cos(15)
    # Tocos de mureta entre as colunas de cada vão e as muretas da ponte.
    corda = 2 * RAIO_COLUNAS * sen(PASSO_COLUNAS / 2)
    de, ate = meia_ponte + 0.18, corda / 2 - 0.6
    for ang_ponte in ANGULOS_PONTES:
        q_ = c.quadro(f"MuretaVao{int(ang_ponte)}", estrutura, polar_xyz(raio_vao, ang_ponte), (0, ang_ponte, 0))
        for sinal in (-1, 1):
            xm = sinal * (de + ate) / 2
            c.malha("Toco", q_, c.caixa(round(ate - de, 3), 0.72, 0.36), c.toon(PEDRA_ESC), (xm, 0.36, 0))
            c.malha("TocoCorrimao", q_, c.caixa(round(ate - de + 0.1, 3), 0.09, 0.48),
                    c.toon(METAL, contorno=False), (xm, 0.76, 0))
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
    # Lado oeste, entre os portões do Treino e do Acervo.
    por("CaixotePastaA", caixote, -10.6, -1.9, 8)
    por("CaixotePastaB", caixote, -11.4, -1.2, 40, esc=0.8)
    por("CaixotePastaC", caixote, -10.75, -1.85, -15, y=0.8, esc=0.7)
    por("PostePasta", poste_luz, -9.6, 0.4)
    # Flancos do Nó.
    for i, ang in enumerate((151, 209)):
        x, z = polar(12.6, ang)
        por(f"CanteiroNo{i + 1}", canteiro, x, z, ang)
    # A 140° e 220° (e não 128° e 232°): fora do caminho da ponte da Arena.
    for i, ang in enumerate((140, 220)):
        x, z = polar(13.0, ang)
        por(f"PosteNo{i + 1}", poste_luz, x, z)
    # Laterais e fundo (atrás da chegada). O de 278° (era 288°) e o poste de 316° (era 308°) saem do caminho da
    # ponte do Claustro.
    for i, ang in enumerate((72, 278, 36, 324)):
        x, z = polar(12.5, ang)
        por(f"Canteiro{i + 1}", canteiro, x, z, ang * 2.0)
    # Bancos dos lados do núcleo e caixotes a oeste: no fundo eles tapavam a primeira vista (2026-12-22).
    for i, x in enumerate((-5.2, 5.2)):
        por(f"BancoFundo{i + 1}", banco, x, 0.0, rumo((x, 0), (0, 0)))
    # (O poste de 0° saiu: ficava entre a câmera e a chegada.)
    for i, ang in enumerate((52, 316)):
        x, z = polar(13.2, ang)
        por(f"PosteFundo{i + 1}", poste_luz, x, z)
    por("CaixoteFundoA", caixote, -12.5, -3.3, 20)
    por("CaixoteFundoB", caixote, -12.9, -2.4, -10, esc=0.9)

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
        y, giro, esc, fase = rng.uniform(1.5, 10.5), rng.uniform(0, 360), round(rng.uniform(0.7, 1.5), 2), rng.random()
        # Nada de cristal no caminho das pontes (o sorteio segue igual para os outros).
        if any(abs((ang - a + 180) % 360 - 180) < 15 for a in ANGULOS_PONTES):
            continue
        cristal_flutuante(c, c.quadro(f"Cristal{i + 1:02d}", longe, (x, y, z), (0, giro, 0), esc), fase)

    c.no("Nucleo", "Node3D", ".", inst=PASTA + "nucleo_rede.tscn")
    # Extensões do Salão (greybox), cada uma com o +Z local virado para o átrio.
    extensoes = c.no("Extensoes", "Node3D", ".")
    for nome, (ang, dist, _raio, _altura) in EXTENSOES.items():
        c.no(nome, "Node3D", extensoes, polar_xyz(dist, ang), (0, ang + 180, 0), inst=PASTA + cena_extensao(nome))

    # Linhas de energia do núcleo até cada estação e até o ponto de chegada.
    linhas = c.no("Linhas", "Node3D", ".")
    alvos = {n: (*polar(RAIO_PORTOES, EXTENSOES[ext][0]), 1.3, cor_) for n, (ext, _cena, cor_) in PORTOES.items()}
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

    portoes_ = c.no("Portoes", "Node3D", ".")
    for nome, (ext, cena, _cor) in PORTOES.items():
        ang = EXTENSOES[ext][0]
        c.no(nome, "Node3D", portoes_, polar_xyz(RAIO_PORTOES, ang), (0, ang + 180, 0), inst=PASTA + cena)

    spawns = c.no("Spawns", "Node3D", ".")
    c.no("Inicio", "Marker3D", spawns, (INICIO[0], 0, INICIO[1]))
    c.no("Explorador", "Node3D", ".", (INICIO[0], 0, INICIO[1]), inst="res://cenas/mundo/explorador.tscn")
    c.no("Camera", "Node3D", ".", inst="res://cenas/camera_orbita.tscn")

    exo = c.ext_res("FontFile", "res://fontes/Exo2-Bold.woff2")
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
''')
    c.salvar("res://cenas/salao.tscn")


# ---------------------------------------------------------------- extensões

def ilhota(c, q_, fase):
    """Ilhota flutuante pequena perto de uma extensão: só paisagem, sem colisão nem sombra."""
    def peca(nome, mesh, mat, pos, rot=(0, 0, 0)):
        c.malha(nome, q_, mesh, mat, pos, rot, sombra=False)

    peca("Rocha", c.cilindro(2.0, 0.5, 2.6, 8), c.toon((0.42, 0.36, 0.6)), (0, -1.3, 0))
    peca("RochaPonta", c.cilindro(0.55, 0.0, 1.4, 6), c.toon((0.3, 0.26, 0.48)), (0.2, -3.3, 0.1))
    peca("Relva", c.cilindro(2.1, 2.0, 0.35, 8), c.toon((0.3, 0.66, 0.6)), (0, 0.17, 0))
    peca("Tronco", c.cilindro(0.12, 0.12, 0.9, 6), c.toon(MADEIRA_ESC, contorno=False), (0.6, 0.8, -0.3))
    peca("Copa", c.esfera(0.7, seg=8, aneis=4), c.toon((0.36, 0.76, 0.62)), (0.6, 1.55, -0.3))
    cristal(c, "Cristal", q_, 0.22, 0.8, CIANO, (-0.7, 1.3, 0.5), fase=fase, amp=0.2, giro=0.08, periodo=4.2)


def cena_extensao(nome):
    """Arquivo da cena de uma extensão (ArenaDesafios → arena_desafios.tscn)."""
    return re.sub(r"(?<!^)([A-Z])", r"_\1", nome).lower() + ".tscn"


def rocha_da_ilha(c, estrutura, r, h, quadrada, seed):
    """O que faz a plataforma parecer uma ilha: aba de relva em volta (75 cm abaixo do piso, fora da mureta), com
    arbustos e árvores, e a rocha facetada por baixo. Só paisagem: sem colisão."""
    rng = random.Random(seed)
    seg, giro, k = (4, 45, math.sqrt(2)) if quadrada else (13, 7, 1.0)

    def peca(nome, malha_, mat, pos, rot=(0, 0, 0)):
        c.malha(nome, estrutura, malha_, mat, pos, rot, sombra=False)

    relva = c.toon(RELVA)
    clara, media, escura = (c.toon(tuple(v * f for v in ROCHA_ILHA)) for f in (1.0, 0.8, 0.62))
    peca("Relva", c.cilindro((r + 1.5) * k, (r + 1.1) * k, 0.5, seg), relva, (0, h - 1.0, 0), (0, giro, 0))
    peca("Rocha", c.cilindro((r + 1.05) * k, r * 0.66 * k, 3.4, seg if quadrada else 11), clara, (0, h - 2.9, 0), (0, giro, 0))
    peca("RochaMeio", c.cilindro(r * 0.72 * k, r * 0.3, 3.2, seg if quadrada else 8), media, (0, h - 5.9, 0),
         (0, giro + (0 if quadrada else 15), 0))
    peca("RochaPonta", c.cilindro(r * 0.34, 0.0, 3.4, 6), escura, (0.4, h - 9.0, -0.3))
    # Pedaços de rocha pendurados na borda, fora do lado da ponte.
    for i, ang in enumerate((70, 118, 165, 214, 262, 300)):
        d = r * (1.02 if quadrada else 0.9) + rng.uniform(-0.6, 0.4)
        larg = rng.uniform(1.5, 2.5)
        x, z = polar(d, ang)
        peca(f"Lasca{i + 1}", c.cilindro(larg, 0.15, rng.uniform(2.6, 4.6), 6), media if i % 2 else clara,
             (x, h - 3.4 - rng.uniform(0, 0.8), z), (0, rng.uniform(0, 60), 0))
        peca(f"LascaRelva{i + 1}", c.cilindro(larg * 1.08, larg, 0.3, 7), relva, (x, h - 1.35, z), (0, rng.uniform(0, 50), 0))
    # Arbustos e árvores na aba.
    folha = (c.toon((0.44, 0.84, 0.7)), c.toon((0.36, 0.74, 0.64)))
    for i in range(16):
        ang = 48 + i * 17.6 + rng.uniform(-5, 5)
        if ang > 312:
            break
        d = r + 0.95
        if quadrada:
            d /= max(abs(sen(ang)), abs(cos(ang)))
        x, z = polar(d, ang)
        tam = rng.uniform(0.3, 0.55)
        if i % 5 == 2:
            peca("Tronco", c.cilindro(0.09, 0.09, 1.3, 6), c.toon(MADEIRA_ESC, contorno=False), (x, h - 0.3, z))
            peca("Copa", c.cilindro(0.0, 0.62, 1.5, 7), folha[0], (x, h + 0.95, z))
            peca("CopaBaixa", c.cilindro(0.12, 0.78, 1.0, 7), folha[1], (x, h + 0.35, z))
        else:
            peca("Arbusto", c.esfera(tam, seg=8, aneis=4), folha[i % 2], (x, h - 0.65 + tam * 0.4, z))


def balaustrada(c, q_, comp):
    """Mureta de balaústres de pedra clara com `comp` m ao longo do X do quadro."""
    clara, media = c.toon(PEDRA_CLARA), c.toon(PEDRA_MEDIA, contorno=False)
    c.malha("Rodape", q_, c.caixa(round(comp, 3), 0.2, 0.4), clara, (0, 0.1, 0))
    c.malha("Corrimao", q_, c.caixa(round(comp + 0.08, 3), 0.14, 0.46), clara, (0, 0.79, 0))
    n = max(2, round(comp / 0.6))
    for k in range(n):
        c.malha("Balaustre", q_, c.cilindro(0.075, 0.075, 0.52, 6), media, (-comp / 2 + comp * (k + 0.5) / n, 0.46, 0))


def pilarete(c, q_, pos, alto=1.15, larg=0.56):
    """Pilarete de pedra clara com a lanterna em cima."""
    x, y, z = pos
    c.malha("Pilarete", q_, c.caixa(larg, alto, larg), c.toon(PEDRA_CLARA), (x, y + alto / 2, z))
    c.malha("PilareteTopo", q_, c.caixa(larg + 0.12, 0.12, larg + 0.12), c.toon(PEDRA_MEDIA), (x, y + alto + 0.05, z))
    c.malha("Lanterna", q_, c.esfera(0.16, seg=10, aneis=5), c.luz(LUZ_QUENTE), (x, y + alto + 0.27, z))


def base_extensao(c, nome, cor_portico):
    """Partes comuns de uma extensão (EXTENSOES[nome]), com a origem no centro da plataforma e +Z para o átrio:
    piso (camada terreno), casco por baixo, borda de metal, mureta de 20 lados sem os 2 da entrada (com a barreira
    invisível atrás), pórtico na entrada e a ponte até o vão da mureta do átrio. Plataforma mais alta que o átrio:
    a ponte termina numa escada (degraus por cima de uma rampa de colisão inclinada INCLINACAO_ESCADA).
    Devolve (estrutura, colisores): onde a extensão põe os enfeites e as colisões dela."""
    _ang, centro, r, h = EXTENSOES[nome]
    quadrada = nome in QUADRADAS
    pedra = c.toon(PEDRA_CLARA)
    pedra_media = c.toon(PEDRA_MEDIA)
    metal_contorno = c.toon(METAL)
    ouro = c.toon(OURO, contorno=False)
    tapete = c.toon(tuple(v * 0.72 for v in cor_portico), contorno=False)
    meia = LARGURA_PONTE / 2
    # z local do vão da mureta do átrio e de onde o tabuleiro termina, já dentro do piso do átrio.
    z_vao = centro - RAIO_COLUNAS * cos(15)
    z_atrio = centro - 15.9

    chao = c.no("Chao", "StaticBody3D", ".", collision_layer=TERRENO, collision_mask=0)
    piso = c.caixa(r * 2, 1.0, r * 2) if quadrada else c.cilindro(r, r, 1.0, 48)
    c.malha("Piso", chao, piso, c.shader(SH_PISO, raio_borda=round(r - 0.7, 2), raio_centro=1.6, largura_anel=1.8,
            quadrado=quadrada, forca_brilho=0.35, cor_laje=cor((0.44, 0.42, 0.63)), cor_laje_clara=cor((0.54, 0.52, 0.73)),
            cor_junta=cor((0.36, 0.34, 0.55)), cor_fora=cor((0.55, 0.52, 0.74))), (0, h - 0.5, 0), sombra=False,
            gi_mode=0)
    c.no("FormaPiso", "CollisionShape3D", chao, (0, h - 0.5, 0),
         shape=forma_caixa(c, r * 2, 1.0, r * 2) if quadrada else forma_cil(c, r, 1.0))
    estrutura = c.no("Estrutura", "Node3D", ".")
    colisores = c.no("Colisores", "StaticBody3D", estrutura, collision_layer=OBSTACULOS, collision_mask=0)
    if quadrada:
        c.malha("Borda", estrutura, c.caixa(r * 2 + 0.5, 0.5, r * 2 + 0.5), pedra, (0, h - 0.5, 0))
    else:
        c.malha("Borda", estrutura, c.cilindro(r + 0.25, r + 0.25, 0.5, 48), pedra, (0, h - 0.5, 0))
    rocha_da_ilha(c, estrutura, r, h, quadrada, int(_ang))

    # Tabuleiro: do pé da escada (ou da borda, sem escada) até dentro do piso do átrio, 2 cm abaixo dos pisos (sem
    # briga de profundidade onde se cruzam).
    z_topo = r - 0.3
    corrida = h / math.tan(math.radians(INCLINACAO_ESCADA)) if h > 0 else 0.0
    z_pe = z_topo + corrida if h > 0 else r - 0.5
    comp, zm = round(z_atrio - z_pe, 3), (z_atrio + z_pe) / 2
    c.malha("Tabuleiro", chao, c.caixa(LARGURA_PONTE, 0.6, comp), pedra_media, (0, -0.32, zm), sombra=False)
    c.no("FormaTabuleiro", "CollisionShape3D", chao, (0, -0.32, zm), shape=forma_caixa(c, LARGURA_PONTE, 0.6, comp))
    c.malha("Viga", estrutura, c.caixa(LARGURA_PONTE - 1.2, 0.7, comp), pedra_media, (0, -0.95, zm), sombra=False)
    # Passadeira na cor da extensão, com friso dourado.
    fim = z_vao - 0.6
    comp_t, zm_t = round(fim - z_pe - 0.2, 3), (fim + z_pe + 0.2) / 2
    c.malha("Passadeira", estrutura, c.caixa(2.1, 0.03, comp_t), tapete, (0, -0.004, zm_t), sombra=False)
    c.malha("PassadeiraFriso", estrutura, c.caixa(2.34, 0.026, comp_t + 0.24), ouro, (0, -0.008, zm_t), sombra=False)

    theta = hip = passo_y = 0.0
    if h > 0:
        # Degraus de ~20 cm por cima de uma rampa que passa perto do meio deles (o pé afunda ou flutua no máximo
        # meio degrau). A rampa chega à altura do terraço 2 cm dentro da borda dele (sem quina para tropeçar no
        # alto: o corpo do Explorador não sobe nem 3 cm) e continua, para baixo, até abaixo do tabuleiro.
        n = max(2, round(h / 0.2))
        passo_z, passo_y = corrida / n, h / n
        for k in range(n):
            topo = passo_y * (k + 1)
            zk = z_pe - passo_z * (k + 0.5)
            c.malha("Degrau", estrutura, c.caixa(LARGURA_PONTE, 0.5, round(passo_z + 0.02, 3)), pedra,
                    (0, round(topo - 0.25, 3), round(zk, 3)))
            c.malha("PassadeiraDegrau", estrutura, c.caixa(2.1, 0.03, round(passo_z, 3)), tapete,
                    (0, round(topo + 0.012, 3), round(zk, 3)), sombra=False)
            c.malha("Quina", estrutura, c.caixa(2.34, 0.05, 0.06), ouro,
                    (0, round(topo - 0.02, 3), round(zk + passo_z / 2 - 0.03, 3)))
        theta = math.degrees(math.atan2(h, corrida))
        hip = math.hypot(h, corrida)
        esp, ext = 0.3, 0.6
        z_b = r - 0.02
        z_a = z_b + corrida
        mz, my = (z_a + z_b) / 2, h / 2
        cz = mz - sen(theta) * esp / 2 + cos(theta) * ext / 2
        cy = my - cos(theta) * esp / 2 - sen(theta) * ext / 2
        c.no("FormaRampa", "CollisionShape3D", chao, (0, round(cy, 4), round(cz, 4)), (round(theta, 3), 0, 0),
             shape=forma_caixa(c, LARGURA_PONTE, esp, round(hip + ext, 3)))
        c.malha("VigaEscada", estrutura, c.caixa(LARGURA_PONTE - 1.2, 0.7, round(hip, 3)), pedra_media,
                (0, round(my - 0.75, 3), round((z_pe + z_topo) / 2, 3)), (round(theta, 3), 0, 0), sombra=False)

    # Muretas da ponte (do vão do átrio até a plataforma; na escada, inclinadas junto) com pilaretes e lanternas;
    # a colisão é uma parede alta invisível, do pórtico até dentro do átrio, onde encosta na barreira da borda dele.
    z_plano0 = z_pe if h > 0 else r - 0.3
    comp_m, zm_m = round(z_vao - 0.02 - z_plano0, 3), (z_vao - 0.02 + z_plano0) / 2
    zc0, zc1 = r - 1.2, centro - 14.0
    comp_c, zm_c = round(zc1 - zc0, 3), (zc0 + zc1) / 2
    altura_c = 7.0 + h
    intervalos = max(1, round(comp_m / 3.2))
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        x = sinal * (meia + 0.18)
        balaustrada(c, c.quadro("MuretaPonte" + lado, estrutura, (x, 0, zm_m), (0, 90, 0)), comp_m)
        for k in range(intervalos + 1):
            pilarete(c, estrutura, (x, 0, zm_m - comp_m / 2 + 0.4 + k * (comp_m - 0.8) / intervalos))
        if h > 0:
            q_e = c.quadro("MuretaEscada" + lado, estrutura, (x, h / 2, (z_pe + z_topo) / 2), (theta, 0, 0))
            c.malha("Mureta", q_e, c.caixa(0.36, 0.72, round(hip, 3)), pedra_media, (0, 0.36 + passo_y / 2, 0))
            c.malha("Corrimao", q_e, c.caixa(0.48, 0.14, round(hip + 0.1, 3)), pedra, (0, 0.78 + passo_y / 2, 0))
        forma(c, colisores, "Ponte" + lado, forma_caixa(c, 0.4, altura_c, comp_c),
              (sinal * (meia + 0.2), altura_c / 2, zm_c))

    # Pórtico na entrada da plataforma: fecha também a fresta entre a ponte e a mureta da borda.
    portico = c.quadro("Portico", estrutura, (0, h, r - 0.55))
    cor_p = c.toon(cor_portico)
    for lado, sinal in (("Esq", -1), ("Dir", 1)):
        x = sinal * 2.65
        c.malha("Sapata" + lado, portico, c.caixa(1.1, 0.4, 1.1), metal_contorno, (x, 0.2, 0))
        c.malha("Pilar" + lado, portico, c.caixa(0.8, 5.0, 0.8), pedra, (x, 2.7, 0))
        c.malha("Cinta" + lado, portico, c.caixa(0.9, 0.24, 0.9), cor_p, (x, 4.3, 0))
        forma(c, colisores, "Portico" + lado, forma_caixa(c, 1.0, 7.0, 1.0), (x, 3.5, 0), quadro=portico)
    c.malha("Verga", portico, c.caixa(6.3, 0.5, 0.8), cor_p, (0, 5.45, 0))
    c.malha("Telhado", portico, c.caixa(7.1, 0.26, 1.0), metal_contorno, (0, 5.83, 0))
    c.malha("Losango", portico, c.caixa(0.7, 0.7, 0.1), c.toon(OURO, contorno=False), (0, 5.45, 0.42), (0, 0, 45))

    # Pontos por onde passa quem vem do átrio, de fora para dentro (Salao.caminho_ate: rastro de passos).
    caminho = c.no("Caminho", "Node3D", ".")
    pontos = [(0, 0, centro - RAIO_PORTOES + 1.5)] + ([(0, 0, z_pe)] if h > 0 else []) + [(0, h, r - 0.4)]
    for i, ponto in enumerate(pontos):
        c.no(f"P{i + 1}", "Marker3D", caminho, tuple(round(v, 3) for v in ponto))

    # Mureta da borda (redonda: 20 lados, sem os 2 da entrada; quadrada: os 4 lados, com o vão na frente) e a barreira
    # invisível atrás dela. Trecho = (posição do meio, giro, comprimento).
    raio_m = r - 0.35
    trechos = []
    if quadrada:
        for ang in (90, 180, 270):
            for d in (-1, 1):
                px, pz = polar(raio_m, ang)
                trechos.append(((px + d * raio_m / 2 * cos(ang), h, pz - d * raio_m / 2 * sen(ang)), ang, raio_m))
        frente = raio_m - 3.1
        for d in (-1, 1):
            trechos.append(((d * (3.1 + frente / 2), h, raio_m), 0, frente))
        for px in (-raio_m, raio_m):
            for pz in (-raio_m, raio_m):
                pilarete(c, estrutura, (px, h, pz), 1.7, 0.8)
    else:
        passo = 18.0
        corda = 2 * raio_m * sen(passo / 2)
        for k in range(20):
            ang = passo / 2 + k * passo
            if abs((ang + 180) % 360 - 180) >= passo:
                trechos.append((polar_xyz(raio_m * cos(passo / 2), ang, h), ang, corda))
    for k, (pos, ang, comp_b) in enumerate(trechos):
        q_ = c.quadro(f"Mureta{k + 1:02d}", estrutura, pos, (0, ang, 0))
        balaustrada(c, q_, comp_b + 0.04)
        forma(c, colisores, "Borda", forma_caixa(c, round(comp_b + 0.2, 3), 7.0, 0.6), (0, 3.5, 0.3), quadro=q_)
    return estrutura, colisores


def estacao_extensao(c, nome, texto, cor_, pos, altura_rotulo=3.4, giro=0.0, raio=2.0):
    """Estação do Salão dentro de uma extensão (EstacaoSalao; o nome do nó é o id da estação no salao.gd): anel no
    chão e placa. Devolve o nó, onde vão as peças dela (a colisão vai no corpo de colisores da extensão)."""
    no = c.no(nome, "Node3D", ".", pos, (0, giro, 0), script=S_ESTACAO, cor=cor(cor_))
    anel(c, cor_, raio, pai=no)
    rotulo(c, texto, altura_rotulo, pai=no)
    return no


def flamula(c, q_, colisores, cor_):
    """Mastro alto com flâmula, virada para +Z do quadro."""
    pano = c.toon(cor_)
    ouro = c.toon(OURO, contorno=False)
    c.malha("Mastro", q_, c.cilindro(0.09, 0.11, 6.4, 8), c.toon(METAL), (0, 3.2, 0))
    c.malha("Ponta", q_, c.octaedro(0.16, 0.5), ouro, (0, 6.6, 0))
    c.malha("Travessa", q_, c.caixa(1.5, 0.1, 0.1), c.toon(METAL, contorno=False), (0, 5.9, 0.12))
    c.malha("Pano", q_, c.caixa(1.3, 2.8, 0.05), pano, (0, 4.45, 0.16))
    c.malha("PanoPonta", q_, c.prisma(1.3, 0.55, 0.05), pano, (0, 2.78, 0.16), (0, 0, 180))
    c.malha("Losango", q_, c.caixa(0.6, 0.6, 0.07), ouro, (0, 4.6, 0.2), (0, 0, 45))
    forma(c, colisores, "Flamula", forma_cil(c, 0.25, 3.0), (0, 1.5, 0), quadro=q_)


def na_borda(c, nome, estrutura, raio, ang, h=0.0):
    """Quadro num ponto da plataforma (polar) com +Z virado para o centro dela."""
    return c.quadro(nome, estrutura, polar_xyz(raio, ang, h), (0, ang + 180, 0))


def paisagem(c, rng, ilhotas, cristais):
    """Ilhotas e cristais em volta de uma extensão (só paisagem, fora do caminho)."""
    longe = c.no("Longe", "Node3D", ".")
    for i, (x, y, z, esc, giro) in enumerate(ilhotas):
        ilhota(c, c.quadro(f"Ilhota{i + 1}", longe, (x, y, z), (0, giro, 0), esc), rng.random())
    for i, (x, y, z) in enumerate(cristais):
        cristal_flutuante(c, c.quadro(f"Cristal{i + 1}", longe, (x, y, z), (0, rng.uniform(0, 360), 0), 0.9),
                          rng.random())


def arcada(c, pai, de, ate, alto, y0=-1.5):
    """Arco de pedra entre os pontos `de` e `ate` (x, z), em meia volta, com a pedra-chave dourada."""
    vao = math.hypot(ate[0] - de[0], ate[1] - de[1])
    q_ = c.quadro("Arco", pai, ((de[0] + ate[0]) / 2, alto, (de[1] + ate[1]) / 2),
                  (0, math.degrees(math.atan2(-(ate[1] - de[1]), ate[0] - de[0])), 0))
    raio = vao / 2
    n = 9
    for k in range(n):
        a = -90 + 180 * (k + 0.5) / n
        chave = k == n // 2
        c.malha("Aduela", q_, c.caixa(round(math.pi * raio / n + 0.12, 3), 0.62 if chave else 0.46, 0.66 if chave else 0.56),
                c.toon(OURO if chave else (PEDRA_CLARA if k % 2 else PEDRA_MEDIA)), (raio * sen(a), raio * cos(a), 0),
                (0, 0, -a))


def pilar_arcada(c, pai, x, z, giro, alto, y0=-1.5):
    q_ = c.quadro("PilarArco", pai, (x, 0, z), (0, giro, 0))
    c.malha("Fuste", q_, c.caixa(0.62, alto - y0, 0.62), c.toon(PEDRA_CLARA), (0, (alto + y0) / 2, 0))
    c.malha("Cinta", q_, c.caixa(0.74, 0.18, 0.74), c.toon(OURO, contorno=False), (0, alto - 0.7, 0))
    c.malha("Capitel", q_, c.caixa(0.9, 0.28, 0.9), c.toon(PEDRA_MEDIA), (0, alto, 0))


def arquibancada(c, estrutura):
    """Arquibancada em meia-lua atrás das bases, numa ponta de rocha do lado de fora da mureta (só paisagem: a barreira
    da borda não deixa chegar lá), com a arcada no alto."""
    for k in range(11):
        ang = 125 + k * 11
        for i, (raio, topo) in enumerate(((10.1, 0.55), (11.2, 1.25), (12.3, 1.95))):
            larg = round(2 * (raio + 0.55) * sen(5.5) + 0.06, 3)
            q_ = c.quadro("Degrau", estrutura, polar_xyz(raio, ang), (0, ang, 0))
            c.malha("Pedra", q_, c.caixa(larg, topo + 1.6, 1.12), c.toon(PEDRA_CLARA if i % 2 else PEDRA_MEDIA),
                    (0, (topo - 1.6) / 2, 0))
            if k % 5:
                c.malha("Assento", q_, c.caixa(larg - 0.1, 0.1, 0.6), c.toon((0.72, 0.3, 0.28)), (0, topo + 0.05, 0.1))
    pontos = [(polar(13.3, 125 + k * 22), 125 + k * 22) for k in range(6)]
    for (x, z), ang in pontos:
        pilar_arcada(c, estrutura, x, z, ang, 4.2)
    for (de, _a), (ate, _b) in zip(pontos, pontos[1:]):
        arcada(c, estrutura, de, ate, 4.3)
    # Ponta de rocha embaixo.
    for i, (ang, d, larg) in enumerate(((180, 10.6, 5.2), (143, 10.6, 4.0), (217, 10.6, 4.0))):
        x, z = polar(d, ang)
        c.malha("RelvaPonta", estrutura, c.cilindro(larg, larg - 0.3, 0.5, 9), c.toon(RELVA), (x, -1.5, z), (0, 20 * i, 0),
                sombra=False)
        c.malha("RochaPonta", estrutura, c.cilindro(larg - 0.4, 0.5, 5.4 + (1.4 if i == 0 else 0), 8),
                c.toon(tuple(v * (0.95 if i == 0 else 0.8) for v in ROCHA_ILHA)), (x, -4.4 - (0.7 if i == 0 else 0), z),
                (0, 15 * i, 0), sombra=False)


def arena_desafios():
    """Arena de Desafios, a extensão leste do Salão (greybox; production/planos/salao-expandido.md): miradouro
    redondo com as bases dos seis rivais (o marcador Bases, usado pelo BasesRivais), braseiros e estandartes na
    borda. Origem = centro do miradouro; +Z aponta para o átrio."""
    c = Cena("ArenaDesafios")
    rng = random.Random(41)
    estrutura, colisores = base_extensao(c, "ArenaDesafios", VERMELHO)
    metal = c.toon(METAL, contorno=False)
    metal_contorno = c.toon(METAL)
    ouro = c.toon(OURO, contorno=False)

    # Tudo no centro do piso (os anéis dele são desenhados em volta da origem): selos, projetor e semicírculo das bases.
    anel(c, VERMELHO, 2.6, pos=(0, 0.03, 0), minimo=0.4, nome="Selo")
    anel(c, OURO, 6.4, pos=(0, 0.025, 0), minimo=0.25, nome="SeloFora")
    # Bases dos rivais: o BasesRivais põe o semicírculo dele aqui (abre para +Z, a ponte). O centro do semicírculo fica
    # 2 m atrás do marcador (bases_rivais.tscn).
    c.no("Bases", "Marker3D", ".", (0, 0, 2.0))

    # Projetor no meio das bases: a criatura do rival de quem o Explorador chega perto (Salao.mostrar_holograma).
    zh = 0.0
    c.malha("Pedestal", estrutura, c.cilindro(0.82, 0.95, 0.26, 6), metal_contorno, (0, 0.13, zh))
    c.malha("PedestalMeio", estrutura, c.cilindro(0.64, 0.74, 0.22, 6), c.toon((0.5, 0.2, 0.22)), (0, 0.37, zh))
    c.malha("Lente", estrutura, c.cilindro(0.5, 0.5, 0.04, 24), c.luz((1.0, 0.4, 0.25)), (0, 0.5, zh))
    c.malha("Feixe", estrutura, c.cilindro(1.0, 0.45, 2.0, 24, tampas=False),
            c.shader(SH_FEIXE, cor=cor((1.0, 0.4, 0.25)), altura=2.0, intensidade=0.34), (0, 1.52, zh), sombra=False)
    holo = c.no("Holograma", "Node3D", ".", (0, 0.56, zh), script=S_HOLO)
    c.no("Pivo", "Node3D", holo)
    vazio = enfeite(c, "SemOponente", holo, (0, 0.95, 0), giro=(0, 40, 0), amp=0.08)
    c.malha("Marca", vazio, c.octaedro(0.35, 0.9), c.shader(SH_HOLO, cor=cor((1.0, 0.36, 0.22))), sombra=False)
    forma(c, colisores, "Pedestal", forma_cil(c, 0.85, 0.9), (0, 0.45, zh))

    # Braseiros na borda, com fogo e fagulhas subindo dos seis.
    pontas = []
    for i, ang in enumerate((52, 104, 150, 210, 256, 308)):
        q_ = c.quadro(f"Braseiro{i + 1}", estrutura, polar_xyz(7.3, ang), (0, ang, 0))
        x, z = polar(7.3, ang)
        pontas += [x, 1.9, z]
        c.malha("Pe", q_, c.cilindro(0.34, 0.44, 0.3, 8), metal_contorno, (0, 0.15, 0))
        c.malha("Haste", q_, c.cilindro(0.09, 0.09, 1.0, 8), metal, (0, 0.8, 0))
        c.malha("Taca", q_, c.cilindro(0.42, 0.18, 0.3, 10), metal_contorno, (0, 1.42, 0))
        c.malha("Aro", q_, c.cilindro(0.44, 0.44, 0.06, 10), ouro, (0, 1.58, 0))
        chama(c, q_, "Fogo", (0, 2.24, 0), 0.95, 1.5)
        forma(c, colisores, "Braseiro", forma_cil(c, 0.45, 2.2), (0, 1.1, 0), quadro=q_)

    particulas(c, "Fagulhas", ".", (0, 0, 0), 0.07, (1.0, 0.6, 0.25), perto=(0.6, 1.6), amount=36, lifetime=2.2,
               preprocess=2.2, emission_shape=5,
               emission_points="PackedVector3Array(" + ", ".join(f"{v:.3f}" for v in pontas) + ")",
               direction=(0, 1, 0), spread=22.0, gravity=(0, 0.5, 0), initial_velocity_min=0.5, initial_velocity_max=1.3)
    arquibancada(c, estrutura)

    for i, ang in enumerate((78, 128, 180, 232, 282)):
        flamula(c, na_borda(c, f"Estandarte{i + 1}", estrutura, 8.0, ang), colisores, VERMELHO)

    omni(c, "Luz", ".", (0, 3.2, 0), (1.0, 0.55, 0.38), 0.8, 11.0)
    paisagem(c, rng, ((14.5, -2.5, -3.0, 1.1, 20), (-13.5, -4.0, 4.5, 0.9, 140), (7.5, -3.2, 15.0, 0.8, 75),
                      (-14.5, -1.5, -14.0, 1.3, 210)), ((-14.0, 5.5, -8.0), (12.0, 7.0, 6.0), (2.0, 11.0, -17.0)))
    c.salvar(PASTA + "arena_desafios.tscn")


def teralume_miniatura(c, pai):
    """Teralume em miniatura, flutuando (raio ~1 m): o Bosque no meio e, como no mapa do mundo, as Encostas de
    Cinza ao norte (-Z), a Costa das Marés ao sul, a Colmeia de Rocha a oeste e o Mar de Dunas a leste."""
    def peca(nome, malha, mat, pos, rot=(0, 0, 0), esc=1.0):
        c.malha(nome, pai, malha, mat, pos, rot, esc, sombra=False)

    mar = c.toon((0.2, 0.55, 0.85))
    relva = c.toon((0.36, 0.74, 0.42))
    cinza = c.toon((0.36, 0.2, 0.24))
    areia = c.toon((0.95, 0.76, 0.42))
    rocha = c.toon((0.52, 0.46, 0.66))
    peca("Fundo", c.cilindro(1.0, 0.18, 0.62, 10), c.toon((0.4, 0.33, 0.58)), (0, -0.36, 0))
    peca("Mar", c.cilindro(1.08, 1.02, 0.09, 32), mar, (0, 0.0, 0))
    peca("Espuma", c.toro(1.02, 1.08, 32, 6), c.luz((0.7, 0.95, 1.0), 0.5), (0, 0.045, 0), esc=(1, 0.4, 1))
    peca("TerraCinzas", c.cilindro(0.44, 0.5, 0.13, 9), cinza, (0, 0.09, -0.56))
    peca("TerraRocha", c.cilindro(0.42, 0.48, 0.14, 8), rocha, (-0.56, 0.09, 0))
    peca("TerraDunas", c.cilindro(0.44, 0.5, 0.11, 12), areia, (0.56, 0.08, 0))
    peca("TerraBosque", c.cilindro(0.42, 0.47, 0.18, 12), relva, (0, 0.11, 0))
    # Encostas de Cinza: vulcão com a boca acesa e a lava descendo.
    peca("Vulcao", c.cilindro(0.08, 0.27, 0.4, 8), cinza, (0, 0.34, -0.62))
    peca("Boca", c.cilindro(0.075, 0.075, 0.03, 8), c.luz((1.0, 0.5, 0.15), 1.0), (0, 0.545, -0.62))
    peca("Lava", c.caixa(0.05, 0.4, 0.03), c.luz((1.0, 0.42, 0.12), 0.9), (0.02, 0.35, -0.435), (-25, 0, 0))
    peca("Pico1", c.cilindro(0.0, 0.1, 0.24, 5), cinza, (-0.28, 0.26, -0.55))
    peca("Pico2", c.cilindro(0.0, 0.09, 0.2, 5), cinza, (0.28, 0.24, -0.6))
    # Bosque: árvores em volta da clareira do Portal.
    for i, (a, raio, alt) in enumerate(((20, 0.3, 0.22), (75, 0.27, 0.18), (130, 0.31, 0.24), (185, 0.27, 0.2),
                                        (240, 0.31, 0.22), (300, 0.28, 0.19))):
        x, z = raio * sen(a), raio * cos(a)
        peca(f"TroncoMini{i + 1}", c.cilindro(0.018, 0.018, 0.1, 5), c.toon(MADEIRA_ESC, contorno=False), (x, 0.24, z))
        peca(f"CopaMini{i + 1}", c.cilindro(0.0, 0.1, alt, 6), c.toon((0.22, 0.6, 0.36)), (x, 0.27 + alt / 2, z))
    peca("ClareiraAro", c.toro(0.075, 0.105, 20, 6), c.luz(CIANO), (0, 0.32, 0), (90, 0, 0))
    # Colmeia de Rocha: colunas e cristais roxos.
    for i, (x, z, alt) in enumerate(((-0.62, -0.1, 0.34), (-0.74, 0.08, 0.22), (-0.5, 0.14, 0.26), (-0.48, -0.2, 0.18))):
        peca(f"ColunaMini{i + 1}", c.cilindro(0.08, 0.09, alt, 6), rocha, (x, 0.15 + alt / 2, z))
    for i, (x, z) in enumerate(((-0.62, 0.28), (-0.78, -0.16), (-0.6, 0.06))):
        peca(f"CristalMini{i + 1}", c.octaedro(0.045, 0.2), c.luz((0.78, 0.5, 1.0), 0.8), (x, 0.26, z), (0, 0, 14 - 14 * i))
    # Mar de Dunas: dunas e um cristal.
    for i, (x, z, raio) in enumerate(((0.6, -0.12, 0.2), (0.76, 0.1, 0.15), (0.5, 0.18, 0.16))):
        peca(f"Duna{i + 1}", c.esfera(raio, seg=10, aneis=5), areia, (x, 0.13, z), (0, 30 * i, 0), (1.3, 0.55, 0.8))
    peca("CristalDunas", c.octaedro(0.05, 0.22), c.luz((0.55, 1.0, 0.95), 0.8), (0.8, 0.27, -0.12), (0, 0, -12))
    # Costa das Marés: ilhotas e o farol.
    for i, (x, z, raio) in enumerate(((-0.2, 0.68, 0.13), (0.18, 0.62, 0.16), (0.02, 0.86, 0.09))):
        peca(f"IlhaMini{i + 1}", c.cilindro(raio * 0.85, raio, 0.07, 9), areia, (x, 0.07, z))
    peca("Farol", c.cilindro(0.03, 0.05, 0.28, 8), c.toon((0.92, 0.92, 0.96)), (0.18, 0.24, 0.62))
    peca("FarolLuz", c.esfera(0.04, seg=8, aneis=4), c.luz(LUZ_QUENTE, 1.0), (0.18, 0.41, 0.62))
    peca("PalmeiraTronco", c.cilindro(0.012, 0.016, 0.16, 5), c.toon(MADEIRA_ESC, contorno=False), (-0.2, 0.18, 0.68))
    peca("PalmeiraCopa", c.esfera(0.075, seg=8, aneis=4), c.toon((0.3, 0.7, 0.5)), (-0.2, 0.28, 0.68), esc=(1, 0.5, 1))


def observatorio():
    """Observatório do Portal, a extensão norte do Salão (greybox): terraço 3 m acima do átrio, com a escada no fim
    da ponte, a esfera armilar gigante, o telescópio (estação Telescopio), estátuas, obeliscos com cristais e, no meio, a saída do Salão (estação
    Saida): a mesa com o redemoinho do Portal dentro e Teralume em miniatura flutuando em cima. Origem = centro do
    terraço no nível do átrio; +Z para o átrio."""
    c = Cena("Observatorio")
    rng = random.Random(43)
    h = EXTENSOES["Observatorio"][3]
    estrutura, colisores = base_extensao(c, "Observatorio", AZUL)
    pedra = c.toon(PEDRA_CLARA)
    pedra_esc = c.toon(PEDRA_ESC)
    metal = c.toon(METAL)
    ouro = c.toon(OURO, contorno=False)
    holo = c.shader(SH_HOLO, cor=cor((0.45, 0.9, 1.0)), opacidade=0.45, linhas_por_metro=10.0)

    # Saída: bacia de pedra com o redemoinho do Portal deitado, e o mundo em miniatura girando acima dele.
    zm = 0.7
    mesa = estacao_extensao(c, "Saida", "Portal", CIANO, (0, h, zm), 3.9, raio=2.7)
    c.malha("Degrau", mesa, c.cilindro(1.6, 1.7, 0.12, 12), c.toon((0.36, 0.38, 0.6)), (0, 0.06, 0))
    c.malha("Pe", mesa, c.cilindro(0.75, 1.05, 0.6, 12), pedra_esc, (0, 0.42, 0))
    c.malha("Bacia", mesa, c.cilindro(1.5, 0.95, 0.3, 24), metal, (0, 0.8, 0))
    c.malha("Aro", mesa, c.toro(1.3, 1.56, 48, 8), pedra_esc, (0, 0.96, 0), esc=(1, 0.7, 1))
    c.malha("AroLuz", mesa, c.toro(1.26, 1.34, 48, 6), c.luz(CIANO), (0, 0.99, 0))
    c.malha("Redemoinho", mesa, c.quad(2.6, 2.6), c.shader(SH_PORTAL, energia=1.15), (0, 0.985, 0), (-90, 0, 0),
            sombra=False)
    for i in range(12):
        a = i * 30 + 15
        c.malha(f"Runa{i + 1}", mesa, c.caixa(0.07, 0.03, 0.16), c.luz(CIANO), (1.43 * sen(a), 1.055, 1.43 * cos(a)),
                (0, a, 0))
    for i in range(4):
        a = i * 90 + 45
        c.malha(f"Garra{i + 1}", mesa, c.caixa(0.22, 0.75, 0.16), ouro, (1.32 * sen(a), 0.62, 1.32 * cos(a)),
                (22, a, 0))
    c.malha("Feixe", mesa, c.cilindro(1.05, 0.6, 0.95, 24, tampas=False),
            c.shader(SH_FEIXE, cor=cor(CIANO), altura=0.95, intensidade=0.3), (0, 1.45, 0), sombra=False)
    mundo = enfeite(c, "Teralume", mesa, (0, 2.0, 0), giro=(0, 9, 0), amp=0.05, periodo=4.5)
    teralume_miniatura(c, mundo)
    forma(c, colisores, "Mesa", forma_cil(c, 1.6, 2.6), (0, h + 1.3, zm))

    # Esfera armilar no fundo: o marco do Salão, para se ver desde a chegada. Aros de pedra azul e ouro girando em volta de
    # um núcleo de luz.
    za, ya = -4.0, h + 6.6
    azul = c.toon((0.5, 0.66, 0.96))
    c.malha("ArmilarBase", estrutura, c.cilindro(1.35, 1.6, 0.5, 8), pedra_esc, (0, h + 0.25, za))
    c.malha("ArmilarDegrau", estrutura, c.cilindro(1.05, 1.05, 0.3, 8), pedra, (0, h + 0.62, za))
    c.malha("ArmilarColuna", estrutura, c.cilindro(0.3, 0.46, 2.2, 8), pedra, (0, h + 1.85, za))
    c.malha("ArmilarTaca", estrutura, c.cilindro(0.95, 0.32, 0.5, 10), ouro, (0, h + 3.1, za))
    centro_a = (0, ya, za)
    for i, (rot, giro, raio) in enumerate((((90, 0, 0), (0, 14, 0), 2.75), ((64, 30, 0), (0, -20, 0), 2.4),
                                           ((-50, 70, 0), (0, 28, 0), 2.05), ((20, 10, 0), (0, -12, 0), 3.05))):
        aro = enfeite(c, f"Aro{i + 1}", ".", centro_a, rot, giro=giro)
        c.malha("Malha", aro, c.toro(raio, raio + (0.2 if i != 3 else 0.1), 48, 6), ouro if i % 2 else azul, sombra=False)
        if i < 3:
            for k in range(8):
                a = k * 45
                c.malha("Marca", aro, c.caixa(0.12, 0.26, 0.3), ouro if i % 2 == 0 else azul,
                        ((raio + 0.1) * sen(a), 0, (raio + 0.1) * cos(a)), (0, a, 0), sombra=False)
    nucleo = enfeite(c, "Nucleo", ".", centro_a, giro=(0, 30, 0), amp=0.08, periodo=4.0)
    c.malha("Estrela", nucleo, c.esfera(0.85, seg=8, aneis=4), c.luz((0.5, 0.86, 1.0), 0.8, True), sombra=False)
    c.malha("Halo", nucleo, c.toro(1.05, 1.12, 40, 6), holo, (0, 0, 0), (12, 0, 0), sombra=False)
    c.malha("Feixe", estrutura, c.cilindro(0.75, 0.3, 2.6, 20, tampas=False),
            c.shader(SH_FEIXE, cor=cor(CIANO), altura=2.6, intensidade=0.4), (0, h + 4.6, za), sombra=False)
    orbita = enfeite(c, "Orbita", ".", centro_a, (0, 0, 8), giro=(0, -18, 0))
    for i, (raio_o, tam, cor_p) in enumerate(((3.9, 0.42, (0.45, 0.8, 1.0)), (4.4, 0.3, (0.72, 0.5, 0.98)),
                                              (3.6, 0.24, (1.0, 0.8, 0.45)))):
        a = i * 120
        c.malha(f"Planeta{i + 1}", orbita, c.esfera(tam, seg=10, aneis=5), c.luz(cor_p, 0.6, True),
                (raio_o * sen(a), 0.4 * i - 0.3, raio_o * cos(a)), sombra=False)
    forma(c, colisores, "Armilar", forma_cil(c, 1.55, 3.4), (0, h + 1.7, za))

    # Telescópio (estação Telescopio: a TelaTelescopio olha por ele): tubo grande num tripé de madeira, com a ocular na
    # altura do rosto do Explorador e a lente por cima da borda. O marcador Olho é onde a câmera para, com o vidro da
    # ocular enchendo a vista (olha para -Z).
    tel = estacao_extensao(c, "Telescopio", "Telescópio", (0.62, 0.82, 1.0), (4.5, h, -0.9), 3.9, giro=112.0, raio=1.7)
    madeira, elev, y_t = c.toon(MADEIRA), 32, 2.15
    incl = 90 - elev

    def no_tubo(d, dy=0.0):
        return (0, round(y_t + d * sen(elev) + dy, 3), round(d * cos(elev), 3))

    for i in range(3):
        a = i * 120 + 60
        c.malha(f"Perna{i + 1}", tel, c.cilindro(0.075, 0.075, 2.15, 6), madeira,
                (0.44 * sen(a), 0.98, 0.44 * cos(a)), (-22 * cos(a), 0, 22 * sen(a)))
        c.malha(f"Sapata{i + 1}", tel, c.cilindro(0.13, 0.15, 0.1, 8), ouro, (0.86 * sen(a), 0.05, 0.86 * cos(a)))
    c.malha("Travas", tel, c.toro(0.4, 0.47, 20, 6), ouro, (0, 0.95, 0))
    c.malha("Cabeca", tel, c.esfera(0.27, seg=12, aneis=6), ouro, (0, 1.92, 0))
    tubo = c.toon((0.36, 0.52, 0.88))
    for nome, raio_a, raio_b, comp_t, d, mat in (
            ("Tubo", 0.36, 0.3, 2.0, 0.75, tubo), ("TuboFino", 0.24, 0.22, 1.1, -0.6, c.toon((0.28, 0.4, 0.72))),
            ("Ocular", 0.17, 0.14, 0.34, -1.25, c.toon(OURO)), ("Boca", 0.44, 0.38, 0.3, 1.82, c.toon(OURO))):
        c.malha(nome, tel, c.cilindro(raio_a, raio_b, comp_t, 14), mat, no_tubo(d), (incl, 0, 0))
    for d, raio_a in ((-0.12, 0.33), (0.7, 0.37), (1.3, 0.39)):
        c.malha("Anel", tel, c.cilindro(raio_a, raio_a, 0.1, 14), c.toon(OURO), no_tubo(d), (incl, 0, 0))
    c.malha("Lente", tel, c.cilindro(0.35, 0.35, 0.04, 16), c.luz((0.6, 0.95, 1.0), 0.9), no_tubo(1.98), (incl, 0, 0))
    c.malha("Mira", tel, c.cilindro(0.06, 0.06, 0.8, 8), ouro, no_tubo(0.3, 0.46), (incl, 0, 0))
    c.malha("Manivela", tel, c.toro(0.13, 0.19, 16, 6), c.toon(OURO), (0.34, 1.92, 0), (0, 0, 90))
    c.malha("Vidro", tel, c.cilindro(0.115, 0.115, 0.03, 14), c.luz((0.1, 0.16, 0.42), 0.6), no_tubo(-1.42), (incl, 0, 0))
    c.no("Olho", "Marker3D", tel, no_tubo(-1.85), (elev, 180, 0))
    forma(c, colisores, "Telescopio", forma_cil(c, 0.7, 2.6), (4.5, h + 1.3, -0.9))

    # Estátuas de astrônomos, uma de cada lado da entrada.
    for i, x in enumerate((-4.2, 4.2)):
        q_ = c.quadro(f"Estatua{i + 1}", estrutura, (x, h, 3.9), (0, 180 + (28 if x > 0 else -28), 0))
        marmore = c.toon((0.72, 0.7, 0.87))
        c.malha("Pedestal", q_, c.caixa(0.9, 0.7, 0.9), pedra, (0, 0.35, 0))
        c.malha("PedestalTopo", q_, c.caixa(1.02, 0.12, 1.02), ouro, (0, 0.72, 0))
        c.malha("Manto", q_, c.cilindro(0.2, 0.42, 1.3, 8), marmore, (0, 1.42, 0))
        c.malha("Ombros", q_, c.esfera(0.27, seg=10, aneis=5), marmore, (0, 2.0, 0))
        c.malha("Rosto", q_, c.esfera(0.19, seg=10, aneis=5), marmore, (0, 2.36, 0.02))
        c.malha("Capuz", q_, c.cilindro(0.05, 0.25, 0.36, 8), marmore, (0, 2.46, -0.06), (-10, 0, 0))
        for sinal in (-1, 1):
            c.malha("Braco", q_, c.caixa(0.13, 0.13, 0.52), marmore, (sinal * 0.2, 1.86, 0.28), (-18, -sinal * 18, 0))
        c.malha("Orbe", q_, c.esfera(0.17, seg=10, aneis=5), c.luz(CIANO, 0.8), (0, 2.08, 0.55))
        forma(c, colisores, "Estatua", forma_cil(c, 0.6, 2.6), (0, 1.3, 0), quadro=q_)

    # Obeliscos com cristais nos lados do fundo.
    for i, ang in enumerate((142, 218, 250)):
        q_ = na_borda(c, f"Obelisco{i + 1}", estrutura, 6.2, ang, h)
        c.malha("Base", q_, c.caixa(0.9, 0.35, 0.9), pedra_esc, (0, 0.18, 0))
        c.malha("Pedra", q_, c.cilindro(0.2, 0.38, 2.6, 4), pedra, (0, 1.65, 0), (0, 45, 0))
        c.malha("Faixa", q_, c.caixa(0.5, 0.1, 0.5), c.luz(CIANO), (0, 1.2, 0))
        cristal(c, "Cristal", q_, 0.3, 1.0, CIANO, (0, 3.6, 0), fase=rng.random(), amp=0.15, giro=0.12, periodo=3.4)
        forma(c, colisores, "Obelisco", forma_cil(c, 0.55, 3.0), (0, 1.5, 0), quadro=q_)

    # Orbes soltos em volta da esfera.
    for i in range(4):
        a = 45 + i * 90
        cristal(c, f"Orbe{i + 1}", estrutura, 0.2, 0.55, CIANO if i % 2 else (0.72, 0.55, 1.0),
                (5.2 * sen(a), h + 7.4 + 0.8 * (i % 2), za + 5.2 * cos(a)), fase=rng.random(), amp=0.25, giro=0.1,
                periodo=4.6)
    omni(c, "Luz", ".", (0, h + 3.4, -1.0), (0.5, 0.85, 1.0), 0.9, 10.0)
    paisagem(c, rng, ((12.5, -2.0, -4.0, 1.0, 40), (-12.0, -3.0, 2.5, 0.85, 160), (-5.0, -1.0, -13.0, 1.2, 280),
                      (8.0, -4.0, 14.0, 0.75, 110)), ((-9.5, 8.5, -6.0), (10.0, 9.5, 3.0)))
    c.salvar(PASTA + "observatorio.tscn")


def boneco(c, q_, colisores):
    """Boneco de treino de palha num poste, com o alvo no peito (frente = +Z)."""
    palha = c.toon(PALHA)
    madeira = c.toon(MADEIRA)
    c.malha("Base", q_, c.cilindro(0.5, 0.6, 0.16, 10), c.toon(METAL), (0, 0.08, 0))
    c.malha("Poste", q_, c.cilindro(0.08, 0.08, 1.0, 8), madeira, (0, 0.6, 0))
    c.malha("Tronco", q_, c.cilindro(0.36, 0.42, 1.0, 10), palha, (0, 1.55, 0))
    c.malha("Cinta", q_, c.cilindro(0.43, 0.43, 0.08, 10), c.toon(MADEIRA_ESC, contorno=False), (0, 1.3, 0))
    c.malha("Cabeca", q_, c.esfera(0.26, seg=10, aneis=5), palha, (0, 2.3, 0))
    c.malha("Bracos", q_, c.caixa(1.3, 0.14, 0.14), madeira, (0, 1.8, 0))
    alvo_de_aneis(c, q_, 0.22, (0, 1.55, 0.43))
    forma(c, colisores, "Boneco", forma_cil(c, 0.5, 2.5), (0, 1.25, 0), quadro=q_)


def vitrine(c, estrutura, i, larg, alto, giro, pos, id_, nome, criatura):
    """Nicho da exposição com uma arma pendurada e a placa embaixo (frente = +Z do quadro). A arma é a cena dela
    (gerar_armas.py), solta dos lotes daqui: o ExposicaoEquipamentos troca o material entre holograma e normal. Arma e
    placa são nós com o id."""
    q_ = c.quadro(f"Vitrine{i}", estrutura, pos, (0, giro, 0))
    c.malha("Fundo", q_, c.caixa(larg - 0.12, alto, 0.1), c.toon((0.25, 0.22, 0.4), contorno=False), (0, alto / 2, -0.1))
    c.malha("Rodape", q_, c.caixa(larg, 0.5, 0.42), c.toon(MADEIRA), (0, 0.25, 0.05))
    c.malha("Viga", q_, c.caixa(larg + 0.04, 0.2, 0.46), c.toon(MADEIRA), (0, alto + 0.05, 0.05))
    c.malha("Luz", q_, c.caixa(larg - 0.5, 0.05, 0.1), c.luz(LUZ_QUENTE), (0, alto - 0.09, 0.14))
    for sinal in (-1, 1):
        c.malha("Montante", q_, c.caixa(0.13, alto, 0.3), c.toon(MADEIRA_ESC), (sinal * larg / 2, alto / 2, 0))
    c.no(id_, "Node3D", "Exposicao/Armas", espacial=False, inst=f"res://cenas/equipamentos/{id_}.tscn",
         transform=c.quadros[q_][1] * T.de((0, (alto + 0.5) / 2, 0.16)))
    placa = c.no(id_, "Label3D", "Exposicao/Placas", espacial=False,
                 transform=(c.quadros[q_][1] * T.de((0, 0.27, 0.275))), text=q(nome + "\n" + criatura),
                 font=c.ext_res("FontFile", "res://fontes/Exo2-Bold.woff2"), font_size=40, pixel_size=0.0034,
                 outline_size=10, outline_modulate=(0.08, 0.05, 0.12, 1.0), modulate=(0.86, 0.86, 0.94, 1.0),
                 visibility_range_end=13.0, line_spacing=-6.0)
    return placa


def anexo_treino():
    """Anexo de Treino, a extensão oeste do Salão: plataforma quadrada com o tatame, bonecos de palha, círculos de
    combate, a fila de alvos, a exposição de armas (no fundo, as inspiradas nas criaturas; à direita, as cartas de
    Equipamento) e a estação Treino (a treinadora: fala-se com ela para abrir a Sala de Treino; o painel é enfeite). Origem = centro da plataforma; +Z para o átrio."""
    from gerar_armas import CARTAS, CRIATURAS
    c = Cena("AnexoTreino")
    rng = random.Random(47)
    estrutura, colisores = base_extensao(c, "AnexoTreino", VERDE)
    r = EXTENSOES["AnexoTreino"][2]
    madeira = c.toon(MADEIRA)
    madeira_esc = c.toon(MADEIRA_ESC, contorno=False)
    verde = c.toon(VERDE)
    ouro_cabide = c.toon(OURO, contorno=False)

    # Tatame no meio, com a moldura escura.
    zt = -1.6
    c.malha("Tatame", estrutura, c.caixa(5.6, 0.06, 5.6), c.toon((0.34, 0.68, 0.5), contorno=False), (0, 0.03, zt),
            sombra=False)
    for i, (sx, sz, dx, dz) in enumerate(((5.9, 0.16, 0, -2.88), (5.9, 0.16, 0, 2.88), (0.16, 5.9, -2.88, 0),
                                          (0.16, 5.9, 2.88, 0))):
        c.malha(f"Moldura{i + 1}", estrutura, c.caixa(sx, 0.07, sz), madeira_esc, (dx, 0.035, zt + dz),
                sombra=False)
    anel(c, VERDE, 2.2, pos=(0, 0.075, zt), minimo=0.35, nome="Circulo")
    for i, z in enumerate((-2.6, 2.6)):
        anel(c, VERDE, 1.5, pos=(-4.6, 0.03, z), minimo=0.25, nome=f"CirculoLado{i + 1}")

    # Estação Treino: a treinadora (NpcSalao), com o losango de "ainda não conversou" na cabeça. No eixo da entrada: a
    # câmera de quem para na frente dela fica no vão do pórtico, sem pilar na frente.
    xn, zn = 0.0, 2.2
    treino = estacao_extensao(c, "Treino", "Treino", VERDE, (xn, 0, zn), 3.5, raio=1.1)
    npc = c.no("Npc", "Node3D", treino, script=S_NPC, dados=c.ext_res("Resource", "res://dados/npcs/salao/treinadora.tres"))
    sinal = enfeite(c, "Sinal", npc, (0, 2.5, 0), giro=(0, 90, 0), amp=0.08)
    c.malha("Losango", sinal, c.octaedro(0.17, 0.46), c.luz((1.0, 0.8, 0.32)), sombra=False)
    forma(c, colisores, "Treinadora", forma_cil(c, 0.4, 2.0), (xn, 1.0, zn))
    # Painel de treino em dois postes, com o alvo e a faixa verde (enfeite).
    painel = c.quadro("Painel", estrutura, (-2.1, 0, 2.4), (0, 14, 0))
    for sinal in (-1, 1):
        c.malha("Poste", painel, c.cilindro(0.07, 0.07, 2.0, 8), madeira, (sinal * 0.85, 1.0, -0.4))
    c.malha("Quadro", painel, c.caixa(1.9, 1.05, 0.1), madeira, (0, 1.45, -0.4))
    c.malha("Faixa", painel, c.caixa(1.9, 0.2, 0.12), verde, (0, 1.85, -0.38))
    alvo_de_aneis(c, painel, 0.32, (0, 1.35, -0.33))
    forma(c, colisores, "Painel", forma_caixa(c, 2.0, 2.2, 0.5), (0, 1.1, -0.4), quadro=painel)

    # Cabide da Nara (CabideFaixas): nove ganchos e quatro faixas, uma por povo que restou. As cinco sem cor só aparecem
    # depois do final.
    cab = c.no("Cabide", "Node3D", ".", (1.85, 0, 1.75), (0, -14, 0), 0.8, script="res://scripts/salao/cabide_faixas.gd")
    for sinal in (-1, 1):
        c.malha("Poste", cab, c.cilindro(0.07, 0.07, 2.1, 8), madeira, (sinal * 1.32, 1.05, 0))
    c.malha("Regua", cab, c.caixa(2.9, 0.26, 0.1), madeira, (0, 1.85, 0))
    c.malha("Topo", cab, c.caixa(3.0, 0.07, 0.18), madeira_esc, (0, 2.02, 0))
    novas = c.no("Novas", "Node3D", cab, visible=False)
    povos = {0: (0.98, 0.42, 0.3), 3: (0.42, 0.8, 1.0), 5: (0.98, 0.78, 0.4), 8: (0.68, 0.5, 0.95)}
    for i in range(9):
        x = -1.12 + 0.28 * i
        c.malha("Gancho", cab, c.caixa(0.05, 0.05, 0.16), ouro_cabide, (x, 1.8, 0.1), sombra=False)
        c.malha("Ponta", cab, c.caixa(0.05, 0.11, 0.04), ouro_cabide, (x, 1.83, 0.17), sombra=False)
        tom = c.toon(povos.get(i, (0.93, 0.93, 0.96)))
        pai = cab if i in povos else novas
        c.malha("Faixa", pai, c.caixa(0.17, 0.95, 0.035), tom, (x, 1.33, 0.12), (0, 0, 1.5 * (-1) ** i))
        c.malha("Franja", pai, c.caixa(0.17, 0.05, 0.045), madeira_esc, (x, 0.88, 0.12), sombra=False)
    forma(c, colisores, "Cabide", forma_caixa(c, 2.3, 1.7, 0.3), (1.85, 0.85, 1.75), (0, -14, 0))

    # Bonecos: um no tatame, virado para a entrada, e um em cada círculo da esquerda, virado para o centro.
    for i, (x, z, giro) in enumerate(((0.0, -2.9, 0), (-4.6, -2.6, 90), (-4.6, 2.6, 90))):
        boneco(c, c.quadro(f"Boneco{i + 1}", estrutura, (x, 0, z), (0, giro, 0)), colisores)

    # Fila de alvos em cavaletes, na borda esquerda.
    for i in range(5):
        q_ = c.quadro(f"Cavalete{i + 1}", estrutura, (-r + 1.35, 0, -4.8 + 2.4 * i), (0, 90, 0))
        for sinal in (-1, 1):
            c.malha("Perna", q_, c.caixa(0.1, 2.0, 0.1), madeira, (sinal * 0.5, 0.95, -0.15), (-8, 0, sinal * 10))
        c.malha("Apoio", q_, c.caixa(0.1, 1.9, 0.1), madeira, (0, 0.9, -0.55), (20, 0, 0))
        alvo_de_aneis(c, q_, 0.72, (0, 1.45, 0.0), prefixo="Alvo")
        if i in (1, 3):
            f = c.quadro("Flecha", q_, (0.18, 1.6, 0.35), (78, 12, 0))
            c.malha("Haste", f, c.cilindro(0.025, 0.025, 0.7, 5), madeira_esc)
            c.malha("Pena", f, c.caixa(0.14, 0.16, 0.02), verde, (0, 0.3, 0))
        forma(c, colisores, "Cavalete", forma_cil(c, 0.8, 2.2), (0, 1.1, -0.2), quadro=q_)

    # Exposição das armas (ExposicaoEquipamentos).
    exposicao = c.no("Exposicao", "Node3D", ".", script=S_EXPOSICAO)
    c.no("Armas", "Node3D", exposicao)
    c.no("Placas", "Node3D", exposicao)
    z_fundo, x_dir = -r + 1.05, r - 1.05
    for i, (id_, nome, criatura, _arma) in enumerate(CRIATURAS):
        vitrine(c, estrutura, i + 1, 1.72, 3.0, 0, (-6.02 + 1.72 * i, 0, z_fundo), id_, nome, criatura)
    for i, (id_, nome, criatura, _arma) in enumerate(CARTAS):
        vitrine(c, estrutura, i + 9, 1.52, 2.6, -90, (x_dir, 0, -4.9 + 1.52 * i), id_, nome, criatura)
    c.malha("Telhado", estrutura, c.caixa(14.3, 0.16, 0.95), c.toon((0.3, 0.6, 0.46)), (0, 3.24, z_fundo + 0.12), (6, 0, 0))
    c.malha("Telhado", estrutura, c.caixa(0.95, 0.16, 12.6), c.toon((0.3, 0.6, 0.46)), (x_dir - 0.12, 2.84, 0.42), (0, 0, 6))
    forma(c, colisores, "VitrinesFundo", forma_caixa(c, 14.0, 3.2, 0.7), (0, 1.6, z_fundo))
    forma(c, colisores, "VitrinesDireita", forma_caixa(c, 0.7, 2.8, 12.4), (x_dir, 1.4, 0.42))

    # Caixotes nos cantos da entrada e flâmulas nos do fundo.
    for i, (x, z, esc) in enumerate(((-6.6, 6.9, 1.0), (-7.2, 5.9, 0.8), (5.0, 7.1, 0.9))):
        caixote(c, c.quadro(f"Caixote{i + 1}", estrutura, (x, 0, z), (0, 20 * i, 0), esc), colisores, esc)
    for i, (x, giro) in enumerate(((-r + 0.6, 40), (r - 0.6, -40))):
        flamula(c, c.quadro(f"Flamula{i + 1}", estrutura, (x, 0, -r + 0.6), (0, giro, 0)), colisores, VERDE)
    omni(c, "Luz", ".", (0, 3.2, -1.5), (1.0, 0.9, 0.7), 0.7, 11.0)
    paisagem(c, rng, ((15.5, -2.2, -4.0, 1.0, 30), (-15.0, -3.5, 3.5, 0.9, 130), (-7.0, -1.2, -16.0, 1.2, 230),
                      (8.0, -4.2, 15.5, 0.75, 300)), ((-12.0, 6.5, -7.5), (13.5, 8.0, 4.5)))
    c.salvar(PASTA + "anexo_treino.tscn")


def estante(c, q_, colisores, rng):
    """Estante de livros (frente = +Z) com três prateleiras de lombadas coloridas."""
    madeira = c.toon(MADEIRA)
    escura = c.toon(MADEIRA_ESC, contorno=False)
    c.malha("Fundo", q_, c.caixa(2.2, 2.9, 0.12), escura, (0, 1.45, -0.22))
    for sinal in (-1, 1):
        c.malha("Lado", q_, c.caixa(0.12, 2.9, 0.55), madeira, (sinal * 1.04, 1.45, 0))
    for y in (0.08, 0.98, 1.88, 2.84):
        c.malha("Prateleira", q_, c.caixa(2.1, 0.1, 0.52), madeira, (0, y, 0))
    cores = (VERMELHO, AZUL, VERDE, OURO, ROXO, (0.85, 0.5, 0.3))
    for y in (0.13, 1.03, 1.93):
        x = -0.92
        while x < 0.9:
            larg = round(rng.uniform(0.1, 0.18), 2)
            alt = round(rng.uniform(0.55, 0.78), 2)
            c.malha("Livro", q_, c.caixa(larg, alt, 0.36), c.toon(cores[rng.randrange(len(cores))], contorno=False),
                    (round(x + larg / 2, 3), round(y + alt / 2, 3), 0.02), (0, 0, round(rng.uniform(-4, 4), 1)))
            x += larg + 0.02
    forma(c, colisores, "Estante", forma_caixa(c, 2.3, 3.0, 0.6), (0, 1.5, 0), quadro=q_)


def claustro_acervo():
    """Claustro do Acervo, a extensão sudoeste do Salão (greybox): pátio com colunata, estantes de livros, mesas de
    consulta e lanternas; no meio, a estação Pasta (o altar com o fichário e as cartas girando: abre o Acervo) e, num
    canto, a Consulta (púlpito com o livro aceso: abre o Bestiário, que também fica na Pausa). Origem = centro do pátio; +Z para o átrio."""
    c = Cena("ClaustroAcervo")
    rng = random.Random(53)
    estrutura, colisores = base_extensao(c, "ClaustroAcervo", OURO)
    pedra = c.toon(PEDRA)
    pedra_esc = c.toon(PEDRA_ESC)
    madeira = c.toon(MADEIRA)
    ouro = c.toon(OURO, contorno=False)
    branco = c.toon(BRANCO, contorno=False)

    # Tapete da entrada até o fundo.
    c.malha("Tapete", estrutura, c.caixa(2.0, 0.03, 13.0), c.toon((0.5, 0.2, 0.24), contorno=False),
            (0, 0.015, -0.6), sombra=False)
    c.malha("TapeteBorda", estrutura, c.caixa(2.2, 0.025, 13.2), ouro, (0, 0.012, -0.6), sombra=False)

    # Colunata em volta do pátio (sem as duas colunas da entrada), com a arquitrave entre colunas vizinhas.
    angs = list(range(30, 331, 30))
    raio_c = 7.7
    corda = 2 * raio_c * sen(15)
    for i, ang in enumerate(angs):
        q_ = c.quadro(f"Coluna{i + 1:02d}", estrutura, polar_xyz(raio_c, ang), (0, ang, 0))
        c.malha("Plinto", q_, c.caixa(0.8, 0.4, 0.8), pedra_esc, (0, 0.2, 0))
        c.malha("Fuste", q_, c.cilindro(0.28, 0.34, 4.2, 10), pedra, (0, 2.5, 0))
        c.malha("Cinta", q_, c.cilindro(0.37, 0.37, 0.12, 10), ouro, (0, 1.2, 0))
        c.malha("Capitel", q_, c.caixa(0.9, 0.3, 0.9), pedra_esc, (0, 4.75, 0))
        forma(c, colisores, "Coluna", forma_cil(c, 0.42, 4.6), (0, 2.3, 0), quadro=q_)
        if i + 1 < len(angs):
            meio = (ang + angs[i + 1]) / 2
            c.malha(f"Arquitrave{i + 1:02d}", estrutura, c.caixa(round(corda + 0.6, 3), 0.42, 0.6), pedra_esc,
                    polar_xyz(raio_c * cos(15), meio, 5.1), (0, meio, 0))
            c.malha(f"Friso{i + 1:02d}", estrutura, c.caixa(round(corda - 0.2, 3), 0.08, 0.64), ouro,
                    polar_xyz(raio_c * cos(15), meio, 4.95), (0, meio, 0))

    # Estantes no fundo, viradas para o centro.
    for i, ang in enumerate((128, 158, 202, 232)):
        estante(c, na_borda(c, f"Estante{i + 1}", estrutura, 6.2, ang), colisores, rng)

    # Mesas de consulta com o livro aberto e uma vela.
    for i, x in enumerate((-3.9, 3.9)):
        q_ = c.quadro(f"Mesa{i + 1}", estrutura, (x, 0, -1.6), (0, 90, 0))
        c.malha("Tampo", q_, c.caixa(1.9, 0.12, 1.0), madeira, (0, 0.82, 0))
        for px, pz in ((-0.8, -0.38), (0.8, -0.38), (-0.8, 0.38), (0.8, 0.38)):
            c.malha("Pe", q_, c.caixa(0.1, 0.78, 0.1), c.toon(MADEIRA_ESC, contorno=False), (px, 0.39, pz))
        for sinal in (-1, 1):
            c.malha("Pagina", q_, c.caixa(0.36, 0.04, 0.5), branco, (sinal * 0.19, 0.91, 0.05), (0, 0, -sinal * 6))
        c.malha("Vela", q_, c.cilindro(0.05, 0.05, 0.2, 6), branco, (0.65, 0.98, -0.25))
        c.malha("Chama", q_, c.esfera(0.06, seg=6, aneis=3), c.luz(LUZ_QUENTE), (0.65, 1.12, -0.25))
        forma(c, colisores, "Mesa", forma_caixa(c, 2.0, 1.0, 1.1), (0, 0.5, 0), quadro=q_)

    # Estação Pasta (o Acervo) no meio do pátio, de frente para a entrada.
    c.no("Pasta", "Node3D", ".", (0, 0, 0.4), inst=PASTA + "estacao_pasta.tscn")

    # Estação Consulta, no canto direito de quem entra: púlpito com o livro do Bestiário aceso.
    pulpito = estacao_extensao(c, "Consulta", "Bestiário", OURO, (4.6, 0, 2.2), 2.6, giro=-65.0, raio=1.3)
    c.malha("Base", pulpito, c.cilindro(0.45, 0.55, 0.2, 8), pedra_esc, (0, 0.1, 0))
    c.malha("Pe", pulpito, c.cilindro(0.16, 0.24, 0.95, 8), madeira, (0, 0.65, 0))
    tampo = c.quadro("Tampo", pulpito, (0, 1.15, 0), (24, 0, 0))
    c.malha("Prancha", tampo, c.caixa(0.95, 0.07, 0.7), madeira, (0, 0, 0))
    for sinal in (-1, 1):
        c.malha("Folha", tampo, c.caixa(0.42, 0.04, 0.58), c.luz((1.0, 0.86, 0.55), 0.6), (sinal * 0.22, 0.06, 0),
                (0, 0, -sinal * 6))
    cristal(c, "Marca", pulpito, 0.12, 0.35, (1.0, 0.8, 0.4), (0, 1.75, 0), amp=0.08, giro=0.3, periodo=2.6)
    forma(c, colisores, "Pulpito", forma_cil(c, 0.6, 1.5), (4.6, 0.75, 2.2))

    # Lanternas de pé.
    for i, ang in enumerate((60, 100, 260, 300)):
        poste_luz(c, c.quadro(f"Lanterna{i + 1}", estrutura, polar_xyz(6.6, ang), (0, ang, 0)), colisores)
    omni(c, "Luz", ".", (0, 3.0, -1.5), (1.0, 0.82, 0.55), 0.8, 11.0)
    paisagem(c, rng, ((13.5, -2.8, -3.0, 1.0, 70), (-13.0, -2.0, 3.0, 0.9, 190), (6.5, -3.5, -14.5, 1.1, 250),
                      (-8.0, -4.0, 14.0, 0.8, 20)), ((-10.0, 7.0, -7.0), (11.0, 8.5, 5.0)))
    c.salvar(PASTA + "claustro_acervo.tscn")


if __name__ == "__main__":
    alvo = sys.argv[1:] or ["tudo"]
    todas = {"pasta": estacao_pasta, "portoes": portoes, "saida": estacao_saida, "nucleo": nucleo_rede, "explorador": explorador,
             "arena": arena_desafios, "observatorio": observatorio, "anexo": anexo_treino,
             "claustro": claustro_acervo, "salao": salao}
    for nome, f in todas.items():
        if "tudo" in alvo or nome in alvo:
            f()
