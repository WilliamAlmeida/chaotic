"""Pirocanto v2: rosto modelado de verdade, sobre a malha final da v1 (o UV das outras peças fica idêntico).

Parte da v1 texturizada (pirocanto_texturizado.blend) e:
  1. tira a cabeça antiga (as faces do tronco acima do anel do pescoço, z = 1,728, que já era costura de UV);
  2. modela uma cabeça nova presa ao mesmo anel (soldada, sem fresta): mais colunas na frente do rosto e uma camada
     de "escultura por função" (testa com degrau de sobrancelha, órbitas onde os olhos assentam, nariz fino, maçãs,
     bochecha funda, queixo afinado, boca de canto aberta com lábio). Continua carvão, com leve variação;
  3. desdobra só a cabeça e encaixa a ilha nova dentro da caixa da ilha antiga (as outras ilhas não se mexem);
  4. reposiciona olhos, boca e as duas chamas claras da testa (que de frente pareciam "orelhas") com a MESMA
     topologia, então os UVs delas não mudam;
  5. pinta a ilha da cabeça no atlas a partir da cor de vértice (carvão com maçãs e testa um pouco mais claras,
     órbitas e boca mais escuras), troca a imagem do material e grava pirocanto_v2.blend.

Uso: python 01_rosto_v2.py -- <v1_texturizado.blend> <atlas_entrada.png> <saida_v2.blend> <atlas_saida.png>
"""
import math
import os
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
BUILD_V1 = os.path.normpath(os.path.join(AQUI, "..", "..", "build"))
sys.path.insert(0, BUILD_V1)
import pecas as P  # noqa: E402

v1, atlas_in, saida, atlas_out = sys.argv[sys.argv.index("--") + 1:][:4]
bpy.ops.wm.open_mainfile(filepath=v1)
corpo = bpy.data.objects["Pirocanto"]
me = corpo.data
nomes = corpo["pecas"].split(",")
I_TRONCO, I_ROSTO, I_COROA = nomes.index("Tronco"), nomes.index("Rosto"), nomes.index("Coroa")
Z_PESCOCO = 1.728

# Código da v1 reaproveitado (curva suave, perfil de chama e a lista da coroa), lido do 03_modelo.py.
fonte_v1 = open(os.path.join(BUILD_V1, "03_modelo.py"), encoding="utf-8").read()
ns = {"Vector": Vector, "math": math}
exec(fonte_v1[fonte_v1.index("def curva(pts, n):"):fonte_v1.index("def guardar(c, uv=")], ns)
exec(fonte_v1[fonte_v1.index("LINGUAS_COROA = ["):fonte_v1.index('c = Construtor("Coroa"')], ns)
curva, perfil_chama, LINGUAS_COROA = ns["curva"], ns["perfil_chama"], ns["LINGUAS_COROA"]

# =====================================================================================================================
# 1. Cabeça nova
# =====================================================================================================================
# Perfil da v1 (z, cy, ax, by), interpolado; o rosto do conceito é esguio, com queixo fino.
PERFIL = [(1.728, -0.022, 0.040, 0.052), (1.755, -0.044, 0.040, 0.072), (1.780, -0.050, 0.056, 0.082),
          (1.812, -0.050, 0.073, 0.090), (1.850, -0.048, 0.087, 0.096), (1.890, -0.045, 0.091, 0.097),
          (1.925, -0.040, 0.084, 0.090), (1.955, -0.034, 0.066, 0.072), (1.972, -0.030, 0.040, 0.044)]


def perfil(z):
    for a, b in zip(PERFIL, PERFIL[1:]):
        if a[0] <= z <= b[0]:
            k = (z - a[0]) / (b[0] - a[0])
            return [a[i] * (1 - k) + b[i] * k for i in range(1, 4)]
    return list(PERFIL[-1][1:])


def gauss(dx, dz, sx, sz):
    return math.exp(-(dx / sx) ** 2 - (dz / sz) ** 2)


def suave(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


def relevo(x, z, frente):
    """Deslocamento (m) para fora da superfície no ponto (x, z) do rosto; frente = quanto o ponto olha para a frente."""
    ax_ = abs(x)
    d = 0.0
    # Órbitas: onde os olhos acesos assentam (centro dos olhos: x ±0,04, z 1,893).
    d -= 0.011 * gauss(ax_ - 0.040, z - 1.893, 0.021, 0.012)
    # Testa com degrau de sobrancelha, descendo para o meio (olhar intenso do conceito).
    z_sobr = 1.907 + 0.17 * ax_
    janela = math.exp(-(max(0.0, ax_ - 0.062) / 0.010) ** 2)
    d += 0.009 * math.exp(-((z - z_sobr) / 0.0065) ** 2) * janela
    d += 0.003 * gauss(x, z - 1.935, 0.05, 0.02)  # testa um pouco cheia
    # Nariz fino: cresce da ponte (z 1,888) até a ponta (z 1,842) e corta embaixo.
    if 1.842 <= z <= 1.888:
        h = 0.004 + 0.012 * suave((1.888 - z) / 0.046)
    elif 1.830 <= z < 1.842:
        h = 0.016 * (z - 1.830) / 0.012
    else:
        h = 0.0
    d += h * math.exp(-(x / 0.0075) ** 2)
    d += 0.003 * gauss(ax_ - 0.011, z - 1.841, 0.006, 0.006)  # asas do nariz
    # Maçãs do rosto e a bochecha funda logo abaixo.
    d += 0.008 * gauss(ax_ - 0.064, z - 1.858, 0.019, 0.014)
    d -= 0.005 * gauss(ax_ - 0.050, z - 1.823, 0.015, 0.011)
    # Boca de canto aberta: cavidade com lábio em volta.
    r_boca = math.sqrt(x ** 2 + ((z - 1.812) * 1.25) ** 2)
    d -= 0.012 * gauss(x, z - 1.812, 0.012, 0.0095)
    d += 0.004 * math.exp(-((r_boca - 0.018) / 0.0045) ** 2)
    # Queixo fino e um pouco à frente.
    d += 0.006 * gauss(x, z - 1.764, 0.012, 0.011)
    return d * frente


N_COL = 40
ZS = [1.742 + 0.014 * i for i in range(17)]  # 1,742 .. 1,966
POLO = Vector((0.0, -0.030, 1.985))


def ponto_cabeca(t, z):
    """t de -1 a 1 em volta (0 = frente); mais colunas na frente do rosto."""
    th = math.pi * (0.45 * t + 0.55 * t ** 3)
    cy, ax, by = perfil(z)
    ax *= 1 - 0.16 * suave((1.800 - z) / 0.05)  # queixo afinado
    e = 2.15
    sa, ca = math.sin(th), math.cos(th)
    x = math.copysign(abs(sa) ** (2 / e), sa) * ax
    y = cy - math.copysign(abs(ca) ** (2 / e), ca) * by
    frente = max(0.0, ca) ** 1.5
    d = relevo(x, z, frente)
    radial = Vector((x, y - cy, 0.0))
    radial = radial.normalized() if radial.length > 1e-6 else Vector((0, -1, 0))
    return Vector((x, y, z)) + radial * d, d


bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
bm.faces.ensure_lookup_table()
L_PECA = bm.verts.layers.int["peca"]
L_REGRA = bm.verts.layers.int["regra"]
L_UV = bm.loops.layers.uv.active
L_COR = bm.loops.layers.float_color["Cor"]
L_LADO = bm.faces.layers.int["lado"]
L_DEF = bm.verts.layers.deform.verify()
grupo = {g.name: g.index for g in corpo.vertex_groups}

# Faces da cabeça antiga e a caixa da ilha dela no atlas.
velhas = [f for f in bm.faces if all(v[L_PECA] == I_TRONCO for v in f.verts)
          and all(v.co.z >= Z_PESCOCO - 1e-5 for v in f.verts) and any(v.co.z > Z_PESCOCO + 1e-4 for v in f.verts)]
uvs = [l[L_UV].uv.copy() for f in velhas for l in f.loops]
caixa = (min(u.x for u in uvs), min(u.y for u in uvs), max(u.x for u in uvs), max(u.y for u in uvs))
tris_velhos = sum(len(f.verts) - 2 for f in velhas)
anel = list({v for f in velhas for v in f.verts if abs(v.co.z - Z_PESCOCO) < 1e-4})
soltas = list({v for f in velhas for v in f.verts if v.co.z > Z_PESCOCO + 1e-4})
bmesh.ops.delete(bm, geom=velhas, context="FACES_ONLY")
bmesh.ops.delete(bm, geom=soltas, context="VERTS")
print(f"cabeça antiga: {len(velhas)} faces ({tris_velhos} tri), ilha UV {tuple(round(c, 3) for c in caixa)}, "
      f"anel do pescoço com {len(anel)} vértices")

CARVAO = (0.14, 0.12, 0.14)
CARVAO_CLARO = (0.38, 0.31, 0.33)  # saliências (testa, maçãs, nariz) bem mais claras: o toon escuro come o relevo
CARVAO_ESCURO = (0.07, 0.05, 0.06)


def cor_relevo(d):
    k = max(-1.0, min(1.0, d / 0.007))
    alvo = CARVAO_CLARO if k > 0 else CARVAO_ESCURO
    return P.linear(P.mistura(CARVAO, alvo, abs(k)))


def pesos(v, z):
    if z >= 1.750:
        v[L_DEF][grupo["Head"]] = 1.0
    else:
        k = (1.750 - z) / 0.085
        v[L_DEF][grupo["Head"]] = 1 - k
        v[L_DEF][grupo["Neck"]] = k


novas_faces = []
cores_v = {}
aneis = []
for z in ZS:
    linha = []
    for k in range(N_COL):
        t = -1 + 2 * k / N_COL  # k = 0 é a nuca (t = -1): costura de UV
        p, d = ponto_cabeca(t, z)
        v = bm.verts.new(p)
        v[L_PECA] = I_TRONCO
        v[L_REGRA] = P.CADEIA
        pesos(v, z)
        cores_v[v] = cor_relevo(d)
        linha.append(v)
    aneis.append(linha)
polo = bm.verts.new(POLO)
polo[L_PECA] = I_TRONCO
polo[L_REGRA] = P.CADEIA
pesos(polo, POLO.z)
cores_v[polo] = cor_relevo(0)
for v in anel:
    cores_v[v] = cor_relevo(0)


def face(vs):
    f = bm.faces.new(vs)
    f[L_LADO] = 0
    f.smooth = True
    for l in f.loops:
        l[L_COR] = cores_v[l.vert]
    novas_faces.append(f)
    return f


def ang(v, cy):
    return math.atan2(v.co.x, -(v.co.y - cy)) % math.tau


# Zíper do anel do pescoço (20 vértices) para o primeiro anel da cabeça (40), pela ordem dos ângulos.
cy0 = perfil(ZS[0])[0]
a0 = sorted(anel, key=lambda v: ang(v, -0.022))
a1 = sorted(aneis[0], key=lambda v: ang(v, cy0))
n0, n1 = len(a0), len(a1)
ang0 = [ang(v, -0.022) for v in a0] + [ang(a0[0], -0.022) + math.tau]
ang1 = [ang(v, cy0) for v in a1] + [ang(a1[0], cy0) + math.tau]
i = j = 0
while i < n0 or j < n1:
    if j >= n1 or (i < n0 and ang0[i + 1] < ang1[j + 1]):
        face([a0[i % n0], a0[(i + 1) % n0], a1[j % n1]])
        i += 1
    else:
        face([a0[i % n0], a1[(j + 1) % n1], a1[j % n1]])
        j += 1
for r in range(len(aneis) - 1):
    for k in range(N_COL):
        k2 = (k + 1) % N_COL
        face([aneis[r][k], aneis[r][k2], aneis[r + 1][k2], aneis[r + 1][k]])
for k in range(N_COL):
    face([aneis[-1][k], aneis[-1][(k + 1) % N_COL], polo])
bmesh.ops.triangulate(bm, faces=[f for f in novas_faces if len(f.verts) > 3], quad_method="BEAUTY")
novas_faces = [f for f in bm.faces if f.is_valid and all(v[L_PECA] == I_TRONCO for v in f.verts)
               and all(v.co.z >= Z_PESCOCO - 1e-5 for v in f.verts)]
# Normais para fora: recalcula a casca fechada inteira do tronco (cabeça nova soldada a ele).
casca = [f for f in bm.faces if all(v[L_PECA] == I_TRONCO for v in f.verts)]
bmesh.ops.recalc_face_normals(bm, faces=casca)
# Costuras: anel do pescoço (borda da ilha) e a coluna da nuca.
anel_set = set(anel)
nuca = {r[0] for r in aneis} | {polo}
for e in bm.edges:
    vs = set(e.verts)
    if vs <= anel_set or vs <= nuca:
        e.seam = True
tris_novos = sum(len(f.verts) - 2 for f in novas_faces)
bvh_cabeca = BVHTree.FromBMesh(bm)
bm.to_mesh(me)
bm.free()
me.update()
print(f"cabeça nova: {len(novas_faces)} faces ({tris_novos} tri)")

# =====================================================================================================================
# 2. UV só da cabeça, encaixado na caixa da ilha antiga
# =====================================================================================================================
ids_cabeca = [p.index for p in me.polygons if all(me.attributes["peca"].data[v].value == I_TRONCO for v in p.vertices)
              and all(me.vertices[v].co.z >= Z_PESCOCO - 1e-5 for v in p.vertices)]
alvo = set(ids_cabeca)
for p in me.polygons:
    p.select = p.index in alvo
for e in me.edges:
    e.select = False
for v in me.vertices:
    v.select = False
for pi in ids_cabeca:
    for v in me.polygons[pi].vertices:
        me.vertices[v].select = True
bpy.ops.object.select_all(action="DESELECT")
corpo.hide_set(False)
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.context.scene.tool_settings.use_uv_select_sync = True
bpy.ops.object.mode_set(mode="EDIT")
bpy.context.tool_settings.mesh_select_mode = (False, False, True)
bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", margin=0.0)
bpy.ops.object.mode_set(mode="OBJECT")
uv = me.uv_layers.active.data
lp = [li for pi in ids_cabeca for li in me.polygons[pi].loop_indices]
xs = [uv[li].uv.x for li in lp]
ys = [uv[li].uv.y for li in lp]
nx0, ny0, nx1, ny1 = min(xs), min(ys), max(xs), max(ys)
cw, ch = caixa[2] - caixa[0], caixa[3] - caixa[1]
melhor = None
for girar in (False, True):
    w, h = (ny1 - ny0, nx1 - nx0) if girar else (nx1 - nx0, ny1 - ny0)
    esc = min(cw / w, ch / h) * 0.97
    if melhor is None or esc > melhor[0]:
        melhor = (esc, girar)
esc, girar = melhor
cx_n, cy_n = (nx0 + nx1) / 2, (ny0 + ny1) / 2
cx_c, cy_c = (caixa[0] + caixa[2]) / 2, (caixa[1] + caixa[3]) / 2
for li in lp:
    u, v = uv[li].uv.x - cx_n, uv[li].uv.y - cy_n
    if girar:
        u, v = -v, u
    uv[li].uv = (cx_c + u * esc, cy_c + v * esc)
print(f"UV da cabeça: escala {esc:.3f}{' girada 90°' if girar else ''} dentro da caixa antiga")

# =====================================================================================================================
# 3. Olhos, boca e chamas claras da testa: mesma topologia, posições novas
# =====================================================================================================================
def superficie_frente(x, z):
    acerto = bvh_cabeca.ray_cast(Vector((x, -1.0, z)), Vector((0, 1, 0)), 2.0)
    return acerto[0].y


rosto = P.Construtor("Rosto", 0)
for s in (1.0, -1.0):
    zc = 1.893
    pts = []
    for t in (0.0, 0.25, 0.5, 0.75, 1.0):
        x = s * (0.016 + 0.048 * t)
        z = zc - 0.005 + 0.018 * t
        y = superficie_frente(x, z)
        pts.append(Vector((x, y + 0.001, z)))  # assenta no fundo da órbita
    P.varrer(rosto, pts, [0.0, 0.012, 0.0145, 0.010, 0.0], [0.0, 0.006, 0.007, 0.005, 0.0], Vector((0, 0, 1)), lados=6,
             base="nenhuma")
zb = 1.812
yb = superficie_frente(0.0, zb)  # fundo da cavidade da boca
eixo_b = Vector((0, -1, 0))
aneis_b = [
    P.anel_eixo(Vector((0, yb + 0.010, zb)), eixo_b, Vector((0, 0, 1)), 0.014, 0.011, 10),
    P.anel_eixo(Vector((0, yb - 0.003, zb)), eixo_b, Vector((0, 0, 1)), 0.0135, 0.010, 10),
    P.anel_eixo(Vector((0, yb - 0.004, zb)), eixo_b, Vector((0, 0, 1)), 0.009, 0.0068, 10),
]
P.loft(rosto, aneis_b, polo_ini=Vector((0, yb + 0.012, zb)), polo_fim=Vector((0, yb - 0.0025, zb)))

# Coroa: as duas chamas claras da frente subiam como "orelhas" (vista de frente); agora deitam na linha da testa,
# varrendo para trás. Mesma quantidade de pontos: o UV delas não muda.
# Pequenas e deitadas para trás, dentro da massa da coroa: de frente não aparecem mais como orelhas.
LINGUAS_COROA[5] = ([(0.030, -0.055, 1.940), (0.036, -0.030, 1.968), (0.036, 0.005, 1.985), (0.030, 0.045, 1.995)],
                    0.024, 0.016, True, (1, 0, 0))
LINGUAS_COROA[6] = ([(-0.030, -0.055, 1.940), (-0.036, -0.030, 1.966), (-0.036, 0.003, 1.983),
                     (-0.030, 0.042, 1.993)], 0.023, 0.015, True, (1, 0, 0))
coroa = P.Construtor("Coroa", 0)
for pts, larg, esp, _clara, lat in LINGUAS_COROA:
    n = 8
    pts = curva(pts, n)
    perf = perfil_chama(n)
    P.varrer(coroa, pts, [larg * f for f in perf], [esp * f for f in perf], Vector(lat), lados=6)

peca_v = [d.value for d in me.attributes["peca"].data]
for idx, c in ((I_ROSTO, rosto), (I_COROA, coroa)):
    vs = [i for i, p in enumerate(peca_v) if p == idx]
    assert len(vs) == len(c.v), (nomes[idx], len(vs), len(c.v))
    for i, p in zip(vs, c.v):
        me.vertices[i].co = p
me.update()
print("olhos, boca e coroa reposicionados com a mesma topologia:", len(rosto.v), len(coroa.v), "vértices")

# =====================================================================================================================
# 4. Atlas: pinta a ilha da cabeça a partir da cor de vértice (carvão com relevo) e sangra em volta
# =====================================================================================================================
TAM = 2048
atlas = np.asarray(Image.open(atlas_in).convert("RGB").resize((TAM, TAM), Image.LANCZOS), float).copy()
cor = me.color_attributes["Cor"].data
me.calc_loop_triangles()
ocupado_outros = np.zeros((TAM, TAM), bool)
pintado = np.zeros((TAM, TAM), bool)


def srgb(c):
    return np.array([(x * 12.92 if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055) * 255 for x in c[:3]])


def rasterizar(lt, cb=None):
    pts = np.array([[uv[l].uv.x * (TAM - 1), (1 - uv[l].uv.y) * (TAM - 1)] for l in lt.loops])
    x0, y0 = np.floor(pts.min(axis=0)).astype(int) - 1
    x1, y1 = np.ceil(pts.max(axis=0)).astype(int) + 1
    x0, y0, x1, y1 = max(0, x0), max(0, y0), min(TAM - 1, x1), min(TAM - 1, y1)
    gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
    (ax_, ay), (bx, by), (cx, cy) = pts
    den = (by - cy) * (ax_ - cx) + (cx - bx) * (ay - cy)
    if abs(den) < 1e-12:
        return
    l1 = ((by - cy) * (gx - cx) + (cx - bx) * (gy - cy)) / den
    l2 = ((cy - ay) * (gx - cx) + (ax_ - cx) * (gy - cy)) / den
    l3 = 1 - l1 - l2
    m = (l1 >= -0.02) & (l2 >= -0.02) & (l3 >= -0.02)
    if cb is None:
        ocupado_outros[y0:y1 + 1, x0:x1 + 1] |= m
        return
    c = l1[..., None] * cb[0] + l2[..., None] * cb[1] + l3[..., None] * cb[2]
    reg = atlas[y0:y1 + 1, x0:x1 + 1]
    reg[m] = c[m]
    pintado[y0:y1 + 1, x0:x1 + 1] |= m


for lt in me.loop_triangles:
    if lt.polygon_index in alvo:
        rasterizar(lt, [srgb(cor[l].color) for l in lt.loops])
    else:
        rasterizar(lt)
livre = ~ocupado_outros
feito = pintado.copy()
for _ in range(16):
    soma = np.zeros_like(atlas)
    n = np.zeros((TAM, TAM))
    for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        f = np.roll(np.roll(feito, oy, 0), ox, 1)
        soma += np.where(f[..., None], np.roll(np.roll(atlas, oy, 0), ox, 1), 0)
        n += f
    novo = ~feito & livre & (n > 0)
    atlas[novo] = soma[novo] / n[novo][:, None]
    feito |= novo
Image.fromarray(np.clip(atlas, 0, 255).astype(np.uint8)).save(atlas_out)
img = bpy.data.images["pirocanto_cor"]
if img.packed_file:
    img.unpack(method="REMOVE")
img.filepath = os.path.abspath(atlas_out)
img.source = "FILE"
img.reload()
img.pack()
print("atlas v2:", atlas_out)

corpo["versao"] = "v2: rosto modelado"
bpy.ops.wm.save_as_mainfile(filepath=saida)
tris = sum(len(p.vertices) - 2 for p in me.polygons)
print(f"salvo {saida}: {len(me.vertices)} vértices, {tris} triângulos (v1: {tris - tris_novos + tris_velhos})")
