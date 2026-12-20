"""Velamar v3: cópia do mestre com o esqueleto girado em Z (só para os renders de pose: o 3/4 do render.py é fixo
em 35° e, com a cauda reta para trás, ela some atrás do corpo; girando a criatura a cauda aparece).

Uso: python 06_girar.py -- <mestre.blend> <saida.blend> <graus>
"""
import math
import sys

import bpy

mestre, saida, graus = sys.argv[sys.argv.index("--") + 1:][:3]
bpy.ops.wm.open_mainfile(filepath=mestre)
arm = bpy.data.objects["Esqueleto"]
arm.rotation_mode = "XYZ"
arm.rotation_euler = (0.0, 0.0, math.radians(float(graus)))
bpy.ops.wm.save_as_mainfile(filepath=saida, copy=True)
print("girado", saida)
