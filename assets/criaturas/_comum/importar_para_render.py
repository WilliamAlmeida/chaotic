"""Importa um GLB de criatura (o modelo atual do jogo) num .blend com a coleção LOW, para os renders de comparação
(render.py procura a malha na LOW e a cor de vértice com o nome "Cor").

Uso: python importar_para_render.py -- <modelo.glb> <saida.blend>
"""
import sys

import bpy

glb, saida = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 30
bpy.ops.import_scene.gltf(filepath=glb)
low = bpy.data.collections.new("LOW")
bpy.context.scene.collection.children.link(low)
for ob in list(bpy.data.objects):
    if ob.type == "MESH" and ob.parent is None:
        bpy.data.objects.remove(ob)  # ícone de osso do importador
        continue
    if ob.type == "MESH":
        for c in ob.users_collection:
            c.objects.unlink(ob)
        low.objects.link(ob)
        atr = ob.data.color_attributes[0]
        atr.name = "Cor"
for ob in bpy.data.objects:
    if ob.type == "ARMATURE":
        ob.name = "Esqueleto"
        ob.animation_data.action = None
bpy.ops.wm.save_as_mainfile(filepath=saida)
print("salvo", saida)
