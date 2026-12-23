#!/usr/bin/env python3
"""Posto dos Leitores, no Bosque (design/conteudo/roteiro-bosque.md): a casa baixa do último Leitor.

    python prototipo/ferramentas/gerar_posto.py     grava prototipo/cenas/mundo/bosque/posto_leitores.tscn

Espaço local: origem no meio da sala, no nível do piso; +Z é a frente (a varanda e a porta). O telhado e cada parede são
nós separados: scripts/mundo/bosque/posto_leitores.gd esconde os que ficam entre a câmera e o jogador lá dentro. As paredes
ficam na camada de obstáculos, que a câmera atravessa; só o piso é terreno. O entulho da porta é um Bloqueio, posto pelo script.
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import Cena, cor, q  # noqa: E402

TERRENO, OBSTACULOS = 1, 8
PEDRA, PEDRA_ESC, PEDRA_CLARA = (0.36, 0.36, 0.34), (0.28, 0.29, 0.29), (0.43, 0.42, 0.38)
MADEIRA, MADEIRA_ESC, TABUA = (0.33, 0.22, 0.14), (0.21, 0.14, 0.1), (0.39, 0.27, 0.17)
MUSGO, TERRA, PALHA, FERRO, POEIRA = (0.17, 0.33, 0.14), (0.27, 0.2, 0.14), (0.62, 0.5, 0.24), (0.2, 0.2, 0.24), (0.47, 0.42, 0.35)
AZUL, VERMELHO, AREIA, ROXO, OURO = (0.3, 0.62, 0.9), (0.85, 0.32, 0.24), (0.93, 0.74, 0.42), (0.6, 0.45, 0.85), (0.95, 0.74, 0.34)
MEIA_X, TRAS, FRENTE, VARANDA = 3.5, -2.4, 2.4, 5.0
PORTA = 1.2  # meia largura
FONTE = "res://fontes/Cinzel-Bold.woff2"


class CenaFosca(Cena):
    """Sem o ponto de brilho do toon: em pedra e madeira velhas ele vira um disco claro."""
    def _mat_toon(self, *a, **k):
        n = len(self.subs)
        ref = super()._mat_toon(*a, **k)
        if len(self.subs) > n:
            self.subs[-1] += "shader_parameter/brilho_especular = 0.0\n"
        return ref


def corpo(c, nome, camada, formas, pai="."):
    b = c.no(nome, "StaticBody3D", pai, collision_layer=camada, collision_mask=0)
    for i, (tam, pos, rot) in enumerate(formas):
        c.no(f"Forma{i + 1}", "CollisionShape3D", b, pos, rot,
             shape=c.sub("BoxShape3D", {"size": tuple(float(v) for v in tam)}, ("fcx",) + tuple(tam)))


def pedras(c, pai, rng, x0, x1, y0, y1, z, eixo="x", prof=0.36):
    """Parede de pedras de tamanhos variados, em fiadas."""
    y = y0
    while y < y1 - 0.05:
        alto = min(rng.uniform(0.34, 0.5), y1 - y)
        x = x0
        while x < x1 - 0.02:
            larg = min(rng.uniform(0.5, 0.95), x1 - x)
            if x1 - x - larg < 0.25:
                larg = x1 - x
            tom = rng.choice((PEDRA, PEDRA, PEDRA_ESC, PEDRA_CLARA))
            meio, p = x + larg / 2, prof + rng.uniform(-0.05, 0.05)
            pos = (meio, y + alto / 2, z) if eixo == "x" else (z, y + alto / 2, meio)
            tam = (larg - 0.03, alto - 0.03, p) if eixo == "x" else (p, alto - 0.03, larg - 0.03)
            c.malha("Pedra", pai, c.caixa(*(round(v, 3) for v in tam)), c.toon(tom), tuple(round(v, 3) for v in pos))
            x += larg
        y += alto


def casa(c):
    rng = random.Random(31)
    # Piso: laje de pedra com tábuas por cima; a varanda é a mesma laje.
    c.malha("Laje", ".", c.caixa(MEIA_X * 2 + 0.5, 1.6, VARANDA - TRAS + 0.3), c.toon(PEDRA_ESC), (0, -0.86, (VARANDA + TRAS) / 2))
    for i in range(14):
        c.malha("Tabua", ".", c.caixa(0.49, 0.07, 4.6), c.toon(rng.choice((TABUA, MADEIRA, TABUA)), contorno=False), (-3.25 + 0.5 * i, -0.035, 0), sombra=False)
    for i in range(5):
        c.malha("TabuaVaranda", ".", c.caixa(7.0, 0.07, 0.49), c.toon(rng.choice((TABUA, MADEIRA)), contorno=False), (0, -0.035, 2.72 + 0.5 * i), sombra=False)
    c.malha("Rampa", ".", c.caixa(3.0, 0.14, 2.3), c.toon(TABUA), (0, -0.36, VARANDA + 0.98), (18, 0, 0))
    corpo(c, "Piso", TERRENO, [((MEIA_X * 2 + 0.5, 1.6, VARANDA - TRAS + 0.3), (0, -0.8, (VARANDA + TRAS) / 2), (0, 0, 0)),
                              ((3.0, 0.2, 2.4), (0, -0.4, VARANDA + 0.98), (18, 0, 0))])

    tras = c.no("ParedeTras", "Node3D", ".")
    pedras(c, tras, rng, -MEIA_X, MEIA_X, 0, 2.45, TRAS)
    for nome, lado in (("ParedeEsq", -1), ("ParedeDir", 1)):
        p = c.no(nome, "Node3D", ".")
        pedras(c, p, rng, TRAS, FRENTE, 0, 1.5, lado * MEIA_X, eixo="z")
        # Em cima, troncos deitados que sobem para a frente com o telhado.
        for i in range(4):
            z0 = TRAS + i * 1.15
            c.malha("Tronco", p, c.caixa(0.26, 0.3, FRENTE - z0), c.toon(MADEIRA if i % 2 else MADEIRA_ESC), (lado * MEIA_X, 1.65 + 0.3 * i, (z0 + FRENTE) / 2))
        # Janela com veneziana quebrada.
        c.malha("Vao", p, c.caixa(0.44, 0.7, 0.9), c.toon((0.16, 0.18, 0.26), contorno=False), (lado * MEIA_X, 1.5, 0.3), sombra=False)
        for z in (-0.2, 0.8):
            c.malha("Batente", p, c.caixa(0.5, 0.86, 0.1), c.toon(MADEIRA_ESC), (lado * MEIA_X, 1.5, z))
        for y in (1.1, 1.92):
            c.malha("Batente", p, c.caixa(0.5, 0.1, 1.1), c.toon(MADEIRA_ESC), (lado * MEIA_X, y, 0.3))
        c.malha("Veneziana", p, c.caixa(0.06, 0.72, 0.46), c.toon(MADEIRA), (lado * (MEIA_X + 0.24), 1.46, 0.62), (0, 0, 0 if lado < 0 else 14))
    f = c.no("ParedeFrente", "Node3D", ".")
    for a, b in ((-MEIA_X, -PORTA), (PORTA, MEIA_X)):
        pedras(c, f, rng, a, b, 0, 2.3, FRENTE)
    for lado in (-1, 1):
        c.malha("Umbral", f, c.caixa(0.2, 2.4, 0.5), c.toon(MADEIRA_ESC), (lado * PORTA, 1.2, FRENTE))
    c.malha("Verga", f, c.caixa(7.1, 0.34, 0.4), c.toon(MADEIRA_ESC), (0, 2.5, FRENTE))
    c.malha("Oitao", f, c.caixa(7.0, 0.42, 0.3), c.toon(MADEIRA), (0, 2.86, FRENTE))
    # Placa partida: falta a metade com o nome.
    placa = c.quadro("Placa", f, (-0.35, 2.68, FRENTE + 0.32), (0, 0, -4))
    c.malha("Tabua", placa, c.caixa(1.5, 0.5, 0.07), c.toon(TABUA), (0, 0, 0))
    for i, (x, y, r) in enumerate(((0.8, 0.13, 20), (0.84, -0.04, -14), (0.78, -0.17, 25))):
        c.malha("Lasca", placa, c.caixa(0.16, 0.13, 0.06), c.toon(TABUA), (x, y, 0), (0, 0, r))
    c.no("Texto", "Label3D", placa, (-0.02, 0, 0.045), text=q("POSTO DOS LEITORES\nquem cuida:"), font=c.ext_res("FontFile", FONTE), font_size=44,
         pixel_size=0.0024, modulate=cor((0.2, 0.13, 0.09)), outline_size=0, double_sided=False, line_spacing=-4.0)

    corpo(c, "Paredes", OBSTACULOS, [
        ((7.3, 3.2, 0.4), (0, 1.6, TRAS), (0, 0, 0)), ((0.4, 3.2, 4.8), (-MEIA_X, 1.6, 0), (0, 0, 0)), ((0.4, 3.2, 4.8), (MEIA_X, 1.6, 0), (0, 0, 0)),
        ((MEIA_X - PORTA + 0.1, 3.2, 0.4), (-(MEIA_X + PORTA) / 2, 1.6, FRENTE), (0, 0, 0)),
        ((MEIA_X - PORTA + 0.1, 3.2, 0.4), ((MEIA_X + PORTA) / 2, 1.6, FRENTE), (0, 0, 0)),
        ((2.6, 0.8, 0.4), (0, 2.8, FRENTE), (0, 0, 0))])

    # Telhado de um lado só, com musgo, apoiado em dois postes da varanda.
    for lado in (-1, 1):
        c.malha("Poste", ".", c.cilindro(0.12, 0.15, 3.4, 8), c.toon(MADEIRA_ESC), (lado * 3.2, 1.7, 4.5))
    corpo(c, "Postes", OBSTACULOS, [((0.3, 3.4, 0.3), (lado * 3.2, 1.7, 4.5), (0, 0, 0)) for lado in (-1, 1)])
    t = c.no("Telhado", "Node3D", ".", (0, 3.05, 1.0), (-8.5, 0, 0))
    c.malha("Forro", t, c.caixa(8.0, 0.12, 8.2), c.toon(MADEIRA_ESC), (0, 0, 0))
    for fila in range(8):
        x = -4.0
        while x < 3.95:
            larg = round(min(rng.uniform(0.6, 1.1), 4.0 - x), 2)
            tom = rng.choice(((0.3, 0.2, 0.13), (0.33, 0.23, 0.15), (0.27, 0.19, 0.13), (0.3, 0.2, 0.13), (0.24, 0.26, 0.14)))
            c.malha("Telha", t, c.caixa(larg - 0.04, 0.09, 1.16), c.toon(tom), (round(x + larg / 2, 2), round(0.1 + rng.uniform(0, 0.05), 3), -3.55 + 1.02 * fila), (-4, 0, 0))
            x += larg
    for x, z, r in ((-2.6, -2.8, 1.2), (0.4, -3.1, 1.5), (2.7, -2.4, 1.1), (3.1, 0.6, 0.6), (-3.2, 0.9, 0.7), (-0.8, -1.4, 0.7)):
        c.malha("Musgo", t, c.esfera(r, r * 0.34, seg=9, aneis=4), c.toon(MUSGO), (x, 0.14, z))
    c.malha("Chamine", t, c.caixa(0.7, 1.3, 0.7), c.toon(PEDRA), (2.4, 0.6, -2.3), (8.5, 0, 0))
    corpo(c, "CorpoTelhado", OBSTACULOS, [((8.0, 0.2, 8.2), (0, 3.05, 1.0), (-8.5, 0, 0))])

    # Barranco: a casa está encostada nele.
    for x, y, z, r, a, tom in ((-1.9, -0.5, -4.9, 2.3, 4.4, MUSGO), (1.8, -0.6, -4.9, 2.4, 5.0, MUSGO), (0.0, -0.7, -5.4, 2.2, 5.2, (0.15, 0.29, 0.13)),
                               (-4.6, -0.8, -4.2, 1.5, 2.6, TERRA), (4.7, -0.8, -4.3, 1.6, 2.9, TERRA)):
        c.malha("Barranco", ".", c.esfera(r, a, seg=10, aneis=5), c.toon(tom), (x, y, z), (0, x * 20, 0))
    for x, z, r in ((-4.5, -2.3, 0.6), (4.6, -2.1, 0.7), (-3.6, -4.6, 0.7), (3.9, -4.9, 0.6)):
        c.malha("Rocha", ".", c.esfera(r, r * 1.5, seg=7, aneis=4), c.toon(PEDRA), (x, 0.1, z))
    corpo(c, "CorpoBarranco", OBSTACULOS, [((7.2, 5.0, 3.6), (0, 0.2, -4.9), (0, 0, 0)), ((2.0, 3.0, 2.4), (-4.6, -0.3, -4.3), (0, 0, 0)), ((2.0, 3.0, 2.4), (4.7, -0.3, -4.4), (0, 0, 0))])


def moveis(c):
    m = c.no("Moveis", "Node3D", ".")
    # Mesa com quatro canecas (uma por povo), cinco marcas na poeira, o suporte da lente e o livro.
    mesa = c.quadro("Mesa", m, (0.35, 0, -0.75))
    c.malha("Tampo", mesa, c.caixa(2.5, 0.1, 1.15), c.toon(TABUA), (0, 0.78, 0))
    c.malha("Poeira", mesa, c.caixa(2.36, 0.012, 1.02), c.toon(POEIRA, contorno=False), (0, 0.834, 0), sombra=False)
    for x in (-1.05, 1.05):
        for z in (-0.42, 0.42):
            c.malha("Pe", mesa, c.caixa(0.13, 0.76, 0.13), c.toon(MADEIRA_ESC), (x, 0.38, z))
    marca = lambda x, z, r=0.085: c.malha("Marca", mesa, c.cilindro(r, r, 0.006, 16), c.toon(MADEIRA, contorno=False), (x, 0.843, z), sombra=False)
    for x, z, tom, virada in ((-0.98, 0.28, AZUL, True), (-0.42, 0.36, VERMELHO, False), (0.5, 0.35, AREIA, False), (1.0, 0.25, ROXO, False)):
        if virada:
            caneca = c.no("CanecaAzul", "Node3D", mesa, (x, 0.84, z))
            # Só aparece quando alguém a desvira (PostoLeitores).
            c.malha("Fundo", caneca, c.cilindro(0.07, 0.07, 0.01, 10), c.toon((0.2, 0.15, 0.13), contorno=False), (0, 0.001, 0), sombra=False)
            c.malha("Copo", caneca, c.cilindro(0.075, 0.09, 0.17, 10), c.toon(tom), (0, 0.085, 0))
            c.malha("Asa", caneca, c.toro(0.035, 0.055, 12, 6), c.toon(tom), (0.1, 0.09, 0), (90, 0, 0))
        else:
            c.malha("Copo", mesa, c.cilindro(0.09, 0.075, 0.17, 10), c.toon(tom), (x, 0.925, z))
            c.malha("Fundo", mesa, c.cilindro(0.07, 0.07, 0.01, 10), c.toon((0.2, 0.15, 0.13), contorno=False), (x, 1.008, z), sombra=False)
            c.malha("Asa", mesa, c.toro(0.035, 0.055, 12, 6), c.toon(tom), (x + 0.1, 0.925, z), (90, 0, 0))
    for x, z in ((-1.05, -0.2), (-0.62, -0.36), (0.05, 0.38), (0.72, -0.36), (1.08, -0.18)):
        marca(x, z)
    c.malha("Bilhete", mesa, c.caixa(0.26, 0.006, 0.18), c.toon((0.94, 0.9, 0.78)), (-0.36, 0.846, 0.24), (0, 14, 0), sombra=False)
    # Suporte da lente, vazio: um aro de latão em pé, com a marca redonda embaixo.
    sup = c.quadro("Suporte", mesa, (0.36, 0.84, -0.2))
    marca(0.36, -0.2, 0.15)
    c.malha("Base", sup, c.cilindro(0.1, 0.13, 0.05, 12), c.toon(OURO), (0, 0.025, 0))
    c.malha("Haste", sup, c.cilindro(0.02, 0.02, 0.16, 8), c.toon(OURO), (0, 0.12, 0))
    c.malha("Aro", sup, c.toro(0.13, 0.155, 24, 6), c.toon(OURO), (0, 0.33, 0), (90, 0, 0))
    lente = c.no("Lente", "Node3D", m, (0.35 + 0.36, 0.84 + 0.33, -0.75 - 0.2), (90, 0, 0), visible=False)
    c.malha("Vidro", lente, c.cilindro(0.135, 0.135, 0.02, 24), c.luz((0.55, 0.85, 1.0), 0.9), sombra=False)
    # O livro, com a capa e quase sem miolo.
    livro = c.quadro("Livro", mesa, (-0.2, 0.84, -0.12), (0, -10, 0))
    c.malha("Capa", livro, c.caixa(0.4, 0.045, 0.54), c.toon((0.2, 0.3, 0.55)), (0, 0.024, 0))
    c.malha("Lombada", livro, c.caixa(0.05, 0.06, 0.54), c.toon((0.14, 0.2, 0.4)), (-0.2, 0.03, 0))
    c.malha("Selo", livro, c.cilindro(0.07, 0.07, 0.01, 6), c.toon(OURO, contorno=False), (0.02, 0.05, 0), sombra=False)
    # O que o Leitor traz das lembranças das regiões, cada coisa em cima de uma marca da poeira; a quinta fica vazia.
    for nome, x, z in (("Concha", -1.05, -0.2), ("Lamina", -0.62, -0.36), ("Vidro", 0.72, -0.36), ("Lasca", 1.08, -0.18)):
        o = c.no("Achado" + nome, "Node3D", m, (0.35 + x, 0.845, -0.75 + z), (0, 20, 0), visible=False)
        if nome == "Concha":
            for i in range(5):
                c.malha("Volta", o, c.esfera(0.075 - 0.012 * i, 0.12 - 0.018 * i, seg=10, aneis=6), c.toon((0.96, 0.78, 0.7)), (0.03 * (i % 2), 0.05 + 0.03 * i, 0.01 * i))
        elif nome == "Lamina":
            c.malha("Lamina", o, c.caixa(0.05, 0.015, 0.34), c.toon((0.55, 0.85, 0.8)), (0, 0.012, 0.04))
            c.malha("Guarda", o, c.caixa(0.13, 0.025, 0.025), c.toon(OURO), (0, 0.014, -0.13))
            c.malha("Punho", o, c.cilindro(0.016, 0.016, 0.11, 6), c.toon((0.2, 0.42, 0.45)), (0, 0.016, -0.19), (90, 0, 0))
        elif nome == "Vidro":
            c.malha("Corpo", o, c.cilindro(0.06, 0.07, 0.16, 12), c.luz((1.0, 0.82, 0.5), 0.9), (0, 0.08, 0), sombra=False)
            c.malha("Rolha", o, c.cilindro(0.035, 0.035, 0.04, 8), c.toon(MADEIRA), (0, 0.18, 0))
        else:
            c.malha("Pedra", o, c.caixa(0.2, 0.05, 0.14), c.toon((0.48, 0.36, 0.25)), (0, 0.025, 0))
            for k in range(3):
                c.malha("Nome", o, c.caixa(0.05 + 0.03 * (k % 2), 0.006, 0.014), c.luz((0.85, 0.7, 1.0), 1.0), (-0.03 + 0.02 * k, 0.053, -0.04 + 0.04 * k), sombra=False)
    corpo(c, "CorpoMesa", OBSTACULOS, [((2.5, 0.9, 1.15), (0.35, 0.45, -0.75), (0, 0, 0))])
    # Bancos: cabia muita gente.
    for x, z, r in ((-0.35, 0.25, 0), (1.15, 0.28, 8)):
        b = c.quadro("Banco", m, (x, 0, z), (0, r, 0))
        c.malha("Assento", b, c.caixa(1.2, 0.08, 0.34), c.toon(MADEIRA), (0, 0.44, 0))
        for s in (-0.45, 0.45):
            c.malha("Pe", b, c.caixa(0.1, 0.42, 0.28), c.toon(MADEIRA_ESC), (s, 0.21, 0))
    # Palha no canto, com a forma de quem dormia ali.
    p = c.quadro("Palha", m, (-2.25, 0, -1.2))
    c.malha("Monte", p, c.cilindro(1.0, 1.12, 0.16, 14), c.toon(PALHA), (0, 0.08, 0))
    c.malha("Forma", p, c.cilindro(0.66, 0.6, 0.02, 14), c.toon((0.72, 0.58, 0.28), contorno=False), (0, 0.165, 0), sombra=False)
    rng = random.Random(8)
    for i in range(16):
        a = i * 22.5
        c.malha("Fio", p, c.caixa(0.05, 0.05, round(rng.uniform(0.4, 0.7), 2)), c.toon(PALHA, contorno=False),
                (round(1.02 * __import__("math").sin(__import__("math").radians(a)), 3), 0.08, round(1.02 * __import__("math").cos(__import__("math").radians(a)), 3)), (rng.uniform(-12, 12), a + rng.uniform(-40, 40), 0), sombra=False)
    # Estante com vidros e um cobertor dobrado, no outro canto.
    e = c.quadro("Estante", m, (2.95, 0, -1.5), (0, -90, 0))
    for y in (0.5, 1.05, 1.6):
        c.malha("Prateleira", e, c.caixa(1.3, 0.06, 0.36), c.toon(MADEIRA), (0, y, 0))
    for s in (-0.66, 0.66):
        c.malha("Lado", e, c.caixa(0.07, 1.9, 0.38), c.toon(MADEIRA_ESC), (s, 0.95, 0))
    for x, y, tom in ((-0.4, 0.53, OURO), (-0.1, 0.53, (0.5, 0.7, 0.6)), (0.3, 1.08, (0.6, 0.75, 0.85)), (-0.35, 1.08, VERMELHO), (0.1, 1.63, AREIA)):
        c.malha("Vidro", e, c.cilindro(0.07, 0.08, 0.24, 8), c.toon(tom), (x, y + 0.12, 0))
    c.malha("Cobertor", e, c.caixa(0.5, 0.18, 0.3), c.toon((0.4, 0.5, 0.65)), (0.35, 0.62, 0))
    corpo(c, "CorpoEstante", OBSTACULOS, [((0.4, 1.9, 1.4), (2.95, 0.95, -1.5), (0, 0, 0))])


def varanda(c):
    v = c.no("Varanda", "Node3D", ".")
    b = c.quadro("Braseiro", v, (2.35, 0, 3.7))
    for i in range(3):
        c.malha("Pe", b, c.cilindro(0.035, 0.05, 0.75, 6), c.toon(FERRO), (0.26 * (1, -0.5, -0.5)[i], 0.36, 0.26 * (0, 0.87, -0.87)[i]))
    c.malha("Bacia", b, c.cilindro(0.5, 0.3, 0.3, 14), c.toon(FERRO), (0, 0.78, 0))
    c.malha("Cinza", b, c.cilindro(0.44, 0.44, 0.02, 14), c.toon((0.45, 0.44, 0.45), contorno=False), (0, 0.935, 0), sombra=False)
    for x, z, r, tom in ((0.12, 0.1, 30, (0.75, 0.45, 0.2)), (-0.16, 0.05, 110, (0.6, 0.5, 0.2)), (0.02, -0.2, 200, (0.7, 0.36, 0.18))):
        c.malha("Folha", b, c.caixa(0.16, 0.012, 0.09), c.toon(tom, contorno=False), (x, 0.955, z), (6, r, 4), sombra=False)
    # O fogo, quando alguém acende (PostoLeitores): labareda, brasas e a luz que se vê da Clareira.
    fogo = c.no("Fogo", "Node3D", ".", (2.35, 0.95, 3.7), visible=False)
    for dx, l, a in ((0, 0.8, 1.05), (0.16, 0.5, 0.7), (-0.17, 0.46, 0.62)):
        c.malha("Chama", fogo, c.quad(l, a), c.shader("res://shaders/salao_chama.gdshader"), (dx, a * 0.42, 0.02 * dx), sombra=False)
    c.malha("Brasa", fogo, c.cilindro(0.4, 0.4, 0.04, 12), c.luz((1.0, 0.45, 0.15), 1.2), (0, 0.01, 0), sombra=False)
    c.no("Luz", "OmniLight3D", fogo, (0, 0.9, 0), light_color=(1.0, 0.62, 0.3, 1.0), light_energy=2.4, omni_range=11.0)
    corpo(c, "CorpoBraseiro", OBSTACULOS, [((0.9, 1.0, 0.9), (2.35, 0.5, 3.7), (0, 0, 0))])
    # Guarda-corpo: a varanda só se alcança pela rampa (sem ele, a malha de navegação subiria pela beirada, e o corpo não).
    trechos = [(-3.62, 3.72, 2.55, 90), (3.62, 3.72, 2.55, 90), (-2.63, 4.98, 1.95, 0), (2.63, 4.98, 1.95, 0)]
    for x, z, comp, giro in trechos:
        g_ = c.quadro("Guarda", v, (x, 0, z), (0, giro, 0))
        for y in (0.42, 0.78):
            c.malha("Travessa", g_, c.caixa(comp, 0.09, 0.07), c.toon(MADEIRA), (0, y, 0))
        for k in range(3):
            c.malha("Balaustre", g_, c.caixa(0.1, 0.84, 0.1), c.toon(MADEIRA_ESC), ((k - 1) * (comp / 2 - 0.05), 0.42, 0))
    corpo(c, "CorpoGuarda", OBSTACULOS, [((comp, 0.9, 0.16), (x, 0.45, z), (0, giro, 0)) for x, z, comp, giro in trechos])
    # Corrimão da rampa, pelo mesmo motivo.
    for lado in (-1, 1):
        r_ = c.quadro("Corrimao", v, (lado * 1.58, -0.36, VARANDA + 0.98), (18, 0, 0))
        for y in (0.45, 0.82):
            c.malha("Travessa", r_, c.caixa(0.07, 0.09, 2.3), c.toon(MADEIRA), (0, y, 0))
        for z in (0.1, 1.08):
            c.malha("Balaustre", r_, c.caixa(0.1, 0.95, 0.1), c.toon(MADEIRA_ESC), (0, 0.42, z), (-18, 0, 0))
    corpo(c, "CorpoCorrimao", OBSTACULOS, [((0.16, 1.2, 2.3), (lado * 1.58, 0.1, VARANDA + 0.98), (18, 0, 0)) for lado in (-1, 1)])
    # A porta, solta do gonzo, encostada na parede de dentro.
    p = c.quadro("Porta", "ParedeFrente", (-2.1, 0, 2.02), (-6, 0, 0))
    for i in range(4):
        c.malha("Tabua", p, c.caixa(0.34, 2.1, 0.07), c.toon((MADEIRA, TABUA)[i % 2]), (-0.52 + 0.35 * i, 1.06, 0))
    for y in (0.5, 1.6):
        c.malha("Travessa", p, c.caixa(1.36, 0.14, 0.05), c.toon(MADEIRA_ESC), (0, y, -0.06))
    # O que sobra do entulho depois de aberto: pedras mordidas pela varanda.
    r = c.no("Restos", "Node3D", ".", visible=False)
    rng = random.Random(5)
    for i, (x, z) in enumerate(((-1.7, 3.0), (-1.2, 3.5), (1.5, 2.95), (-2.2, 3.7), (1.1, 4.0), (-0.9, 4.3), (1.75, 4.6), (-2.6, 3.1))):
        t = round(rng.uniform(0.18, 0.36), 2)
        c.malha("Resto", r, c.esfera(t, t * 1.5, seg=6, aneis=3), c.toon((PEDRA, PEDRA_ESC)[i % 2]), (x, t * 0.55, z), (rng.uniform(-30, 30), rng.uniform(0, 360), 0))
        if i % 3 == 0:
            c.malha("Minerio", r, c.octaedro(0.05, 0.14), c.luz((1.0, 0.66, 0.25)), (x + 0.1, t * 1.1, z + 0.08), (40, i * 30, 20), sombra=False)


if __name__ == "__main__":
    c = CenaFosca("PostoLeitores", script="res://scripts/mundo/bosque/posto_leitores.gd")
    casa(c)
    moveis(c)
    varanda(c)
    c.salvar("res://cenas/mundo/bosque/posto_leitores.tscn")
