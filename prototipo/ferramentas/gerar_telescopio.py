"""Gera o que se vê pelo telescópio do Observatório (TelaTelescopio; production/planos/salao-expandido.md): cinco ilhas
misteriosas de expansões futuras e o palco com o céu delas.

    python prototipo/ferramentas/gerar_telescopio.py

As ilhas são os povos esquecidos (design/conteudo/historia-completa.md) e começam **apagadas e paradas**: quem apaga é a
IlhaTelescopio, que troca os materiais e esconde o nó `Vivo` (o que se mexe ou só existe com gente: raios, morcegos,
fumaça, neve, esporos). Aqui elas são desenhadas acesas.

ATENÇÃO: regrava por cima cenas/salao/telescopio/*.tscn. Ilha nova: escreva a função dela (raio ~1, chão em y = 0,
frente = +Z, com `clarao`) e ponha uma linha em ILHAS. Elas não têm nome no jogo ("???").
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_ilhas_mapa import base  # noqa: E402
from gerar_salao import SH_CEU, cos, enfeite, omni, particulas, sen  # noqa: E402
from tscn import Cena, cor  # noqa: E402

PASTA = "res://cenas/salao/telescopio/"
SH_HALO = "res://shaders/telescopio_halo.gdshader"
# (cena, giro para a direita e altura em graus, vistos da luneta). Mais de um campo de visão entre duas vizinhas.
ILHAS = [("sombria", -64, 3), ("gelo", -31, -4), ("engrenagens", 2, 6), ("cogumelos", 35, -3), ("partida", 66, 5)]
DISTANCIA, ESCALA = 40.0, 3.5


def clarao(c, cor_, lado=4.6, intensidade=0.7):
    c.malha("Clarao", ".", c.quad(lado, lado), c.shader(SH_HALO, cor=cor(cor_), intensidade=intensidade), (0, 0.2, -1.6),
            sombra=False)


def ilha(nome):
    """Cena de uma ilha e o nó do que só aparece com ela acesa."""
    c = Cena(nome, script="res://scripts/salao/telescopio/ilha_telescopio.gd")
    return c, c.no("Vivo", "Node3D", ".")


def arvore_morta(c, i, x, z, alt, giro):
    q_ = c.quadro(f"Morta{i}", ".", (x, 0, z), (0, giro, 6 - 4 * (i % 4)))
    casca = c.toon((0.15, 0.11, 0.2))
    c.malha("Tronco", q_, c.cilindro(0.018, 0.05, alt, 5), casca, (0, alt / 2, 0))
    for k, (y, ang, comp) in enumerate(((0.5, 52, 0.3), (0.62, -46, 0.34), (0.78, 40, 0.2), (0.88, -30, 0.18))):
        x_g = -comp * alt * 0.5 * sen(ang)
        c.malha("Galho", q_, c.cilindro(0.006, 0.022, comp * alt, 4), casca,
                (x_g, alt * y + comp * alt * 0.5 * cos(ang), 0.02 * (k % 2)), (0, 0, ang))


def sombria():
    """Torre torta de janelas vermelhas, árvores mortas, lápides e névoa roxa."""
    c, vivo = ilha("IlhaSombria")
    base(c, (0.24, 0.2, 0.32), (0.17, 0.13, 0.23), (0.15, 0.12, 0.23), 11)
    clarao(c, (0.62, 0.16, 0.5), intensidade=0.75)
    parede, telha = c.toon((0.22, 0.18, 0.31)), c.toon((0.12, 0.08, 0.2))
    vermelho = c.luz((1.0, 0.2, 0.22), 1.0)
    x, y, a = 0.12, 0.0, 0.0
    for i in range(5):
        alt, r = 0.3 - 0.02 * i, 0.23 - 0.025 * i
        a = (0, 5, -7, 8, -5)[i]
        q_ = c.quadro(f"Andar{i + 1}", ".", (x, y, -0.18), (0, 25 * i, a))
        c.malha("Parede", q_, c.cilindro(r, r + 0.03, alt, 7), parede, (0, alt / 2, 0))
        c.malha("Beiral", q_, c.cilindro(r + 0.05, r + 0.06, 0.035, 7), telha, (0, alt, 0))
        jan = c.quadro(f"Janela{i + 1}", ".", (x, y, -0.18), (0, 0, a))
        c.malha("Janela", jan, c.caixa(0.07, 0.12, 0.05), vermelho, ((-1) ** i * 0.03, alt * 0.55, r + 0.005))
        x -= alt * sen(a)
        y += alt * cos(a)
    c.malha("Telhado", ".", c.cilindro(0.0, 0.2, 0.5, 7), telha, (x + 0.05, y + 0.22, -0.18), (0, 0, -13))
    c.malha("Porta", ".", c.caixa(0.12, 0.2, 0.04), telha, (0.12, 0.1, 0.07))
    for i, (ax, az, alt) in enumerate(((-0.62, -0.1, 0.95), (0.66, -0.3, 0.8), (-0.35, -0.55, 0.7), (0.62, 0.38, 0.5))):
        arvore_morta(c, i + 1, ax, az, alt, 40 * i)
    for i, (lx, lz) in enumerate(((-0.42, 0.45), (-0.18, 0.6), (0.1, 0.68), (-0.62, 0.3), (0.36, 0.6))):
        c.malha(f"Lapide{i + 1}", ".", c.caixa(0.1, 0.16, 0.035), c.toon((0.4, 0.36, 0.5)), (lx, 0.07, lz),
                (0, 10 * i - 20, 9 - 6 * i))
    for i in range(5):
        m = enfeite(c, f"Morcego{i + 1}", vivo, (0.1, 1.15 + 0.1 * i, -0.18), (0, 72 * i, 0), giro=(0, 34 + 6 * i, 0),
                    amp=0.06, periodo=1.6 + 0.2 * i)
        for s in (-1, 1):
            c.malha("Asa", m, c.prisma(0.12, 0.05, 0.012), telha, (0.55 + 0.05 * i, 0.0, s * 0.055), (0, 90, s * 24),
                    sombra=False)
    particulas(c, "Nevoa", vivo, (0, 0.06, 0), 0.5, (0.45, 0.25, 0.6), amount=14, lifetime=8.0, preprocess=8.0,
               emission_shape=3, emission_box_extents=(1.0, 0.08, 0.8), direction=(1, 0, 0), spread=30.0,
               gravity=(0, 0, 0), initial_velocity_min=0.03, initial_velocity_max=0.09)
    omni(c, "Luz", vivo, (0.1, 0.7, 0.8), (1.0, 0.3, 0.5), 0.7, 2.4 * ESCALA)
    c.salvar(PASTA + "sombria.tscn")


def gelo():
    """Castelo de gelo entre agulhas, um lago congelado e neve caindo."""
    c, vivo = ilha("IlhaGelo")
    base(c, (0.82, 0.92, 1.0), (0.55, 0.74, 0.92), (0.32, 0.46, 0.7), 12)
    clarao(c, (0.2, 0.62, 0.85), intensidade=0.75)
    azul, claro = c.luz((0.4, 0.78, 1.0), 0.35, True), c.toon((0.72, 0.88, 1.0))
    for i, (x, z, r, alt) in enumerate(((0, -0.25, 0.2, 0.75), (-0.3, -0.2, 0.13, 0.5), (0.3, -0.2, 0.13, 0.55),
                                        (-0.16, 0.0, 0.09, 0.34), (0.16, 0.0, 0.09, 0.34))):
        c.malha(f"Torre{i + 1}", ".", c.cilindro(r * 0.85, r, alt, 6), claro, (x, alt / 2, z))
        c.malha(f"Ponta{i + 1}", ".", c.cilindro(0.0, r * 1.15, alt * 0.75, 6), azul, (x, alt * 1.37, z))
        c.malha(f"Vitral{i + 1}", ".", c.caixa(r * 0.4, alt * 0.22, 0.03), c.luz((0.9, 1.0, 1.0), 1.0),
                (x, alt * 0.65, z + r * 0.86))
    c.malha("Muro", ".", c.caixa(0.34, 0.2, 0.08), claro, (0, 0.1, 0.03))
    c.malha("Portao", ".", c.caixa(0.12, 0.15, 0.1), c.toon((0.16, 0.3, 0.56)), (0, 0.075, 0.04))
    rng = random.Random(3)
    for i in range(13):
        a = 95 + i * 14.2 if i < 9 else (62, 78, 282, 298)[i - 9]
        r, alt = rng.uniform(0.7, 0.88), rng.uniform(0.35, 0.85) if i < 9 else rng.uniform(0.18, 0.3)
        c.malha(f"Agulha{i + 1}", ".", c.cilindro(0.0, 0.1, alt, 5), azul, (r * sen(a), alt * 0.45, r * cos(a)),
                (cos(a) * 16, 0, -sen(a) * 16))
    c.malha("Lago", ".", c.cilindro(0.34, 0.34, 0.02, 14), c.luz((0.45, 0.82, 1.0), 0.5), (0.05, 0.01, 0.55), esc=(1.3, 1, 0.8))
    for i in range(7):
        a = i * 51
        c.malha(f"Pingente{i + 1}", ".", c.cilindro(0.05, 0.0, 0.3 + 0.12 * (i % 3), 5), azul,
                (0.94 * sen(a), -0.4 - 0.06 * (i % 3), 0.94 * cos(a)))
    particulas(c, "Neve", vivo, (0, 1.5, 0), 0.035, (0.92, 0.98, 1.0), amount=60, lifetime=6.0, preprocess=6.0,
               emission_shape=3, emission_box_extents=(1.1, 0.1, 0.9), direction=(0.3, -1, 0), spread=16.0,
               gravity=(0, 0, 0), initial_velocity_min=0.2, initial_velocity_max=0.32)
    c.salvar(PASTA + "gelo.tscn")


def engrenagem(c, nome, pos, raio, dentes, mat, giro, eixo):
    """Roda dentada de pé (de frente para +Z), girando."""
    g = c.quadro("DePe", enfeite(c, nome, ".", pos, giro=(0, 0, giro)), rot=(90, 0, 0))
    c.malha("Aro", g, c.toro(raio * 0.72, raio, 28, 6), mat, esc=(1, 0.7, 1))
    c.malha("Cubo", g, c.cilindro(raio * 0.2, raio * 0.2, 0.12, 10), eixo)
    for k in range(3):
        c.malha("Raio", g, c.caixa(raio * 1.6, 0.05, raio * 0.13), mat, rot=(0, 60 * k, 0))
    for k in range(dentes):
        a = 360 / dentes * k
        c.malha("Dente", g, c.caixa(raio * 0.2, 0.09, raio * 0.24), mat, (raio * 1.05 * sen(a), 0, raio * 1.05 * cos(a)),
                (0, a, 0))


def engrenagens():
    """Cidade-máquina de cobre: rodas dentadas girando, torre do relógio, chaminés com fumaça."""
    c, vivo = ilha("IlhaEngrenagens")
    base(c, (0.46, 0.33, 0.28), (0.62, 0.38, 0.22), (0.3, 0.23, 0.27), 13)
    clarao(c, (0.95, 0.42, 0.12), intensidade=0.6)
    cobre, latao, ferro = c.toon((0.78, 0.43, 0.24)), c.toon((0.93, 0.7, 0.34)), c.toon((0.27, 0.25, 0.32))
    quente = c.luz((1.0, 0.72, 0.3), 1.0)
    c.malha("Torre", ".", c.caixa(0.36, 1.05, 0.36), cobre, (0, 0.52, -0.2))
    c.malha("Cornija", ".", c.caixa(0.46, 0.07, 0.46), latao, (0, 1.05, -0.2))
    c.malha("Teto", ".", c.cilindro(0.0, 0.32, 0.36, 4), ferro, (0, 1.26, -0.2), (0, 45, 0))
    c.malha("Mostrador", ".", c.cilindro(0.145, 0.145, 0.03, 20), quente, (0, 0.82, -0.01), (90, 0, 0))
    c.malha("AroRelogio", ".", c.toro(0.135, 0.17, 24, 6), latao, (0, 0.82, 0.0), (90, 0, 0))
    ponteiro = enfeite(c, "Ponteiro", ".", (0, 0.82, 0.02), giro=(0, 0, -24))
    c.malha("Haste", ponteiro, c.caixa(0.018, 0.12, 0.012), ferro, (0, 0.05, 0), sombra=False)
    engrenagem(c, "RodaGrande", (-0.52, 0.42, 0.0), 0.4, 12, latao, 16, ferro)
    engrenagem(c, "RodaMedia", (0.5, 0.3, 0.1), 0.28, 9, cobre, -23, latao)
    engrenagem(c, "RodaPequena", (0.72, 0.72, -0.1), 0.18, 8, latao, 36, ferro)
    engrenagem(c, "RodaBaixo", (0.1, -0.42, 0.86), 0.26, 9, cobre, 20, latao)
    for i, (x, z, alt) in enumerate(((-0.3, -0.62, 0.95), (0.42, -0.58, 0.8), (0.66, -0.45, 0.55))):
        c.malha(f"Chamine{i + 1}", ".", c.cilindro(0.065, 0.09, alt, 8), ferro, (x, alt / 2, z))
        c.malha(f"Anel{i + 1}", ".", c.cilindro(0.085, 0.085, 0.05, 8), latao, (x, alt - 0.05, z))
        for k in range(3):
            f = enfeite(c, f"Fumo{i + 1}{k}", vivo, (x + 0.06 * k, alt + 0.1 + 0.16 * k, z), giro=(0, 15, 0), amp=0.04,
                        periodo=2.6 + k, fase=0.3 * k)
            c.malha("Nuvem", f, c.esfera(0.075 + 0.03 * k, seg=8, aneis=4), c.toon((0.42, 0.34, 0.4)))
    for i, (x, z, giro) in enumerate(((-0.2, 0.55, 8), (0.3, 0.6, -14), (-0.62, 0.45, 20))):
        q_ = c.quadro(f"Casa{i + 1}", ".", (x, 0, z), (0, giro, 0))
        c.malha("Casa", q_, c.caixa(0.22, 0.18, 0.18), cobre, (0, 0.09, 0))
        c.malha("Telhado", q_, c.prisma(0.26, 0.12, 0.2), ferro, (0, 0.24, 0))
        c.malha("Janela", q_, c.caixa(0.06, 0.07, 0.02), quente, (0.04, 0.1, 0.095))
    c.salvar(PASTA + "engrenagens.tscn")


def cogumelo(c, i, x, z, alt, r, copa, inclina=0):
    q_ = c.quadro(f"Cogu{i}", ".", (x, 0, z), (0, 0, inclina))
    c.malha("Pe", q_, c.cilindro(r * 0.16, r * 0.26, alt, 8), c.toon((0.74, 0.8, 0.78)), (0, alt / 2, 0))
    c.malha("Copa", q_, c.esfera(r, seg=12, aneis=6, hemi=True), c.luz(copa, 0.45, True), (0, alt - 0.02, 0), esc=(1, 0.75, 1))
    c.malha("Saia", q_, c.cilindro(r * 0.93, r * 0.3, r * 0.2, 12), c.luz(tuple(min(1, v + 0.25) for v in copa), 0.8),
            (0, alt - 0.02 - r * 0.1, 0))
    for k in range(5):
        a = 72 * k + 20 * i
        c.malha("Pinta", q_, c.esfera(r * 0.12, seg=6, aneis=3), c.luz((1.0, 1.0, 0.85), 0.9),
                (r * 0.68 * sen(a), alt + r * 0.52, r * 0.68 * cos(a)))


def cogumelos():
    """Floresta de cogumelos gigantes que brilham no escuro, com esporos subindo."""
    c, vivo = ilha("IlhaCogumelos")
    base(c, (0.12, 0.34, 0.36), (0.16, 0.24, 0.34), (0.16, 0.18, 0.32), 14)
    clarao(c, (0.1, 0.72, 0.52), intensidade=0.6)
    rosa, verde, roxo = (0.95, 0.3, 0.62), (0.2, 0.92, 0.66), (0.58, 0.36, 1.0)
    for i, (x, z, alt, r, copa, inc) in enumerate((
            (0.05, -0.3, 1.05, 0.46, rosa, -3), (-0.55, -0.15, 0.66, 0.3, verde, 9), (0.6, -0.1, 0.55, 0.28, roxo, -10),
            (-0.28, 0.35, 0.34, 0.17, roxo, 6), (0.32, 0.42, 0.28, 0.15, verde, -8), (-0.72, 0.32, 0.2, 0.11, rosa, 12),
            (0.72, 0.4, 0.18, 0.1, rosa, -14), (0.04, 0.68, 0.14, 0.08, verde, 0), (-0.35, -0.62, 0.75, 0.24, roxo, 5))):
        cogumelo(c, i + 1, x, z, alt, r, copa, inc)
    c.malha("Riacho", ".", c.caixa(0.12, 0.02, 0.8), c.luz((0.3, 1.0, 0.85), 0.8), (0.1, 0.005, 0.5), (0, 14, 0))
    c.malha("Queda", ".", c.caixa(0.12, 0.85, 0.02), c.luz((0.4, 1.0, 0.9), 0.7), (0.2, -0.42, 0.99), (0, 14, 0))
    for i in range(6):
        a = 60 * i + 15
        c.malha(f"Cipo{i + 1}", ".", c.cilindro(0.012, 0.004, 0.4 + 0.1 * (i % 3), 4), c.toon((0.2, 0.5, 0.4), contorno=False),
                (0.96 * sen(a), -0.35, 0.96 * cos(a)))
        c.malha(f"Gota{i + 1}", ".", c.esfera(0.03, seg=6, aneis=3), c.luz(verde, 1.0),
                (0.96 * sen(a), -0.57 - 0.05 * (i % 3), 0.96 * cos(a)))
    particulas(c, "Esporos", vivo, (0, 0.4, 0), 0.05, (0.6, 1.0, 0.7), amount=45, lifetime=6.0, preprocess=6.0,
               emission_shape=3, emission_box_extents=(0.95, 0.35, 0.8), direction=(0, 1, 0), spread=30.0,
               gravity=(0, 0, 0), initial_velocity_min=0.06, initial_velocity_max=0.18)
    omni(c, "Luz", vivo, (0, 0.5, 0.9), (0.4, 1.0, 0.8), 0.6, 2.4 * ESCALA)
    c.salvar(PASTA + "cogumelos.tscn")


def partida():
    """Ilha rachada ao meio por um cristal de tempestade, com raios e pedaços do templo flutuando."""
    c, vivo = ilha("IlhaPartida")
    clarao(c, (0.35, 0.42, 1.0), intensidade=0.75)
    chao, rocha, coluna = c.toon((0.4, 0.42, 0.56)), c.toon((0.27, 0.27, 0.43)), c.toon((0.7, 0.7, 0.84))
    raio = c.luz((1.0, 0.92, 0.45), 1.0)
    for lado, s in (("Esq", -1), ("Dir", 1)):
        m = enfeite(c, "Metade" + lado, ".", (s * 0.6, 0.04 * s, 0), (0, 0, s * -9), amp=0.035, periodo=4.0, fase=0.25 + s * 0.25)
        c.malha("Chao", m, c.cilindro(0.55, 0.53, 0.1, 7), chao, (0, -0.05, 0), (0, 20 * s, 0), esc=(0.85, 1, 1.4))
        c.malha("Rocha", m, c.cilindro(0.5, 0.2, 0.55, 7), rocha, (0, -0.37, 0), (0, 20 * s, 0), esc=(0.85, 1, 1.35))
        c.malha("Bico", m, c.cilindro(0.2, 0.0, 0.5, 6), rocha, (0.03 * s, -0.88, 0))
        for i, (x, z, alt) in enumerate(((0.18, -0.35, 0.72), (0.1, 0.05, 0.5), (0.16, 0.42, 0.24))):
            c.malha("Coluna", m, c.cilindro(0.055, 0.065, alt, 8), coluna, (s * x, alt / 2, z))
            c.malha("Capitel", m, c.caixa(0.17, 0.05, 0.17), coluna, (s * x, alt + 0.02, z), (0, 0, 5 * i))
    cr = enfeite(c, "Cristal", ".", (0, 0.42, 0), giro=(0, 22, 0), amp=0.07, periodo=3.2)
    c.malha("Nucleo", cr, c.octaedro(0.24, 1.3), c.luz((0.55, 0.7, 1.0), 0.75, True))
    c.malha("Aro", cr, c.toro(0.4, 0.43, 32, 6), raio, rot=(16, 0, 0), sombra=False)
    # Raios em zigue-zague do cristal até as duas metades e para o céu.
    for i, caminho in enumerate((((0.16, 0.5), (0.27, 0.56), (0.3, 0.36), (0.42, 0.4), (0.47, 0.05)),
                                 ((-0.16, 0.4), (-0.28, 0.48), (-0.29, 0.26), (-0.43, 0.3), (-0.5, 0.0)),
                                 ((0.06, 0.95), (0.18, 1.02), (0.17, 1.14), (0.34, 1.22)),
                                 ((-0.07, 0.9), (-0.2, 0.92), (-0.22, 1.08), (-0.38, 1.12)))):
        for (xa, ya), (xb, yb) in zip(caminho, caminho[1:]):
            comp = math.hypot(xb - xa, yb - ya)
            c.malha(f"Raio{i + 1}", vivo, c.caixa(0.024, round(comp + 0.02, 3), 0.02), raio, ((xa + xb) / 2, (ya + yb) / 2, 0.16),
                    (0, 0, -math.degrees(math.atan2(xb - xa, yb - ya))), sombra=False)
    for i in range(8):
        a, r = 45 * i, 0.95 + 0.2 * (i % 2)
        p = enfeite(c, f"Destroco{i + 1}", ".", (r * sen(a), 0.75 + 0.35 * sen(a * 2), 0.6 * r * cos(a)), (20 * i, 30 * i, 0),
                    giro=(8, 14, 0), amp=0.06, periodo=3 + 0.3 * i)
        c.malha("Pedra", p, c.caixa(0.09 + 0.02 * (i % 3), 0.07, 0.08), coluna if i % 2 else rocha)
    particulas(c, "Faiscas", vivo, (0, 0.4, 0), 0.04, (1.0, 0.95, 0.6), amount=30, lifetime=1.4, preprocess=1.4,
               emission_shape=1, emission_sphere_radius=0.35, direction=(0, 1, 0), spread=180.0, gravity=(0, 0, 0),
               initial_velocity_min=0.15, initial_velocity_max=0.5)
    omni(c, "Luz", vivo, (0, 0.5, 0.8), (0.65, 0.75, 1.0), 0.8, 2.6 * ESCALA)
    # O sinal: alguém pisca três vezes, bem fraco, entre as duas metades (quem acende é a IlhaTelescopio).
    s = c.no("Sinal", "Node3D", ".", (0.52, 0.07, 0.5), visible=False)
    c.malha("Ponto", s, c.esfera(0.017, seg=8, aneis=4), c.luz((1.0, 0.95, 0.8), 1.6), sombra=False)
    c.malha("Brilho", s, c.quad(0.26, 0.26), c.shader(SH_HALO, cor=cor((1.0, 0.9, 0.65)), intensidade=0.45), (0, 0, 0.03),
            sombra=False)
    c.salvar(PASTA + "partida.tscn")


def palco():
    """O mundo da luneta (PalcoTelescopio): céu fundo com mais estrelas, a câmera no meio e as ilhas em volta dela."""
    c = Cena("PalcoTelescopio", script="res://scripts/salao/telescopio/palco_telescopio.gd")
    ceu = c.sub("Sky", {"sky_material": c.sub("ShaderMaterial", {
        "shader": c.ext_res("Shader", SH_CEU), "shader_parameter/cor_zenite": cor((0.015, 0.02, 0.08)),
        "shader_parameter/cor_meio": cor((0.05, 0.05, 0.19)), "shader_parameter/cor_horizonte": cor((0.2, 0.12, 0.34)),
        "shader_parameter/cor_nuvem": cor((0.24, 0.17, 0.42)), "shader_parameter/cor_nuvem_sombra": cor((0.12, 0.11, 0.29)),
        "shader_parameter/cor_abismo": cor((0.02, 0.02, 0.08)), "shader_parameter/escala_estrelas": 60.0, "shader_parameter/brilho_estrelas": 3.0,
        "shader_parameter/tamanho_lua": 0.9994, "shader_parameter/direcao_lua": (-0.92, 0.2, -0.33),
        "shader_parameter/cor_lua": cor((1.0, 0.45, 0.4))}), "radiance_size": 1})
    c.no("Ambiente", "WorldEnvironment", ".", espacial=False, environment=c.sub("Environment", {
        "background_mode": 2, "sky": ceu, "ambient_light_source": 2, "ambient_light_color": (0.5, 0.52, 0.9, 1.0),
        "ambient_light_energy": 0.45, "reflected_light_source": 1, "tonemap_mode": 2, "glow_enabled": True,
        "glow_intensity": 0.5}))
    c.no("Sol", "DirectionalLight3D", ".", (0, 14, 0), (-40, -25, 0), light_color=(0.8, 0.82, 1.0, 1.0), light_energy=0.55)
    c.no("Camera", "Camera3D", ".", fov=23.0, current=True)
    ilhas = c.no("Ilhas", "Node3D", ".")
    for nome, yaw, pitch in ILHAS:
        d = DISTANCIA * cos(pitch)
        c.no(nome.capitalize(), "Node3D", ilhas, (d * sen(yaw), DISTANCIA * math.sin(math.radians(pitch)), -d * cos(yaw)),
             (0, -yaw, 0), ESCALA, inst=f"{PASTA}{nome}.tscn")
    # Estrelas perto do horizonte, onde o céu do Salão não tem (a luneta só olha para lá).
    rng = random.Random(7)
    astros = c.no("Estrelas", "Node3D", ".")
    for i in range(260):
        yaw, pitch, r = rng.uniform(-90, 90), rng.uniform(-3, 26), rng.uniform(0.08, 0.2) * (1.8 if i % 13 == 0 else 1)
        c.malha("Estrela", astros, c.octaedro(r, r * 2), c.luz(((0.95, 0.95, 1.0), (0.7, 0.85, 1.0), (1.0, 0.8, 0.75))[i % 3], 1.0),
                (110 * cos(pitch) * sen(yaw), 110 * sen(pitch), -110 * cos(pitch) * cos(yaw)), sombra=False)
    # Pedras soltas ao longe, para o céu entre as ilhas não ficar vazio.
    rng = random.Random(29)
    longe = c.no("Longe", "Node3D", ".")
    pedra, relva = c.toon((0.2, 0.18, 0.36)), c.toon((0.27, 0.29, 0.5))
    for i in range(22):
        yaw, pitch, r = -84 + 8 * i + rng.uniform(-2.5, 2.5), rng.uniform(-13, 15), rng.uniform(0.5, 1.5)
        d = rng.uniform(62, 85)
        q_ = c.quadro(f"Pedra{i + 1}", longe, (d * cos(pitch) * sen(yaw), d * sen(pitch), -d * cos(pitch) * cos(yaw)),
                      (0, rng.uniform(0, 360), rng.uniform(-8, 8)))
        c.malha("Topo", q_, c.cilindro(r, r * 0.95, r * 0.25, 7), relva, sombra=False)
        c.malha("Rocha", q_, c.cilindro(r * 0.9, 0.0, r * 1.7, 6), pedra, (0, -r * 0.95, 0), sombra=False)
    c.salvar(PASTA + "palco_telescopio.tscn")


if __name__ == "__main__":
    os.makedirs(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "cenas", "salao", "telescopio"), exist_ok=True)
    for f in (sombria, gelo, engrenagens, cogumelos, partida, palco):
        f()
