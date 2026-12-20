"""Fase 5 (textura): aplica um atlas pintado como cor base do material da malha final e exporta o GLB com a textura
embutida (mesmas opções de 07_exportar.py). A cor de vértice continua no GLB: o alfa dela é a máscara de brilho do
shader toon do jogo, e a cor serve de reserva se a textura faltar.

Uso: python 10_textura.py -- <master.blend> <atlas.png> <saida.glb> [--salvar <master_texturizado.blend>]
O atlas tem de estar no canvas dos guias (texturas/uv-layout.png): quadrado, v para cima, sem margem extra.
"""
import os
import sys

import bpy

args = sys.argv[sys.argv.index("--") + 1:]
mestre, atlas, saida = args[:3]
salvar = args[args.index("--salvar") + 1] if "--salvar" in args else ""
bpy.ops.wm.open_mainfile(filepath=mestre)

corpo = next(o for o in bpy.data.collections["LOW"].objects if o.type == "MESH")
mat = corpo.data.materials[0]
nt = mat.node_tree
nt.nodes.clear()
saida_m = nt.nodes.new("ShaderNodeOutputMaterial")
bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
img_no = nt.nodes.new("ShaderNodeTexImage")
img = bpy.data.images.load(os.path.abspath(atlas), check_existing=False)
img.name = "atlas_cor"
img.colorspace_settings.name = "sRGB"
img.pack()
img_no.image = img
img_no.interpolation = "Linear"
uv = nt.nodes.new("ShaderNodeUVMap")
uv.uv_map = corpo.data.uv_layers.active.name
nt.links.new(uv.outputs["UV"], img_no.inputs["Vector"])
nt.links.new(img_no.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 1.0
nt.links.new(bsdf.outputs["BSDF"], saida_m.inputs["Surface"])
print("atlas:", atlas, tuple(img.size))

arm = bpy.data.objects["Esqueleto"]
arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0); pb.scale = (1, 1, 1)
bpy.ops.object.select_all(action="DESELECT")
for ob in (arm, corpo):
    ob.hide_set(False); ob.hide_viewport = False; ob.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(
    filepath=saida, export_format="GLB", use_selection=True, export_skins=True, export_animations=True,
    export_animation_mode="NLA_TRACKS", export_vertex_color="ACTIVE", export_all_vertex_colors=False,
    export_yup=True, export_texcoords=True, export_normals=True, export_materials="EXPORT",
    export_image_format="AUTO",
)
print("exportado:", saida)
if salvar:
    bpy.ops.wm.save_as_mainfile(filepath=salvar)
    print("salvo", salvar)
