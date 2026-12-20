"""Fumarel v3, passo 2: prepara a malha gerada (Tripo 3D v3.1) para virar o modelo do jogo.

1. Orienta (a cabeça vinha em -X: gira 90° em Z para a frente ficar em -Y), escala e assenta no chão: escala
   uniforme 2,49 = distância entre os centros das patas dianteiras e traseiras no esqueleto atual (1,04 m) dividida
   pela da malha (0,417); o meio das patas vai para y = -0,10 (meio das patas do esqueleto).
2. Limpa: funde vértices a menos de 0,1 mm, apaga soltos e ilhas pequenas, recalcula normais.
3. Decima (collapse) para ~11.000 triângulos e triangula.
4. UV nova e limpa (Smart UV, empacotada) e rebake da textura do Tripo (emissão, da malha original para a nova) a
   2048 px, para não carregar a UV picotada.
Grava v3/fumarel_v3_preparado.blend (coleção LOW: "Fumarel"; HIGH: a original escalada, escondida).

Uso: python 02_preparar.py -- <tripo.glb> <saida.blend> <textura_saida.png>
"""
import math
import sys

import bpy
import bmesh
from mathutils import Matrix

glb, saida, tex_saida = sys.argv[sys.argv.index("--") + 1:][:3]
ESCALA = 2.49
MEIO_PATAS_MALHA_X = -0.0465   # (-0.255 + 0.162) / 2, medido nas patas da malha original
MEIO_PATAS_ALVO_Y = -0.10
ALVO_TRIS = 10000  # sobra ~1.800 para os fiapos de fumaça (06_fumaca.py)

bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
cena.render.fps = 30
bpy.ops.import_scene.gltf(filepath=glb)
alta = next(o for o in bpy.data.objects if o.type == "MESH")
for col_nome in ("LOW", "HIGH"):
    cena.collection.children.link(bpy.data.collections.new(col_nome))
for c in alta.users_collection:
    c.objects.unlink(alta)
bpy.data.collections["HIGH"].objects.link(alta)
alta.name = "Alta"
# Transformação: centra no meio das patas, gira 90° em Z (cabeça -X -> -Y), escala e assenta no chão.
me = alta.data
zmin = min(v.co.z for v in me.vertices)
m = (Matrix.Translation((0, MEIO_PATAS_ALVO_Y, 0)) @ Matrix.Scale(ESCALA, 4) @ Matrix.Rotation(math.radians(90), 4, "Z")
     @ Matrix.Translation((-MEIO_PATAS_MALHA_X, 0, -zmin)))
me.transform(m)
me.update()

# Cópia de trabalho (a baixa).
baixa = alta.copy()
baixa.data = alta.data.copy()
baixa.name = "Fumarel"
baixa.data.name = "Fumarel"
bpy.data.collections["LOW"].objects.link(baixa)

bm = bmesh.new()
bm.from_mesh(baixa.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
soltos = [v for v in bm.verts if not v.link_faces]
bmesh.ops.delete(bm, geom=soltos, context="VERTS")
# Ilhas pequenas (lascas soltas da geração).
bm.verts.ensure_lookup_table()
visto, ilhas = set(), []
for v in bm.verts:
    if v.index in visto:
        continue
    pilha, ilha = [v], []
    while pilha:
        u = pilha.pop()
        if u.index in visto:
            continue
        visto.add(u.index)
        ilha.append(u)
        pilha.extend(e.other_vert(u) for e in u.link_edges)
    ilhas.append(ilha)
ilhas.sort(key=len, reverse=True)
pequenas = [v for ilha in ilhas[1:] if len(ilha) < 150 for v in ilha]  # inclui o fiapo solto (85 vértices) que os pesos prendiam na pata
print("ilhas:", [len(i) for i in ilhas[:8]], "...", len(ilhas), "no total; apagando", len(pequenas), "vértices de ilhas pequenas")
bmesh.ops.delete(bm, geom=pequenas, context="VERTS")
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
bm.to_mesh(baixa.data)
bm.free()
tris_antes = sum(len(p.vertices) - 2 for p in baixa.data.polygons)

dec = baixa.modifiers.new("Decimar", "DECIMATE")
dec.decimate_type = "COLLAPSE"
dec.ratio = ALVO_TRIS / tris_antes
dec.use_collapse_triangulate = True
bpy.context.view_layer.objects.active = baixa
bpy.ops.object.select_all(action="DESELECT")
baixa.select_set(True)
bpy.ops.object.modifier_apply(modifier=dec.name)
bm = bmesh.new()
bm.from_mesh(baixa.data)
bmesh.ops.triangulate(bm, faces=list(bm.faces))
bm.to_mesh(baixa.data)
bm.free()
for p in baixa.data.polygons:
    p.use_smooth = True
print("triângulos:", tris_antes, "->", len(baixa.data.polygons))

# UV nova.
for uvl in list(baixa.data.uv_layers):
    baixa.data.uv_layers.remove(uvl)
baixa.data.uv_layers.new(name="UVMap")
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
# Ilhas grandes: smart UV largo só para achar as costuras, depois desdobramento SLIM (sem dobras) pelas costuras.
bpy.ops.uv.smart_project(angle_limit=math.radians(78), island_margin=0.004, scale_to_bounds=False)
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.seams_from_islands()
bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", margin=0.004)
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.uv.pack_islands(rotate=True, margin=0.003, shape_method="CONCAVE", scale=True)
bpy.ops.object.mode_set(mode="OBJECT")

# Rebake: a alta emite a própria textura; a baixa recebe numa imagem nova pela UV nova.
img_alta = next(n.image for n in alta.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
mat_a = bpy.data.materials.new("_emissao_alta")
nt = mat_a.node_tree
nt.nodes.clear()
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = img_alta
emi = nt.nodes.new("ShaderNodeEmission")
out = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(tex.outputs["Color"], emi.inputs["Color"])
nt.links.new(emi.outputs[0], out.inputs["Surface"])
alta.data.materials.clear()
alta.data.materials.append(mat_a)
img_baixa = bpy.data.images.new("atlas_cor", 2048, 2048)
mat_b = bpy.data.materials.new("Fumarel")
nt = mat_b.node_tree
nt.nodes.clear()
tex_b = nt.nodes.new("ShaderNodeTexImage")
tex_b.image = img_baixa
bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
out_b = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(tex_b.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(bsdf.outputs[0], out_b.inputs["Surface"])
nt.nodes.active = tex_b
baixa.data.materials.clear()
baixa.data.materials.append(mat_b)
cena.render.engine = "CYCLES"
cena.cycles.device = "CPU"
cena.cycles.samples = 1
cena.render.bake.use_selected_to_active = True
cena.render.bake.cage_extrusion = 0.03
cena.render.bake.max_ray_distance = 0.08
cena.render.bake.margin = 16
bpy.ops.object.select_all(action="DESELECT")
alta.hide_set(False)
alta.select_set(True)
baixa.select_set(True)
bpy.context.view_layer.objects.active = baixa
bpy.ops.object.bake(type="EMIT")
img_baixa.filepath_raw = tex_saida
img_baixa.file_format = "PNG"
img_baixa.save()
img_baixa.pack()
alta.hide_set(True)
alta.hide_render = True
bpy.ops.wm.save_as_mainfile(filepath=saida)
co = [v.co for v in baixa.data.vertices]
print("caixa:", [round(min(c[i] for c in co), 3) for i in range(3)], [round(max(c[i] for c in co), 3) for i in range(3)])
print("salvo", saida, "textura", tex_saida)
