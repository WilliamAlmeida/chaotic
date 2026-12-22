"""Gera as ilhas, o portal e a roda da tela "Para onde?" (MapaDestinos; production/planos/tela-para-onde.md).

    python prototipo/ferramentas/gerar_ilhas_mapa.py

ATENÇÃO: regrava por cima cenas/salao/ilhas/*.tscn e cenas/salao/roda_ilhas.tscn. Cada região é UMA função daqui e
UMA cena, com raio ~1 e o chão em y = 0. Região nova: escreva a função dela, gere, aponte a cena no campo `ilha` do
dados/regioes/<id>.tres e ponha o id em MapaDestinos.ORDEM. As outras não mudam. Usa as peças do gerar_salao.py.
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_salao import (CIANO, LUZ_QUENTE, MADEIRA, MADEIRA_ESC, METAL, OURO, PEDRA_ESC, SH_CEU, SH_FEIXE, SH_PORTAL, cos,  # noqa: E402
                         cristal, enfeite, particulas, sen)
from tscn import Cena, cor  # noqa: E402

PASTA = "res://cenas/salao/ilhas/"


def base(c, chao, borda, rocha, seed):
    """Pedaço de terra flutuante: chão, borda de terra e a rocha embaixo, com pedras soltas em volta."""
    rng = random.Random(seed)
    c.malha("Chao", ".", c.cilindro(1.0, 0.98, 0.1, 11), c.toon(chao), (0, -0.05, 0))
    c.malha("Borda", ".", c.cilindro(1.03, 0.92, 0.2, 11), c.toon(borda), (0, -0.19, 0))
    c.malha("Rocha", ".", c.cilindro(0.9, 0.42, 0.5, 9), c.toon(rocha), (0, -0.52, 0))
    esc = tuple(v * 0.78 for v in rocha)
    c.malha("RochaBaixo", ".", c.cilindro(0.46, 0.0, 0.62, 7), c.toon(esc), (0.05, -1.05, 0.03))
    for i in range(4):
        a = rng.uniform(0, 360)
        c.malha(f"Pedra{i + 1}", ".", c.cilindro(rng.uniform(0.07, 0.13), 0.02, rng.uniform(0.14, 0.24), 5),
                c.toon(esc), (1.12 * sen(a), rng.uniform(-0.75, -0.35), 1.12 * cos(a)))


def arvore(c, i, x, z, alt, copa=(0.24, 0.62, 0.36)):
    c.malha(f"Tronco{i}", ".", c.cilindro(0.03, 0.04, alt * 0.45, 6), c.toon(MADEIRA_ESC, contorno=False),
            (x, alt * 0.22, z))
    c.malha(f"CopaA{i}", ".", c.cilindro(0.0, alt * 0.36, alt * 0.55, 7), c.toon(copa), (x, alt * 0.62, z))
    c.malha(f"CopaB{i}", ".", c.cilindro(0.0, alt * 0.27, alt * 0.45, 7), c.toon(tuple(min(1, v * 1.15) for v in copa)),
            (x, alt * 0.92, z))


def bosque():
    c = Cena("IlhaBosque")
    base(c, (0.42, 0.78, 0.42), (0.5, 0.36, 0.26), (0.46, 0.4, 0.5), 1)
    for i, (x, z, alt) in enumerate(((-0.55, -0.4, 0.62), (-0.2, -0.68, 0.74), (0.3, -0.6, 0.6), (0.66, -0.25, 0.68),
                                     (-0.75, 0.08, 0.5), (0.68, 0.3, 0.46), (-0.5, 0.5, 0.42), (0.02, -0.32, 0.5))):
        arvore(c, i + 1, x, z, alt)
    c.malha("Lago", ".", c.cilindro(0.26, 0.26, 0.02, 16), c.toon((0.3, 0.68, 0.92), contorno=False), (0.2, 0.01, 0.35))
    c.malha("LagoAro", ".", c.toro(0.24, 0.29, 20, 6), c.toon((0.75, 0.8, 0.7), contorno=False), (0.2, 0.01, 0.35),
            esc=(1, 0.5, 1))
    for i, (x, z) in enumerate(((-0.15, 0.62), (-0.28, 0.1), (0.5, 0.62))):
        c.malha(f"Pe{i + 1}", ".", c.cilindro(0.02, 0.03, 0.1, 6), c.toon((0.92, 0.9, 0.82), contorno=False),
                (x, 0.05, z))
        c.malha(f"Cogumelo{i + 1}", ".", c.esfera(0.075, seg=8, aneis=4, hemi=True), c.luz((0.4, 0.95, 0.9), 0.6),
                (x, 0.1, z))
    c.salvar(PASTA + "bosque.tscn")


def cinzas():
    c = Cena("IlhaCinzas")
    basalto = (0.34, 0.22, 0.26)
    base(c, (0.42, 0.26, 0.27), (0.26, 0.16, 0.2), (0.3, 0.2, 0.26), 2)
    lava = c.luz((1.0, 0.45, 0.12), 1.0)
    c.malha("Vulcao", ".", c.cilindro(0.17, 0.6, 0.85, 9), c.toon(basalto), (0, 0.42, -0.18))
    c.malha("Boca", ".", c.cilindro(0.15, 0.15, 0.04, 9), lava, (0, 0.85, -0.18))
    for i, (a, comp) in enumerate(((10, 0.8), (-52, 0.6), (70, 0.55))):
        q_ = c.quadro(f"Rio{i + 1}", ".", (0, 0.85, -0.18), (0, a, 0))
        c.malha("Lava", q_, c.caixa(0.09, 0.03, comp), lava, (0, -comp * 0.44, 0.16 + comp * 0.27), (63, 0, 0))
    c.malha("Poca", ".", c.cilindro(0.2, 0.2, 0.02, 10), lava, (0.12, 0.012, 0.58))
    for i, (x, z, alt) in enumerate(((-0.68, 0.2, 0.42), (0.7, 0.08, 0.5), (-0.5, 0.55, 0.26), (0.55, 0.52, 0.24),
                                     (-0.62, -0.45, 0.4), (0.6, -0.5, 0.36))):
        c.malha(f"Agulha{i + 1}", ".", c.cilindro(0.0, 0.14, alt, 5), c.toon(basalto), (x, alt / 2, z))
    for i in range(3):
        f = enfeite(c, f"Fumaca{i + 1}", ".", (0.05 * (i - 1), 1.05 + i * 0.2, -0.18), giro=(0, 20 + i * 8, 0), amp=0.05,
                    periodo=3.0 + i, fase=i * 0.3)
        c.malha("Nuvem", f, c.esfera(0.13 + 0.045 * i, seg=8, aneis=4), c.toon((0.5, 0.36, 0.42)), (0.04 * i, 0, 0))
    c.salvar(PASTA + "cinzas.tscn")


def mares():
    c = Cena("IlhaMares")
    base(c, (0.24, 0.62, 0.88), (0.85, 0.74, 0.52), (0.36, 0.44, 0.58), 3)
    c.malha("Espuma", ".", c.toro(0.93, 1.0, 32, 6), c.luz((0.8, 0.97, 1.0), 0.5), (0, 0.0, 0), esc=(1, 0.4, 1))
    areia = c.toon((0.95, 0.83, 0.58))
    for i, (x, z, r) in enumerate(((0.35, -0.35, 0.42), (-0.5, 0.05, 0.3), (0.25, 0.55, 0.2))):
        c.malha(f"Areia{i + 1}", ".", c.cilindro(r * 0.85, r, 0.1, 10), areia, (x, 0.04, z))
        c.malha(f"Onda{i + 1}", ".", c.toro(r + 0.03, r + 0.07, 20, 6), c.luz((0.75, 0.95, 1.0), 0.4), (x, 0.005, z),
                esc=(1, 0.3, 1))
    branco, rubro = c.toon((0.94, 0.94, 0.96)), c.toon((0.88, 0.3, 0.28))
    for i in range(4):
        r = 0.15 - 0.02 * i
        c.malha(f"Farol{i + 1}", ".", c.cilindro(r - 0.02, r, 0.2, 10), rubro if i % 2 else branco,
                (0.38, 0.19 + 0.2 * i, -0.38))
    c.malha("FarolLuz", ".", c.cilindro(0.075, 0.075, 0.12, 8), c.luz(LUZ_QUENTE, 1.0), (0.38, 0.95, -0.38))
    c.malha("FarolTeto", ".", c.cilindro(0.0, 0.13, 0.12, 8), rubro, (0.38, 1.07, -0.38))
    for i, (x, z, alt) in enumerate(((-0.55, 0.0, 0.42), (-0.4, 0.16, 0.32), (0.28, 0.53, 0.3))):
        c.malha(f"Palmeira{i + 1}", ".", c.cilindro(0.022, 0.035, alt, 6), c.toon(MADEIRA), (x, 0.08 + alt / 2, z))
        for k in range(5):
            q_ = c.quadro(f"Folhas{i + 1}_{k}", ".", (x, 0.09 + alt, z), (0, k * 72, 0))
            c.malha("Folha", q_, c.caixa(0.07, 0.02, 0.24), c.toon((0.3, 0.72, 0.45)), (0, -0.02, 0.11), (24, 0, 0))
    barco = enfeite(c, "Barco", ".", (-0.2, 0.05, 0.62), (0, 60, 0), amp=0.015, periodo=2.6, balanco=(2, 0, 5))
    c.malha("Casco", barco, c.prisma(0.12, 0.09, 0.32), c.toon(MADEIRA), rot=(0, 0, 180))
    c.malha("Mastro", barco, c.cilindro(0.01, 0.01, 0.3, 5), c.toon(MADEIRA_ESC, contorno=False), (0, 0.16, 0))
    c.malha("Vela", barco, c.prisma(0.2, 0.24, 0.015), branco, (0, 0.18, 0.02), (0, 90, 0))
    c.salvar(PASTA + "mares.tscn")


def rocha():
    c = Cena("IlhaRocha")
    pedra = (0.54, 0.5, 0.64)
    base(c, (0.48, 0.44, 0.56), (0.38, 0.33, 0.46), (0.36, 0.32, 0.46), 4)
    rng = random.Random(9)
    for i, (x, z, alt) in enumerate(((-0.1, -0.5, 1.05), (0.16, -0.58, 0.82), (-0.34, -0.4, 0.74), (0.02, -0.26, 0.6),
                                     (0.38, -0.42, 0.55), (-0.58, -0.22, 0.46), (0.58, -0.2, 0.36), (-0.36, -0.14, 0.34),
                                     (0.26, -0.18, 0.4))):
        c.malha(f"Coluna{i + 1}", ".", c.cilindro(0.135, 0.145, alt, 6), c.toon(pedra), (x, alt / 2, z),
                (0, rng.uniform(0, 60), 0))
        c.malha(f"Topo{i + 1}", ".", c.cilindro(0.1, 0.1, 0.02, 6), c.toon((0.7, 0.66, 0.8), contorno=False),
                (x, alt + 0.01, z))
    roxo = c.luz((0.76, 0.46, 1.0), 0.85, contorno=True)
    for i, (x, z, alt, inc) in enumerate(((0.55, 0.25, 0.5, -16), (0.68, 0.12, 0.34, -30), (0.45, 0.36, 0.3, 14),
                                          (-0.6, 0.25, 0.42, 18), (-0.48, 0.38, 0.28, -10), (0.0, 0.12, 0.26, 6))):
        c.malha(f"Cristal{i + 1}", ".", c.octaedro(0.08, alt), roxo, (x, alt * 0.36, z), (0, 20 * i, inc))
    c.malha("BatenteA", ".", c.caixa(0.1, 0.36, 0.1), c.toon((0.66, 0.6, 0.62)), (-0.2, 0.18, 0.58))
    c.malha("BatenteB", ".", c.caixa(0.1, 0.36, 0.1), c.toon((0.66, 0.6, 0.62)), (0.16, 0.18, 0.62))
    c.malha("Lintel", ".", c.caixa(0.54, 0.09, 0.13), c.toon((0.74, 0.68, 0.68)), (-0.02, 0.4, 0.6), (0, -6, 0))
    c.salvar(PASTA + "rocha.tscn")


def dunas():
    c = Cena("IlhaDunas")
    base(c, (0.93, 0.7, 0.4), (0.8, 0.54, 0.3), (0.58, 0.4, 0.36), 5)
    # Dunas baixas e compridas, uma atrás da outra, mais claras as mais altas.
    for i, (x, z, r, giro, esc) in enumerate((
            (-0.28, -0.6, 0.5, 8, (1.25, 0.72, 0.5)), (0.42, -0.5, 0.42, -14, (1.2, 0.6, 0.5)),
            (0.08, -0.3, 0.5, 4, (1.4, 0.3, 0.42)), (-0.62, -0.14, 0.32, 24, (1.05, 0.42, 0.55)),
            (0.7, 0.0, 0.26, -40, (1.2, 0.42, 0.55)), (-0.5, 0.62, 0.26, -30, (1.2, 0.3, 0.5)))):
        claro = 1.0 if i < 2 else 0.95
        c.malha(f"Duna{i + 1}", ".", c.esfera(r, seg=14, aneis=7), c.toon((1.0 * claro, 0.85 * claro, 0.55 * claro)),
                (x, -0.02, z), (0, giro, 0), esc)
    # Ossada meio enterrada: as costelas são arcos (aros de pé, com a metade de baixo dentro da areia).
    osso = c.toon((0.97, 0.94, 0.86))
    ossada = c.quadro("Ossada", ".", (0.06, 0.0, 0.2), (0, 22, 0))
    for i, r in enumerate((0.15, 0.21, 0.25, 0.26, 0.23, 0.17)):
        c.malha(f"Costela{i + 1}", ossada, c.toro(r - 0.022, r + 0.022, 20, 6), osso, (-0.26 + 0.135 * i, 0.02, 0),
                (0, 0, 90 - 7 + 3 * i))
    for i in range(7):
        x = -0.36 + 0.14 * i
        c.malha(f"Vertebra{i + 1}", ossada, c.caixa(0.09, 0.075, 0.075), osso,
                (x, 0.2 + 0.1 * cos((i - 3) * 26), 0), (0, 0, (3 - i) * 9))
    for i in range(4):
        c.malha(f"Cauda{i + 1}", ossada, c.caixa(0.085, 0.06 - 0.01 * i, 0.06 - 0.01 * i), osso,
                (0.6 + 0.1 * i, 0.15 - 0.045 * i, 0.03 * i), (0, -14 * i, -22))
    c.malha("Cranio", ossada, c.esfera(0.14, seg=10, aneis=5), osso, (-0.56, 0.13, 0), esc=(1.15, 0.85, 0.9))
    c.malha("Focinho", ossada, c.caixa(0.2, 0.1, 0.15), osso, (-0.72, 0.08, 0), (0, 0, 12))
    for lado in (-1, 1):
        c.malha("Olho", ossada, c.esfera(0.035, seg=8, aneis=4), c.toon((0.3, 0.2, 0.2), contorno=False),
                (-0.61, 0.17, lado * 0.105))
        c.malha("Chifre", ossada, c.cilindro(0.0, 0.035, 0.24, 6), osso, (-0.46, 0.27, lado * 0.09), (lado * 24, 0, -38))
    turq = c.luz((0.45, 1.0, 0.92), 0.85, contorno=True)
    for i, (x, z, alt, inc) in enumerate(((0.62, 0.5, 0.56, -14), (0.76, 0.38, 0.34, -30), (0.5, 0.62, 0.28, 12),
                                          (-0.72, 0.36, 0.36, 16), (0.8, -0.34, 0.4, -10))):
        c.malha(f"Cristal{i + 1}", ".", c.octaedro(0.085, alt), turq, (x, alt * 0.36, z), (0, 30 * i, inc))
    verde = c.toon((0.36, 0.66, 0.4))
    c.malha("Cacto", ".", c.cilindro(0.05, 0.06, 0.4, 8), verde, (-0.78, 0.2, -0.36))
    c.malha("CactoBraco", ".", c.caixa(0.16, 0.05, 0.05), verde, (-0.7, 0.2, -0.36))
    c.malha("CactoPonta", ".", c.cilindro(0.035, 0.035, 0.15, 8), verde, (-0.63, 0.26, -0.36))
    c.salvar(PASTA + "dunas.tscn")


def portal():
    """A bacia do Observatório vista de perto: aro de pedra com runas e o redemoinho deitado."""
    c = Cena("PortalMesa")
    pedra, metal, ouro = c.toon(PEDRA_ESC), c.toon(METAL), c.toon(OURO, contorno=False)
    c.malha("Bacia", ".", c.cilindro(1.62, 0.9, 0.5, 24), metal, (0, -0.28, 0))
    c.malha("Fundo", ".", c.cilindro(0.9, 0.3, 0.5, 12), pedra, (0, -0.76, 0))
    c.malha("Aro", ".", c.toro(1.36, 1.72, 48, 8), pedra, esc=(1, 0.8, 1))
    c.malha("AroLuz", ".", c.toro(1.3, 1.39, 48, 6), c.luz(CIANO), (0, 0.04, 0))
    c.malha("Redemoinho", ".", c.quad(2.72, 2.72), c.shader(SH_PORTAL, energia=1.15), (0, 0.03, 0), (-90, 0, 0),
            sombra=False)
    for i in range(16):
        a = i * 22.5
        c.malha(f"Runa{i + 1}", ".", c.caixa(0.06, 0.03, 0.17), c.luz(CIANO), (1.54 * sen(a), 0.145, 1.54 * cos(a)),
                (0, a, 0))
    for i in range(4):
        a = i * 90 + 45
        c.malha(f"Garra{i + 1}", ".", c.caixa(0.3, 0.42, 0.24), ouro, (1.66 * sen(a), -0.08, 1.66 * cos(a)), (0, a, 0))
    c.malha("Feixe", ".", c.cilindro(1.25, 1.1, 1.5, 32, tampas=False),
            c.shader(SH_FEIXE, cor=cor(CIANO), altura=1.5, intensidade=0.32), (0, 0.8, 0), sombra=False)
    for i in range(6):
        a = i * 60
        cristal(c, f"Lasca{i + 1}", ".", 0.05, 0.18, CIANO, (0.7 * sen(a), 0.55 + 0.14 * (i % 3), 0.7 * cos(a)), fase=i / 6,
                amp=0.12, giro=0.2, periodo=3.2)
    c.salvar(PASTA + "portal.tscn")


def roda():
    """O mundo 3D da tela (RodaIlhas): céu do Salão, sol, câmera, o portal no meio, o anel da ilha escolhida e a poeira
    de luz. As ilhas e os fios de luz entram pelo script."""
    c = Cena("RodaIlhas", script="res://scripts/salao/roda_ilhas.gd")
    ceu = c.sub("Sky", {"sky_material": c.sub("ShaderMaterial", {"shader": c.ext_res("Shader", SH_CEU)}),
                        "radiance_size": 1})
    c.no("Ambiente", "WorldEnvironment", ".", espacial=False, environment=c.sub("Environment", {
        "background_mode": 2, "sky": ceu, "ambient_light_source": 2, "ambient_light_color": (0.5, 0.52, 0.88, 1.0),
        "ambient_light_energy": 0.42, "reflected_light_source": 1, "tonemap_mode": 2, "glow_enabled": True,
        "glow_intensity": 0.45}))
    c.no("Sol", "DirectionalLight3D", ".", (0, 14, 0), (-48, -35, 0), light_color=(1.0, 0.9, 0.78, 1.0),
         light_energy=0.9)
    c.no("Camera", "Camera3D", ".", fov=40.0, current=True)
    c.no("Portal", "Node3D", ".", esc=0.8, inst=PASTA + "portal.tscn")
    anel = c.no("Anel", "Node3D", ".")
    c.malha("Aro", anel, c.toro(1.1, 1.16, 56, 6), c.luz((0.45, 0.95, 1.0), 1.0), sombra=False)
    c.malha("AroFino", anel, c.toro(1.22, 1.24, 56, 6), c.luz((0.45, 0.95, 1.0), 1.0), sombra=False)
    c.no("Ilhas", "Node3D", ".")
    particulas(c, "Poeira", ".", (0, 0, 0), 0.07, (0.7, 0.92, 1.0), perto=(1.0, 3.0), amount=80, lifetime=9.0,
               preprocess=9.0, emission_shape=3, emission_box_extents=(9, 3, 7), direction=(0, 1, 0), spread=180.0,
               gravity=(0, 0.03, 0), initial_velocity_min=0.05, initial_velocity_max=0.2)
    c.salvar("res://cenas/salao/roda_ilhas.tscn")


if __name__ == "__main__":
    for f in (bosque, cinzas, mares, rocha, dunas, portal, roda):
        f()
