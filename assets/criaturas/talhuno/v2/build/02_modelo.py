"""Talhuno v2, fase 2: modela o golem de pedra talhada por código em volta do esqueleto ATUAL do jogo.

Uso: python 02_modelo.py -- <talhuno_v2.blend>
Reexecutável: apaga e refaz a malha "Talhuno" da coleção LOW (presa ao "Esqueleto", que vem de 01_base.sh).

Referência: assets/criaturas/talhuno/ref/conceito_gemini.jpeg (frente / lado virado à esquerda / costas). Escala
tirada da folha: 0,00272 m por pixel do recorte, chão em z = 0, topo das lajes em pé dos ombros em z ~ 2,45 e ponta
do menir maior em z ~ 2,70. A pose de repouso do esqueleto NÃO muda: a postura curvada vem da forma (cabeça baixa e
bem à frente do peito, entre os ombros; lombo alto atrás), não de girar ossos.

Cada bloco é rígido e preso a um osso (peso 1,0):
  - Chest: ombreiras (lajes inclinadas + lajes em pé com musgo), lombo, menires, peito, núcleo, costas;
  - Neck / Head: pescoço de basalto / cabeça (testa pesada, olhos âmbar, boca de pedra);
  - UpperArm / Forearm / Hand: deltoide e bíceps / antebraço (o direito é um monólito com runas) / punho de blocos;
  - Spine / Hips: barriga e lombar / cinto e placa da cintura;
  - Thigh / Shin / Foot / Toe: coxa / joelho e canela / pé / dedos.
Por baixo das placas há um corpo de basalto escuro (um bloco por osso nas juntas) que tapa as frestas nas poses.
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pedras as P  # noqa: E402
from pedras import capim, estrela, menir, musgo, pedra  # noqa: E402
from pedras import veio as _veio  # noqa: E402

P.ENCOLHER = 0.92  # placas 8% menores em volta do centro: abre as frestas escuras entre os blocos


def veio(*a, **k):
    """Rachadura âmbar-laranja (meio #F2A23A, bordas #E07A1F); as runas passam a própria cor."""
    k.setdefault("cor", AMBAR)
    if k["cor"] == AMBAR:
        k.setdefault("cor_borda", AMBAR_BORDA)
        k.setdefault("brilho", 0.5)
    return _veio(*a, **k)

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)

# --- Paleta (sRGB), tirada do conceito e ajustada para o toon do jogo ------------------------------------------------
ARENITO = (0.73, 0.66, 0.55)
ARENITO_CLARO = (0.80, 0.74, 0.63)
ARENITO_MEDIO = (0.65, 0.59, 0.50)
CINZA = (0.59, 0.56, 0.51)
CINZA_ESCURO = (0.48, 0.45, 0.41)
BASALTO = (0.13, 0.11, 0.10)        # frestas: marrom-carvão quase preto
BASALTO_ESCURO = (0.08, 0.07, 0.06)
RUNA = (0.27, 0.24, 0.21)
MUSGO = (0.42, 0.58, 0.22)
MUSGO_CLARO = (0.56, 0.70, 0.28)
GRAMA = (0.47, 0.66, 0.24)
AMBAR = (0.95, 0.635, 0.227)        # #F2A23A (meio das rachaduras)
AMBAR_BORDA = (0.878, 0.478, 0.122)  # #E07A1F (bordas)
AMBAR_CLARO = (1.00, 0.78, 0.38)     # centro do núcleo, laranja-dourado

LADOS = (("L", 1.0), ("R", -1.0))  # L = esquerda da criatura (+X)


def lados(fn):
    for lado, s in LADOS:
        fn(lado, s)


# =====================================================================================================================
# Corpo de basalto (por dentro das placas, tapa as frestas das juntas)
# =====================================================================================================================
pedra("Nucleo_Peito", "Chest", (0, -0.02, 1.70), (0.86, 0.78, 0.62), cor=BASALTO, chanfro=0.25, lascas=0,
      encolher=False)
pedra("Nucleo_Barriga", "Spine", (0, 0.0, 1.32), (0.70, 0.62, 0.42), cor=BASALTO, chanfro=0.25, lascas=0,
      encolher=False)
pedra("Nucleo_Bacia", "Hips", (0, 0.0, 1.00), (0.74, 0.56, 0.32), cor=BASALTO, chanfro=0.25, lascas=0,
      encolher=False)
pedra("Pescoco", "Neck", (0, -0.36, 1.96), (0.34, 0.46, 0.28), (-14, 0, 0), cor=BASALTO, chanfro=0.25, lascas=0,
      encolher=False)


def juntas(lado, s):
    pedra(f"Junta_Ombro.{lado}", f"UpperArm.{lado}", (s * 0.66, 0.0, 1.80), (0.34, 0.36, 0.34), cor=BASALTO,
          chanfro=0.28, lascas=0, encolher=False)
    pedra(f"Junta_Cotovelo.{lado}", f"Forearm.{lado}", (s * 0.82, 0.02, 1.40), (0.30, 0.32, 0.30), cor=BASALTO,
          chanfro=0.28, lascas=0, encolher=False)
    pedra(f"Junta_Pulso.{lado}", f"Hand.{lado}", (s * 0.88, -0.08, 0.94), (0.30, 0.32, 0.26), cor=BASALTO,
          chanfro=0.28, lascas=0, encolher=False)
    pedra(f"Junta_Quadril.{lado}", f"Thigh.{lado}", (s * 0.31, 0.0, 0.90), (0.34, 0.36, 0.30), cor=BASALTO,
          chanfro=0.28, lascas=0, encolher=False)
    pedra(f"Junta_Joelho.{lado}", f"Shin.{lado}", (s * 0.35, -0.02, 0.54), (0.30, 0.32, 0.26), cor=BASALTO,
          chanfro=0.28, lascas=0, encolher=False)
    pedra(f"Junta_Tornozelo.{lado}", f"Foot.{lado}", (s * 0.35, 0.03, 0.18), (0.28, 0.30, 0.18), cor=BASALTO,
          chanfro=0.28, lascas=0, encolher=False)


lados(juntas)

# =====================================================================================================================
# Cabeça: pequena, afundada entre os ombros e bem à frente do peito; testa pesada, olhos âmbar, boca de pedra
# =====================================================================================================================
pedra("Cranio", "Head", (0, -0.62, 2.08), (0.40, 0.38, 0.34), (-6, 0, 0), cor=CINZA, chanfro=0.22, lascas=2)
pedra("Testa", "Head", (0, -0.78, 2.17), (0.40, 0.14, 0.14), (-14, 0, 0), cor=ARENITO_MEDIO, chanfro=0.25, lascas=1)
pedra("Nariz", "Head", (0, -0.875, 1.975), (0.075, 0.08, 0.12), (-12, 0, 0), cor=ARENITO_MEDIO, chanfro=0.25,
      lascas=0)
pedra("Maxila", "Head", (0, -0.80, 1.895), (0.32, 0.14, 0.075), cor=CINZA, chanfro=0.25, lascas=0)
pedra("Boca", "Head", (0, -0.82, 1.852), (0.27, 0.10, 0.04), cor=BASALTO_ESCURO, chanfro=0.2, lascas=0)
pedra("Queixo", "Head", (0, -0.76, 1.78), (0.36, 0.26, 0.13), (8, 0, 0), cor=ARENITO_MEDIO, chanfro=0.22, lascas=1)
for i, x in enumerate((-0.085, 0.085)):
    pedra(f"Presa{i}", "Head", (x, -0.872, 1.862), (0.05, 0.04, 0.06), cor=ARENITO_CLARO, chanfro=0.2, lascas=0,
          afinar=(0.5, 0.6))


def rosto(lado, s):
    pedra(f"Sobrancelha.{lado}", "Head", (s * 0.10, -0.86, 2.075), (0.18, 0.10, 0.075), (-10, -14 * s, 0),
          cor=ARENITO, chanfro=0.22, lascas=0)
    pedra(f"Orbita.{lado}", "Head", (s * 0.095, -0.83, 2.02), (0.13, 0.06, 0.08), cor=BASALTO_ESCURO, chanfro=0.2,
          lascas=0)
    pedra(f"Olho.{lado}", "Head", (s * 0.095, -0.858, 2.02), (0.085, 0.03, 0.042), (0, -10 * s, 0), cor=AMBAR,
          chanfro=0.2, lascas=0, brilho=1.0)
    pedra(f"Maca.{lado}", "Head", (s * 0.155, -0.79, 1.95), (0.13, 0.14, 0.11), (0, 0, 14 * s), cor=CINZA_ESCURO,
          chanfro=0.22, lascas=1)
    pedra(f"Tempora.{lado}", "Head", (s * 0.20, -0.60, 2.06), (0.08, 0.30, 0.26), cor=CINZA_ESCURO, chanfro=0.25,
          lascas=1)


lados(rosto)
P.escalar_osso("Head", (0, -0.62, 1.86), 1.12)

# =====================================================================================================================
# Lombo e ombreiras (Chest): blocos do lombo que sobem atrás da cabeça, lajes inclinadas e lajes em pé com musgo
# =====================================================================================================================
def ombros(lado, s):
    # Lombo: dois blocos grandes atrás da cabeça (a cabeça fica afundada entre eles, de frente).
    pedra(f"Lombo.{lado}", "Chest", (s * 0.26, 0.05, 1.97), (0.52, 0.74, 0.70), (8, 0, -4 * s), cor=ARENITO,
          chanfro=0.2, lascas=2, afinar=(0.9, 0.85))
    # Gola: blocos entre a cabeça e as ombreiras, na frente.
    pedra(f"Gola.{lado}", "Chest", (s * 0.37, -0.32, 1.93), (0.26, 0.40, 0.30), (-10, 0, 10 * s), cor=ARENITO_MEDIO,
          chanfro=0.22, lascas=1)
    pedra(f"Clavicula.{lado}", "Chest", (s * 0.26, -0.48, 1.84), (0.30, 0.22, 0.16), (-20, 0, -8 * s),
          cor=ARENITO_MEDIO, chanfro=0.22, lascas=1)
    # Ombreira: laje inclinada larga (o lado de fora mais baixo) e a laje em pé por dentro, acima da cabeça.
    pedra(f"Ombreira.{lado}", "Chest", (s * 0.80, -0.10, 1.88), (0.68, 0.82, 0.42), (0, 22 * s, 0), cor=ARENITO,
          chanfro=0.2, lascas=2, afinar=(0.92, 0.9))
    pedra(f"LajeEmPe.{lado}", "Chest", (s * 0.62, -0.08, 2.15), (0.30, 0.62, 0.62), (0, 12 * s, 0),
          cor=ARENITO_CLARO, chanfro=0.2, lascas=1, afinar=(0.55, 0.75))
    pedra(f"OmbreiraBaixo.{lado}", "Chest", (s * 0.88, -0.10, 1.66), (0.46, 0.70, 0.18), (0, 10 * s, 0),
          cor=ARENITO_MEDIO, chanfro=0.25, lascas=1)


lados(ombros)
pedra("CostasCentro", "Chest", (0, 0.37, 1.76), (0.28, 0.20, 0.40), (-8, 0, 0), cor=ARENITO_MEDIO, chanfro=0.22,
      lascas=1)
pedra("LomboTopo", "Chest", (0, 0.30, 2.25), (0.20, 0.32, 0.16), (10, 0, 45), cor=ARENITO_MEDIO, chanfro=0.22, lascas=0)

# Menires (pedras em pé) saindo dos ombros e das costas.
menir("MenirGrande", "Chest", (0.30, 0.10, 2.18), (0.31, 0.17, 2.72), 0.22, cor=ARENITO_CLARO, giro=10)
menir("MenirPequeno", "Chest", (-0.31, 0.02, 2.20), (-0.34, -0.10, 2.54), 0.15, cor=ARENITO_CLARO, giro=-20)
menir("MenirLado", "Chest", (0.46, 0.18, 2.18), (0.50, 0.22, 2.42), 0.11, cor=ARENITO_MEDIO, giro=30)
menir("MenirCostas.L", "Chest", (0.30, 0.42, 1.92), (0.42, 0.76, 2.16), 0.18, cor=ARENITO_CLARO, giro=15)
menir("MenirCostas.R", "Chest", (-0.30, 0.42, 1.92), (-0.42, 0.76, 2.16), 0.18, cor=ARENITO_CLARO, giro=-15)
menir("MenirLombar", "Chest", (0.16, 0.38, 1.64), (0.20, 0.66, 1.76), 0.13, cor=ARENITO_MEDIO, giro=5)

# =====================================================================================================================
# Peito (Chest): placas facetadas em "costelas", com o núcleo âmbar aceso aparecendo nas frestas e no meio
# =====================================================================================================================
pedra("NucleoLuz", "Chest", (0, -0.40, 1.42), (0.46, 0.18, 0.30), cor=AMBAR_BORDA, chanfro=0.2, lascas=0, brilho=0.55,
      encolher=False)


def peito(lado, s):
    pedra(f"Peitoral.{lado}", "Chest", (s * 0.25, -0.47, 1.60), (0.46, 0.30, 0.42), (-10, 0, 12 * s), cor=ARENITO,
          chanfro=0.22, lascas=2, afinar=(0.92, 0.9))
    pedra(f"Costela.{lado}", "Chest", (s * 0.21, -0.45, 1.305), (0.34, 0.24, 0.14), (12, 0, 8 * s),
          cor=ARENITO_MEDIO, chanfro=0.22, lascas=1)
    pedra(f"Flanco.{lado}", "Chest", (s * 0.50, -0.28, 1.44), (0.18, 0.38, 0.38), (0, 0, 20 * s), cor=BASALTO,
          chanfro=0.22, lascas=1)
    pedra(f"Barriga.{lado}", "Spine", (s * 0.22, -0.38, 1.13), (0.22, 0.26, 0.20), (0, 0, 10 * s), cor=ARENITO_MEDIO,
          chanfro=0.22, lascas=1)


lados(peito)
pedra("Barriga", "Spine", (0, -0.42, 1.12), (0.30, 0.26, 0.22), (8, 0, 0), cor=ARENITO_MEDIO, chanfro=0.22,
      lascas=1)
estrela("NucleoEstrela", "Chest", (0, -0.635, 1.41), (0, -1, 0), (0, 0, 1),
        [(0, 0.12), (60, 0.17), (90, 0.27), (120, 0.15), (180, 0.11), (240, 0.15), (270, 0.27), (300, 0.17)],
        0.03, AMBAR, AMBAR_CLARO, brilho=0.7)

# =====================================================================================================================
# Costas (Chest e Spine): mosaico de placas com rachaduras âmbar; lombar escura
# =====================================================================================================================
def costas(lado, s):
    pedra(f"CostasMeio.{lado}", "Chest", (s * 0.13, 0.36, 1.50), (0.28, 0.22, 0.36), (-6, 0, 4 * s), cor=ARENITO,
          chanfro=0.22, lascas=1)
    pedra(f"CostasLado.{lado}", "Chest", (s * 0.39, 0.30, 1.52), (0.30, 0.26, 0.38), (-4, 0, -12 * s),
          cor=ARENITO_MEDIO, chanfro=0.22, lascas=1)
    pedra(f"Lombar.{lado}", "Spine", (s * 0.15, 0.26, 1.24), (0.22, 0.20, 0.20), (0, 0, 6 * s), cor=BASALTO,
          chanfro=0.25, lascas=1)


lados(costas)
pedra("LombarMeio", "Spine", (0, 0.29, 1.25), (0.12, 0.16, 0.18), cor=BASALTO, chanfro=0.25, lascas=0)

# =====================================================================================================================
# Cintura (Hips): placa de cinto na frente e atrás, blocos dos quadris
# =====================================================================================================================
pedra("CintoFrente", "Hips", (0, -0.33, 0.97), (0.74, 0.22, 0.22), (-4, 0, 0), cor=ARENITO_MEDIO, chanfro=0.22, lascas=2)
pedra("PlacaCintura", "Hips", (0, -0.41, 0.83), (0.40, 0.16, 0.26), (-8, 0, 0), cor=ARENITO, chanfro=0.22,
      lascas=1, afinar=(0.8, 1.0))
pedra("CintoTras", "Hips", (0, 0.24, 0.92), (0.72, 0.22, 0.36), (6, 0, 0), cor=ARENITO, chanfro=0.22, lascas=2,
      afinar=(1.1, 1.0))


def cintura(lado, s):
    pedra(f"Quadril.{lado}", "Hips", (s * 0.42, -0.02, 0.98), (0.20, 0.52, 0.28), (0, 0, 0), cor=BASALTO,
          chanfro=0.22, lascas=1)


lados(cintura)


# =====================================================================================================================
# Braços: deltoide e bíceps (UpperArm), antebraço (Forearm; o direito é um monólito com runas), punho (Hand)
# =====================================================================================================================
def braco(lado, s):
    ua, fa, ha = f"UpperArm.{lado}", f"Forearm.{lado}", f"Hand.{lado}"
    pedra(f"Deltoide.{lado}", ua, (s * 0.78, -0.10, 1.58), (0.40, 0.48, 0.28), (0, 10 * s, 0), cor=ARENITO_MEDIO,
          chanfro=0.22, lascas=1)
    pedra(f"Biceps.{lado}", ua, (s * 0.80, -0.16, 1.37), (0.40, 0.44, 0.30), (14, -6 * s, 0), cor=ARENITO,
          chanfro=0.22, lascas=2)
    pedra(f"Cotoveleira.{lado}", fa, (s * 0.86, 0.14, 1.34), (0.20, 0.20, 0.24), (20, 0, 0), cor=ARENITO_MEDIO,
          chanfro=0.22, lascas=1)
    pedra(f"Antebraco.{lado}", fa, (s * 0.86, -0.16, 1.16), (0.50, 0.54, 0.46), (-14, 0, -4 * s), cor=ARENITO,
          chanfro=0.2, lascas=2, afinar=(1.06, 1.0))
    # Punho de blocos: munhequeira, costas da mão, quatro dedos dobrados (duas falanges), polegar e esporões.
    pedra(f"Munhequeira.{lado}", ha, (s * 0.91, -0.20, 0.88), (0.52, 0.52, 0.30), (-10, 0, 3 * s),
          cor=ARENITO_MEDIO, chanfro=0.2, lascas=1)
    pedra(f"Mao.{lado}", ha, (s * 0.94, -0.26, 0.58), (0.56, 0.50, 0.38), (-12, 0, 0), cor=ARENITO, chanfro=0.2,
          lascas=2)
    # Dedos dobrados: a falange de cima aponta para a frente (nós do punho), a de baixo volta para trás.
    for i, dx in enumerate((-0.21, -0.07, 0.07, 0.21)):
        x = s * 0.94 + dx
        z = 0.47 - 0.03 * abs(dx) / 0.07
        pedra(f"Dedo{i}a.{lado}", ha, (x, -0.48, z), (0.135, 0.22, 0.16), (-16, 0, 0),
              cor=ARENITO if i % 2 else ARENITO_MEDIO, chanfro=0.22, lascas=1)
        pedra(f"Dedo{i}b.{lado}", ha, (x, -0.44, z - 0.18), (0.13, 0.19, 0.16), (28, 0, 0),
              cor=ARENITO_MEDIO if i % 2 else ARENITO, chanfro=0.22, lascas=1)
        # Esporões pequenos nos nós de cima (as "garras" que se veem de lado).
        if i in (1, 2):
            menir(f"Esporao{i}.{lado}", ha, (x, -0.57, z + 0.02), (x, -0.66, z - 0.03), 0.05, cor=ARENITO_CLARO,
                  lascas=0)
    pedra(f"Polegar.{lado}", ha, (s * 0.66, -0.40, 0.58), (0.15, 0.20, 0.22), (-10, 0, 20 * s), cor=ARENITO_MEDIO,
          chanfro=0.22, lascas=1)
    pedra(f"Polegar2.{lado}", ha, (s * 0.68, -0.48, 0.44), (0.13, 0.15, 0.15), (20, 0, 20 * s), cor=ARENITO_MEDIO,
          chanfro=0.22, lascas=0)


lados(braco)
# Antebraço direito: monólito alto com runas entalhadas; o esquerdo ganha uma placa de fora mais simples.
pedra("Monolito", "Forearm.R", (-1.09, -0.14, 1.06), (0.30, 0.62, 0.86), (-10, -4, 0), cor=ARENITO_MEDIO, chanfro=0.16,
      lascas=2, afinar=(0.9, 0.9))
pedra("PlacaAntebraco.L", "Forearm.L", (1.08, -0.16, 1.12), (0.22, 0.50, 0.62), (-12, 5, 0), cor=ARENITO_MEDIO,
      chanfro=0.2, lascas=2)


# =====================================================================================================================
# Pernas: curtas e grossas (Thigh, Shin), pés largos (Foot) com dedos em bloco (Toe)
# =====================================================================================================================
def perna(lado, s):
    th, sh, ft, to = f"Thigh.{lado}", f"Shin.{lado}", f"Foot.{lado}", f"Toe.{lado}"
    pedra(f"Coxa.{lado}", th, (s * 0.32, -0.04, 0.72), (0.44, 0.46, 0.38), (0, 0, 4 * s), cor=ARENITO,
          chanfro=0.22, lascas=2)
    pedra(f"CoxaFora.{lado}", th, (s * 0.52, -0.04, 0.76), (0.12, 0.36, 0.30), (0, 8 * s, 0), cor=ARENITO_MEDIO,
          chanfro=0.25, lascas=1)
    pedra(f"Joelho.{lado}", sh, (s * 0.35, -0.24, 0.50), (0.26, 0.16, 0.22), (-15, 0, 0), cor=ARENITO, chanfro=0.25,
          lascas=1)
    pedra(f"Canela.{lado}", sh, (s * 0.36, 0.0, 0.31), (0.40, 0.42, 0.32), (0, 0, -3 * s), cor=ARENITO_MEDIO,
          chanfro=0.22, lascas=2, afinar=(1.05, 1.0))
    pedra(f"Panturrilha.{lado}", sh, (s * 0.36, 0.15, 0.42), (0.30, 0.16, 0.24), (10, 0, 0), cor=ARENITO_MEDIO,
          chanfro=0.25, lascas=1)
    pedra(f"Pe.{lado}", ft, (s * 0.36, -0.03, 0.08), (0.46, 0.50, 0.16), (0, 0, 3 * s), cor=ARENITO_MEDIO,
          chanfro=0.22, lascas=1, afinar=(0.95, 0.9))
    pedra(f"Calcanhar.{lado}", ft, (s * 0.36, 0.18, 0.07), (0.30, 0.12, 0.13), cor=BASALTO, chanfro=0.25, lascas=0,
      encolher=False)
    for i, dx in enumerate((-0.145, 0.0, 0.145)):
        pedra(f"Dedo{i}.{lado}", to, (s * 0.36 + dx, -0.33, 0.055), (0.125, 0.15, 0.11), (0, 0, 8 * (i - 1)),
              cor=ARENITO if i == 1 else ARENITO_MEDIO, chanfro=0.25, lascas=1)


lados(perna)

# =====================================================================================================================
# Rachaduras âmbar acesas (desenhadas nas vistas do conceito, projetadas nos blocos), runas e musgo
# =====================================================================================================================
# Frente (x, z): ombreiras, peito, braços.
veio("Racha_Ombreira.R", "Ombreira.R", "frente", [(-0.84, 2.00), (-0.78, 1.93), (-0.81, 1.86), (-0.74, 1.76)])
veio("Racha_Ombreira.L", "Ombreira.L", "frente", [(0.86, 1.98), (0.80, 1.90), (0.83, 1.82), (0.77, 1.72)])
veio("Racha_LajeEmPe.R", "LajeEmPe.R", "frente", [(-0.66, 2.20), (-0.60, 2.08), (-0.63, 1.98)])
veio("Racha_Gola.R", "Gola.R", "frente", [(-0.30, 2.02), (-0.36, 1.94), (-0.33, 1.84)])
veio("Racha_Gola.L", "Gola.L", "frente", [(0.31, 2.03), (0.37, 1.96), (0.42, 1.92)])
veio("Racha_Peitoral.R", "Peitoral.R", "frente", [(-0.40, 1.72), (-0.33, 1.66), (-0.34, 1.58)])
veio("Raio_Peitoral.R", "Peitoral.R", "frente", [(-0.06, 1.47), (-0.16, 1.52), (-0.26, 1.50), (-0.40, 1.53)])
veio("Raio_Costela.R", "Costela.R", "frente", [(-0.06, 1.34), (-0.18, 1.30), (-0.30, 1.32)], largura=0.025)
veio("Raio_Costela.L", "Costela.L", "frente", [(0.06, 1.34), (0.18, 1.29), (0.32, 1.31)], largura=0.025)
veio("Racha_Peitoral.L", "Peitoral.L", "frente", [(0.10, 1.48), (0.18, 1.56), (0.30, 1.58), (0.36, 1.66)])
veio("Racha_Barriga", "Barriga.L", "frente", [(0.16, 1.20), (0.22, 1.12), (0.20, 1.06)], largura=0.025)
veio("Racha_Biceps.R", "Biceps.R", "frente", [(-0.92, 1.48), (-0.88, 1.40), (-0.90, 1.32)])
veio("Racha_Biceps.L", "Biceps.L", "frente", [(0.70, 1.46), (0.75, 1.40), (0.73, 1.30)])
veio("Racha_Antebraco.L", "PlacaAntebraco.L", "frente", [(1.06, 1.32), (1.02, 1.20), (1.08, 1.10), (1.04, 0.94)],
     largura=0.035)
veio("Racha_Antebraco.R", "Antebraco.R", "frente", [(-0.76, 1.28), (-0.82, 1.18), (-0.78, 1.06)])
veio("Racha_Coxa.R", "Coxa.R", "frente", [(-0.20, 0.84), (-0.24, 0.76)], largura=0.022)
# Costas (x, z): mosaico com rachaduras em Y, antebraços.
for lado, s in LADOS:
    veio(f"Racha_CostasMeio.{lado}", f"CostasMeio.{lado}", "costas",
         [(s * 0.04, 1.58), (s * 0.12, 1.48), (s * 0.08, 1.38)])
    veio(f"Racha_CostasLado.{lado}", f"CostasLado.{lado}", "costas",
         [(s * 0.50, 1.60), (s * 0.40, 1.50), (s * 0.30, 1.56)])
    veio(f"Racha_Lombo.{lado}", f"Lombo.{lado}", "costas", [(s * 0.05, 1.80), (s * 0.08, 1.72)], largura=0.025)
    veio(f"Racha_Lombar.{lado}", f"Lombar.{lado}", "costas", [(s * 0.10, 1.30), (s * 0.18, 1.20)], largura=0.022)
    veio(f"Racha_AntebracoCostas.{lado}", f"Antebraco.{lado}", "costas",
         [(s * 0.94, 1.32), (s * 0.88, 1.20), (s * 0.92, 1.06)])
veio("Racha_MonolitoCostas", "Monolito", "costas", [(-1.07, 1.30), (-1.11, 1.12), (-1.05, 0.96)])
# Lado esquerdo (+X) (y, z): ombreira e antebraço.
veio("Racha_OmbreiraLado", "Ombreira.L", "esq", [(-0.36, 1.98), (-0.28, 1.90), (-0.30, 1.80)])
veio("Racha_PlacaLado", "PlacaAntebraco.L", "esq", [(0.02, 1.24), (-0.06, 1.12), (-0.02, 0.98)], largura=0.035)

# Runas entalhadas no monólito e nas costas da mão direita (frente; escuras, sem brilho, bem rasas).
RUNAS = [
    [(-0.99, 1.36), (-1.16, 1.36), (-1.16, 1.27), (-1.01, 1.27), (-1.01, 1.18), (-1.17, 1.18)],
    [(-1.17, 1.10), (-1.00, 1.00), (-1.17, 0.90)],
    [(-1.00, 1.10), (-1.09, 1.05)],
    [(-1.00, 0.90), (-1.08, 0.95)],
    [(-1.08, 0.84), (-1.08, 0.72), (-0.99, 0.70)],
]
for i, r in enumerate(RUNAS):
    veio(f"Runa{i}", "Monolito", "frente", r, largura=0.045, cor=RUNA, brilho=0.0, alto=0.004, fundo=0.02,
         subdividir=1)
veio("RunaMao0", "Mao.R", "frente", [(-1.13, 0.70), (-1.01, 0.70), (-1.07, 0.62), (-0.95, 0.60)], largura=0.042,
     cor=RUNA, brilho=0.0, alto=0.004, subdividir=1)
veio("RunaMao1", "Mao.R", "frente", [(-0.87, 0.71), (-0.81, 0.63)], largura=0.042, cor=RUNA, brilho=0.0, alto=0.004,
     subdividir=1)

# Musgo e capim no topo das lajes (de cima: x, y) e na face de fora da laje em pé (de lado).
for lado, s in LADOS:
    musgo(f"Musgo_Ombreira.{lado}", f"Ombreira.{lado}", "cima", (s * 0.90, -0.10), 0.26, n=12)
    capim(f"Capim_Ombreira.{lado}", f"Ombreira.{lado}", "cima", (s * 0.98, -0.20), n=6, altura=0.15)
    capim(f"Capim_Ombreira2.{lado}", f"Ombreira.{lado}", "cima", (s * 0.86, 0.06), n=4, altura=0.11)
    musgo(f"Musgo_Lombo.{lado}", f"Lombo.{lado}", "cima", (s * 0.20, -0.02), 0.13, n=8)
    musgo(f"Musgo_Costas.{lado}", f"Lombo.{lado}", "costas", (s * 0.30, 1.96), 0.12, n=8)
musgo("Musgo_LajeLado", "Ombreira.L", "esq", (-0.12, 1.98), 0.20, n=11)
capim("Capim_Lombo.L", "Lombo.L", "cima", (0.16, -0.10), n=5, altura=0.10)
capim("Capim_Lombo.R", "Lombo.R", "cima", (-0.14, -0.08), n=4, altura=0.10)
capim("Capim_Menir", "Lombo.L", "cima", (0.40, 0.14), n=4, altura=0.09)

# =====================================================================================================================
# Malha final
# =====================================================================================================================
LOW = bpy.data.collections["LOW"]
for ob in list(LOW.objects):
    me = ob.data
    bpy.data.objects.remove(ob)
    if me.users == 0:
        bpy.data.meshes.remove(me)
arm = bpy.data.objects["Esqueleto"]
ossos = [b.name for b in arm.data.bones]
faltam = {p.osso for p in P.PECAS} - set(ossos)
assert not faltam, f"ossos inexistentes: {faltam}"
corpo = P.construir_malha("Talhuno", LOW, arm, ossos)
mat = bpy.data.materials.get("Talhuno") or bpy.data.materials.new("Talhuno")
corpo.data.materials.clear()
corpo.data.materials.append(mat)
tris = sum(len(p.vertices) - 2 for p in corpo.data.polygons)
por_osso = {}
for p in P.PECAS:
    por_osso[p.osso] = por_osso.get(p.osso, 0) + p.tris()
print("peças:", len(P.PECAS), "triângulos:", tris)
print("triângulos por osso:", dict(sorted(por_osso.items(), key=lambda kv: -kv[1])))
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
