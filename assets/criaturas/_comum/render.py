"""Renders de revisão das criaturas (Cycles CPU: o Workbench/EEVEE não sobem sem GPU no WSL).

Imita o visual do jogo: cor de vértice "Cor" com luz toon de 2 tons (sombra arroxeada), brilho pelo alfa da cor
(1 - alfa) e contorno escuro por casca invertida (como prototipo/shaders/contorno.gdshader). Fundo transparente, para
as máscaras de silhueta.

Uso: python 04_render.py -- <master.blend> <pasta_saida> [--vistas frente,lado,costas,3q,3q_costas]
     [--acao NOME --quadro N] [--res 2] [--modo cor|barro] [--sufixo _x]

Vistas ortográficas na escala da folha de referência (0,00381 m/px, vezes --res), eixo do corpo no centro da imagem,
mesma faixa vertical do recorte (z de 0,1515 a 2,4895 m em 640 px). "lado" mostra o lado direito da criatura
(a frente fica à direita da imagem, como no desenho).
"""
import argparse
import math
import os
import sys

import bpy
from mathutils import Euler, Vector

args = sys.argv[sys.argv.index("--") + 1:]
mestre, saida = args[0], args[1]
ap = argparse.ArgumentParser()
ap.add_argument("--vistas", default="frente,lado,costas")
ap.add_argument("--acao", default="")
ap.add_argument("--quadro", type=int, default=0)
ap.add_argument("--res", type=float, default=2.0)
ap.add_argument("--modo", default="cor")
ap.add_argument("--sufixo", default="")
ap.add_argument("--amostras", type=int, default=12)
ap.add_argument("--mpx", type=float, default=0.00381, help="metros por pixel da folha de referência")
ap.add_argument("--largura", type=int, default=420)
ap.add_argument("--altura", type=int, default=640)
ap.add_argument("--zc", type=float, default=1.3205, help="z do centro vertical do recorte")
ap.add_argument("--lado-de", default="-X", help="de onde a vista de lado olha: -X (frente à direita) ou +X")
ap.add_argument("--alvo-3q", default="0,0.05,1.28")
ap.add_argument("--dist-3q", type=float, default=4.6)
ap.add_argument("--alvo-rosto", default="0,-0.05,1.80")
ap.add_argument("--dist-rosto", type=float, default=1.05)
op = ap.parse_args(args[2:])

M_PX = op.mpx
ALTURA_PX, LARGURA_PX = op.altura, op.largura
Z_CENTRO = op.zc
CONTORNO_PX = 1.6       # espessura do contorno em pixels da referência

bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
os.makedirs(saida, exist_ok=True)
corpo = next(o for o in bpy.data.collections["LOW"].objects if o.type == "MESH")
IMAGEM = next((n.image for m in corpo.data.materials if m for n in m.node_tree.nodes
               if n.type == "TEX_IMAGE" and n.image), None)
arm = bpy.data.objects["Esqueleto"]
for ob in cena.objects:
    if ob.type == "MESH":
        ob.hide_render = ob is not corpo

# --- Pose ---------------------------------------------------------------------------------------------------------
ad = arm.animation_data
for t in ad.nla_tracks:
    t.mute = True
if op.acao:
    acao = bpy.data.actions[op.acao]
    ad.action = acao
    if hasattr(ad, "action_slot") and len(acao.slots):
        ad.action_slot = acao.slots[0]
    cena.frame_set(op.quadro)
else:
    ad.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    cena.frame_set(0)
bpy.context.view_layer.update()

# --- Material toon (emissão) ----------------------------------------------------------------------------------------
def material_toon(nome, luz):
    m = bpy.data.materials.new(nome)
    nt = m.node_tree
    nt.nodes.clear()
    no = nt.nodes.new
    saida_m = no("ShaderNodeOutputMaterial")
    emis = no("ShaderNodeEmission")
    atr = no("ShaderNodeAttribute")
    atr.attribute_name = "Cor"
    atr.attribute_type = "GEOMETRY"
    geo = no("ShaderNodeNewGeometry")
    vl = no("ShaderNodeCombineXYZ")
    vl.inputs[0].default_value, vl.inputs[1].default_value, vl.inputs[2].default_value = luz
    dot = no("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"
    nt.links.new(geo.outputs["Normal"], dot.inputs[0]); nt.links.new(vl.outputs[0], dot.inputs[1])
    acesa = no("ShaderNodeMath"); acesa.operation = "GREATER_THAN"; acesa.inputs[1].default_value = 0.05
    nt.links.new(dot.outputs["Value"], acesa.inputs[0])
    sombra = (0.58, 0.53, 0.78)
    tom = no("ShaderNodeVectorMath"); tom.operation = "MULTIPLY_ADD"
    tom.inputs[0].default_value = tuple(1 - c for c in sombra)
    nt.links.new(acesa.outputs[0], tom.inputs[1])
    tom.inputs[2].default_value = sombra
    sombreada = no("ShaderNodeVectorMath"); sombreada.operation = "MULTIPLY"
    cor_base = atr.outputs["Color"]
    if op.modo == "textura":
        # Cor da textura pintada (atlas no UV); o alfa da cor de vértice continua sendo o brilho, como no jogo.
        tex = no("ShaderNodeTexImage")
        tex.image = IMAGEM
        cor_base = tex.outputs["Color"]
    nt.links.new(cor_base, sombreada.inputs[0]); nt.links.new(tom.outputs[0], sombreada.inputs[1])
    brilho = no("ShaderNodeMath"); brilho.operation = "SUBTRACT"; brilho.inputs[0].default_value = 1.0
    nt.links.new(atr.outputs["Alpha"], brilho.inputs[1])
    forca = no("ShaderNodeMath"); forca.operation = "MULTIPLY"; forca.inputs[1].default_value = 1.2
    nt.links.new(brilho.outputs[0], forca.inputs[0])
    aceso = no("ShaderNodeVectorMath"); aceso.operation = "SCALE"
    nt.links.new(cor_base, aceso.inputs[0]); nt.links.new(forca.outputs[0], aceso.inputs["Scale"])
    soma = no("ShaderNodeVectorMath"); soma.operation = "ADD"
    nt.links.new(sombreada.outputs[0], soma.inputs[0]); nt.links.new(aceso.outputs[0], soma.inputs[1])
    nt.links.new(soma.outputs[0], emis.inputs["Color"])
    nt.links.new(emis.outputs[0], saida_m.inputs["Surface"])
    return m


def material_barro(nome, luz):
    m = bpy.data.materials.new(nome)
    nt = m.node_tree
    nt.nodes.clear()
    saida_m = nt.nodes.new("ShaderNodeOutputMaterial")
    emis = nt.nodes.new("ShaderNodeEmission")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    vl = nt.nodes.new("ShaderNodeCombineXYZ")
    vl.inputs[0].default_value, vl.inputs[1].default_value, vl.inputs[2].default_value = luz
    dot = nt.nodes.new("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"
    nt.links.new(geo.outputs["Normal"], dot.inputs[0]); nt.links.new(vl.outputs[0], dot.inputs[1])
    mapa = nt.nodes.new("ShaderNodeMapRange")
    mapa.inputs["From Min"].default_value = -1.0
    mapa.inputs["To Min"].default_value = 0.12
    mapa.inputs["To Max"].default_value = 0.75
    nt.links.new(dot.outputs["Value"], mapa.inputs["Value"])
    nt.links.new(mapa.outputs[0], emis.inputs["Color"])
    nt.links.new(emis.outputs[0], saida_m.inputs["Surface"])
    return m


def material_contorno():
    m = bpy.data.materials.new("_contorno")
    nt = m.node_tree
    nt.nodes.clear()
    saida_m = nt.nodes.new("ShaderNodeOutputMaterial")
    preto = nt.nodes.new("ShaderNodeEmission")
    preto.inputs["Color"].default_value = (0.03, 0.015, 0.035, 1)
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(geo.outputs["Backfacing"], mix.inputs["Fac"])
    nt.links.new(preto.outputs[0], mix.inputs[1])
    nt.links.new(transp.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], saida_m.inputs["Surface"])
    return m


# Contorno: cópia com as faces invertidas e inflada pela normal (depois do Armature, segue a pose).
import bmesh  # noqa: E402

contorno = corpo.copy()
contorno.data = corpo.data.copy()
contorno.name = "_contorno"
cena.collection.objects.link(contorno)
bm = bmesh.new()
bm.from_mesh(contorno.data)
bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
bm.to_mesh(contorno.data)
bm.free()
desl = contorno.modifiers.new("_inflar", "DISPLACE")
desl.direction = "NORMAL"
desl.mid_level = 0.0
desl.strength = -CONTORNO_PX * M_PX / op.res * 2.0
# Como no jogo (onda_fumaca + contorno.gdshader): o contorno afina nas pontas da fumaça (canal UV "Onda").
if "Onda" in contorno.data.uv_layers:
    peso = [1.0] * len(contorno.data.vertices)
    for l in contorno.data.loops:
        peso[l.vertex_index] = min(peso[l.vertex_index], 1.0 - 0.7 * contorno.data.uv_layers["Onda"].data[l.index].uv.x)
    grupo = contorno.vertex_groups.new(name="_contorno_peso")
    for i, w in enumerate(peso):
        grupo.add([i], w, "REPLACE")
    desl.vertex_group = grupo.name
contorno.data.materials.clear()
contorno.data.materials.append(material_contorno())
contorno.hide_render = op.modo == "silhueta"

# --- Cycles -------------------------------------------------------------------------------------------------------
cena.render.engine = "CYCLES"
cena.cycles.device = "CPU"
cena.cycles.samples = op.amostras
cena.cycles.use_denoising = False
cena.cycles.max_bounces = 2
cena.cycles.transparent_max_bounces = 12
cena.render.film_transparent = True
cena.view_settings.view_transform = "Standard"
cena.view_settings.look = "None"
cena.render.image_settings.file_format = "PNG"
cena.render.image_settings.color_mode = "RGBA"
cena.render.resolution_percentage = 100

cam = bpy.data.objects.new("_cam", bpy.data.cameras.new("_cam"))
cena.collection.objects.link(cam)
cena.camera = cam

VISTAS = {
    # nome: (posição, rotação em graus, ortográfica?)
    "frente": (Vector((0, -12, Z_CENTRO)), (90, 0, 0), True),
    "lado": (Vector((-12, 0, Z_CENTRO)), (90, 0, -90), True) if op.lado_de == "-X" else
            (Vector((12, 0, Z_CENTRO)), (90, 0, 90), True),
    "costas": (Vector((0, 12, Z_CENTRO)), (90, 0, 180), True),
    "3q": (None, (35, 12), False),
    "3q_costas": (None, (215, 12), False),
    "rosto": (None, (22, 4), False),       # close do rosto e do peito, 3/4
    "rosto_frente": (None, (0, 2), False),  # close do rosto de frente
}

for nome in [v for v in op.vistas.split(",") if v]:
    pos, rot, orto = VISTAS[nome]
    W = int(LARGURA_PX * op.res)
    H = int(ALTURA_PX * op.res)
    cena.render.resolution_x, cena.render.resolution_y = W, H
    if orto:
        cam.data.type = "ORTHO"
        cam.data.sensor_fit = "VERTICAL"
        cam.data.ortho_scale = ALTURA_PX * M_PX
        cam.location = pos
        cam.rotation_mode = "XYZ"
        cam.rotation_euler = Euler(tuple(math.radians(g) for g in rot))
        olhar = cam.rotation_euler.to_matrix() @ Vector((0, 0, -1))
    else:
        az, el = (math.radians(g) for g in rot)
        direc = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
        cam.data.type = "PERSP"
        cam.data.lens = 50
        cam.data.sensor_fit = "VERTICAL"
        cam.data.sensor_height = 24
        perto = nome.startswith("rosto")
        alvo = Vector([float(v) for v in (op.alvo_rosto if perto else op.alvo_3q).split(",")])
        cam.location = alvo + direc * (op.dist_rosto if perto else op.dist_3q)
        cam.rotation_mode = "QUATERNION"
        cam.rotation_quaternion = (-direc).to_track_quat("-Z", "Y")
        olhar = -direc
    # Luz toon presa à câmera: do alto, à esquerda e da frente de quem olha.
    rot_cam = cam.matrix_world.to_3x3() if orto else cam.rotation_quaternion.to_matrix()
    bpy.context.view_layer.update()
    rot_cam = cam.matrix_world.to_3x3()
    luz = (rot_cam @ Vector((-0.45, 0.55, 0.70))).normalized()
    mat = material_toon("_toon", tuple(luz)) if op.modo in ("cor", "textura") else material_barro("_barro", tuple(luz))
    if op.modo == "silhueta":
        m = bpy.data.materials.new("_preto")
        m.node_tree.nodes.clear()
        e = m.node_tree.nodes.new("ShaderNodeEmission")
        e.inputs["Color"].default_value = (0, 0, 0, 1)
        o = m.node_tree.nodes.new("ShaderNodeOutputMaterial")
        m.node_tree.links.new(e.outputs[0], o.inputs["Surface"])
        mat = m
    bpy.context.view_layer.material_override = None
    corpo.data.materials.clear()
    corpo.data.materials.append(mat)
    cena.render.filepath = os.path.join(saida, f"{op.modo}_{nome}{op.sufixo}.png")
    bpy.ops.render.render(write_still=True)
    print("render", cena.render.filepath)
