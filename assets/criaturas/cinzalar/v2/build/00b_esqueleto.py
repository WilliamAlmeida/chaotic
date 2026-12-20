"""Cinzalar v2, passo 0b: ajuste INTENCIONAL do descanso da cauda (só desta versão de comparação).

No esqueleto do jogo a cauda vai para trás e sobe em gancho atrás do corpo (S deitado). No conceito novo
(ref/conceito_gemini.jpeg) o corpo é um S em pé: a cauda pende sob a bacia, bojando para a frente e para a direita da
criatura (-X), faz o U embaixo e sobe para a esquerda (+X) e para trás com a chama na ponta. Por isso só o DESCANSO de
Tail1..Tail9 muda: nomes, hierarquia e os 18 clipes (nomes, durações e as rotações locais de cada quadro) ficam iguais.
As rotações dos clipes são relativas ao descanso, então a mesma onda (serpentear) balança a cauda em volta do novo
gancho. O eixo X local de cada osso é levado ao longo da cadeia por transporte paralelo a partir do X do mundo (como no
esqueleto original, onde o X local da cauda é o X do mundo): a onda continua enrolando a cauda no plano dela e a
guinada continua de lado.

Ossos com o descanso alterado (o contrato glb_comparar --permitir-repouso aceita só estes): Tail1..Tail9.
O chão fica em z = 0: no descanso o ponto mais baixo da cauda (com a grossura) fica em ~0,13 m; a onda do "parado"
abaixa a cauda ~0,1 m (medido com _zmin.py), então ela não encosta no chão parada. O gancho é mais curto que o do
conceito por isso (e os comprimentos dos ossos da cauda mudam junto com o descanso).

Uso: python 00b_esqueleto.py -- <mestre.blend>
"""
import sys

import bpy
from mathutils import Vector

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
arm = bpy.data.objects["Esqueleto"]
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
eb = arm.data.edit_bones

# Cabeças de Tail1..Tail9 e a ponta de Tail9 (x = esquerda da criatura, -y = frente, z = cima).
CAUDA = [Vector(p) for p in (
    (0.00, 0.12, 0.66),
    (-0.07, 0.04, 0.50),
    (-0.15, -0.02, 0.37),
    (-0.17, -0.02, 0.27),
    (-0.08, 0.04, 0.215),
    (0.08, 0.13, 0.215),
    (0.22, 0.25, 0.245),
    (0.35, 0.37, 0.285),
    (0.47, 0.49, 0.335),
    (0.57, 0.59, 0.395),
)]
x_ant = Vector((1, 0, 0))
for i in range(9):
    b = eb[f"Tail{i + 1}"]
    b.use_connect = False
    b.head = CAUDA[i]
    b.tail = CAUDA[i + 1]
    y = (CAUDA[i + 1] - CAUDA[i]).normalized()
    x = (x_ant - y * x_ant.dot(y)).normalized()  # transporte paralelo do X
    b.align_roll(x.cross(y))  # align_roll alinha o Z local: Z = X x Y
    x_ant = x
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.wm.save_as_mainfile(filepath=mestre)
for b in arm.data.bones:
    if b.name.startswith("Tail"):
        m = b.matrix_local.to_3x3()
        print(f"cauda {b.name}: cab={tuple(round(v, 3) for v in b.head_local)} X={tuple(round(v, 2) for v in m.col[0])}")
