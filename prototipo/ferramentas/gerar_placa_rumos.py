"""Gera cenas/mundo/placa_rumos.tscn: a placa de madeira com quatro setas na Clareira do Bosque, uma para cada região
vizinha (RegrasOrientacao; pedido de 2026-12-23).

    python prototipo/ferramentas/gerar_placa_rumos.py

ATENÇÃO: regrava a cena por cima. A cena fica sem giro no mundo: cada seta aponta para o lado de verdade (Norte = -Z,
Leste = +X). Quem a põe no mundo é ferramentas/mundo_gerar_cena.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tscn import Cena, q  # noqa: E402

MADEIRA, MADEIRA_ESC = (0.56, 0.38, 0.23), (0.36, 0.24, 0.16)
FONTE = "res://fontes/Exo2-Bold.woff2"
OBSTACULOS = 8
# Texto, giro em Y que leva o +X da tábua para o lado certo, altura e cor da ponta (cor_destaque da região).
SETAS = [("Encostas de Cinza", 90, 2.62, (1.0, 0.55, 0.32)), ("Mar de Dunas", 0, 2.2, (1.0, 0.84, 0.46)),
         ("Costa das Marés", -90, 1.78, (0.5, 0.86, 1.0)), ("Colmeia de Rocha", 180, 1.36, (0.82, 0.7, 1.0))]
LARGO, ALTO, FUNDO = 1.7, 0.34, 0.09


def main():
    c = Cena("PlacaRumos")
    c.malha("Poste", ".", c.cilindro(0.09, 0.12, 3.1, 8), c.toon(MADEIRA_ESC), (0, 1.45, 0))
    c.malha("Topo", ".", c.cilindro(0.0, 0.17, 0.2, 8), c.toon(MADEIRA), (0, 3.08, 0))
    for i, (x, z, r) in enumerate(((0.2, 0.1, 0.16), (-0.17, 0.14, 0.13), (0.02, -0.2, 0.15))):
        c.malha(f"Pedra{i + 1}", ".", c.esfera(r, seg=8, aneis=4), c.toon((0.6, 0.6, 0.58)), (x, 0.04, z))
    for texto, giro, y, destaque in SETAS:
        nome = "Seta" + texto.split()[-1].replace("é", "e")
        seta = c.no(nome, "Node3D", ".", (0, y, 0), (0, giro, 0))
        meio = LARGO / 2 + 0.05
        c.malha("Tabua", seta, c.caixa(LARGO, ALTO, FUNDO), c.toon(MADEIRA), (meio, 0, 0))
        # Ponta: prisma deitado, com o bico em +X, na cor da região.
        c.malha("Ponta", seta, c.prisma(ALTO + 0.16, 0.3, FUNDO + 0.01), c.toon(tuple(v * 0.8 for v in destaque)), (LARGO + 0.05 + 0.15, 0, 0),
                (0, 0, -90))
        for lado, z, ry in (("Frente", FUNDO / 2 + 0.012, 0), ("Verso", -FUNDO / 2 - 0.012, 180)):
            c.no(f"Texto{lado}", "Label3D", seta, (meio, 0, z), (0, ry, 0), text=q(texto), font=c.ext_res("FontFile", FONTE),
                 font_size=48, pixel_size=0.0036, outline_size=10, modulate=(1.0, 0.96, 0.86, 1.0),
                 outline_modulate=(0.16, 0.09, 0.05, 1.0), double_sided=False, visibility_range_end=30.0)
    corpo = c.no("Colisao", "StaticBody3D", ".", collision_layer=OBSTACULOS, collision_mask=0)
    c.no("Forma", "CollisionShape3D", corpo, (0, 1.5, 0),
         shape=c.sub("CylinderShape3D", {"height": 3.0, "radius": 0.2}))
    c.salvar("res://cenas/mundo/placa_rumos.tscn")


if __name__ == "__main__":
    main()
