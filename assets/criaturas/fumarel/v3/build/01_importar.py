"""Fumarel v3, passo 1: importa a malha gerada (Tripo 3D v3.1) e grava um .blend com ela na coleção LOW, sem mexer
na orientação, para inspecionar (render de lado) e medir.

Uso: python 01_importar.py -- <tripo.glb> <saida.blend>
"""
import sys

import bpy

glb, saida = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
low = bpy.data.collections.new("LOW")
bpy.context.scene.collection.children.link(low)
ob = next(o for o in bpy.data.objects if o.type == "MESH")
for c in ob.users_collection:
    c.objects.unlink(ob)
low.objects.link(ob)
ob.name = "Fumarel"
bpy.ops.wm.save_as_mainfile(filepath=saida)
me = ob.data
import numpy as np
co = np.array([v.co[:] for v in me.vertices])
print("bbox", co.min(0).round(3), co.max(0).round(3))
# Perfil ao longo de X: altura máxima e mínima por fatia (para achar cabeça, patas, cauda).
for x in np.linspace(co[:, 0].min(), co[:, 0].max(), 21):
    sel = np.abs(co[:, 0] - x) < 0.025
    if sel.any():
        print(f"x {x:+.3f}: z {co[sel, 2].min():+.3f}..{co[sel, 2].max():+.3f}  y {co[sel, 1].min():+.3f}..{co[sel, 1].max():+.3f}  n {sel.sum()}")
