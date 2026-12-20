"""Velamar v3, passo 5: UV limpa por regiões, bake da textura da "Alta" e cor de vértice com o brilho.

1. Regiões pelo osso dominante (atributo "peca" do 04): cabeça, tronco, braços, mãos, barbatanas dos antebraços,
   pernas, cauda, ponta da cauda com a barbatana, vela das costas. Costura nas divisas; cada região vira um disco
   (buracos ligados; regiões de ponta fechada cortadas da divisa até a ponta pelo caminho mais baixo; o tronco
   cortado pelo dorso). Desdobramento SLIM (com o socorro do Fumarel para pedaço que o SLIM não resolve), mesma
   densidade, cabeça com 2x, empacotamento côncavo.
2. Bake (Cycles, emissão, selected-to-active) da "Alta" (corpo com a textura corrigida, cauda e vela procedurais,
   barbatana do Tripo) para a malha do jogo, a 2048 px.
3. Cor de vértice "Cor" (no canto): RGB da textura (reserva) e alfa = 1 - brilho: riscas/pintas turquesa
   bioluminescentes e os olhos acendem; vela e barbatanas (ciano mais escuro) não.
4. Material final: Principled com a textura embutida (o exportar.py leva para o GLB).

Uso: python 05_uv_bake.py -- <mestre.blend> <textura_saida.png>
"""
import heapq
import math
import sys

import bpy  # noqa: I001
import bmesh
import numpy as np
from mathutils import Vector

mestre, tex_out = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
corpo = bpy.data.collections["LOW"].objects[0]
alta = bpy.data.objects["Alta"]
me = corpo.data
nomes = corpo["pecas"].split(",")
for uvl in list(me.uv_layers):
    me.uv_layers.remove(uvl)
me.uv_layers.new(name="UVMap")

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
    # Regiões de ponta fechada: corte da borda até a ponta (as abas finas, barbatanas e vela, já são discos).
    if nome not in ("Tronco", "Aleta.L", "Aleta.R", "Vela") and lacos:
        borda = lacos[0]
        if nome.startswith(("Perna", "Mao")):
            ponta = min(permitidos, key=lambda v: (v.co.z, v.co.y))
        elif nome == "Cabeca":
            ponta = min(permitidos, key=lambda v: v.co.y)
        elif nome == "PontaCauda":
            ponta = max(permitidos, key=lambda v: v.co.y)
        else:
            ponta = max(permitidos, key=lambda v: min((v.co - b.co).length for b in borda))
        if nome != "Cauda":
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
me.uv_layers.active = me.uv_layers["UVMap"]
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
    ainda = {i for i, a in area_pedacos().items() if i in falhos and a < 1e-6}
    print("depois de cortar em x = 0, ainda sem solução:", sorted(ainda))
    if ainda:
        redesdobrar(ainda, "ANGLE_BASED")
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
if "pedaco" in me.attributes:
    me.attributes.remove(me.attributes["pedaco"])

# --- 2. Bake da Alta ------------------------------------------------------------------------------------------------
arm = bpy.data.objects["Esqueleto"]
arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
bpy.context.view_layer.update()
img_out = bpy.data.images.new("velamar_cor", 2048, 2048)
mat = bpy.data.materials.get("Velamar") or bpy.data.materials.new("Velamar")
nt = mat.node_tree
nt.nodes.clear()
t_out = nt.nodes.new("ShaderNodeTexImage")
t_out.image = img_out
nt.nodes.active = t_out
out = nt.nodes.new("ShaderNodeOutputMaterial")
me.materials.clear()
me.materials.append(mat)
for p in me.polygons:
    p.material_index = 0
cena.render.engine = "CYCLES"
cena.cycles.device = "CPU"
cena.cycles.samples = 1
cena.render.bake.use_selected_to_active = True
cena.render.bake.cage_extrusion = 0.012
cena.render.bake.max_ray_distance = 0.05
cena.render.bake.margin = 16
alta.hide_set(False)
alta.hide_render = False
for m in alta.modifiers:
    m.show_render = m.show_viewport = False
bpy.ops.object.select_all(action="DESELECT")
alta.select_set(True)
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.object.bake(type="EMIT")
img_out.filepath_raw = tex_out
img_out.file_format = "PNG"
img_out.save()
alta.hide_set(True)
alta.hide_render = True
print("bake salvo", tex_out)

# --- 3. Cor de vértice e brilho -------------------------------------------------------------------------------------
img = bpy.data.images.load(tex_out, check_existing=False)
img.name = "velamar_atlas"
W, H = img.size
pix = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)
uv = me.uv_layers["UVMap"].data
if "Cor" in me.color_attributes:
    me.color_attributes.remove(me.color_attributes["Cor"])
cor = me.color_attributes.new("Cor", "FLOAT_COLOR", "CORNER")
peca = [d.value for d in me.attributes["peca"].data]
i_cab = nomes.index("Cabeca")
n_brilho = {"risca": 0, "olho": 0}
for poli in me.polygons:
    for li, vi in zip(poli.loop_indices, poli.vertices):
        u, v = uv[li].uv
        x = min(W - 1, max(0, int(u * W)))
        y = min(H - 1, max(0, int(v * H)))
        sr, sg, sb, _a = pix[y, x]
        r, g, b = [(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in (sr, sg, sb)]
        brilho = 0.0
        # turquesa aceso das riscas de raio e pintas: verde e azul altos, vermelho bem mais baixo
        if sg > 0.86 and sb > 0.86 and sr < 0.62 and sg - sr > 0.38:
            brilho = 0.7
            n_brilho["risca"] += 1
        # olhos: quase brancos azulados na cabeça (os mais claros da cabeça)
        elif peca[vi] == i_cab and sr > 0.72 and sg > 0.93 and sb > 0.95:
            brilho = 0.85
            n_brilho["olho"] += 1
        cor.data[li].color = (r, g, b, 1.0 - brilho)
me.color_attributes.active_color = cor
me.color_attributes.render_color_index = me.color_attributes.find("Cor")
print("cantos com brilho:", n_brilho, "de", len(uv))

# --- 4. Material final ----------------------------------------------------------------------------------------------
nt.nodes.clear()
t = nt.nodes.new("ShaderNodeTexImage")
img.pack()
t.image = img
bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
out = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(bsdf.outputs[0], out.inputs["Surface"])
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
