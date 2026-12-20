"""Velamar v3, passo 2: prepara a malha gerada (Tripo 3D v3.1) para virar o modelo do jogo.

1. Orienta e assenta: a cabeça vinha em -X (gira 90° em Z para a frente ficar em -Y), escala 2,14 (altura do modelo
   atual), pés centrados em x = 0 e deslocamento y +0,42 (pés e pelve da malha caem sobre os do esqueleto atual).
2. Limpa: funde vértices a menos de 0,1 mm; separa a barbatana da cauda (ilha solta, vira o objeto "Barbatana") e
   apaga o toco de cauda que o Tripo pendurou NA FRENTE, entre as pernas (a cauda nova sai do quadril, no 03);
   fecha o buraco que fica na virilha.
3. Corrige a textura: o Tripo projetou a vista de frente nas costas e a de costas na frente (a barriga clara ficou
   nas costas e a risca da espinha no peito, e há um "rosto" atrás da cabeça). Renderiza a malha de costas (+Y) e de
   frente (-Y) em ortográfico e, nas faces viradas para a frente ou para trás (|n.y| alto), troca a cor pela
   projeção da vista oposta espelhada em x (a projeção que o Tripo deveria ter feito); nas faces de lado mantém a
   textura original (a vista de lado estava certa). Uma faixa de 2,5 cm no meio da vista de costas (a borda da vela
   dorsal vista de topo) é refeita pelas colunas vizinhas, para não virar uma risca no peito.
4. Simetria: fica só a metade direita (x < 0: braço e perna direitos coerentes com o esqueleto; a perna esquerda
   gerada dobrava o joelho para trás) e ela é espelhada, soldando o meio.
Grava o .blend com os objetos "Corpo" (textura corrigida embutida) e "Barbatana" (textura original), sem esqueleto.

Uso: python 02_preparar.py -- <tripo.glb> <saida.blend> <pasta_texturas>
"""
import math
import os
import sys

import bpy  # noqa: F401  (o bpy precisa vir antes do bmesh)
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

glb, saida, pasta_tex = sys.argv[sys.argv.index("--") + 1:][:3]
ESCALA = 2.14
DY = 0.42
TAM = 2048
ORTO = 2.3          # lado (m) do quadro das vistas ortográficas; centro em z = 1,1
ZC = 1.1

bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
cena.render.fps = 30
bpy.ops.import_scene.gltf(filepath=glb)
ob = next(o for o in bpy.data.objects if o.type == "MESH")
ob.name = "Corpo"
ob.data.name = "Corpo"
me = ob.data
co = np.array([v.co[:] for v in me.vertices])
zmin = co[:, 2].min()
pes = co[co[:, 2] < zmin + 0.03]
ymid = (pes[:, 1].min() + pes[:, 1].max()) / 2
m = (Matrix.Translation((0, DY, 0)) @ Matrix.Scale(ESCALA, 4) @ Matrix.Rotation(math.radians(90), 4, "Z")
     @ Matrix.Translation((0, -ymid, -zmin)))
me.transform(m)
me.update()
img_tripo = next(n.image for n in me.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
img_tripo.name = "tripo_cor"

# --- 2. Limpeza, barbatana e toco ----------------------------------------------------------------------------------
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bm.verts.ensure_lookup_table()
ilha = {}
n_ilhas = 0
for v in bm.verts:
    if v in ilha:
        continue
    pilha = [v]
    while pilha:
        u = pilha.pop()
        if u in ilha:
            continue
        ilha[u] = n_ilhas
        pilha.extend(e.other_vert(u) for e in u.link_edges)
    n_ilhas += 1
tam = [0] * n_ilhas
for i in ilha.values():
    tam[i] += 1
maior = max(range(n_ilhas), key=lambda i: tam[i])
print("ilhas:", sorted(tam, reverse=True))
# A barbatana: a segunda maior ilha (atrás do corpo). Vai para um objeto próprio.
fin_verts = [v for v in bm.verts if ilha[v] != maior]
bm_fin = bm.copy()
bm_fin.verts.ensure_lookup_table()
idx_fin = {v.index for v in fin_verts}
bmesh.ops.delete(bm_fin, geom=[v for v in bm_fin.verts if v.index not in idx_fin], context="VERTS")
bmesh.ops.delete(bm, geom=fin_verts, context="VERTS")


def no_toco(f):
    c = f.calc_center_median()
    return abs(c.x) < 0.085 and c.z < 0.775 and c.y < 0.06


toco = [f for f in bm.faces if no_toco(f)]
print("faces do toco apagadas:", len(toco))
bmesh.ops.delete(bm, geom=toco, context="FACES")
soltos = [v for v in bm.verts if not v.link_faces]
bmesh.ops.delete(bm, geom=soltos, context="VERTS")
# Restos do toco (a ponta dele curva para fora de |x| < 0,085) ficam soltos: fica só a maior ilha.
bm.verts.ensure_lookup_table()
comp = {}
for v in bm.verts:
    if v in comp:
        continue
    k = len(set(comp.values()))
    pilha = [v]
    while pilha:
        u = pilha.pop()
        if u in comp:
            continue
        comp[u] = k
        pilha.extend(e.other_vert(u) for e in u.link_edges)
contagem = {}
for k in comp.values():
    contagem[k] = contagem.get(k, 0) + 1
k_maior = max(contagem, key=contagem.get)
restos = [v for v in bm.verts if comp[v] != k_maior]
print("restos do toco apagados:", len(restos), "vértices em", len(contagem) - 1, "ilhas")
bmesh.ops.delete(bm, geom=restos, context="VERTS")
# O buraco da virilha é fechado depois da simetria (passo 4).
bm.to_mesh(me)
bm.free()
fin_me = bpy.data.meshes.new("Barbatana")
bm_fin.to_mesh(fin_me)
bm_fin.free()
fin_me.materials.append(me.materials[0].copy())
fin = bpy.data.objects.new("Barbatana", fin_me)
cena.collection.objects.link(fin)
fin.hide_render = True

# --- 3. Correção da textura ---------------------------------------------------------------------------------------
mat = me.materials[0]
nt = mat.node_tree
for n in list(nt.nodes):
    nt.nodes.remove(n)
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = img_tripo
tex.interpolation = "Closest"
emi = nt.nodes.new("ShaderNodeEmission")
out = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(tex.outputs["Color"], emi.inputs["Color"])
nt.links.new(emi.outputs[0], out.inputs["Surface"])
cena.render.engine = "CYCLES"
cena.cycles.device = "CPU"
cena.cycles.samples = 16
cena.cycles.use_denoising = False
cena.cycles.max_bounces = 0
cena.render.film_transparent = True
cena.view_settings.view_transform = "Standard"
cena.view_settings.look = "None"
cena.render.resolution_x = cena.render.resolution_y = TAM
cena.render.image_settings.file_format = "PNG"
cena.render.image_settings.color_mode = "RGBA"
cam = bpy.data.objects.new("_cam", bpy.data.cameras.new("_cam"))
cena.collection.objects.link(cam)
cena.camera = cam
cam.data.type = "ORTHO"
cam.data.ortho_scale = ORTO
vistas = {}
for nome, loc, rot in (("frente", (0, -10, ZC), (90, 0, 0)), ("costas", (0, 10, ZC), (90, 0, 180))):
    cam.location = loc
    cam.rotation_euler = [math.radians(g) for g in rot]
    caminho = os.path.join(pasta_tex, f"proj_{nome}.png")
    cena.render.filepath = caminho
    bpy.ops.render.render(write_still=True)
    vistas[nome] = caminho
# Faixa do meio da vista de costas (borda da vela dorsal): refeita pelas colunas vizinhas.
from PIL import Image  # noqa: E402

im = np.asarray(Image.open(vistas["costas"]).convert("RGBA")).astype(np.float32)
px_m = TAM / ORTO
meio = TAM / 2
d = int(round(0.0125 * px_m))
e0, e1 = int(meio - d - 2), int(meio + d + 2)
for k in range(e0 + 1, e1):
    t = (k - e0) / (e1 - e0)
    im[:, k] = im[:, e0] * (1 - t) + im[:, e1] * t
Image.fromarray(im.clip(0, 255).astype(np.uint8)).save(vistas["costas"])

# Material de correção: mistura a textura original com a projeção da vista oposta, pelo |n.y|.
for n in list(nt.nodes):
    nt.nodes.remove(n)
N = nt.nodes.new
L = nt.links.new
tex = N("ShaderNodeTexImage")
tex.image = img_tripo
geo = N("ShaderNodeNewGeometry")
sep = N("ShaderNodeSeparateXYZ")
L(geo.outputs["Position"], sep.inputs[0])
sepn = N("ShaderNodeSeparateXYZ")
L(geo.outputs["Normal"], sepn.inputs[0])


def ent(no, ident):
    return next(s for s in no.inputs if s.identifier == ident)


def sai(no, ident):
    return next(s for s in no.outputs if s.identifier == ident)


def mat_op(op, a, b=None, clamp=False):
    no = N("ShaderNodeMath")
    no.operation = op
    no.use_clamp = clamp
    for i, x in enumerate((a, b)):
        if x is None:
            continue
        if isinstance(x, (int, float)):
            no.inputs[i].default_value = x
        else:
            L(x, no.inputs[i])
    return no.outputs[0]


# v = (z - (ZC - ORTO/2)) / ORTO ; u_frente_espelhado = (ORTO/2 - x)/ORTO ; u_costas_espelhado = (ORTO/2 + x)/ORTO
v = mat_op("DIVIDE", mat_op("SUBTRACT", sep.outputs["Z"], ZC - ORTO / 2), ORTO)
u_c = mat_op("DIVIDE", mat_op("ADD", sep.outputs["X"], ORTO / 2), ORTO)        # vista de costas, para faces da frente
u_f = mat_op("DIVIDE", mat_op("SUBTRACT", ORTO / 2, sep.outputs["X"]), ORTO)   # vista de frente, para faces de trás
proj = {}
for nome, u in (("costas", u_c), ("frente", u_f)):
    comb = N("ShaderNodeCombineXYZ")
    L(u, comb.inputs["X"])
    L(v, comb.inputs["Y"])
    t = N("ShaderNodeTexImage")
    t.image = bpy.data.images.load(vistas[nome], check_existing=False)
    t.extension = "EXTEND"
    L(comb.outputs[0], t.inputs["Vector"])
    proj[nome] = t
# Escolhe a vista: faces da frente (n.y < 0) usam a de costas.
lado_tras = mat_op("GREATER_THAN", sepn.outputs["Y"], 0.0)
mix_p = N("ShaderNodeMix")
mix_p.data_type = "RGBA"
L(lado_tras, mix_p.inputs["Factor"])
L(proj["costas"].outputs["Color"], ent(mix_p, "A_Color"))
L(proj["frente"].outputs["Color"], ent(mix_p, "B_Color"))
# Alfa da projeção: só vale onde a vista oposta tem sujeito.
mix_a = N("ShaderNodeMix")
mix_a.data_type = "FLOAT"
L(lado_tras, mix_a.inputs["Factor"])
L(proj["costas"].outputs["Alpha"], ent(mix_a, "A_Float"))
L(proj["frente"].outputs["Alpha"], ent(mix_a, "B_Float"))
# Peso: (|n.y| - 0,25) / 0,4, limitado a 0..1, vezes o alfa.
peso = mat_op("MULTIPLY", mat_op("DIVIDE", mat_op("SUBTRACT", mat_op("ABSOLUTE", sepn.outputs["Y"]), 0.25), 0.4,
                                  clamp=True), sai(mix_a, "Result_Float"), clamp=True)
mix = N("ShaderNodeMix")
mix.data_type = "RGBA"
L(peso, mix.inputs["Factor"])
L(tex.outputs["Color"], ent(mix, "A_Color"))
L(sai(mix_p, "Result_Color"), ent(mix, "B_Color"))
emi = N("ShaderNodeEmission")
L(sai(mix, "Result_Color"), emi.inputs["Color"])
out = N("ShaderNodeOutputMaterial")
L(emi.outputs[0], out.inputs["Surface"])
img_nova = bpy.data.images.new("tripo_cor_corrigida", TAM, TAM)
alvo = N("ShaderNodeTexImage")
alvo.image = img_nova
nt.nodes.active = alvo
cena.render.bake.use_selected_to_active = False
cena.render.bake.margin = 16
cena.cycles.samples = 4
bpy.ops.object.select_all(action="DESELECT")
ob.select_set(True)
bpy.context.view_layer.objects.active = ob
bpy.ops.object.bake(type="EMIT")
caminho = os.path.join(pasta_tex, "tripo_corrigida.png")
img_nova.filepath_raw = caminho
img_nova.file_format = "PNG"
img_nova.save()
# Material final do corpo: a textura corrigida.
for n in list(nt.nodes):
    nt.nodes.remove(n)
t = nt.nodes.new("ShaderNodeTexImage")
img_final = bpy.data.images.load(caminho, check_existing=False)
img_final.name = "corpo_cor"
img_final.pack()
t.image = img_final
emi = nt.nodes.new("ShaderNodeEmission")
out = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(t.outputs["Color"], emi.inputs["Color"])
nt.links.new(emi.outputs[0], out.inputs["Surface"])
mat.name = "Corpo"
# Barbatana: textura original do Tripo (emissão, para o bake final).
fm = fin_me.materials[0]
fm.name = "Barbatana"
for n in list(fm.node_tree.nodes):
    fm.node_tree.nodes.remove(n)
t = fm.node_tree.nodes.new("ShaderNodeTexImage")
img_tripo.pack()
t.image = img_tripo
emi = fm.node_tree.nodes.new("ShaderNodeEmission")
out = fm.node_tree.nodes.new("ShaderNodeOutputMaterial")
fm.node_tree.links.new(t.outputs["Color"], emi.inputs["Color"])
fm.node_tree.links.new(emi.outputs[0], out.inputs["Surface"])

# --- 4. Simetria pela metade direita ------------------------------------------------------------------------------
bm = bmesh.new()
bm.from_mesh(me)
geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=(0, 0, 0), plane_no=(1, 0, 0), clear_outer=True)
# Só os vértices da borda do corte (e da borda do buraco do toco) perto do meio vão exatamente para x = 0; os de
# dentro (a crista fina da vela dorsal) ficam onde estão, para a vela não colar com o espelho.
for v in bm.verts:
    if abs(v.co.x) < 2e-3 and any(e.is_boundary for e in v.link_edges):
        v.co.x = 0.0
geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
bmesh.ops.mirror(bm, geom=geom, matrix=Matrix.Scale(-1, 4, (1, 0, 0)), merge_dist=1e-4, axis="X")
bmesh.ops.dissolve_degenerate(bm, dist=2e-4, edges=list(bm.edges))
# Arestas com mais de 2 faces que sobrarem: apaga as faces em volta (o buraco é fechado logo abaixo).
for rodada in range(4):
    ruins = [e for e in bm.edges if len(e.link_faces) > 2]
    if not ruins:
        break
    faces = {f for e in ruins for v in e.verts for f in v.link_faces}
    bmesh.ops.delete(bm, geom=list(faces), context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    print("rodada", rodada, ": arestas não-manifold", len(ruins), "-> faces apagadas", len(faces))


def lacos_de_borda():
    restam = {e for e in bm.edges if e.is_boundary}
    lacos = []
    while restam:
        e = restam.pop()
        laco = [e.verts[0], e.verts[1]]
        while True:
            prox = [x for x in laco[-1].link_edges if x in restam]
            if not prox:
                break
            restam.discard(prox[0])
            laco.append(prox[0].other_vert(laco[-1]))
        if laco[0] is laco[-1]:
            laco.pop()
        lacos.append(laco)
    return lacos


# Buraco da virilha: o toco estava colado na face de dentro das coxas, então o buraco desce pelas duas coxas até
# z ~0,64. Fechar com um polígono só fazia uma "tanga" chata entre as pernas. Em vez disso: uma linha nova de
# vértices no meio, da frente (F) para trás (B) da virilha, divide o buraco em dois (um por coxa); cada metade vira
# uma membrana (subdividida e relaxada com a borda presa), que fecha a coxa e forma a virilha em V invertido.
L_REM = bm.faces.layers.int.new("remendo")
lacos = lacos_de_borda()
virilha = max(lacos, key=lambda l: (min(v.co.z for v in l) < 0.72, len(l)))
novas_faces = []
if min(v.co.z for v in virilha) < 0.72:
    n = len(virilha)
    meio_i = [i for i, v in enumerate(virilha) if abs(v.co.x) < 0.02]
    iF = min(meio_i, key=lambda i: virilha[i].co.y)
    iB = max(meio_i, key=lambda i: virilha[i].co.y)
    F, B = virilha[iF], virilha[iB]
    linha = []
    K = 6
    for k in range(1, K):
        t = k / K
        p = F.co.lerp(B.co, t)
        p.x = 0.0
        p.z -= 0.02 * math.sin(math.pi * t)
        linha.append(bm.verts.new(p))
    # metade 1: de F a B pelo laço no sentido crescente; metade 2: pelo outro sentido.
    meia1 = [virilha[(iF + k) % n] for k in range((iB - iF) % n + 1)]
    meia2 = [virilha[(iB + k) % n] for k in range((iF - iB) % n + 1)]
    for meia, volta in ((meia1, list(reversed(linha))), (meia2, linha)):
        try:
            novas_faces.append(bm.faces.new(meia + volta))
        except ValueError as erro:
            print("virilha: metade não criada", erro)
    print("virilha: laço de", n, "arestas, F", tuple(round(c, 2) for c in F.co), "B", tuple(round(c, 2) for c in B.co))
fixos = {v for f in novas_faces for v in f.verts} - set(linha) if novas_faces else set()
for f in bmesh.ops.triangulate(bm, faces=novas_faces, quad_method="BEAUTY", ngon_method="BEAUTY")["faces"]:
    f[L_REM] = 1
for _ in range(2):
    remendo = [f for f in bm.faces if f[L_REM]]
    arestas = list({e for f in remendo for e in f.edges if all(g[L_REM] for g in e.link_faces)})
    bmesh.ops.subdivide_edges(bm, edges=arestas, cuts=1, use_grid_fill=True)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if f[L_REM] and len(f.verts) > 3])
tri = [f for f in bm.faces if f[L_REM]]
livres = {v for f in tri for v in f.verts if v not in fixos}
for _ in range(80):
    novo = {v: sum((u.co for u in (e.other_vert(v) for e in v.link_edges)), Vector()) / len(v.link_edges)
            for v in livres}
    for v, p in novo.items():
        v.co = v.co.lerp(p, 0.6)
print("virilha: faces da membrana", len(tri), "vértices livres", len(livres))
# Os outros buracos (da limpeza) fecham com polígonos triangulados; se sobrar aresta aberta ou com mais de 2
# faces (a emenda do toco, na frente da virilha, é bagunçada), apaga as faces em volta e fecha de novo.
L_UV = bm.loops.layers.uv.active


def uv_vizinha(faces):
    """As faces novas não têm UV: cada uma recebe, em todos os cantos, a UV de um canto vizinho antigo (cor lisa do
    entorno, em vez de um triângulo atravessando o atlas)."""
    novas = {f for f in faces if f.is_valid}
    ref = {}
    pendentes = set(novas)
    while pendentes:
        feitas = {}
        for f in pendentes:
            for l in f.loops:
                for l2 in l.vert.link_loops:
                    if l2.face not in novas:
                        feitas[f] = l2[L_UV].uv.copy()
                    elif l2.face in ref:
                        feitas[f] = ref[l2.face]
                    if f in feitas:
                        break
                if f in feitas:
                    break
        if not feitas:
            break
        ref.update(feitas)
        pendentes -= set(feitas)
    for f, uv in ref.items():
        for l in f.loops:
            l[L_UV].uv = uv


uv_vizinha(tri)
for rodada in range(6):
    if rodada:
        ruins = [e for e in bm.edges if e.is_boundary or len(e.link_faces) > 2]
        if not ruins:
            break
        faces = {f for e in ruins for v in e.verts for f in v.link_faces}
        bmesh.ops.delete(bm, geom=list(faces), context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bordas = [e for e in bm.edges if e.is_boundary]
    res = bmesh.ops.holes_fill(bm, edges=bordas, sides=0)
    novas = bmesh.ops.triangulate(bm, faces=res["faces"], quad_method="BEAUTY", ngon_method="BEAUTY")["faces"]
    uv_vizinha(novas)
    print("buracos (rodada", rodada, "): arestas de borda", len(bordas), "-> faces novas", len(res["faces"]))
bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
print("depois da simetria: bordas", sum(1 for e in bm.edges if e.is_boundary),
      "não-manifold", sum(1 for e in bm.edges if len(e.link_faces) > 2), "tris", len(bm.faces))
bm.to_mesh(me)
bm.free()
if "remendo" in me.attributes:
    me.attributes.remove(me.attributes["remendo"])
for p in me.polygons:
    p.use_smooth = True
bpy.data.objects.remove(cam)
fin.hide_render = False
bpy.ops.wm.save_as_mainfile(filepath=saida)
co = np.array([v.co[:] for v in me.vertices])
print("caixa corpo:", co.min(0).round(3), co.max(0).round(3))
cf = np.array([v.co[:] for v in fin_me.vertices])
print("caixa barbatana:", cf.min(0).round(3), cf.max(0).round(3))
print("salvo", saida)
