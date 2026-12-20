"""Fumarel v3, passo 6: juba de fumaça mais volumosa e a máscara de ondulação da fumaça.

1. Mechas de fumaça (sólidos fechados, finas e afiladas, seção achatada) "penteadas" sobre a pele: cada estação fica
   a poucos cm acima da superfície mais próxima, deitando para trás pelo pescoço e dorso em S. Poucas e curtas no
   crânio (sobem no máximo ~0,05), o volume no pescoço e nos ombros. Pesos copiados da pele mais próxima (acompanham
   o corpo em todos os clipes). Fiapos curtos atrás de cada pulso/jarrete, rígidos no osso (Forearm, Shin).
   Cor: cinza-fumaça escuro na raiz (perto da pelagem escura) clareando para a ponta; brasa na raiz de algumas.
2. UV dos fiapos: metades frente/verso (corte), SLIM, empacotadas num retângulo LIVRE do atlas (as ilhas da v3 não
   mudam); o retângulo é pintado por código a partir da cor de vértice (brasa na raiz, cinza-fumaça, ponta clara,
   com estrias) e sangrado.
3. Segundo canal de UV "Onda" (vai no glTF como TEXCOORD_1 = UV2 no Godot): x = quanto o vértice ondula (0 a 1;
   raiz 0, ponta 1), y = fase. Ondulam: os fiapos novos, a chama da cauda (Tail5) e as pontas da juba da própria malha
   (o que sobe acima da linha do dorso no pescoço e nos ombros). O shader toon e o contorno leem isso (forca_onda).

Uso: python 06_fumaca.py -- <mestre.blend> <atlas_entrada.png> <atlas_saida.png>
"""
import math
import os
import random
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image

sys.path.insert(0, os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "_comum")))
import pecas as P  # noqa: E402

mestre, atlas_in, atlas_out = sys.argv[sys.argv.index("--") + 1:][:3]
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene
corpo = bpy.data.collections["LOW"].objects[0]
arm = bpy.data.objects["Esqueleto"]
me = corpo.data
sorteio = random.Random(3)
bvh = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])

# Cores LINEARES (a pintura converte para sRGB): raiz perto da pelagem escura, clareando para a ponta; nada de
# lavanda claro chapado.
FUMACA_RAIZ = (0.16, 0.155, 0.165)   # sRGB ~ (112, 110, 113): pelagem escura
FUMACA_MEIO = (0.36, 0.355, 0.365)    # sRGB ~ (161, 160, 162)
FUMACA_PONTA = (0.62, 0.615, 0.625)   # sRGB ~ (206, 205, 207)
BRASA = (0.80, 0.24, 0.04)

kd_corpo = __import__("mathutils").kdtree.KDTree(len(me.vertices))
for v in me.vertices:
    kd_corpo.insert(v.co, v.index)
kd_corpo.balance()


# Eixo do corpo (cabeça → nuca → ombros → dorso), pelas pontas dos ossos; as mechas correm em volta dele.
EIXO = sorted([arm.data.bones[n].tail_local.copy() for n in ("Head", "Neck", "Chest", "Spine")]
              + [arm.data.bones["Spine"].head_local.copy()], key=lambda v: v.y)


def eixo_em(y):
    for a, b in zip(EIXO, EIXO[1:]):
        if a.y <= y <= b.y:
            return a.lerp(b, (y - a.y) / (b.y - a.y))
    return EIXO[0] if y < EIXO[0].y else EIXO[-1]


def raio_pele(centro, u):
    """Distância do eixo até a PELE na direção u: primeira face que o raio de dentro encontra (os espinhos e os
    fiapos da malha gerada ficam mais para fora e não contam)."""
    hit = bvh.ray_cast(centro, u, 2.0)
    return (hit[0] - centro).length if hit[0] is not None else 0.0


def pentear(raiz_pt, direcao, comp, altura, onda_lat, fase, n):
    """Mecha "penteada": corre para trás em volta do eixo do corpo (ângulo em volta do eixo quase fixo, descendo um
    pouco nos lados), sempre a `altura(s)` acima da pele medida do eixo para fora. Não sobe por espinhos nem chifres
    da malha gerada e não entra no corpo. S lateral suave de um período."""
    a0 = eixo_em(raiz_pt.y)
    rv = raiz_pt - a0
    ang0 = math.atan2(rv.x, rv.z)
    desce = direcao[0] if isinstance(direcao, tuple) else 0.0  # radianos a mais no fim (escorre pelo flanco)
    cs, us, rs = [], [], []
    for j in range(n):
        s_ = j / (n - 1)
        c0 = eixo_em(raiz_pt.y + comp * s_)
        ang = ang0 + desce * s_ + onda_lat * math.sin(2 * math.pi * s_ + fase) * s_
        u = Vector((math.sin(ang), 0.0, math.cos(ang)))
        cs.append(c0)
        us.append(u)
        rs.append(raio_pele(c0, u))
    # Pele contínua: um raio que escapa por um buraco ou acerta um pedaço solto não vira salto (±4 cm por estação),
    # depois alisa.
    rs[0] = rv.length
    for j in range(1, n):
        rs[j] = min(max(rs[j], rs[j - 1] - 0.04), rs[j - 1] + 0.04)
    for _ in range(2):
        rs = [rs[0]] + [(rs[j - 1] + 2 * rs[j] + rs[j + 1]) / 4 for j in range(1, n - 1)] + [rs[-1]]
    pts = [c0 + u * (r + altura(j / (n - 1))) for j, (c0, u, r) in enumerate(zip(cs, us, rs))]
    pts[0] = raiz_pt.copy()
    return pts, us


def mecha(c, raiz_pt, direcao, comp, larg, esp, h_max, fase, brasa, n=11, onda_lat=0.22):
    """Mecha de fumaça (fita achatada que afina até a ponta), deitada sobre o corpo; só a ponta levanta um pouco."""
    pts, normais = pentear(raiz_pt, direcao, comp,
                           lambda s_: 0.006 + 0.025 * s_ + h_max * max(0.0, (s_ - 0.6) / 0.4) ** 2, onda_lat, fase, n)
    pf = [min(1.0, 0.45 + s_ * 2.5) * (1.0 - s_) ** 0.9 for s_ in (i / (n - 1) for i in range(n))]
    lats = [nm.cross(t).normalized() for nm, t in zip(normais, P.tangentes(pts))]

    def cor(s_, _l):
        if brasa and s_ < 0.14:
            return (P.mistura(BRASA, FUMACA_RAIZ, s_ / 0.14), 0.5 * (1 - s_ / 0.14))
        base = P.mistura(FUMACA_RAIZ, FUMACA_MEIO, min(1.0, s_ / 0.45)) if s_ < 0.45 else \
            P.mistura(FUMACA_MEIO, FUMACA_PONTA, (s_ - 0.45) / 0.55)
        return (base, 0.0)

    ini = len(c.v)
    P.varrer(c, pts, [larg * f for f in pf], [esp * f for f in pf], lats, lados=5, cor=cor)
    for i in range(ini, len(c.v)):
        d = [(c.v[i] - q).length for q in pts]
        k = d.index(min(d))
        ONDA[(c.nome, i)] = (k / (n - 1), fase)


def pele(y, angulo, _z_eixo=None, x_eixo=0.0):
    """Ponto da pele em volta do eixo do corpo: ângulo 0 = topo, +90 = lado esquerdo (+X). O raio sai de DENTRO
    (do eixo), então acha a pele e não a ponta de um espinho/chifre da malha gerada."""
    a = math.radians(angulo)
    dirr = Vector((math.sin(a), 0.0, math.cos(a)))
    centro = eixo_em(y) + Vector((x_eixo, 0.0, 0.0))
    return centro + dirr * (raio_pele(centro, dirr) - 0.008)


ONDA = {}
grupos = []  # (Construtor, osso rígido ou None = pesos da pele mais próxima, nome da peça)
# Cabeça: 3 mechas curtas, do alto do crânio (entre as orelhas) deitando para a nuca; sobem no máximo ~0,05.
c = P.Construtor("Juba.Head", P.rigido("Head"))
for x, comp, fase, brasa in ((0.0, 0.22, 0.3, True), (0.05, 0.18, 2.1, False), (-0.05, 0.19, 4.0, False)):
    mecha(c, pele(-1.03, 0, 1.18, x), (0.0,), comp, 0.040, 0.012, 0.0,
          fase, brasa, n=9, onda_lat=0.08)
grupos.append((c, None, "Juba.Head"))
# Pescoço e ombros: o volume. Mechas finas em leque em volta do pescoço, escorrendo para trás pelo dorso e flancos.
c = P.Construtor("Juba.Neck", P.rigido("Neck"))
for y, ang, comp, fase, brasa in ((-1.00, 0, 0.46, 0.5, True), (-0.98, 35, 0.42, 1.7, False),
                                  (-0.98, -35, 0.43, 2.9, True), (-0.95, 70, 0.38, 4.1, False),
                                  (-0.95, -70, 0.38, 5.3, False), (-0.90, 15, 0.44, 0.9, False),
                                  (-0.90, -15, 0.45, 3.4, False), (-0.86, 55, 0.36, 2.2, True),
                                  (-0.86, -55, 0.36, 4.7, False)):
    lado = math.sin(math.radians(ang))
    mecha(c, pele(y, ang, 1.18), (0.35 * lado,), comp, 0.052, 0.014, 0.05,
          fase, brasa)
grupos.append((c, None, "Juba.Neck"))
c = P.Construtor("Juba.Chest", P.rigido("Chest"))
for y, ang, comp, fase, brasa in ((-0.74, 80, 0.32, 1.1, True), (-0.74, -80, 0.32, 3.8, True),
                                  (-0.68, 40, 0.34, 5.0, False), (-0.68, -40, 0.34, 0.2, False)):
    lado = math.sin(math.radians(ang))
    mecha(c, pele(y, ang, 0.98), (0.30 * lado,), comp, 0.048, 0.013, 0.05, fase, brasa,
          n=10)
grupos.append((c, None, "Juba.Chest"))
# Fiapos curtos atrás do pulso e do jarrete (subindo, como no conceito); rígidos no osso.
for lado, s in (("L", 1.0), ("R", -1.0)):
    for osso, ref in ((f"Forearm.{lado}", arm.data.bones[f"Hand.{lado}"].head_local),
                      (f"Shin.{lado}", arm.data.bones[f"Foot.{lado}"].head_local)):
        c = P.Construtor("Fiapo." + osso, P.rigido(osso))
        b0 = ref + Vector((s * 0.03, 0.07, 0.04))
        pts = [b0 + Vector((s * 0.012 * math.sin(3 * t), 0.07 * math.sin(1.4 * t), 0.17 * t))
               for t in (i / 6 for i in range(7))]
        fase = sorteio.uniform(0, 6.28)
        pf = [(1 - t) ** 0.8 for t in (i / 6 for i in range(7))]
        ini = len(c.v)
        P.varrer(c, pts, [0.022 * f for f in pf], [0.011 * f for f in pf], Vector((1, 0, 0)), lados=5,
                 cor=lambda s_, _l: ((P.mistura(FUMACA_RAIZ, FUMACA_PONTA, s_)), 0.0))
        for i in range(ini, len(c.v)):
            d = [(c.v[i] - q).length for q in pts]
            ONDA[(c.nome, i)] = (d.index(min(d)) / 6, fase)
        grupos.append((c, osso, "Fiapo." + osso))

# --- objetos, UV própria (corte frente/verso + SLIM), pesos rígidos ---------------------------------------------
novos = []
nomes = corpo["pecas"].split(",")
todos = nomes + [g[2] for g in grupos if g[2] not in nomes]
gn_corpo = {g.index: g.name for g in corpo.vertex_groups}
for c, osso, nome_peca in grupos:
    ob = c.objeto(bpy.data.collections["LOW"])
    me_n = ob.data
    me_n.uv_layers.new(name="UVMap")
    bm = bmesh.new()
    bm.from_mesh(me_n)
    corte = bm.verts.layers.int.get("corte")
    for e in bm.edges:
        e.seam = (e.verts[0][corte], e.verts[1][corte]) in ((1, 1), (1, 2), (2, 1))
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bm.to_mesh(me_n)
    bm.free()
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", margin=0.01)
    bpy.ops.object.mode_set(mode="OBJECT")
    if osso:
        g = ob.vertex_groups.new(name=osso)
        g.add(list(range(len(me_n.vertices))), 1.0, "REPLACE")
    else:
        # Mecha da juba: pesos da pele mais próxima (4 vizinhos), então ela acompanha o corpo em todos os clipes e
        # não atravessa nem se solta do tronco quando ele dobra.
        for v in me_n.vertices:
            soma = {}
            for co, idx, dist in kd_corpo.find_n(v.co, 4):
                w0 = 1.0 / max(dist, 1e-3)
                for gg in me.vertices[idx].groups:
                    nome_g = gn_corpo[gg.group]
                    soma[nome_g] = soma.get(nome_g, 0.0) + gg.weight * w0
            top = sorted(soma.items(), key=lambda t: -t[1])[:4]
            tot = sum(w for _n, w in top)
            for nome_g, w in top:
                grp = ob.vertex_groups.get(nome_g) or ob.vertex_groups.new(name=nome_g)
                grp.add([v.index], w / tot, "REPLACE")
    at_p = me_n.attributes.get("peca") or me_n.attributes.new("peca", "INT", "POINT")
    at_p.data.foreach_set("value", [todos.index(nome_peca)] * len(me_n.vertices))
    onda = me_n.uv_layers.new(name="Onda")
    for poli in me_n.polygons:
        for v, li in zip(poli.vertices, poli.loop_indices):
            s_, fase = ONDA.get((c.nome, v), (0.0, 0.0))
            onda.data[li].uv = (s_ ** 1.2, (fase / math.tau) % 1.0)
    novos.append(ob)

# Empacota as ilhas dos fiapos juntas num quadrado [0,1] (num objeto temporário unido) e depois leva para o retângulo
# livre do atlas.
bpy.ops.object.select_all(action="DESELECT")
for ob in novos:
    ob.select_set(True)
bpy.context.view_layer.objects.active = novos[0]
bpy.ops.object.join()
fiapos = novos[0]
fiapos.name = "Fiapos"
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.uv.pack_islands(rotate=True, margin=0.01, shape_method="CONCAVE", scale=True)
bpy.ops.object.mode_set(mode="OBJECT")


def ret_livre(uv_data, polys, N=128):
    """Maior retângulo vazio na ocupação da UV atual (grade N x N), em coordenadas UV."""
    from PIL import ImageDraw
    occ = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(occ)
    for p in polys:
        pts = [(uv_data[li].uv.x * N, (1 - uv_data[li].uv.y) * N) for li in p.loop_indices]
        d.polygon(pts, fill=255, outline=255)
    o = np.asarray(occ) > 0
    o = o | np.roll(o, 1, 0) | np.roll(o, -1, 0) | np.roll(o, 1, 1) | np.roll(o, -1, 1)  # margem
    alturas = np.zeros(N, int)
    melhor = (0, 0, 0, 0, 0)
    for y in range(N):
        alturas = np.where(o[y], 0, alturas + 1)
        pilha = []
        for x in range(N + 1):
            h = alturas[x] if x < N else 0
            ini = x
            while pilha and pilha[-1][1] > h:
                xi, hi = pilha.pop()
                area = hi * (x - xi)
                if area > melhor[0] and min(hi, x - xi) > 6:
                    melhor = (area, xi, y - hi + 1, x - xi, hi)
                ini = xi
            pilha.append((ini, h))
    _a, x0, y0, w, h = melhor
    return x0 / N, 1 - (y0 + h) / N, w / N, h / N  # u0, v0, largura, altura


uv_main = me.uv_layers["UVMap"].data
u0, v0, wr, hr = ret_livre(uv_main, me.polygons)
print(f"retângulo livre no atlas: u {u0:.3f} v {v0:.3f} {wr:.3f} x {hr:.3f}")

# Empacotamento em prateleiras dentro do retângulo (que costuma ser uma faixa larga e baixa): cada ilha deitada na
# horizontal, enfileiradas da esquerda para a direita, com a maior escala comum que caiba.
from bpy_extras import mesh_utils  # noqa: E402

uv_f = fiapos.data.uv_layers["UVMap"].data
ilhas = mesh_utils.mesh_linked_uv_islands(fiapos.data)
caixas = []
for ilha in ilhas:
    loops = [li for pi in ilha for li in fiapos.data.polygons[pi].loop_indices]
    xs = [uv_f[li].uv.x for li in loops]
    ys = [uv_f[li].uv.y for li in loops]
    w, h = max(xs) - min(xs), max(ys) - min(ys)
    girar = h > w
    caixas.append((loops, min(xs), min(ys), w, h, girar))
caixas.sort(key=lambda c: -(c[4] if c[5] else c[3]))
MARGEM = 0.004


def arranjo(esc):
    x = y = alt_fila = 0.0
    pos = []
    for loops, mx, my, w, h, girar in caixas:
        lw, lh = ((h, w) if girar else (w, h))
        lw, lh = lw * esc + MARGEM, lh * esc + MARGEM
        if lw > wr:  # uma ilha sozinha mais larga que a faixa: escala grande demais
            return pos, float("inf")
        if x + lw > wr:
            x, y = 0.0, y + alt_fila
            alt_fila = 0.0
        pos.append((x, y))
        x += lw
        alt_fila = max(alt_fila, lh)
    return pos, y + alt_fila


baixo, alto = 0.01, 10.0
for _ in range(40):
    meio = (baixo + alto) / 2
    if arranjo(meio)[1] <= hr:
        baixo = meio
    else:
        alto = meio
esc = baixo
pos, _alt = arranjo(esc)
for (loops, mx, my, w, h, girar), (px, py) in zip(caixas, pos):
    for li in loops:
        u, v = uv_f[li].uv.x - mx, uv_f[li].uv.y - my
        if girar:
            u, v = v, w - u
        uv_f[li].uv = (u0 + px + u * esc, v0 + py + v * esc)
print(f"fiapos: {len(caixas)} ilhas na faixa, escala {esc:.3f}")

# Pinta o retângulo: cor de vértice interpolada + estrias de fumaça; sangra em volta (só dentro do retângulo).
TAM = 2048
atlas = np.asarray(Image.open(atlas_in).convert("RGB").resize((TAM, TAM)), float).copy()
cor_f = fiapos.data.color_attributes["Cor"].data
fiapos.data.calc_loop_triangles()
pintado = np.zeros((TAM, TAM), bool)
rng = np.random.default_rng(4)
estrias = rng.normal(0, 1, (TAM, 1)).repeat(TAM, axis=1)  # variação por linha (estrias ao longo do u)


def srgb(c):
    return np.array([(x * 12.92 if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055) * 255 for x in c[:3]])


for lt in fiapos.data.loop_triangles:
    pts = np.array([[uv_f[l].uv.x * (TAM - 1), (1 - uv_f[l].uv.y) * (TAM - 1)] for l in lt.loops])
    cb = [srgb(cor_f[l].color) for l in lt.loops]
    x0, y0 = np.maximum(0, np.floor(pts.min(0)).astype(int) - 1)
    x1, y1 = np.minimum(TAM - 1, np.ceil(pts.max(0)).astype(int) + 1)
    if x1 < x0 or y1 < y0:
        continue
    gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
    (ax_, ay), (bx, by), (cx, cy) = pts
    den = (by - cy) * (ax_ - cx) + (cx - bx) * (ay - cy)
    if abs(den) < 1e-9:
        continue
    l1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
    l2 = ((cy - ay) * (gx - cx) + (ax_ - cx) * (gy - cy)) / den
    l3 = 1 - l1 - l2
    m = (l1 >= -0.03) & (l2 >= -0.03) & (l3 >= -0.03)
    cor = l1[..., None] * cb[0] + l2[..., None] * cb[1] + l3[..., None] * cb[2]
    cor = cor + estrias[y0:y1 + 1, x0:x1 + 1, None] * 9.0
    reg = atlas[y0:y1 + 1, x0:x1 + 1]
    reg[m] = np.clip(cor[m], 0, 255)
    pintado[y0:y1 + 1, x0:x1 + 1] |= m
X0, Y0 = int(u0 * TAM), int((1 - v0 - hr) * TAM)
X1, Y1 = int((u0 + wr) * TAM), int((1 - v0) * TAM)
dentro = np.zeros((TAM, TAM), bool)
dentro[Y0:Y1, X0:X1] = True
feito = pintado.copy()
for _ in range(16):
    soma = np.zeros_like(atlas)
    n = np.zeros((TAM, TAM))
    for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        f = np.roll(np.roll(feito, oy, 0), ox, 1)
        soma += np.where(f[..., None], np.roll(np.roll(atlas, oy, 0), ox, 1), 0)
        n += f
    novo = ~feito & dentro & (n > 0)
    atlas[novo] = soma[novo] / n[novo][:, None]
    feito |= novo
Image.fromarray(np.clip(atlas, 0, 255).astype(np.uint8)).save(atlas_out)

# --- máscara de ondulação na malha principal ---------------------------------------------------------------------
onda = me.uv_layers.get("Onda") or me.uv_layers.new(name="Onda")
me.uv_layers.active = me.uv_layers["UVMap"]
gn = {g.index: g.name for g in corpo.vertex_groups}
ossos = {b.name: b for b in arm.data.bones}
cab5 = ossos["Tail5"].head_local
fim5 = ossos["Tail5"].tail_local


def z_dorso(y):
    """Altura da linha do dorso (espinha dos ossos + 0,20) em y: o que sobe acima disso no pescoço/ombros é juba."""
    cadeia = [(b.head_local.y, b.head_local.z) for b in (ossos["Hips"], ossos["Spine"], ossos["Chest"], ossos["Neck"],
                                                         ossos["Head"])]
    cadeia.sort()
    for (ya, za), (yb, zb) in zip(cadeia, cadeia[1:]):
        if ya <= y <= yb:
            return za + (zb - za) * (y - ya) / (yb - ya) + 0.20
    return cadeia[0][1] + 0.20 if y < cadeia[0][0] else cadeia[-1][1] + 0.20


mascara = []
for v in me.vertices:
    dom = gn[max(v.groups, key=lambda g: g.weight).group]
    m = 0.0
    if dom == "Tail5":
        ab = fim5 - cab5
        m = max(0.0, min(1.0, (v.co - cab5).dot(ab) / ab.length_squared)) ** 1.2
    elif -1.05 < v.co.y < -0.35:
        m = max(0.0, min(1.0, (v.co.z - z_dorso(v.co.y)) / 0.25))
    mascara.append(m)
for poli in me.polygons:
    for v, li in zip(poli.vertices, poli.loop_indices):
        co = me.vertices[v].co
        onda.data[li].uv = (mascara[v] * 0.7, ((co.x * 3.1 + co.y * 1.7) % 1.0))  # a juba da malha ondula menos

# --- junta os fiapos na malha principal --------------------------------------------------------------------------
for nome_at in ("regra", "lado", "corte", "lk"):
    if nome_at in fiapos.data.attributes:
        fiapos.data.attributes.remove(fiapos.data.attributes[nome_at])
mat = me.materials[0]
fiapos.data.materials.clear()
fiapos.data.materials.append(mat)
tris_fiapos = len(fiapos.data.polygons)
bpy.ops.object.select_all(action="DESELECT")
fiapos.select_set(True)
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.object.join()
corpo["pecas"] = ",".join(todos)
me = corpo.data
me.uv_layers.active = me.uv_layers["UVMap"]
for i, uvl in enumerate(me.uv_layers):
    uvl.active_render = uvl.name == "UVMap"
img = next(n.image for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
if img.packed_file:
    img.unpack(method="REMOVE")
img.filepath = os.path.abspath(atlas_out)
img.source = "FILE"
img.reload()
img.pack()
tris = sum(len(p.vertices) - 2 for p in me.polygons)
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print(f"fiapos: {tris_fiapos} triângulos; malha final {tris} triângulos; "
      f"vértices que ondulam: {sum(1 for m in mascara if m > 0)} da malha + os fiapos novos")
