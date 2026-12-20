"""Menor z por clipe do GLB original do jogo (referência para _zmin.py). Uso: python _zmin_orig.py -- <glb>"""
import sys
import bpy
glb = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
cena.render.fps = 30
bpy.ops.import_scene.gltf(filepath=glb)
arm = bpy.data.objects["Esqueleto"]
obs = [o for o in bpy.data.objects if o.type == "MESH" and o.parent == arm and len(o.data.vertices) > 100]
ob = max(obs, key=lambda o: len(o.data.vertices))
ad = arm.animation_data
for t in ad.nla_tracks:
    t.mute = True
for acao in sorted(bpy.data.actions, key=lambda a: a.name):
    ad.action = acao
    if hasattr(ad, "action_slot") and len(acao.slots):
        ad.action_slot = acao.slots[0]
    menor = 9
    for q in range(int(acao.frame_range[0]), int(acao.frame_range[1]) + 1, 2):
        cena.frame_set(q)
        dg = bpy.context.evaluated_depsgraph_get()
        oe = ob.evaluated_get(dg)
        me = oe.to_mesh()
        menor = min(menor, min((ob.matrix_world @ v.co).z for v in me.vertices))
        oe.to_mesh_clear()
    print(f"zmin {acao.name:16s} {menor:+.3f}")
