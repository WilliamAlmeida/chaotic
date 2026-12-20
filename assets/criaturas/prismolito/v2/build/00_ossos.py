"""Prismolito v2: lista os ossos do mestre (cabeça, ponta, pai) em espaço do Blender. Uso: python 00_ossos.py -- <mestre.blend>"""
import sys

import bpy

bpy.ops.wm.open_mainfile(filepath=sys.argv[sys.argv.index("--") + 1])
arm = bpy.data.objects["Esqueleto"]
print("matriz", [tuple(round(x, 3) for x in r) for r in arm.matrix_world])
for b in arm.data.bones:
    print(f"{b.name:12s} pai={b.parent.name if b.parent else None!s:12s} cab={tuple(round(x, 3) for x in b.head_local)} "
          f"pta={tuple(round(x, 3) for x in b.tail_local)}")
print("acoes", sorted((a.name, tuple(a.frame_range)) for a in bpy.data.actions))
