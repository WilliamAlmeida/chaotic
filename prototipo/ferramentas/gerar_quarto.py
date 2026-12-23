#!/usr/bin/env python3
"""Quarto da abertura (design/conteudo/historia-e-cenas.md): alguém lê num tablet, na cama, de madrugada.

    python prototipo/ferramentas/gerar_quarto.py     grava prototipo/cenas/abertura/quarto.tscn

A pessoa tem o cabelo e o fone do Explorador; a jaqueta azul, a mochila e o lenço dele estão pelo quarto, e na mesinha há
um boneco de orelha quebrada parecido com o Lume. São pistas: o jogo não diz se aquilo é sonho. As paredes só existem do
lado de dentro, para a câmera poder ficar atrás delas. Quem anima é scripts/abertura/quarto.gd.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import Cena, cor, q  # noqa: E402

PAREDE, RODAPE, PISO, TETO = (0.46, 0.43, 0.58), (0.32, 0.29, 0.42), (0.42, 0.3, 0.3), (0.25, 0.26, 0.44)
MADEIRA, MADEIRA_ESC = (0.52, 0.35, 0.27), (0.36, 0.24, 0.22)
LENCOL, COBERTOR, TRAVESSEIRO = (0.7, 0.74, 0.88), (0.24, 0.42, 0.62), (0.82, 0.85, 0.95)
PELE, CABELO, OURO, METAL = (0.9, 0.66, 0.5), (0.27, 0.17, 0.16), (0.97, 0.76, 0.33), (0.18, 0.19, 0.31)
MOLETOM, MOLETOM_ESC, CALCA, MEIA = (0.6, 0.62, 0.7), (0.44, 0.46, 0.56), (0.3, 0.32, 0.46), (0.86, 0.86, 0.9)
AZUL_JAQUETA, AZUL_ESC, LONA, LONA_ESC, LENCO = ((0.2, 0.56, 0.9), (0.14, 0.36, 0.68), (0.93, 0.73, 0.36),
                                               (0.68, 0.48, 0.24), (0.96, 0.38, 0.26))
CIANO = (0.4, 0.92, 1.0)
CAMA_Y = 0.44


class CenaFosca(Cena):
    """Sem o ponto de brilho do toon: a luz do tablet, de perto, viraria um disco claro em cada parede."""
    def _mat_toon(self, *a, **k):
        n = len(self.subs)
        ref = super()._mat_toon(*a, **k)
        if len(self.subs) > n:
            self.subs[-1] += "shader_parameter/brilho_especular = 0.0\n"
        return ref


def gr(rad):
    return math.degrees(rad)


def sala(c):
    liso = lambda t: c.toon(t, contorno=False)
    e = c.no("Sala", "Node3D", ".")
    c.malha("Piso", e, c.plano(4.4, 4.6), liso(PISO), (0, 0, -0.3))
    c.malha("Teto", e, c.plano(4.4, 4.6), liso(TETO), (0, 2.7, -0.3), (180, 0, 0))
    c.malha("ParedeCabeceira", e, c.quad(4.4, 2.7), liso(PAREDE), (0, 1.35, 2.0), (0, 180, 0))
    c.malha("ParedeFrente", e, c.quad(4.4, 2.7), liso(PAREDE), (0, 1.35, -2.6))
    c.malha("ParedeJanela", e, c.quad(4.6, 2.7), liso(PAREDE), (-2.2, 1.35, -0.3), (0, 90, 0))
    c.malha("ParedePorta", e, c.quad(4.6, 2.7), liso(PAREDE), (2.2, 1.35, -0.3), (0, -90, 0))
    for x, z, larg, ang in ((0, 1.985, 4.4, 180), (-2.185, -0.3, 4.6, 90), (2.185, -0.3, 4.6, -90), (0, -2.585, 4.4, 0)):
        c.malha("Rodape", e, c.quad(larg, 0.12), liso(RODAPE), (x, 0.06, z), (0, ang, 0))
    c.malha("Tapete", e, c.cilindro(1.0, 1.0, 0.02, 28), liso((0.5, 0.36, 0.56)), (-0.9, 0.01, -1.0))
    c.malha("TapeteMiolo", e, c.cilindro(0.74, 0.74, 0.024, 28), liso((0.62, 0.48, 0.66)), (-0.9, 0.012, -1.0))
    # Janela com a lua (a parede da esquerda de quem lê).
    j = c.quadro("Janela", e, (-2.17, 1.55, -0.35), (0, 90, 0))
    c.malha("Ceu", j, c.quad(1.3, 1.1), c.luz((0.16, 0.2, 0.5), 0.5))
    c.malha("Lua", j, c.cilindro(0.15, 0.15, 0.01, 24), c.luz((0.86, 0.93, 1.0), 0.8), (0.28, 0.2, 0.012), (90, 0, 0))
    for x, y in ((-0.45, 0.35), (-0.2, 0.1), (0.05, 0.4), (-0.5, -0.1), (0.45, -0.15), (-0.1, -0.25)):
        c.malha("Estrela", j, c.octaedro(0.014, 0.04), c.luz((0.9, 0.95, 1.0), 0.9), (x, y, 0.012))
    for x, y, a, b in ((0, 0.58, 1.44, 0.08), (0, -0.58, 1.44, 0.08), (-0.68, 0, 0.08, 1.2), (0.68, 0, 0.08, 1.2),
                       (0, 0, 0.04, 1.1), (0, 0, 1.3, 0.04)):
        c.malha("Moldura", j, c.caixa(a, b, 0.06), c.toon(TRAVESSEIRO, contorno=False), (x, y, 0.03))
    for s in (-1, 1):
        for k in range(3):
            c.malha("Cortina", j, c.cilindro(0.07, 0.09, 1.5, 8), c.toon((0.42, 0.3, 0.56)), (s * (0.78 + 0.11 * k), -0.05, 0.09))
    c.malha("Varao", j, c.cilindro(0.02, 0.02, 2.2, 8), liso(OURO), (0, 0.72, 0.09), (0, 0, 90))


def moveis(c):
    e = c.no("Moveis", "Node3D", ".")
    m, me = c.toon(MADEIRA), c.toon(MADEIRA_ESC)
    # Cama.
    c.malha("Estrado", e, c.caixa(1.36, 0.2, 2.1), me, (0, 0.2, 0.92))
    c.malha("Colchao", e, c.caixa(1.28, 0.18, 2.0), c.toon(LENCOL), (0, CAMA_Y - 0.09, 0.93))
    c.malha("Cabeceira", e, c.caixa(1.44, 1.0, 0.08), m, (0, 0.5, 1.93))
    c.malha("Peseira", e, c.caixa(1.44, 0.5, 0.08), m, (0, 0.25, -0.12))
    c.malha("Travesseiro", e, c.caixa(0.74, 0.46, 0.16), c.toon(TRAVESSEIRO), (0, 0.72, 1.76), (14, 0, 0))
    c.malha("Cobertor", e, c.caixa(1.38, 0.1, 0.78), c.toon(COBERTOR), (0, CAMA_Y + 0.02, 0.3))
    c.malha("CobertorDobra", e, c.cilindro(0.075, 0.075, 1.38, 10), c.toon((0.34, 0.54, 0.74)), (0, CAMA_Y + 0.05, 0.69), (0, 0, 90))
    # Mesinha com o relógio, o abajur apagado e o boneco.
    c.malha("Mesinha", e, c.caixa(0.5, 0.52, 0.42), m, (1.02, 0.26, 1.66))
    c.malha("Gaveta", e, c.caixa(0.4, 0.16, 0.02), me, (1.02, 0.36, 1.44))
    c.malha("Puxador", e, c.esfera(0.02, seg=8, aneis=4), c.luz(OURO, 0.2), (1.02, 0.36, 1.42))
    c.malha("RelogioCaixa", e, c.caixa(0.2, 0.1, 0.07), c.toon(METAL), (0.94, 0.572, 1.56), (0, 14, 0))
    b = c.quadro("Boneco", e, (1.16, 0.62, 1.66), (0, 24, 0))
    c.malha("Corpo", b, c.esfera(0.082, seg=12, aneis=6), c.toon((0.66, 0.84, 0.92)), (0, 0, 0))
    c.malha("Barriga", b, c.esfera(0.066, seg=12, aneis=6), c.toon((0.9, 0.93, 0.97), contorno=False), (0, -0.006, -0.026))
    c.malha("Orelha", b, c.octaedro(0.026, 0.13), c.toon((0.5, 0.76, 0.9)), (-0.045, 0.098, 0), (0, 0, 18))
    c.malha("OrelhaQuebrada", b, c.cilindro(0.012, 0.024, 0.026, 5), c.toon((0.5, 0.76, 0.9)), (0.045, 0.08, 0), (0, 0, -18))
    for s in (-1, 1):
        c.malha("Botao", b, c.esfera(0.011, seg=8, aneis=4), c.toon((0.12, 0.2, 0.34), contorno=False), (s * 0.028, 0.01, -0.09))
    c.malha("Fita", b, c.toro(0.078, 0.092, 20, 6), c.toon(OURO, contorno=False), (0, -0.034, 0), (8, 0, 10))
    # Prateleira de livros sobre a mesinha.
    c.malha("Prateleira", e, c.caixa(1.1, 0.04, 0.24), m, (1.35, 1.5, 1.87))
    x = 0.86
    for larg, alt, t in ((0.05, 0.24, LENCO), (0.04, 0.2, OURO), (0.06, 0.26, AZUL_JAQUETA), (0.045, 0.22, (0.4, 0.7, 0.55)),
                         (0.05, 0.25, (0.6, 0.4, 0.75)), (0.04, 0.19, TRAVESSEIRO), (0.06, 0.24, (0.85, 0.5, 0.35)),
                         (0.05, 0.21, (0.35, 0.45, 0.8))):
        c.malha("Livro", e, c.caixa(larg, alt, 0.17), c.toon(t), (x + larg / 2, 1.52 + alt / 2, 1.87))
        x += larg + 0.008
    # Escrivaninha ao pé da janela, com a cadeira, e a mochila encostada nela.
    c.malha("Tampo", e, c.caixa(1.3, 0.05, 0.6), m, (-1.45, 0.74, -2.22))
    for dx in (-0.6, 0.6):
        c.malha("PeMesa", e, c.caixa(0.05, 0.72, 0.54), me, (-1.45 + dx, 0.36, -2.22))
    c.malha("Caderno", e, c.caixa(0.28, 0.03, 0.2), c.toon(LENCO), (-1.3, 0.78, -2.15), (0, 14, 0))
    c.malha("Caneca", e, c.cilindro(0.045, 0.04, 0.1, 10), c.toon(CIANO), (-1.85, 0.815, -2.2))
    k = c.quadro("Mochila", e, (-0.5, 0.0, -2.3), (-10, 12, 0))
    c.malha("Corpo", k, c.caixa(0.36, 0.44, 0.2), c.toon(LONA), (0, 0.24, 0))
    c.malha("Tampa", k, c.caixa(0.38, 0.14, 0.22), c.toon(LONA_ESC), (0, 0.42, 0))
    c.malha("Bolso", k, c.caixa(0.24, 0.17, 0.06), c.toon(LONA_ESC), (0, 0.16, 0.12))
    c.malha("Fecho", k, c.caixa(0.06, 0.06, 0.03), c.toon(OURO, contorno=False), (0, 0.35, 0.115))
    # Jaqueta azul e lenço no gancho da parede da frente.
    g = c.quadro("Jaqueta", e, (0.65, 1.45, -2.48))
    c.malha("Gancho", g, c.caixa(0.5, 0.06, 0.05), me, (0, 0.34, -0.06))
    c.malha("Corpo", g, c.cilindro(0.17, 0.23, 0.58, 10), c.toon(AZUL_JAQUETA), (0, 0, 0), esc=(1, 1, 0.45))
    c.malha("Barra", g, c.cilindro(0.235, 0.235, 0.07, 10), c.toon(AZUL_ESC, contorno=False), (0, -0.27, 0), esc=(1, 1, 0.47))
    c.malha("Ziper", g, c.caixa(0.03, 0.54, 0.02), c.toon(OURO, contorno=False), (0, 0, 0.095), (-5, 0, 0))
    for s in (-1, 1):
        c.malha("Manga", g, c.capsula(0.062, 0.56), c.toon(AZUL_JAQUETA), (s * 0.25, -0.03, 0), (0, 0, s * 10))
    c.malha("Lenco", g, c.caixa(0.11, 0.5, 0.03), c.toon(LENCO), (0.12, 0.05, 0.12), (0, 0, -4))
    c.malha("LencoGola", g, c.toro(0.09, 0.15, 14, 6), c.toon(LENCO), (0, 0.27, 0.02), esc=(1, 1, 0.6))
    # Cartaz com o emblema da Rede.
    p = c.quadro("Cartaz", e, (1.55, 1.5, -2.585))
    c.malha("Papel", p, c.caixa(0.62, 0.86, 0.01), c.toon((0.2, 0.22, 0.46), contorno=False))
    c.malha("Anel", p, c.toro(0.17, 0.2, 28, 6), c.luz(OURO, 0.25), (0, 0.08, 0.012), (90, 0, 0), esc=(1, 0.3, 1))
    c.malha("Estrela", p, c.octaedro(0.07, 0.3), c.luz(CIANO, 0.35), (0, 0.08, 0.012), esc=(1, 1, 0.1))
    c.malha("Faixa", p, c.caixa(0.4, 0.04, 0.012), c.toon(OURO, contorno=False), (0, -0.28, 0.003))
    c.no("Relogio", "Label3D", ".", (0.932, 0.574, 1.518), (0, 194, 0), text=q("3:07"), font_size=64, pixel_size=0.001,
         modulate=cor((1.0, 0.45, 0.3)), outline_size=0, double_sided=False)


def pessoa(c):
    """Mesmas proporções do Explorador (gerar_salao.py), sentada; os pivôs são nós para o quarto.gd mexer."""
    def peca(nome, pai, mesh, t, pos, rot=(0, 0, 0), esc=1.0, contorno=True):
        c.malha(nome, pai, mesh, c.toon(t, contorno=contorno), pos, rot, esc)
    r = c.no("Pessoa", "Node3D", ".", (0, 0.6, 1.4), esc=0.9)
    peca("Pelve", r, c.caixa(0.38, 0.17, 0.25), CALCA, (0, 0.0, 0))
    for lado, s in (("Esq", -1), ("Dir", 1)):
        coxa = c.no("Perna" + lado, "Node3D", r, (s * 0.118, 0, 0), (gr(2.12), 0, s * 4))
        peca("Coxa", coxa, c.capsula(0.093, 0.48), CALCA, (0, -0.2, 0))
        canela = c.no("Canela", "Node3D", coxa, (0, -0.42, 0), (gr(-1.68), 0, 0))
        peca("Perna", canela, c.capsula(0.082, 0.44), CALCA, (0, -0.17, 0))
        peca("Meia", canela, c.caixa(0.15, 0.11, 0.28), MEIA, (0, -0.4, -0.05), (gr(-0.44), 0, 0))
    t = c.no("Tronco", "Node3D", r, (0, 0.12, 0), (gr(0.28), 0, 0))
    peca("Moletom", t, c.cilindro(0.235, 0.215, 0.5, 12), MOLETOM, (0, 0.2, 0), esc=(1, 1, 0.76))
    peca("Barra", t, c.cilindro(0.215, 0.215, 0.08, 12), MOLETOM_ESC, (0, -0.04, 0), esc=(1, 1, 0.8), contorno=False)
    peca("Capuz", t, c.esfera(0.17, seg=12, aneis=6), MOLETOM_ESC, (0, 0.44, 0.09), esc=(1, 0.55, 0.8))
    for s in (-1, 1):
        peca("Cordao", t, c.caixa(0.014, 0.16, 0.014), MEIA, (s * 0.05, 0.33, -0.175), (-5, 0, 0), contorno=False)
        peca("Ombro", t, c.esfera(0.108, seg=10, aneis=5), MOLETOM, (s * 0.255, 0.38, 0))
    cab = c.no("Cabeca", "Node3D", t, (0, 0.5, 0), (gr(-0.62), 0, 0))
    peca("Pescoco", cab, c.cilindro(0.065, 0.07, 0.12, 8), PELE, (0, 0.03, 0), contorno=False)
    peca("Rosto", cab, c.esfera(0.19, seg=14, aneis=7), PELE, (0, 0.22, 0))
    peca("Boca", cab, c.caixa(0.05, 0.012, 0.02), (0.5, 0.22, 0.2), (0, 0.125, -0.168), contorno=False)
    peca("Cabelo", cab, c.esfera(0.205, 0.205, seg=14, aneis=5, hemi=True), CABELO, (0, 0.245, 0.02))
    peca("Franja", cab, c.caixa(0.3, 0.07, 0.1), CABELO, (0.02, 0.335, -0.14), (0, 0, -8))
    peca("Rabo", cab, c.esfera(0.1, seg=8, aneis=4), CABELO, (0, 0.2, 0.2), esc=(1, 1.3, 1))
    peca("Arco", cab, c.toro(0.2, 0.225, 24, 6), OURO, (0, 0.235, 0.01), (90, 0, 0), contorno=False)
    abertos = c.no("OlhosAbertos", "Node3D", cab)
    fechados = c.no("OlhosFechados", "Node3D", cab, visible=False)
    for s in (-1, 1):
        peca("Fone", cab, c.cilindro(0.065, 0.065, 0.06, 10), OURO, (s * 0.205, 0.215, 0.01), (0, 0, 90))
        peca("Olho", abertos, c.caixa(0.032, 0.05, 0.02), (0.12, 0.1, 0.16), (s * 0.068, 0.215, -0.176), (0, -s * 20, 0), contorno=False)
        peca("Palpebra", fechados, c.caixa(0.05, 0.012, 0.02), (0.3, 0.17, 0.16), (s * 0.068, 0.2, -0.178), (0, -s * 20, 0), contorno=False)
    for lado, s in (("Esq", -1), ("Dir", 1)):
        braco = c.no("Braco" + lado, "Node3D", t, (s * 0.28, 0.37, 0), (gr(0.5), 0, 0))
        peca("Manga", braco, c.capsula(0.076, 0.31), MOLETOM, (0, -0.13, 0))
        ante = c.no("Antebraco", "Node3D", braco, (0, -0.27, 0), (gr(0.95), s * 12, 0))
        peca("Punho", ante, c.capsula(0.068, 0.28), MOLETOM, (0, -0.11, 0))
        peca("Mao", ante, c.esfera(0.064, seg=10, aneis=5), PELE, (0, -0.27, 0))


def tablet(c):
    t = c.no("Tablet", "Node3D", ".", (0, 0.99, 1.02), (-44, 0, 0))
    c.malha("Corpo", t, c.caixa(0.46, 0.31, 0.016), c.toon(METAL), (0, 0, -0.009))
    c.malha("Pagina", t, c.quad(0.42, 0.27), c.luz((0.78, 0.8, 0.84), 0.55), (0, 0, 0.001))
    c.no("Palavras", "Node3D", t, (0, 0, 0.003))
    c.malha("Tela", t, c.quad(0.42, 0.27), c.shader("res://shaders/tablet_estatica.gdshader", prioridade=5), (0, 0, 0.006),
            sombra=False)
    c.no("Luz", "OmniLight3D", t, (0, 0.02, 0.12), light_color=cor((0.6, 0.82, 1.0)), light_energy=0.9, omni_range=1.5,
         omni_attenuation=1.0)


def quarto():
    c = CenaFosca("Quarto", script="res://scripts/abertura/quarto.gd")
    amb = c.sub("Environment", {"background_mode": 1, "background_color": cor((0.05, 0.06, 0.16)), "ambient_light_source": 2,
                                "ambient_light_color": cor((0.55, 0.55, 0.78)), "ambient_light_energy": 0.5,
                                "tonemap_mode": 2, "glow_enabled": True, "glow_intensity": 0.4})
    c.no("Ambiente", "WorldEnvironment", ".", espacial=False, environment=amb)
    # A lua entra pela janela.
    c.no("Lua", "DirectionalLight3D", ".", (-2, 3, -1), (-38, -78, 0), light_color=cor((0.55, 0.65, 1.0)), light_energy=0.42)
    sala(c)
    moveis(c)
    pessoa(c)
    tablet(c)
    c.salvar("res://cenas/abertura/quarto.tscn")


if __name__ == "__main__":
    quarto()
