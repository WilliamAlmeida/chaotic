"""Fumarel v3, passo 5: UV limpa por regiões e transferência da textura para ela.

A UV automática da malha gerada (mesmo depois de decimada) sai em centenas de cartas pequenas. Aqui:
1. Regiões pelo osso dominante (atributo "peca" do 04): cabeça, tronco, 4 pernas, cauda, chama. Costura nas
   divisas.
2. Cada região vira um disco: os buracos dela (divisas) são ligados entre si e, nas regiões de ponta fechada
   (pernas, cauda, chama, cabeça), há um corte da divisa até a ponta. Os cortes vão pelo caminho mais curto com
   custo maior no alto (passam por baixo: barriga, sola, queixo, lado de baixo da cauda).
3. Desdobramento SLIM (sem dobras), mesma densidade, cabeça com 2x, empacotamento côncavo.
4. Transfere a textura da UV antiga para a nova (bake de emissão na própria malha) e apaga a UV antiga.

Uso: python 05_uv.py -- <mestre.blend> <textura_entrada.png> <textura_saida.png>
"""
import heapq
import math
import sys

import bpy
import bmesh
from mathutils import Vector

mestre, tex_in, tex_out = sys.argv[sys.argv.index("--") + 1:][:3]
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
corpo = bpy.data.collections["LOW"].objects[0]
me = corpo.data
nomes = corpo["pecas"].split(",")

bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
bm.faces.ensure_lookup_table()
bm.edges.ensure_lookup_table()
L_PECA = bm.verts.layers.int["peca"]
zmin = min(v.co.z for v in bm.verts)
zmax = max(v.co.z for v in bm.verts)


def regiao_face(f):
    vs = [v[L_PECA] for v in f.verts]
    return max(set(vs), key=vs.count)


reg = {f.index: regiao_face(f) for f in bm.faces}
for e in bm.edges:
    e.seam = False
    fs = e.link_faces
    if len(fs) == 2 and reg[fs[0].index] != reg[fs[1].index]:
        e.seam = True


def custo(e, por_cima=False):
    a, b = e.verts
    alto = ((a.co.z + b.co.z) / 2 - zmin) / (zmax - zmin)
    return e.calc_length() * (1 + 4 * ((1 - alto) if por_cima else alto))


def caminho(origens, alvos, permitidos, por_cima=False):
    """Dijkstra pelas arestas, só por vértices permitidos; devolve as arestas do caminho mais curto."""
    dist = {v: 0.0 for v in origens}
    veio = {}
    fila = [(0.0, v.index, v) for v in origens]
    heapq.heapify(fila)
    alvos = set(alvos)
    while fila:
        d, _i, v = heapq.heappop(fila)
        if d > dist.get(v, 1e9):
            continue
        if v in alvos:
            arestas = []
            while v in veio:
                e = veio[v]
                arestas.append(e)
                v = e.other_vert(v)
            return arestas
        for e in v.link_edges:
            u = e.other_vert(v)
            if u not in permitidos:
                continue
            nd = d + custo(e, por_cima)
            if nd < dist.get(u, 1e9):
                dist[u] = nd
                veio[u] = e
                heapq.heappush(fila, (nd, u.index, u))
    return []


def lacos_de_borda(faces_reg):
    """Laços de borda da região (arestas de costura com só um lado na região), como conjuntos de vértices."""
    fset = set(faces_reg)
    bordas = [e for f in faces_reg for e in f.edges
              if e.seam and sum(1 for g in e.link_faces if g in fset) == 1]
    vizinhos = {}
    for e in bordas:
        a, b = e.verts
        vizinhos.setdefault(a, []).append(b)
        vizinhos.setdefault(b, []).append(a)
    lacos, visto = [], set()
    for v in vizinhos:
        if v in visto:
            continue
        laco, pilha = set(), [v]
        while pilha:
            u = pilha.pop()
            if u in visto:
                continue
            visto.add(u)
            laco.add(u)
            pilha.extend(vizinhos[u])
        lacos.append(laco)
    return lacos


PONTA = {"Cabeca": lambda v: (v.co.y, v.co.z),          # nariz (mais à frente), pelo queixo
         "Cauda": None, "ChamaCauda": None}
for ri, nome in enumerate(nomes):
    faces_reg = [f for f in bm.faces if reg[f.index] == ri]
    if not faces_reg:
        continue
    permitidos = {v for f in faces_reg for v in f.verts}
    lacos = lacos_de_borda(faces_reg)
    # Liga todos os laços ao primeiro (tronco: pescoço, 4 pernas e cauda viram um disco só).
    for laco in lacos[1:]:
        for e in caminho(list(laco), lacos[0], permitidos):
            e.seam = True
    # Tronco: corte pelo dorso, do lado do pescoço ao lado da cauda (dois flancos em vez de um disco esticado).
    if nome == "Tronco" and lacos:
        borda = set().union(*lacos)
        frente = min(borda, key=lambda v: v.co.y)
        tras = max(borda, key=lambda v: v.co.y)
        for e in caminho([frente], [tras], permitidos, por_cima=True):
            e.seam = True
    # Regiões de ponta fechada: corte da borda até a ponta.
    if nome != "Tronco" and lacos:
        borda = lacos[0]
        if nome.startswith("Perna"):
            ponta = min(permitidos, key=lambda v: (v.co.z, v.co.y))
        elif nome == "Cabeca":
            ponta = min(permitidos, key=lambda v: v.co.y)
        else:
            ponta = max(permitidos, key=lambda v: min((v.co - b.co).length for b in borda))
        for e in caminho(list(borda), [ponta], permitidos):
            e.seam = True
    print(f"{nome}: {len(faces_reg)} faces, {len(lacos)} laço(s) de borda")


def pedacos():
    """Componentes de faces ligadas por arestas que não são costura."""
    visto, saida = set(), []
    for f in bm.faces:
        if f in visto:
            continue
        comp, pilha = [], [f]
        while pilha:
            g = pilha.pop()
            if g in visto:
                continue
            visto.add(g)
            comp.append(g)
            for e in g.edges:
                if not e.seam:
                    pilha.extend(h for h in e.link_faces if h not in visto)
        saida.append(comp)
    return saida




def genero(comp):
    """Gênero (número de "alças") de um pedaço: V - A + F = 2 - 2g - bordas."""
    fset = set(comp)
    vs = {v for f in comp for v in f.verts}
    es = {e for f in comp for e in f.edges}
    bordas = [e for e in es if e.seam or sum(1 for g in e.link_faces if g in fset) == 1]
    adj = {}
    for e in bordas:
        a_, b_ = e.verts
        adj.setdefault(a_, []).append(b_)
        adj.setdefault(b_, []).append(a_)
    visto, n_lacos = set(), 0
    for v in adj:
        if v in visto:
            continue
        n_lacos += 1
        pilha = [v]
        while pilha:
            u = pilha.pop()
            if u not in visto:
                visto.add(u)
                pilha.extend(adj[u])
    chi = len(vs) - len(es) + len(comp)
    return (2 - chi - n_lacos) // 2


# Alças: a malha gerada às vezes fecha um anel (um fiapo preso nas duas pontas) e o pedaço deixa de ser disco; o
# SLIM então falha (UV nula). Corta o pedaço por planos (y, z, x, no meio dele) até não sobrar alça.
for rodada in range(6):
    com_alca = [c for c in pedacos() if genero(c) > 0]
    if not com_alca:
        break
    eixo = (1, 2, 0)[rodada % 3]
    for comp in com_alca:
        fset = set(comp)
        meio = sorted(f.calc_center_median()[eixo] for f in comp)[len(comp) // 2]
        for f in comp:
            for e in f.edges:
                fs = [g for g in e.link_faces if g in fset]
                if len(fs) == 2 and (fs[0].calc_center_median()[eixo] > meio) != (fs[1].calc_center_median()[eixo] > meio):
                    e.seam = True
    print(f"alças: rodada {rodada}, {len(com_alca)} pedaço(s) cortado(s) no eixo {'xyz'[eixo]}")

# Garantia de disco: um pedaço com mais de uma borda (buraco) não desdobra sem dobrar; liga as bordas.
for rodada in range(6):
    mudou = False
    for comp in pedacos():
        fset = set(comp)
        bordas = [e for f in comp for e in f.edges if e.seam or len(e.link_faces) < 2]
        bordas = [e for e in bordas if sum(1 for g in e.link_faces if g in fset) == 1]
        viz = {}
        for e in bordas:
            a, b = e.verts
            viz.setdefault(a, []).append(b)
            viz.setdefault(b, []).append(a)
        lacos, visto = [], set()
        for v in viz:
            if v in visto:
                continue
            laco, pilha = set(), [v]
            while pilha:
                u = pilha.pop()
                if u in visto:
                    continue
                visto.add(u)
                laco.add(u)
                pilha.extend(viz[u])
            lacos.append(laco)
        if len(lacos) > 1:
            permitidos = {v for f in comp for v in f.verts}
            lacos.sort(key=len, reverse=True)
            for laco in lacos[1:]:
                for e in caminho(list(laco), lacos[0], permitidos):
                    e.seam = True
            mudou = True
    if not mudou:
        break
L_PED = bm.faces.layers.int.get("pedaco") or bm.faces.layers.int.new("pedaco")  # antes: criar camada invalida faces
lista_pedacos = pedacos()
print("pedaços de UV:", len(lista_pedacos))
for i, comp in enumerate(lista_pedacos):
    for f in comp:
        f[L_PED] = i
bm.to_mesh(me)
bm.free()

# Desdobra na UV nova.
antiga = me.uv_layers.active
antiga.name = "UVAntiga"
nova = me.uv_layers.new(name="UVMap")
me.uv_layers.active = nova
bpy.ops.object.select_all(action="DESELECT")
corpo.hide_set(False)
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", margin=0.004)
bpy.ops.object.mode_set(mode="OBJECT")
# Pedaço que o SLIM não resolveu (área de UV ~0; o SLIM às vezes falha num flanco): desdobra só ele de novo.
uvd = me.uv_layers["UVMap"].data
ped = me.attributes["pedaco"].data
area = {}
for p in me.polygons:
    pts = [uvd[li].uv for li in p.loop_indices]
    a = 0.0
    for k in range(1, len(pts) - 1):
        a += abs((pts[k].x - pts[0].x) * (pts[k + 1].y - pts[0].y) - (pts[k].y - pts[0].y) * (pts[k + 1].x - pts[0].x)) / 2
    area[ped[p.index].value] = area.get(ped[p.index].value, 0.0) + a
falhos = {i for i, a in area.items() if a < 1e-6}
print("pedaços que o SLIM não resolveu:", sorted(falhos), "faces:", sum(1 for p in me.polygons if ped[p.index].value in falhos))


def area_pedacos():
    uvd_ = me.uv_layers["UVMap"].data
    ped = me.attributes["pedaco"].data  # recarrega: trocar de modo invalida a referência anterior
    ar = {}
    for p in me.polygons:
        pts = [uvd_[li].uv for li in p.loop_indices]
        a = 0.0
        for k in range(1, len(pts) - 1):
            a += abs((pts[k].x - pts[0].x) * (pts[k + 1].y - pts[0].y)
                     - (pts[k].y - pts[0].y) * (pts[k + 1].x - pts[0].x)) / 2
        ar[ped[p.index].value] = ar.get(ped[p.index].value, 0.0) + a
    return ar


def redesdobrar(alvos, metodo):
    """Desdobra de novo só as faces dos pedaços `alvos` (seleção montada no bmesh do modo de edição)."""
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.context.tool_settings.mesh_select_mode = (False, False, True)
    bme = bmesh.from_edit_mesh(me)
    lp = bme.faces.layers.int["pedaco"]
    for f in bme.faces:
        f.select_set(f[lp] in alvos)
    bme.select_flush_mode()
    bmesh.update_edit_mesh(me)
    bpy.ops.uv.unwrap(method=metodo, margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")


def faces_nulas():
    uvd_ = me.uv_layers["UVMap"].data
    saida = set()
    for p in me.polygons:
        pts = [uvd_[li].uv for li in p.loop_indices]
        if abs((pts[1].x - pts[0].x) * (pts[2].y - pts[0].y) - (pts[1].y - pts[0].y) * (pts[2].x - pts[0].x)) < 1e-10:
            saida.add(p.index)
    return saida


def redesdobrar_faces(indices, metodo):
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.context.tool_settings.mesh_select_mode = (False, False, True)
    bme = bmesh.from_edit_mesh(me)
    bme.faces.ensure_lookup_table()
    for f in bme.faces:
        f.select_set(f.index in indices)
    bme.select_flush_mode()
    bmesh.update_edit_mesh(me)
    bpy.ops.uv.unwrap(method=metodo, margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")


if falhos:
    # O SLIM às vezes não fecha num pedaço grande (o tronco). Corta-o ao meio no plano x = 0 (flanco esquerdo e
    # direito, cada um um disco menor) e desdobra de novo; se ainda falhar, conforme (ANGLE_BASED).
    bm2 = bmesh.new()
    bm2.from_mesh(me)
    lp2 = bm2.faces.layers.int["pedaco"]
    for e in bm2.edges:
        fs = e.link_faces
        if len(fs) == 2 and fs[0][lp2] in falhos and fs[1][lp2] in falhos:
            if (fs[0].calc_center_median().x > 0) != (fs[1].calc_center_median().x > 0):
                e.seam = True
    bm2.to_mesh(me)
    bm2.free()
    redesdobrar(falhos, "MINIMUM_STRETCH")
    # Confere por FACE (um flanco pode falhar e o outro não): as de UV nula são desdobradas de novo sozinhas.
    for metodo in ("MINIMUM_STRETCH", "MINIMUM_STRETCH", "ANGLE_BASED"):
        nulas = faces_nulas()
        print("faces com UV nula:", len(nulas))
        if not nulas:
            break
        redesdobrar_faces(nulas, metodo)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.object.mode_set(mode="OBJECT")
# Cabeça 2x.
bm = bmesh.new()
bm.from_mesh(me)
L_UV = bm.loops.layers.uv["UVMap"]
L_PECA = bm.verts.layers.int["peca"]
i_cab = nomes.index("Cabeca")
loops = [l for f in bm.faces if regiao_face(f) == i_cab for l in f.loops]
ctr = sum((l[L_UV].uv for l in loops), Vector((0, 0))) / len(loops)
for l in loops:
    l[L_UV].uv = ctr + (l[L_UV].uv - ctr) * 2.0
bm.to_mesh(me)
bm.free()
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.pack_islands(rotate=True, margin=0.004, shape_method="CONCAVE", scale=True)
bpy.ops.object.mode_set(mode="OBJECT")
# Reserva a faixa de cima do atlas (v 0,88 a 1) para os fiapos de fumaça do 06_fumaca.py.
RESERVA = 0.88
for l in me.uv_layers["UVMap"].data:
    l.uv = (l.uv.x * RESERVA, l.uv.y * RESERVA)

# Transfere a textura: emissão da imagem antiga pela UV antiga, gravada pela UV nova.
img_in = bpy.data.images.load(tex_in, check_existing=False)
img_out = bpy.data.images.new("atlas_cor_nova", 2048, 2048)
mat = me.materials[0]
nt = mat.node_tree
nt.nodes.clear()
uvn = nt.nodes.new("ShaderNodeUVMap")
uvn.uv_map = "UVAntiga"
t_in = nt.nodes.new("ShaderNodeTexImage")
t_in.image = img_in
emi = nt.nodes.new("ShaderNodeEmission")
out = nt.nodes.new("ShaderNodeOutputMaterial")
t_out = nt.nodes.new("ShaderNodeTexImage")
t_out.image = img_out
nt.links.new(uvn.outputs["UV"], t_in.inputs["Vector"])
nt.links.new(t_in.outputs["Color"], emi.inputs["Color"])
nt.links.new(emi.outputs[0], out.inputs["Surface"])
nt.nodes.active = t_out
arm = bpy.data.objects["Esqueleto"]
arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
cena.render.engine = "CYCLES"
cena.cycles.device = "CPU"
cena.cycles.samples = 1
cena.render.bake.use_selected_to_active = False
cena.render.bake.margin = 16
bpy.ops.object.bake(type="EMIT")
img_out.filepath_raw = tex_out
img_out.file_format = "PNG"
img_out.save()
# Material final: a textura nova pela UV nova; apaga a UV antiga.
nt.nodes.clear()
t = nt.nodes.new("ShaderNodeTexImage")
img_final = bpy.data.images.load(tex_out, check_existing=False)
img_final.name = "atlas_cor"
img_final.pack()
t.image = img_final
bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
out = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(bsdf.outputs[0], out.inputs["Surface"])
me.uv_layers.remove(me.uv_layers["UVAntiga"])
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre, "textura", tex_out)
