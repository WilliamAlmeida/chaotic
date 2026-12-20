"""Fase 9: exporta o GLB do jogo a partir do mestre: o esqueleto (RIG_DEF) e a malha final "Pirocanto" (LOW), com as
18 animações das trilhas NLA (mesmo modo e opções do gerador antigo, gerar_criatura.py).

Uso: python 07_exportar.py -- <master.blend> <saida.glb>
"""
import sys
import bpy

mestre, saida = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
assert cena.render.fps == 30
arm = bpy.data.objects["Esqueleto"]
arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0); pb.scale = (1, 1, 1)
bpy.ops.object.select_all(action="DESELECT")
exportar = [arm] + [o for o in bpy.data.collections["LOW"].objects if o.type == "MESH"]
for ob in exportar:
    ob.hide_set(False); ob.hide_viewport = False; ob.select_set(True)
bpy.context.view_layer.objects.active = arm
print("exportando:", [o.name for o in exportar])
bpy.ops.export_scene.gltf(
    filepath=saida,
    export_format="GLB",
    use_selection=True,
    export_skins=True,
    export_animations=True,
    export_animation_mode="NLA_TRACKS",
    export_vertex_color="ACTIVE",
    export_all_vertex_colors=False,
    export_yup=True,
    export_texcoords=True,
    export_normals=True,
    export_materials="EXPORT",
)
print("exportado:", saida)
