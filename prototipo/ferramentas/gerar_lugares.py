#!/usr/bin/env python3
"""Os lugares das histórias das regiões (design/conteudo/historia-completa.md, seção 6): as casas da Costa, a forja das
Encostas, a caravana das Dunas e a oficina da Colmeia.

    python prototipo/ferramentas/gerar_lugares.py     grava prototipo/cenas/mundo/lugares/*.tscn

Espaço local: origem no meio do lugar, no nível do piso; +Z é a frente, por onde se chega. O que muda com a história é
um nó próprio, que o script do lugar (scripts/mundo/historias/) mostra ou esconde. Paredes e móveis ficam na camada de
obstáculos; só pisos são terreno.
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_posto import CenaFosca, corpo, TERRENO, OBSTACULOS  # noqa: E402

PASTA = "res://cenas/mundo/lugares/"
SCRIPTS = "res://scripts/mundo/historias/"
MADEIRA, MADEIRA_ESC, TABUA = (0.45, 0.33, 0.23), (0.28, 0.2, 0.15), (0.56, 0.43, 0.3)
PALHA, PALHA_ESC = (0.74, 0.62, 0.36), (0.6, 0.48, 0.27)
OURO, FERRO = (0.95, 0.74, 0.34), (0.25, 0.25, 0.3)


def girado(x, z, g):
    a = math.radians(g)
    return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)


# --- Costa: três casas sobre estacas -------------------------------------------------------------------------------

def cabana(c, pai, x, z, giro, rng, tom):
    """Cabana de tábuas com a frente aberta e telhado de palha em quatro águas."""
    q = c.quadro("Cabana", pai, (x, 0, z), (0, giro, 0))
    for lado in (-1, 1):
        for i in range(5):
            c.malha("Tabua", q, c.caixa(0.1, 0.42, 2.8), c.toon(rng.choice((MADEIRA, TABUA, MADEIRA))), (lado * 1.55, 0.25 + 0.43 * i, 0))
        for zz in (-1.4, 1.4):
            c.malha("Esteio", q, c.cilindro(0.09, 0.11, 2.5, 8), c.toon(MADEIRA_ESC), (lado * 1.6, 1.2, zz))
    for i in range(5):
        c.malha("Tabua", q, c.caixa(3.0, 0.42, 0.1), c.toon(rng.choice((MADEIRA, TABUA))), (0, 0.25 + 0.43 * i, -1.4))
    c.malha("Telhado", q, c.cilindro(0.12, 2.75, 1.5, 4), c.toon(PALHA), (0, 3.05, 0), (0, 45, 0))
    c.malha("Beiral", q, c.cilindro(2.7, 2.95, 0.22, 4), c.toon(PALHA_ESC), (0, 2.3, 0), (0, 45, 0))
    # Pano na entrada, na cor da casa, e a cama.
    c.malha("Pano", q, c.caixa(0.75, 1.5, 0.05), c.toon(tom), (-1.1, 1.45, 1.42), (0, 0, 2))
    c.malha("Esteira", q, c.caixa(1.0, 0.1, 1.9), c.toon(tom), (0.9, 0.06, -0.3))
    c.malha("Travesseiro", q, c.caixa(0.7, 0.14, 0.35), c.toon((0.92, 0.9, 0.84)), (0.9, 0.16, -1.05))
    formas = []
    for lx, lz, tx, tz in ((-1.55, 0, 0.2, 2.8), (1.55, 0, 0.2, 2.8), (0, -1.4, 3.1, 0.2)):
        gx, gz = girado(lx, lz, giro)
        formas.append(((tx, 2.4, tz), (x + gx, 1.2, z + gz), (0, giro, 0)))
    return formas


def costa():
    c = CenaFosca("CasasDaCosta", script=SCRIPTS + "casas_costa.gd")
    rng = random.Random(12)
    AGUA, CORAL, AREIA = (0.3, 0.62, 0.85), (0.9, 0.52, 0.45), (0.9, 0.8, 0.6)
    # Tablado em T: a praça da mesa na frente e as casas em volta.
    for i in range(24):
        x = -6.9 + 0.6 * i
        c.malha("Tabua", ".", c.caixa(0.57, 0.09, 9.4), c.toon(rng.choice((TABUA, MADEIRA, TABUA)), contorno=False), (round(x, 2), -0.045, -1.7), sombra=False)
    c.malha("Borda", ".", c.caixa(14.5, 0.2, 0.18), c.toon(MADEIRA_ESC), (0, -0.12, 3.02))
    c.malha("Borda", ".", c.caixa(14.5, 0.2, 0.18), c.toon(MADEIRA_ESC), (0, -0.12, -6.42))
    for x in (-6.8, -2.3, 2.3, 6.8):
        for z in (-6.0, -1.6, 2.7):
            c.malha("Estaca", ".", c.cilindro(0.16, 0.2, 3.4, 8), c.toon(MADEIRA_ESC), (x, -1.75, z))
    c.malha("Rampa", ".", c.caixa(3.0, 0.14, 4.6), c.toon(TABUA), (0, -0.64, 5.15), (16, 0, 0))
    corpo(c, "Piso", TERRENO, [((14.4, 0.5, 9.4), (0, -0.25, -1.7), (0, 0, 0)), ((3.0, 0.2, 4.7), (0, -0.67, 5.15), (16, 0, 0))])
    casas = c.no("Casas", "Node3D", ".")
    formas = cabana(c, casas, -4.9, -2.2, 35, rng, CORAL) + cabana(c, casas, 4.9, -2.2, -35, rng, AGUA) + cabana(c, casas, 0, -4.6, 0, rng, AREIA)
    corpo(c, "CorpoCasas", OBSTACULOS, formas)
    # A mesa posta há três dias: seis pratos, seis almofadas, comida que virou areia.
    m = c.no("Mesa", "Node3D", ".", (-0.3, 0, 0.75))
    c.malha("Tampo", m, c.caixa(3.3, 0.1, 1.1), c.toon(TABUA), (0, 0.46, 0))
    c.malha("Toalha", m, c.caixa(1.1, 0.02, 1.14), c.toon(AGUA), (0, 0.52, 0))
    for x in (-1.4, 1.4):
        c.malha("Pe", m, c.caixa(0.16, 0.42, 0.9), c.toon(MADEIRA_ESC), (x, 0.21, 0))
    for i in range(6):
        x, z = -1.1 + 1.1 * (i % 3), 0.33 * (1 if i < 3 else -1)
        c.malha("Prato", m, c.cilindro(0.18, 0.11, 0.07, 14), c.toon((0.93, 0.9, 0.86)), (x, 0.56, z))
        c.malha("Areia", m, c.cilindro(0.02, 0.13, 0.08, 10), c.toon(AREIA, contorno=False), (x, 0.61, z), sombra=False)
        c.malha("Almofada", m, c.cilindro(0.3, 0.33, 0.16, 12), c.toon((CORAL, AGUA, AREIA)[i % 3]), (x, 0.08, 0.95 * (1 if i < 3 else -1)))
    c.malha("Jarro", m, c.cilindro(0.08, 0.14, 0.34, 10), c.toon(CORAL), (0.05, 0.69, 0))
    corpo(c, "CorpoMesa", OBSTACULOS, [((3.3, 0.6, 1.1), (-0.3, 0.3, 0.75), (0, 0, 0))])
    # A concha, num pedestal na beira: é ela que guarda a voz.
    p = c.no("Concha", "Node3D", ".", (5.6, 0, 1.7))
    c.malha("Pedestal", p, c.cilindro(0.3, 0.42, 0.62, 8), c.toon((0.55, 0.57, 0.56)), (0, 0.31, 0))
    for i in range(7):
        a, r = i * 0.75, 0.3 - 0.036 * i
        c.malha("Volta", p, c.esfera(r, r * 1.7, seg=12, aneis=7), c.toon((0.96, 0.8 - 0.03 * i, 0.72)), (round(0.17 * math.cos(a) * (1 - i / 8), 3), round(0.86 + 0.085 * i, 3), round(0.17 * math.sin(a) * (1 - i / 8), 3)))
    c.malha("Boca", p, c.esfera(0.17, 0.3, seg=12, aneis=6), c.toon((0.85, 0.45, 0.42), contorno=False), (-0.14, 0.88, 0.2), sombra=False)
    brilho = c.no("Brilho", "Node3D", p, (0, 1.0, 0), visible=False)
    c.malha("Halo", brilho, c.toro(0.42, 0.46, 28, 6), c.luz((0.6, 0.92, 1.0), 1.6), (0, 0, 0), sombra=False)
    c.malha("Halo", brilho, c.toro(0.58, 0.605, 28, 6), c.luz((0.6, 0.92, 1.0), 1.0), (0, 0.18, 0), sombra=False)
    c.no("Luz", "OmniLight3D", brilho, (0, 0.4, 0), light_color=(0.6, 0.9, 1.0, 1.0), light_energy=0.6, omni_range=5.0)
    corpo(c, "CorpoConcha", OBSTACULOS, [((0.8, 1.3, 0.8), (5.6, 0.65, 1.7), (0, 0, 0))])
    # O barco pronto para sair, ao lado do tablado.
    b = c.no("Barco", "Node3D", ".", (-9.4, -0.62, 0.2), (0, 8, 0))
    for lado in (-1, 1):
        for y, x, r in ((0.1, 0.72, 28), (0.4, 0.95, 14)):
            c.malha("Casco", b, c.caixa(0.1, 0.42, 3.6), c.toon(MADEIRA if y > 0.2 else MADEIRA_ESC), (lado * x, y, 0), (0, 0, -lado * r))
            for ponta in (-1, 1):
                c.malha("Proa", b, c.caixa(0.1, 0.42, 1.25), c.toon(MADEIRA if y > 0.2 else MADEIRA_ESC), (lado * x * 0.54, y + 0.08, ponta * 2.2), (0, -lado * ponta * 42, -lado * r))
    c.malha("Fundo", b, c.caixa(1.35, 0.1, 4.4), c.toon(MADEIRA_ESC), (0, -0.08, 0))
    c.malha("Banco", b, c.caixa(1.8, 0.08, 0.35), c.toon(TABUA), (0, 0.42, 1.2))
    c.malha("Cobertas", b, c.caixa(1.2, 0.18, 1.8), c.toon(CORAL), (0, 0.06, -0.6))
    c.malha("Mastro", b, c.cilindro(0.05, 0.07, 3.0, 8), c.toon(MADEIRA_ESC), (0, 1.5, 1.7))
    c.malha("Vela", b, c.cilindro(0.13, 0.13, 1.7, 8), c.toon((0.92, 0.9, 0.84)), (0, 2.4, 1.7), (0, 0, 78))
    for x in (-0.45, 0.45):
        c.malha("Remo", b, c.caixa(0.07, 0.05, 2.6), c.toon(TABUA), (x, 0.5, 0.5), (4, x * 20, 0))
    corpo(c, "CorpoBarco", OBSTACULOS, [((2.2, 0.9, 5.2), (-9.4, -0.5, 0.2), (0, 8, 0))])
    # Lanternas de vidro nos cantos.
    for x, z in ((-7.0, 2.9), (7.0, 2.9), (-1.7, 7.0), (1.7, 7.0)):
        y = 0 if z < 5 else -1.15
        c.malha("Poste", ".", c.cilindro(0.06, 0.08, 2.0, 8), c.toon(MADEIRA_ESC), (x, y + 0.9, z))
        c.malha("Lanterna", ".", c.cilindro(0.14, 0.1, 0.28, 8), c.toon((0.55, 0.75, 0.78)), (x, y + 2.0, z))
    # O farol aceso, depois da lembrança: o script põe este facho no lugar certo do mundo.
    f = c.no("Facho", "Node3D", ".", visible=False)
    c.malha("Lampada", f, c.esfera(2.2, 4.4, seg=14, aneis=8), c.luz((1.0, 0.93, 0.7), 2.4), (0, 0, 0), sombra=False)
    c.salvar(PASTA + "casas_costa.tscn")


# --- Encostas: a forja ----------------------------------------------------------------------------------------------

def forja():
    c = CenaFosca("ForjaDoCla", script=SCRIPTS + "forja_cla.gd")
    rng = random.Random(7)
    BASALTO, BASALTO_CL, TIJOLO, VERMELHO, BRASA = (0.25, 0.22, 0.25), (0.36, 0.32, 0.34), (0.45, 0.25, 0.2), (0.75, 0.28, 0.2), (1.0, 0.45, 0.15)
    # Piso de lajes hexagonais.
    for i in range(-4, 5):
        for j in range(-4, 5):
            x, z = i * 1.5 + (j % 2) * 0.75, j * 1.3
            if x * x + z * z < 33:
                c.malha("Laje", ".", c.cilindro(0.82, 0.86, 0.5, 6), c.toon(rng.choice((BASALTO, BASALTO_CL, BASALTO))), (x, round(-0.25 + rng.uniform(-0.02, 0.02), 3), z), (0, 30, 0), sombra=False)
    corpo(c, "Piso", TERRENO, [((9.4, 0.5, 9.4), (0, -0.25, 0), (0, 0, 0)), ((9.4, 0.5, 9.4), (0, -0.25, 0), (0, 45, 0))])
    # A fornalha: boca em arco, chaminé e uma coifa de cobre.
    f = c.no("Fornalha", "Node3D", ".", (0, 0, -3.9))
    for x in (-1.0, 1.0):
        c.malha("Lado", f, c.caixa(0.7, 1.7, 1.5), c.toon(TIJOLO), (x, 0.85, 0))
    c.malha("Topo", f, c.caixa(2.9, 0.6, 1.6), c.toon(BASALTO_CL), (0, 1.95, 0))
    c.malha("Fundo", f, c.caixa(1.4, 1.7, 0.3), c.toon((0.1, 0.07, 0.08), contorno=False), (0, 0.85, -0.6), sombra=False)
    c.malha("Coifa", f, c.cilindro(0.5, 1.25, 0.9, 6), c.toon((0.72, 0.44, 0.28)), (0, 2.7, -0.1))
    c.malha("Chamine", f, c.cilindro(0.4, 0.5, 2.6, 6), c.toon(BASALTO), (0, 4.2, -0.1))
    c.malha("Cinza", f, c.esfera(0.55, 0.5, seg=10, aneis=5), c.toon((0.42, 0.4, 0.42)), (0, 0.05, 0.1))
    corpo(c, "CorpoFornalha", OBSTACULOS, [((3.0, 5.0, 1.7), (0, 2.5, -3.9), (0, 0, 0))])
    # Bigorna, martelo e o balde.
    b = c.no("Bigorna", "Node3D", ".", (1.9, 0, -1.7), (0, 25, 0))
    c.malha("Cepo", b, c.cilindro(0.36, 0.42, 0.55, 9), c.toon(MADEIRA_ESC), (0, 0.27, 0))
    c.malha("Corpo", b, c.caixa(0.34, 0.2, 0.3), c.toon(FERRO), (0, 0.65, 0))
    c.malha("Mesa", b, c.caixa(0.8, 0.16, 0.34), c.toon(FERRO), (0, 0.82, 0))
    c.malha("Bico", b, c.cilindro(0.02, 0.15, 0.42, 8), c.toon(FERRO), (-0.58, 0.83, 0), (0, 0, 90))
    c.malha("Cabo", b, c.cilindro(0.03, 0.03, 0.6, 6), c.toon(MADEIRA), (0.1, 0.94, 0.05), (90, 30, 0))
    c.malha("Cabeca", b, c.caixa(0.3, 0.13, 0.14), c.toon(FERRO), (0.23, 0.97, 0.27), (0, 30, 0))
    corpo(c, "CorpoBigorna", OBSTACULOS, [((1.0, 1.0, 0.7), (1.9, 0.5, -1.7), (0, 25, 0))])
    # O varal das lâminas: sete ganchos, sete lâminas, sete nomes. A sétima fica um pouco separada.
    v = c.no("Varal", "Node3D", ".", (-3.6, 0, -1.3), (0, 58, 0))
    for x in (-1.9, 1.9):
        c.malha("Esteio", v, c.cilindro(0.09, 0.12, 2.5, 6), c.toon(MADEIRA_ESC), (x, 1.25, 0))
    c.malha("Trave", v, c.caixa(4.1, 0.14, 0.16), c.toon(MADEIRA), (0, 2.35, 0))
    formas = ((0.14, 1.15), (0.1, 1.3), (0.2, 0.95), (0.13, 1.2), (0.17, 1.05), (0.11, 1.25), (0.12, 1.1))
    for i, (larg, comp) in enumerate(formas):
        setima = i == 6
        x = -1.6 + 0.47 * i + (0.28 if setima else 0)
        pai = c.no("Setima", "Node3D", v, (x, 0, 0)) if setima else v
        dx = 0 if setima else x
        metal = (0.55, 0.85, 0.8) if setima else ((0.72, 0.74, 0.78), (0.62, 0.62, 0.68))[i % 2]
        c.malha("Corda", pai, c.cilindro(0.012, 0.012, 0.22, 4), c.toon(PALHA), (dx, 2.2, 0.0))
        c.malha("Punho", pai, c.cilindro(0.045, 0.045, 0.3, 6), c.toon(VERMELHO if not setima else (0.2, 0.42, 0.45)), (dx, 1.98, 0))
        c.malha("Guarda", pai, c.caixa(larg * 2.2, 0.06, 0.09), c.toon(OURO), (dx, 1.81, 0))
        c.malha("Lamina", pai, c.caixa(larg, comp, 0.035), c.toon(metal), (dx, 1.79 - comp / 2, 0))
        c.malha("Ponta", pai, c.caixa(larg * 0.7, larg * 0.7, 0.034), c.toon(metal), (dx, 1.79 - comp, 0), (0, 0, 45))
        for k in range(3):
            c.malha("Nome", pai, c.caixa(larg * 0.42, 0.025, 0.042), c.toon((0.2, 0.18, 0.2), contorno=False), (dx, 1.6 - 0.07 * k, 0), sombra=False)
    br = c.no("BrilhoLamina", "Node3D", v, (1.5, 1.3, 0), visible=False)
    c.malha("Halo", br, c.caixa(0.2, 1.2, 0.05), c.luz((0.45, 1.0, 0.85), 1.5), (0, -0.05, -0.03), sombra=False)
    c.no("Luz", "OmniLight3D", br, (0, 0, 0.6), light_color=(0.5, 1.0, 0.85, 1.0), light_energy=0.6, omni_range=5.0)
    vx, vz = -3.6, -1.3
    corpo(c, "CorpoVaral", OBSTACULOS, [((4.1, 2.4, 0.35), (vx, 1.2, vz), (0, 58, 0))])
    # A roda do rito, na frente: sete assentos de pedra em volta de um fogo pequeno.
    r = c.no("Roda", "Node3D", ".", (0.6, 0, 1.6))
    c.malha("Fossa", r, c.toro(0.42, 0.62, 12, 6), c.toon(BASALTO_CL), (0, 0.04, 0))
    c.malha("Cinza", r, c.cilindro(0.44, 0.44, 0.04, 12), c.toon((0.42, 0.4, 0.42), contorno=False), (0, 0.02, 0), sombra=False)
    for i in range(7):
        a = math.radians(-90 + 51.4 * i)
        x, z = 2.55 * math.cos(a), 2.55 * math.sin(a)
        c.malha("Assento", r, c.cilindro(0.36, 0.42, 0.24, 7), c.toon((BASALTO_CL, TIJOLO)[i % 2]), (round(x, 3), 0.1, round(z, 3)), (0, i * 30, 0))
        if i != 3:
            c.malha("Pano", r, c.caixa(0.46, 0.03, 0.46), c.toon(VERMELHO), (round(x, 3), 0.235, round(z, 3)), (0, i * 40, 0), sombra=False)
    fg = c.no("FogoRito", "Node3D", ".", (0.6, 0.05, 1.6), visible=False)
    for dx, l, alt in ((0, 0.9, 1.25), (0.2, 0.55, 0.8), (-0.21, 0.5, 0.72)):
        c.malha("Chama", fg, c.quad(l, alt), c.shader("res://shaders/salao_chama.gdshader"), (dx, alt * 0.42, 0.02 * dx), sombra=False)
    c.no("Luz", "OmniLight3D", fg, (0, 1.0, 0), light_color=(1.0, 0.6, 0.3, 1.0), light_energy=2.2, omni_range=10.0)
    br_ = c.no("BrasaFornalha", "Node3D", ".", (0, 0.35, -3.6), visible=False)
    c.malha("Brasa", br_, c.esfera(0.5, 0.5, seg=10, aneis=5), c.luz(BRASA, 1.6), (0, 0, 0), sombra=False)
    c.no("Luz", "OmniLight3D", br_, (0, 0.5, 0.6), light_color=(1.0, 0.5, 0.2, 1.0), light_energy=1.6, omni_range=5.0)
    # Estandartes gastos do Clã e pedras da borda.
    for x, g_ in ((-2.6, -12), (2.9, 10)):
        c.malha("Mastro", ".", c.cilindro(0.06, 0.08, 3.4, 6), c.toon(MADEIRA_ESC), (x, 1.7, -4.2))
        c.malha("Bandeira", ".", c.caixa(0.85, 1.5, 0.04), c.toon(VERMELHO), (x, 2.4, -4.12), (0, g_, 0))
        c.malha("Losango", ".", c.caixa(0.32, 0.32, 0.06), c.toon(OURO), (x, 2.5, -4.1), (0, g_, 45))
    corpo(c, "CorpoMastros", OBSTACULOS, [((0.3, 3.4, 0.3), (x, 1.7, -4.2), (0, 0, 0)) for x in (-2.6, 2.9)])
    c.salvar(PASTA + "forja_cla.tscn")


# --- Dunas: a caravana ----------------------------------------------------------------------------------------------

def tenda(c, pai, x, z, giro, tom, tam=1.0):
    q = c.quadro("Tenda", pai, (x, 0, z), (0, giro, 0), tam)
    for lado in (-1, 1):
        c.malha("Lona", q, c.caixa(0.08, 2.55, 3.0), c.toon(tom), (lado * 0.86, 1.06, 0), (0, 0, lado * 38))
        c.malha("Faixa", q, c.caixa(0.09, 0.3, 3.04), c.toon((0.93, 0.86, 0.7)), (lado * 1.32, 0.48, 0), (0, 0, lado * 38))
        c.malha("Aba", q, c.caixa(0.75, 1.5, 0.05), c.toon(tuple(v * 0.8 for v in tom)), (lado * 0.95, 0.72, 1.45), (0, -lado * 40, lado * 22))
    c.malha("Fundo", q, c.caixa(1.7, 1.3, 0.06), c.toon(tuple(v * 0.75 for v in tom)), (0, 0.62, -1.4))
    c.malha("Cumeeira", q, c.cilindro(0.05, 0.05, 3.5, 6), c.toon(MADEIRA_ESC), (0, 2.1, 0), (90, 0, 0))
    c.malha("Tapete", q, c.caixa(1.9, 0.05, 2.7), c.toon((0.55, 0.28, 0.3)), (0, 0.02, 0.1))
    c.malha("Cama", q, c.caixa(0.8, 0.16, 1.7), c.toon((0.86, 0.75, 0.55)), (0.35, 0.1, -0.4))
    return [((3.0 * tam, 2.0 * tam, 3.0 * tam), (x, 1.0 * tam, z), (0, giro, 0))]


def carga(c, pai):
    """A carga da caravana: dois alforjes, tapetes enrolados e o vidro que guarda a lembrança."""
    for lado in (-1, 1):
        c.malha("Alforje", pai, c.caixa(0.34, 0.6, 0.85), c.toon((0.6, 0.36, 0.25)), (lado * 0.62, 0.0, 0), (0, 0, lado * 8))
        c.malha("Tampa", pai, c.caixa(0.38, 0.12, 0.89), c.toon((0.45, 0.26, 0.2)), (lado * 0.6, 0.31, 0), (0, 0, lado * 8))
        c.malha("Fivela", pai, c.caixa(0.05, 0.14, 0.14), c.toon(OURO), (lado * 0.81, 0.18, 0), (0, 0, lado * 8))
    c.malha("Manta", pai, c.caixa(1.1, 0.1, 1.0), c.toon((0.75, 0.3, 0.32)), (0, 0.36, 0))
    for x, z, tom in ((-0.28, 0, (0.85, 0.62, 0.35)), (0.28, 0, (0.35, 0.5, 0.62)), (0, 0, (0.88, 0.8, 0.62))):
        c.malha("Rolo", pai, c.cilindro(0.19, 0.19, 1.25, 10), c.toon(tom), (x, 0.56 + (0.3 if x == 0 else 0), z), (90, 0, 0))
    c.malha("Panela", pai, c.cilindro(0.2, 0.15, 0.2, 10), c.toon(FERRO), (0.1, 0.32, 0.66), (70, 0, 0))


def caravana():
    c = CenaFosca("CaravanaDasDunas", script=SCRIPTS + "caravana_dunas.gd")
    t = c.no("Tendas", "Node3D", ".")
    formas = tenda(c, t, -4.6, -1.6, 38, (0.8, 0.5, 0.3)) + tenda(c, t, 0.2, -4.2, 0, (0.45, 0.55, 0.62), 1.1) + tenda(c, t, 4.7, -1.4, -42, (0.72, 0.38, 0.36))
    corpo(c, "CorpoTendas", OBSTACULOS, formas)
    # A fogueira apagada no meio, com o círculo de almofadas.
    f = c.no("Fogueira", "Node3D", ".", (0, 0, 0.4))
    for i in range(9):
        a = math.radians(40 * i)
        c.malha("Pedra", f, c.esfera(0.19, 0.27, seg=7, aneis=4), c.toon(((0.62, 0.55, 0.45), (0.52, 0.45, 0.38))[i % 2]), (round(0.62 * math.cos(a), 3), 0.06, round(0.62 * math.sin(a), 3)))
    for g_ in (20, 80, 140):
        c.malha("Acha", f, c.cilindro(0.06, 0.07, 0.9, 6), c.toon((0.16, 0.12, 0.11)), (0, 0.1, 0), (0, g_, 84))
    for i in range(6):
        a = math.radians(60 * i + 20)
        c.malha("Almofada", f, c.caixa(0.62, 0.16, 0.62), c.toon(((0.75, 0.3, 0.32), (0.85, 0.62, 0.35), (0.35, 0.5, 0.62))[i % 3]), (round(1.75 * math.cos(a), 3), 0.07, round(1.75 * math.sin(a), 3)), (0, -60 * i, 0))
    fg = c.no("Fogo", "Node3D", ".", (0, 0.1, 0.4), visible=False)
    for dx, l, alt in ((0, 0.9, 1.2), (0.2, 0.55, 0.8), (-0.2, 0.5, 0.7)):
        c.malha("Chama", fg, c.quad(l, alt), c.shader("res://shaders/salao_chama.gdshader"), (dx, alt * 0.42, 0.02 * dx), sombra=False)
    c.no("Luz", "OmniLight3D", fg, (0, 1.0, 0), light_color=(1.0, 0.65, 0.35, 1.0), light_energy=2.4, omni_range=11.0)
    # Potes, um varal de panos e o poste com a biruta parada.
    for x, z, r in ((-2.2, -3.6, 0.3), (-1.8, -3.0, 0.22), (2.5, -3.4, 0.28)):
        c.malha("Pote", ".", c.esfera(r, r * 2.1, seg=10, aneis=6), c.toon((0.72, 0.46, 0.32)), (x, r * 0.9, z))
        c.malha("Gargalo", ".", c.cilindro(r * 0.45, r * 0.4, 0.14, 10), c.toon((0.6, 0.38, 0.28)), (x, r * 1.95, z))
    # A carga no chão, depois que alguém a tira das costas do Dunamonte, com o vidro ao lado.
    q = c.no("CargaNoChao", "Node3D", ".", (2.6, 0.3, 3.4), (0, 30, 6), visible=False)
    carga(c, q)
    v = c.no("Vidro", "Node3D", ".", (1.5, 0.28, 3.9), visible=False)
    c.malha("Corpo", v, c.cilindro(0.15, 0.17, 0.42, 12), c.luz((1.0, 0.82, 0.5), 1.1), (0, 0, 0), sombra=False)
    c.malha("Rolha", v, c.cilindro(0.09, 0.09, 0.1, 10), c.toon(MADEIRA), (0, 0.26, 0))
    c.malha("Anel", v, c.toro(0.16, 0.19, 16, 5), c.toon(OURO), (0, 0.18, 0))
    c.no("Luz", "OmniLight3D", v, (0, 0.4, 0), light_color=(1.0, 0.8, 0.5, 1.0), light_energy=0.7, omni_range=5.0)
    c.salvar(PASTA + "caravana_dunas.tscn")
    s = CenaFosca("CargaCaravana")
    carga(s, ".")
    s.salvar(PASTA + "carga_caravana.tscn")


# --- Colmeia: a parede raspada --------------------------------------------------------------------------------------

def oficina():
    c = CenaFosca("OficinaDaPedra", script=SCRIPTS + "oficina_pedra.gd")
    rng = random.Random(19)
    OCRE, OCRE_CL, OCRE_ESC, RISCO, ROXO = (0.4, 0.29, 0.2), (0.48, 0.36, 0.25), (0.3, 0.21, 0.15), (0.17, 0.11, 0.09), (0.6, 0.45, 0.85)
    p = c.no("Parede", "Node3D", ".")
    c.malha("Laje", p, c.caixa(8.4, 3.7, 0.6), c.toon(OCRE), (0, 1.75, 0))
    c.malha("Friso", p, c.caixa(8.8, 0.3, 0.8), c.toon(OCRE_CL), (0, 3.7, 0))
    c.malha("Base", p, c.caixa(8.8, 0.4, 0.85), c.toon(OCRE_ESC), (0, 0.1, 0))
    for x in (-4.4, 4.4):
        c.malha("Pilar", p, c.caixa(0.6, 4.1, 0.95), c.toon(OCRE_CL), (x, 1.95, 0))
        c.malha("Cristal", p, c.octaedro(0.16, 0.6), c.luz(ROXO, 0.8), (x, 4.3, 0), sombra=False)
    # Fileiras de nomes gravados: cada nome é uma sequência de traços. No meio, um retângulo raspado, mais claro.
    def nomes(pai, xs, mat, z):
        for x0, x1 in xs:
            for lin in range(9):
                y, x = 3.2 - 0.32 * lin, x0
                while x < x1 - 0.2:
                    larg = min(rng.uniform(0.24, 0.62), x1 - x)
                    c.malha("Nome", pai, c.caixa(round(larg, 2), 0.075, 0.03), mat, (round(x + larg / 2, 2), y, z), sombra=False)
                    x += larg + 0.16
    nomes(p, ((-3.9, -1.7), (1.7, 3.9)), c.toon(RISCO, contorno=False), 0.3)
    c.malha("Raspado", p, c.caixa(3.1, 3.0, 0.04), c.toon((0.5, 0.4, 0.3), contorno=False), (0, 1.92, 0.3), sombra=False)
    for i in range(34):
        c.malha("Raspa", p, c.caixa(round(rng.uniform(0.3, 0.8), 2), 0.035, 0.02), c.toon((0.42, 0.32, 0.24), contorno=False),
                (round(rng.uniform(-1.25, 1.25), 2), round(rng.uniform(0.6, 3.25), 2), 0.325), (0, 0, round(rng.uniform(-38, -18), 1)), sombra=False)
    corpo(c, "CorpoParede", OBSTACULOS, [((9.4, 4.1, 0.9), (0, 1.9, 0), (0, 0, 0))])
    # O que estava embaixo da raspagem, quando o Leitor lê: os mesmos traços, em luz.
    l = c.no("NomesLuz", "Node3D", ".", visible=False)
    nomes(l, ((-1.4, 1.4),), c.luz((0.85, 0.7, 1.0), 1.5), 0.335)
    c.no("Luz", "OmniLight3D", l, (0, 1.8, 1.4), light_color=(0.8, 0.65, 1.0, 1.0), light_energy=0.6, omni_range=6.0)
    # Bancada, blocos por acabar e a raspadeira largada.
    b = c.no("Bancada", "Node3D", ".", (-5.2, 0, 1.9), (0, 70, 0))
    c.malha("Tampo", b, c.caixa(2.2, 0.14, 0.9), c.toon(MADEIRA), (0, 0.86, 0))
    for x in (-0.9, 0.9):
        c.malha("Pe", b, c.caixa(0.16, 0.8, 0.8), c.toon(MADEIRA_ESC), (x, 0.4, 0))
    c.malha("Bloco", b, c.caixa(0.6, 0.45, 0.5), c.toon(OCRE_CL), (-0.5, 1.15, 0), (0, 14, 0))
    c.malha("Raspadeira", b, c.caixa(0.5, 0.05, 0.16), c.toon((0.72, 0.74, 0.78)), (0.45, 0.96, 0.1), (0, 25, 0))
    c.malha("Cabo", b, c.cilindro(0.04, 0.04, 0.35, 6), c.toon((0.6, 0.45, 0.85)), (0.82, 0.97, -0.07), (0, 25, 90))
    corpo(c, "CorpoBancada", OBSTACULOS, [((2.2, 1.1, 0.9), (-5.2, 0.55, 1.9), (0, 70, 0))])
    for x, z, a, g_ in ((5.3, 1.4, 0.8, 12), (5.0, 2.4, 0.55, 40), (5.5, 1.5, 0.45, 60)):
        y = a / 2 + (0.8 if a < 0.5 else 0)
        c.malha("Bloco", ".", c.caixa(a * 1.3, a, a), c.toon(OCRE_CL if a < 0.6 else OCRE), (x, y, z), (0, g_, 0))
    corpo(c, "CorpoBlocos", OBSTACULOS, [((1.5, 1.2, 1.9), (5.3, 0.6, 1.8), (0, 20, 0))])
    c.salvar(PASTA + "oficina_pedra.tscn")


if __name__ == "__main__":
    costa()
    forja()
    caravana()
    oficina()
