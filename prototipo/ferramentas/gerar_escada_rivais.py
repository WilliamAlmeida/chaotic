"""Gera o palco da tela Rivais (TelaRivais; production/planos/tela-rivais.md): a escada no céu e o degrau.

    python prototipo/ferramentas/gerar_escada_rivais.py

ATENÇÃO: regrava por cima as cenas degrau_rival, coroa e palco_rivais de cenas/ui/rivais/. Os rivais entram pelo
script (PalcoRivais): um degrau e uma BaseRival por rival da escada, quantos houver. Usa as peças do gerar_salao.py.
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_salao import (CIANO, METAL, OURO, SH_CEU, cristal_flutuante,  # noqa: E402
                         ilha_flutuante, particulas)
from tscn import Cena  # noqa: E402

PASTA = "res://cenas/ui/rivais/"
# Medidas (m) do degrau, iguais às de PalcoRivais.PASSO: um encosta no outro.
LARGURA, FUNDO, ALTO = 1.62, 2.1, 5.0


def degrau():
    """Um degrau: laje com friso dourado sobre um bloco alto de pedra. Topo em y = 0, frente para +Z. A Faixa muda de
    cor com a situação do rival."""
    c = Cena("DegrauRival")
    pedra, escura = c.toon((0.36, 0.36, 0.56)), c.toon((0.17, 0.17, 0.31))
    ouro = c.toon(OURO, contorno=False)
    c.malha("Laje", ".", c.caixa(LARGURA, 0.16, FUNDO), pedra, (0, -0.08, 0))
    c.malha("Friso", ".", c.caixa(LARGURA + 0.01, 0.05, FUNDO + 0.03), ouro, (0, -0.185, 0))
    c.malha("Bloco", ".", c.caixa(LARGURA, ALTO, FUNDO - 0.08), escura, (0, -0.21 - ALTO / 2, 0))
    for i in range(3):
        c.malha(f"Junta{i + 1}", ".", c.caixa(LARGURA + 0.01, 0.03, FUNDO - 0.06), c.toon(METAL, contorno=False),
                (0, -1.0 - 0.8 * i, 0))
    c.malha("Painel", ".", c.caixa(LARGURA * 0.62, 0.46, 0.04), c.toon(METAL), (0, -0.6, FUNDO / 2 - 0.03))
    c.no("Faixa", "MeshInstance3D", ".", (0, -0.6, FUNDO / 2), mesh=c.malha_res(c.caixa(LARGURA * 0.52, 0.09, 0.04)),
         cast_shadow=0)
    c.salvar(PASTA + "degrau_rival.tscn")


def coroa():
    """Coroa do título, para o osso da cabeça de uma FiguraDuelista (origem no pescoço; o rosto olha para -Z): banda
    larga, cinco pontas com esfera e uma pedra ciano na frente."""
    c = Cena("Coroa")
    ouro, escuro = c.toon(OURO), c.toon((0.78, 0.5, 0.16), contorno=False)
    q_ = c.quadro("Eixo", ".", (0, 0.385, 0.02), (-6, 0, 0))
    raio = 0.2
    c.malha("Banda", q_, c.cilindro(raio + 0.02, raio, 0.09, 20), ouro, sombra=False)
    c.malha("Friso", q_, c.cilindro(raio + 0.012, raio + 0.012, 0.025, 20), escuro, (0, -0.045, 0), sombra=False)
    for i in range(6):
        p = c.quadro(f"Ponta{i + 1}", q_, (0, 0, 0), (0, i * 60, 0))
        alto = 0.2 if i == 0 else 0.15
        c.malha("Lanca", p, c.prisma(0.17, alto, 0.035), ouro, (0, 0.04 + alto / 2, -raio), (-8, 0, 0), sombra=False)
        c.malha("Bola", p, c.esfera(0.026), ouro, (0, 0.055 + alto, -raio - 0.012), sombra=False)
    c.malha("Pedra", q_, c.octaedro(0.04, 0.11), c.luz(CIANO, 1.0), (0, 0.05, -raio - 0.03), sombra=False)
    c.salvar(PASTA + "coroa.tscn")


def palco():
    c = Cena("PalcoRivais", script="res://scripts/ui/rivais/palco_rivais.gd")
    rng = random.Random(61)
    ceu = c.sub("Sky", {"sky_material": c.sub("ShaderMaterial", {"shader": c.ext_res("Shader", SH_CEU)}),
                        "radiance_size": 1})
    c.no("Ambiente", "WorldEnvironment", ".", espacial=False, environment=c.sub("Environment", {
        "background_mode": 2, "sky": ceu, "ambient_light_source": 2, "ambient_light_color": (0.55, 0.55, 0.88, 1.0),
        "ambient_light_energy": 0.5, "reflected_light_source": 1, "tonemap_mode": 2, "glow_enabled": True,
        "glow_intensity": 0.45}))
    c.no("Sol", "DirectionalLight3D", ".", (0, 14, 0), (-38, 32, 0), light_color=(1.0, 0.9, 0.78, 1.0), light_energy=0.95,
         shadow_enabled=True, directional_shadow_mode=0, directional_shadow_max_distance=40.0)
    c.no("Camera", "Camera3D", ".", fov=30.0, current=True)
    c.no("Degraus", "Node3D", ".")
    # Anel de foco (ciano) em volta do pedestal do rival escolhido.
    anel = c.no("Anel", "Node3D", ".")
    c.malha("Aro", anel, c.toro(0.94, 0.99, 48, 6), c.luz((0.45, 0.95, 1.0), 1.0), (0, 0.03, 0), esc=(1, 0.6, 1),
            sombra=False)
    # Paisagem do Salão ao longe.
    longe = c.no("Longe", "Node3D", ".")
    for i, (x, y, z, esc, g) in enumerate(((66, -30, -150, 1.5, 20),)):
        ilha_flutuante(c, c.quadro(f"Ilha{i + 1}", longe, (x, y, z), (0, g, 0), esc), rng.random())
    for i, (x, y, z) in enumerate(((-5.0, 5.4, -12), (0.4, 6.6, -14))):
        cristal_flutuante(c, c.quadro(f"Cristal{i + 1}", longe, (x, y, z), (0, rng.uniform(0, 360), 0), 0.8), rng.random())
    particulas(c, "Poeira", ".", (0, 2.5, 1), 0.06, (1.0, 0.9, 0.7), perto=(1.0, 3.0), amount=70, lifetime=9.0,
               preprocess=9.0, emission_shape=3, emission_box_extents=(8, 3, 4), direction=(0, 1, 0), spread=180.0,
               gravity=(0, 0.03, 0), initial_velocity_min=0.05, initial_velocity_max=0.2)
    c.salvar(PASTA + "palco_rivais.tscn")


if __name__ == "__main__":
    degrau()
    coroa()
    palco()
