"""Modelos 3D das armas: as 8 cartas de Equipamento (iguais ao desenho de cada carta) e as 8 armas inspiradas nas
criaturas (production/planos/salao-expandido.md). Cada arma é UMA função `arma(c, q)`, que desenha no quadro `q`:
em pé, frente = +Z, centro na origem, até ~2 m de altura. Aqui elas viram cenas/equipamentos/<id>.tscn; a exposição
do Anexo de Treino (gerar_salao.py) pendura essas cenas, em holograma enquanto o jogador não tem a carta.

    python prototipo/ferramentas/gerar_armas.py

ATENÇÃO: regrava por cima cenas/equipamentos/*.tscn. Arma nova: escreva a função e ponha na lista certa.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import Cena  # noqa: E402

PASTA = "res://cenas/equipamentos/"
OURO = (0.97, 0.76, 0.33)
COURO = (0.4, 0.24, 0.17)
CARVAO = (0.24, 0.22, 0.28)
OSSO = (0.9, 0.86, 0.76)


def sen(g):
    return math.sin(math.radians(g))


def cos(g):
    return math.cos(math.radians(g))


def cabo(c, q, y, comp, cor=COURO, raio=0.05, pomo=True):
    """Cabo de `comp` m com o topo em `y`, tiras de couro e pomo dourado."""
    c.malha("Cabo", q, c.cilindro(raio, raio, comp, 8), c.toon(cor), (0, y - comp / 2, 0))
    for i in range(3):
        c.malha("Tira", q, c.cilindro(raio + 0.012, raio + 0.012, 0.03, 8),
                c.toon(tuple(v * 0.7 for v in cor), contorno=False), (0, y - comp * (0.25 + 0.25 * i), 0))
    if pomo:
        c.malha("Pomo", q, c.octaedro(0.1, 0.2), c.toon(OURO), (0, y - comp - 0.05, 0))


def guarda(c, q, y, larg=0.5):
    c.malha("Guarda", q, c.caixa(larg, 0.1, 0.13), c.toon(OURO), (0, y, 0))
    for s in (-1, 1):
        c.malha("PontaGuarda", q, c.octaedro(0.08, 0.2), c.toon(OURO), (s * larg / 2, y, 0), (0, 0, s * 25))


def lamina(c, q, y, comp, larg, cor, curva=0.0, passos=6, afina=0.5, ponta=0.3, fio=None):
    """Lâmina de `comp` m a partir de `y`, que inclina `curva` graus até a ponta. `fio` = cor do lado do corte."""
    x, a, passo = 0.0, 0.0, comp / passos
    for i in range(passos):
        l = larg * (1 - (1 - afina) * i / passos)
        a = -curva * (i + 0.5) / passos
        x -= passo * sen(a) / 2
        y += passo * cos(a) / 2
        c.malha("Lamina", q, c.caixa(l, passo * 1.16, 0.07), c.toon(cor), (x, y, 0), (0, 0, a))
        if fio:
            c.malha("Fio", q, c.caixa(l * 0.24, passo * 1.12, 0.085), c.luz(fio, 0.6),
                    (x + l * 0.4 * cos(a), y + l * 0.4 * sen(a), 0), (0, 0, a))
        x -= passo * sen(a) / 2
        y += passo * cos(a) / 2
    a = -curva
    c.malha("Ponta", q, c.prisma(larg * afina, ponta, 0.07), c.toon(cor),
            (x - ponta / 2 * sen(a), y + ponta / 2 * cos(a), 0), (0, 0, a))


# ---------------------------------------------------------------- as 8 cartas

def lamina_basalto(c, q):
    rocha, lava = (0.27, 0.23, 0.3), (1.0, 0.52, 0.12)
    cabo(c, q, -0.42, 0.42)
    guarda(c, q, -0.38, 0.6)
    lamina(c, q, -0.34, 0.95, 0.34, rocha, afina=0.72, passos=4, ponta=0.36)
    for i, (x, y, g) in enumerate(((-0.17, -0.1, 28), (0.18, 0.1, -30), (-0.15, 0.36, 26), (0.13, 0.52, -26))):
        c.malha("Lasca", q, c.octaedro(0.1, 0.34), c.toon(rocha), (x, y, 0), (0, 0, g))
    for x, y, comp, g in ((-0.03, -0.12, 0.36, 14), (0.02, 0.18, 0.34, -20), (-0.02, 0.46, 0.34, 16), (0.08, 0.04, 0.2, -52),
                          (-0.08, 0.32, 0.2, 48)):
        c.malha("Veio", q, c.caixa(0.035, comp, 0.09), c.luz(lava, 1.0), (x, y, 0), (0, 0, g))


def cutelo_brasal(c, q):
    cabo(c, q, -0.32, 0.42)
    c.malha("Colar", q, c.caixa(0.26, 0.14, 0.15), c.toon(OURO), (0, -0.28, 0))
    lamina(c, q, -0.22, 0.85, 0.42, (0.78, 0.2, 0.13), curva=16, passos=4, afina=1.05, ponta=0.3, fio=(1.0, 0.66, 0.15))
    c.malha("Furo", q, c.cilindro(0.05, 0.05, 0.09, 10), c.toon((0.3, 0.1, 0.1), contorno=False), (0.02, 0.5, 0),
            (90, 0, 0))
    for x, y in ((-0.1, 0.0), (0.02, 0.2), (-0.06, 0.34), (0.05, -0.08)):
        c.malha("Poro", q, c.esfera(0.028, seg=6, aneis=3), c.luz((1.0, 0.5, 0.15), 0.9), (x, y, 0.035))


def lamina_fluxo(c, q):
    azul, gelo = (0.2, 0.6, 0.92), (0.65, 0.92, 1.0)
    cabo(c, q, -0.42, 0.4, CARVAO)
    guarda(c, q, -0.38, 0.52)
    lamina(c, q, -0.33, 1.05, 0.26, azul, curva=26, passos=6, afina=0.6, ponta=0.36, fio=gelo)
    for x, y, g in ((-0.14, -0.05, 40), (-0.1, 0.22, 36), (-0.02, 0.48, 28)):
        c.malha("Onda", q, c.prisma(0.14, 0.24, 0.06), c.toon(gelo), (x, y, 0), (0, 0, g))


def sabre_siroco(c, q):
    cabo(c, q, -0.5, 0.36)
    guarda(c, q, -0.46, 0.44)
    lamina(c, q, -0.42, 1.2, 0.2, (0.93, 0.78, 0.4), curva=34, passos=7, afina=1.05, ponta=0.3, fio=(1.0, 0.95, 0.7))
    for i in range(3):
        c.malha("Gravura", q, c.toro(0.035, 0.05, 12, 4), c.toon((0.7, 0.5, 0.2), contorno=False),
                (-0.01 + 0.05 * i * i * 0.5, -0.2 + 0.22 * i, 0.036), (90, 0, 0))


def broquel_cinza(c, q):
    c.malha("Disco", q, c.cilindro(0.68, 0.74, 0.1, 20), c.toon(CARVAO), rot=(90, 0, 0))
    for i in range(6):
        a = i * 60 + 12
        c.malha("Placa", q, c.caixa(0.4, 0.44, 0.06), c.toon((0.34, 0.32, 0.38)), (0.45 * sen(a), 0.45 * cos(a), 0.06),
                (0, 0, -a))
    c.malha("Aro", q, c.toro(0.66, 0.78, 28, 6), c.toon(OURO), rot=(90, 0, 0))
    c.malha("AroMeio", q, c.toro(0.2, 0.28, 20, 6), c.toon(OURO), (0, 0, 0.08), (90, 0, 0))
    c.malha("Umbo", q, c.esfera(0.2, seg=12, aneis=6), c.toon(OURO), (0, 0, 0.06))
    for a in (45, 165, 285):
        c.malha("Garra", q, c.octaedro(0.08, 0.3), c.toon(OURO), (0.74 * sen(a), 0.74 * cos(a), 0.05), (0, 0, -a))


def concha_memoria(c, q):
    cores = ((0.95, 0.82, 0.95), (0.8, 0.95, 0.95), (0.86, 0.84, 1.0), (0.86, 0.98, 0.88), (0.98, 0.86, 0.94))
    for i in range(7):
        a = -54 + i * 18
        c.malha("Gomo", q, c.capsula(0.13, 0.92), c.toon(cores[i % 5]), (0.42 * sen(a), 0.02 + 0.42 * cos(a), 0),
                (0, 0, -a))
    c.malha("Miolo", q, c.esfera(0.16, seg=12, aneis=6), c.luz((0.75, 0.9, 1.0), 0.7), (0, 0.1, 0.16))
    c.malha("Base", q, c.cilindro(0.2, 0.08, 0.26, 10), c.toon(OURO), (0, -0.12, 0))
    c.malha("Argola", q, c.toro(0.07, 0.11, 16, 6), c.toon(OURO), (0, -0.33, 0), (90, 0, 0))
    for s in (-1, 1):
        c.malha("Orelha", q, c.prisma(0.2, 0.26, 0.12), c.toon(cores[0]), (s * 0.2, -0.04, 0), (0, 0, s * 60))
        c.malha("Runa", q, c.caixa(0.04, 0.24, 0.03), c.luz((0.5, 0.8, 1.0), 1.0), (s * 0.07, 0.42, 0.14), (0, 0, s * 26))


def selo_prismatico(c, q):
    cores = ((0.68, 0.45, 0.95), (0.35, 0.6, 1.0), (0.4, 0.9, 0.5), (1.0, 0.75, 0.3))
    for i, cor_ in enumerate(reversed(cores)):
        c.malha("Faixa", q, c.cilindro(0.3 - 0.015 * i, 0.31 - 0.015 * i, 0.22, 6), c.luz(cor_, 0.45, True),
                (0, -0.14 + 0.21 * i, 0))
    c.malha("Topo", q, c.cilindro(0.0, 0.26, 0.42, 6), c.luz((0.8, 0.62, 1.0), 0.45, True), (0, 0.78, 0))
    c.malha("Berco", q, c.cilindro(0.38, 0.2, 0.24, 8), c.toon(OURO), (0, -0.36, 0))
    c.malha("Pe", q, c.caixa(0.42, 0.2, 0.36), c.toon(OURO), (0, -0.56, 0))
    for s in (-1, 1):
        c.malha("Garra", q, c.octaedro(0.09, 0.5), c.toon(OURO), (s * 0.36, -0.14, 0), (0, 0, s * -14))
    c.malha("Gema", q, c.esfera(0.08, seg=8, aneis=4), c.luz((0.3, 0.8, 1.0), 0.9), (0, -0.36, 0.3))


def talisma_duna(c, q):
    ambar = (1.0, 0.6, 0.16)
    c.malha("Pedra", q, c.cilindro(0.3, 0.3, 0.66, 6), c.luz(ambar, 0.4, True))
    for s in (-1, 1):
        c.malha("Chanfro", q, c.cilindro(0.16 if s > 0 else 0.3, 0.3 if s > 0 else 0.16, 0.24, 6), c.luz(ambar, 0.4, True),
                (0, s * 0.45, 0))
        c.malha("No", q, c.esfera(0.11, seg=8, aneis=4), c.toon(COURO), (0, s * 0.62, 0))
    for g in (-28, 0, 26):
        c.malha("Fio", q, c.cilindro(0.018, 0.018, 0.36, 5), c.toon(COURO, contorno=False),
                (-0.16 * sen(g), 0.8, 0), (0, 0, g))
    c.malha("Laco", q, c.toro(0.08, 0.12, 16, 6), c.toon(COURO), (0, -0.78, 0), (90, 0, 0))
    for x, y, g in ((0.05, 0.1, 30), (-0.08, -0.14, -24)):
        c.malha("Veio", q, c.caixa(0.025, 0.36, 0.02), c.toon((0.75, 0.32, 0.08), contorno=False), (x, y, 0.27), (0, 0, g))


# ---------------------------------------------------------------- as 8 armas das criaturas

def haste(c, q, y0, y1, cor, raio=0.045):
    c.malha("Haste", q, c.cilindro(raio, raio, y1 - y0, 8), c.toon(cor), (0, (y0 + y1) / 2, 0))
    for y in (y0 + 0.3, y0 + 0.75):
        c.malha("Anel", q, c.cilindro(raio + 0.02, raio + 0.02, 0.06, 8), c.toon(OURO, contorno=False), (0, y, 0))
    c.malha("Conto", q, c.octaedro(0.08, 0.24), c.toon(OURO), (0, y0 - 0.04, 0))


def tridente_mares(c, q):
    """Velamar, o caçador anfíbio: o tridente do senhor das águas, com a gema da maré."""
    mar, brilho = (0.16, 0.62, 0.72), (0.4, 0.95, 1.0)
    haste(c, q, -0.95, 0.32, (0.14, 0.34, 0.5))
    c.malha("Gema", q, c.esfera(0.12, seg=12, aneis=6), c.luz(brilho, 0.9), (0, 0.36, 0.03))
    c.malha("Travessa", q, c.caixa(0.62, 0.1, 0.1), c.toon(OURO), (0, 0.46, 0))
    for x, alto in ((-0.3, 0.42), (0.0, 0.6), (0.3, 0.42)):
        c.malha("Dente", q, c.caixa(0.08, alto, 0.08), c.toon(mar), (x, 0.48 + alto / 2, 0))
        c.malha("Farpa", q, c.prisma(0.22, 0.28, 0.08), c.toon(mar), (x, 0.58 + alto, 0))
        c.malha("Luz", q, c.caixa(0.025, alto, 0.1), c.luz(brilho, 0.8), (x, 0.48 + alto / 2, 0))
    for s in (-1, 1):
        c.malha("Barbatana", q, c.prisma(0.26, 0.34, 0.04), c.toon((0.35, 0.82, 0.85)), (s * 0.18, 0.2, 0), (0, 0, s * 125))


def ancora_abissal(c, q):
    """Abissarca, o guardião de casco que se finca no fundo (Âncora Viva)."""
    casco, luz_ = (0.24, 0.4, 0.46), (0.3, 0.95, 0.85)
    c.malha("Haste", q, c.caixa(0.16, 1.3, 0.16), c.toon(casco), (0, 0.05, 0))
    c.malha("Argola", q, c.toro(0.13, 0.2, 20, 6), c.toon(OURO), (0, 0.86, 0), (90, 0, 0))
    c.malha("Cepo", q, c.caixa(0.8, 0.12, 0.14), c.toon((0.46, 0.32, 0.26)), (0, 0.5, 0))
    for i in range(9):
        a = 100 + i * 20
        c.malha("Braco", q, c.caixa(0.24, 0.17, 0.17), c.toon(casco), (0.58 * sen(a), -0.12 + 0.58 * cos(a), 0), (0, 0, -a))
    for s in (-1, 1):
        c.malha("Unha", q, c.prisma(0.36, 0.42, 0.16), c.toon(casco), (s * 0.6, 0.06, 0), (0, 0, s * -12))
        c.malha("Craca", q, c.cilindro(0.04, 0.09, 0.1, 6), c.toon(OSSO), (s * 0.34, -0.56, 0.1), (60, 0, 0))
    c.malha("Escudo", q, c.cilindro(0.24, 0.27, 0.12, 6), c.toon((0.34, 0.54, 0.56)), (0, -0.62, 0.08), (90, 0, 0))
    c.malha("EscudoLuz", q, c.cilindro(0.12, 0.12, 0.15, 6), c.luz(luz_, 0.9), (0, -0.62, 0.1), (90, 0, 0))
    c.malha("Junta", q, c.caixa(0.04, 0.9, 0.18), c.luz(luz_, 0.7), (0, 0.0, 0))


def arco_rasante(c, q):
    """Aerisca, a ave de rapina: um arco de duas asas abertas, com uma flecha de pena."""
    pena, azul = (0.96, 0.8, 0.45), (0.4, 0.72, 1.0)
    c.malha("Punho", q, c.caixa(0.12, 0.36, 0.12), c.toon(COURO), (-0.3, 0, 0))
    c.malha("Olho", q, c.octaedro(0.07, 0.18), c.luz(azul, 0.9), (-0.3, 0, 0.09))
    for s in (-1, 1):
        x, y, a = -0.3, 0.16 * s, 10.0
        for i in range(5):
            a = 14 - i * 16 if i < 5 else a
            comp = 0.21
            nx, ny = x - comp * sen(a) * 1.0, y + s * comp * cos(a)
            c.malha("Lamina", q, c.caixa(0.11 - 0.012 * i, comp * 1.2, 0.08), c.toon(pena), ((x + nx) / 2, (y + ny) / 2, 0),
                    (0, 0, a * s))
            c.malha("Pena", q, c.prisma(0.13, 0.36 - 0.03 * i, 0.03), c.toon(azul if i == 4 else (0.72, 0.5, 0.28)),
                    ((x + nx) / 2 - 0.14, (y + ny) / 2 + 0.05 * s, -0.02), (0, 0, (62 - 10 * i) * s if s > 0 else 180 - (62 - 10 * i)))
            x, y = nx, ny
        c.malha("Corda", q, c.cilindro(0.01, 0.01, abs(y), 4), c.toon(OSSO, contorno=False), (x, y / 2, 0))
    c.malha("Flecha", q, c.cilindro(0.016, 0.016, 1.0, 5), c.toon(COURO, contorno=False), (0.02, 0, 0.05), (0, 0, 90))
    c.malha("PontaFlecha", q, c.octaedro(0.06, 0.2), c.luz(azul, 0.8), (-0.52, 0, 0.05), (0, 0, 90))


def lanca_serpe(c, q):
    """Cinzalar, a serpe que mergulha em brasa: lança com asas de dragão."""
    cinza, brasa = (0.3, 0.24, 0.3), (1.0, 0.45, 0.14)
    haste(c, q, -0.98, 0.3, (0.42, 0.14, 0.14))
    c.malha("Colar", q, c.cilindro(0.11, 0.07, 0.16, 8), c.toon(OURO), (0, 0.32, 0))
    lamina(c, q, 0.38, 0.4, 0.2, cinza, passos=2, afina=0.95, ponta=0.36)
    c.malha("Brasa", q, c.caixa(0.05, 0.56, 0.09), c.luz(brasa, 1.0), (0, 0.62, 0))
    for s in (-1, 1):
        for i, (comp, g) in enumerate(((0.5, 58), (0.4, 88), (0.28, 118))):
            c.malha("Asa", q, c.prisma(0.17, comp, 0.035), c.toon((0.72, 0.2, 0.14) if i % 2 else (0.86, 0.32, 0.16)),
                    (-s * comp / 2 * sen(-g) * 1.0, 0.33 + comp / 2 * cos(g), 0), (0, 0, -s * g))
        c.malha("Chifre", q, c.octaedro(0.045, 0.32), c.toon(OSSO), (s * 0.13, 0.5, 0), (0, 0, -s * 24))


def garras_fumaca(c, q):
    """Fumarel, que some na fumaça e volta com as garras em brasa: uma manopla de três garras."""
    pelo, brasa = (0.32, 0.27, 0.34), (1.0, 0.5, 0.16)
    c.malha("Punho", q, c.cilindro(0.24, 0.19, 0.5, 8), c.toon(pelo), (0, -0.48, 0))
    for y in (-0.66, -0.34):
        c.malha("Cinta", q, c.cilindro(0.25, 0.25, 0.07, 8), c.toon(OURO), (0, y, 0))
    c.malha("Mao", q, c.caixa(0.5, 0.3, 0.26), c.toon(pelo), (0, -0.12, 0))
    c.malha("Placa", q, c.caixa(0.4, 0.2, 0.1), c.toon((0.5, 0.42, 0.48)), (0, -0.1, 0.14))
    c.malha("Gema", q, c.octaedro(0.07, 0.16), c.luz(brasa, 1.0), (0, -0.1, 0.22))
    for x, g, alto in ((-0.18, 10, 0.62), (0.0, 0, 0.74), (0.18, -10, 0.62)):
        t = c.quadro("Garra", q, (x, 0.02, 0.06), (0, 0, g))
        c.malha("Base", t, c.caixa(0.11, alto * 0.55, 0.1), c.toon((0.2, 0.17, 0.22)), (0, alto * 0.27, 0))
        c.malha("Lamina", t, c.prisma(0.11, alto * 0.62, 0.1), c.luz(brasa, 0.7, True), (0, alto * 0.84, 0.02), (8, 0, 0))
    for x, y, r in ((-0.36, -0.36, 0.12), (0.36, -0.28, 0.1), (0.3, -0.52, 0.13)):
        c.malha("Fumaca", q, c.esfera(r, seg=8, aneis=4), c.toon((0.58, 0.52, 0.6)), (x, y, -0.05))


def espelho_horizonte(c, q):
    """Miralume, que distorce distância e direção: espelho com o horizonte quente dentro."""
    c.malha("Fundo", q, c.cilindro(0.5, 0.5, 0.07, 24), c.luz((1.0, 0.62, 0.42), 0.5), (0, 0.3, 0), (90, 0, 0))
    c.malha("Ceu", q, c.caixa(0.86, 0.16, 0.03), c.luz((0.75, 0.5, 0.95), 0.6), (0, 0.46, 0.04))
    c.malha("Horizonte", q, c.caixa(0.96, 0.04, 0.04), c.luz((1.0, 0.95, 0.7), 1.0), (0, 0.28, 0.04))
    c.malha("Sol", q, c.cilindro(0.15, 0.15, 0.03, 16), c.luz((1.0, 0.9, 0.5), 1.0), (0, 0.36, 0.05), (90, 0, 0))
    c.malha("Aro", q, c.toro(0.48, 0.58, 28, 6), c.toon(OURO), (0, 0.3, 0), (90, 0, 0))
    for i in range(8):
        a = i * 45
        c.malha("Raio", q, c.octaedro(0.06, 0.34 if i % 2 == 0 else 0.22), c.toon(OURO),
                (0.68 * sen(a), 0.3 + 0.68 * cos(a), 0), (0, 0, -a))
    cabo(c, q, -0.3, 0.5, (0.5, 0.26, 0.4))


def turibulo_ardente(c, q):
    """Pirocanto, a entidade cerimonial: incensário de correntes com a chama do cântico dentro."""
    c.malha("Argola", q, c.toro(0.08, 0.13, 16, 6), c.toon(OURO), (0, 0.9, 0), (90, 0, 0))
    for s in (-1, 0, 1):
        for i in range(5):
            f = i / 5
            c.malha("Elo", q, c.octaedro(0.035, 0.15), c.toon(OURO, contorno=False),
                    (s * (0.03 + 0.34 * f), 0.76 - 0.13 * i, 0.12 * (1 - abs(s)) * f), (0, 0, s * 26))
    c.malha("Tampa", q, c.cilindro(0.1, 0.36, 0.26, 8), c.toon((0.72, 0.24, 0.2)), (0, 0.06, 0))
    c.malha("Chama", q, c.cilindro(0.3, 0.3, 0.2, 8), c.luz((1.0, 0.6, 0.18), 1.0), (0, -0.16, 0))
    for i in range(6):
        a = i * 60 + 30
        c.malha("Grade", q, c.caixa(0.06, 0.24, 0.06), c.toon(OURO), (0.33 * sen(a), -0.16, 0.33 * cos(a)), (0, a, 0))
    c.malha("Taca", q, c.cilindro(0.4, 0.16, 0.3, 8), c.toon((0.72, 0.24, 0.2)), (0, -0.4, 0))
    c.malha("Friso", q, c.cilindro(0.42, 0.42, 0.06, 8), c.toon(OURO), (0, -0.27, 0))
    c.malha("Pingente", q, c.octaedro(0.09, 0.34), c.luz((1.0, 0.45, 0.2), 0.8), (0, -0.7, 0))


def malho_nucleo(c, q):
    """Talhuno, o gigante em volta de um núcleo denso: malho de pedra com o núcleo aceso."""
    pedra, nucleo = (0.52, 0.48, 0.6), (0.78, 0.52, 1.0)
    haste(c, q, -0.95, 0.5, (0.42, 0.3, 0.26), 0.06)
    c.malha("Cabeca", q, c.caixa(0.96, 0.52, 0.46), c.toon(pedra), (0, 0.58, 0))
    for s in (-1, 1):
        c.malha("Face", q, c.caixa(0.16, 0.62, 0.56), c.toon((0.4, 0.36, 0.48)), (s * 0.46, 0.58, 0))
        c.malha("Lasca", q, c.octaedro(0.1, 0.3), c.toon((0.66, 0.62, 0.74)), (s * 0.24, 0.88, 0), (0, 0, s * -18))
    c.malha("Nucleo", q, c.cilindro(0.18, 0.18, 0.52, 6), c.luz(nucleo, 0.9, True), (0, 0.58, 0), (90, 0, 0))
    c.malha("NucleoAro", q, c.toro(0.18, 0.24, 20, 6), c.toon(OURO), (0, 0.58, 0.24), (90, 0, 0))


# (id, nome na placa, criatura, função)
CARTAS = [
    ("lamina_basalto", "Lâmina de Basalto", "Craguil", lamina_basalto),
    ("cutelo_brasal", "Cutelo Brasal", "Cindravil", cutelo_brasal),
    ("lamina_fluxo", "Lâmina de Fluxo", "Velamar", lamina_fluxo),
    ("sabre_siroco", "Sabre do Siroco", "Sirocal", sabre_siroco),
    ("broquel_cinza", "Broquel de Cinza", "Braseonte", broquel_cinza),
    ("concha_memoria", "Concha da Memória", "Nacarim", concha_memoria),
    ("selo_prismatico", "Selo Prismático", "Prismolito", selo_prismatico),
    ("talisma_duna", "Talismã da Duna", "Dunamonte", talisma_duna),
]
CRIATURAS = [
    ("garras_fumaca", "Garras de Fumaça", "Fumarel", garras_fumaca),
    ("espelho_horizonte", "Espelho do Horizonte", "Miralume", espelho_horizonte),
    ("arco_rasante", "Arco Rasante", "Aerisca", arco_rasante),
    ("tridente_mares", "Tridente das Marés", "Velamar", tridente_mares),
    ("malho_nucleo", "Malho do Núcleo", "Talhuno", malho_nucleo),
    ("lanca_serpe", "Lança da Serpe", "Cinzalar", lanca_serpe),
    ("ancora_abissal", "Âncora Abissal", "Abissarca", ancora_abissal),
    ("turibulo_ardente", "Turíbulo Ardente", "Pirocanto", turibulo_ardente),
]


if __name__ == "__main__":
    for id_, _nome, _criatura, funcao in CARTAS + CRIATURAS:
        c = Cena("".join(p.capitalize() for p in id_.split("_")))
        funcao(c, ".")
        c.salvar(PASTA + id_ + ".tscn")
