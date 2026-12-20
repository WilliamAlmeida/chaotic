"""Biblioteca de pedra talhada do Talhuno v2 (bpy + bmesh), usada por 02_modelo.py.

Cada peça é um sólido fechado preso a UM osso (peso 1,0, rígido: pedra não dobra) e guarda uma cor por face
(um tom por face, valores lineares; alfa = 1 - brilho, a máscara de brilho do shader toon do jogo).

  - pedra(): bloco com chanfro largo, afinado no topo, cisalhado e com lascas (cantos cortados por planos). Todas as
    faces continuam planas (o afinamento é linear na altura e as lascas são cortes planos), então o sombreamento
    chapado não mostra dobras.
  - menir(): pedra alta e afinada ao longo de uma direção (pedras em pé dos ombros e das costas).
  - veio(): faixa fina colada na superfície de uma peça, desenhada numa vista (frente, costas, lados, cima) e
    projetada por raio na peça. Serve para as rachaduras âmbar acesas e para as runas entalhadas.
  - musgo() e capim(): remendo de musgo que acompanha a face e tufos de folhas finas.

Espaço do Blender: X = esquerda da criatura, -Y = frente, Z = cima (igual ao esqueleto do jogo).
"""
import math
import random

import bpy  # noqa: F401 (bpy antes de bmesh: é o bpy que registra o bmesh)
import bmesh
from mathutils import Euler, Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree


def linear(cor, brilho=0.0):
    """sRGB -> linear; o alfa guarda 1 - brilho (convenção do gerador antigo e do toon.gdshader)."""
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in cor) + (1.0 - brilho,)


def escala(cor, k):
    return tuple(max(0.0, min(1.0, c * k)) for c in cor)


class Peca:
    """Sólido fechado de uma peça: vértices, faces, cor linear por face e o osso que a move."""

    def __init__(self, nome, osso):
        self.nome, self.osso = nome, osso
        self.v, self.f, self.cor = [], [], []

    @staticmethod
    def de_bmesh(nome, osso, bm, cores):
        p = Peca(nome, osso)
        bm.verts.index_update()
        p.v = [v.co.copy() for v in bm.verts]
        p.f = [tuple(v.index for v in f.verts) for f in bm.faces]
        p.cor = cores
        return p

    def bvh(self):
        if not hasattr(self, "_bvh"):
            self._bvh = BVHTree.FromPolygons([tuple(v) for v in self.v], self.f)
        return self._bvh

    def tris(self):
        return sum(len(f) - 2 for f in self.f)


PECAS = []          # todas as peças, na ordem de criação
POR_NOME = {}
# Fator que encolhe as placas (não o corpo de basalto nem a cabeça) em volta do próprio centro, para abrir as
# frestas escuras entre os blocos que o conceito mostra. 02_modelo.py ajusta.
ENCOLHER = 1.0


def registrar(p):
    assert p.nome not in POR_NOME, p.nome
    PECAS.append(p)
    POR_NOME[p.nome] = p
    return p


def _rotacao(rot):
    if isinstance(rot, (Matrix, Quaternion)):
        return rot.to_matrix() if isinstance(rot, Quaternion) else rot.to_3x3()
    return Euler(tuple(math.radians(g) for g in rot), "XYZ").to_matrix()


def _normais_para_fora(bm):
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))


def _pintar(bm, nome, cor, var, brilho, cor_topo, cor_baixo=None):
    """Um tom por face: de cima mais claro, de baixo mais escuro, e um sorteio pequeno por face."""
    r = random.Random("tom:" + nome)
    cores = []
    for f in bm.faces:
        f.normal_update()
        nz = f.normal.z
        tom = cor_topo if (cor_topo is not None and nz > 0.72) else cor
        if cor_baixo is not None and nz < -0.6:
            tom = cor_baixo
        k = 1.0 + 0.14 * nz + r.uniform(-var, var)
        if nz < -0.55:
            k *= 0.82
        cores.append(linear(escala(tom, k), brilho))
    return cores


def _cortar(bm, co, no):
    """Corta o sólido pelo plano (tira o lado de `no`) e tampa o buraco com uma face plana."""
    geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no, clear_outer=True)
    borda = [e for e in bm.edges if e.is_boundary]
    if borda:
        bmesh.ops.contextual_create(bm, geom=borda)


def pedra(nome, osso, centro, tam, rot=(0, 0, 0), cor=(0.78, 0.70, 0.57), chanfro=0.22, afinar=(1.0, 1.0),
          cisalhar=(0.0, 0.0), lascas=1, var=0.07, brilho=0.0, cor_topo=None, cor_baixo=None, prof_lasca=0.28,
          facetas=None, torto=None, encolher=True):
    """Bloco talhado. `tam` (x, y, z) em metros antes de girar; `chanfro` em fração da menor medida;
    `afinar` (fx, fy) é a escala do topo em relação à base (linear na altura); `cisalhar` (dx, dy) desloca o topo
    em metros; `lascas` é quantos cantos são cortados por um plano (profundidade sorteada até `prof_lasca` da
    menor medida); `facetas` é quantas arestas recebem um chanfro largo e torto (um plano inclinado que corta uma
    faixa da face até a vizinha: é o que tira a cara de caixa); `torto` (graus) é um giro sorteado a mais, para os
    blocos não ficarem alinhados. Os padrões de `facetas` e `torto` dependem do tamanho do bloco."""
    r = random.Random(nome)
    tam = Vector(tam)
    if encolher and osso != "Head":
        tam = tam * ENCOLHER
    menor = min(tam)
    if facetas is None:
        facetas = 3 if menor >= 0.2 else (2 if menor >= 0.12 else 0)
    if torto is None:
        torto = 4.0 if menor >= 0.15 else 0.0
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * tam.x, v.co.y * tam.y, v.co.z * tam.z))
    if chanfro > 0:
        bmesh.ops.bevel(bm, geom=list(bm.verts) + list(bm.edges), offset=chanfro * menor, segments=1,
                        affect="EDGES", profile=0.5)
    # Afinar e cisalhar (lineares na altura: as faces do bloco chanfrado continuam planas).
    for v in bm.verts:
        k = v.co.z / tam.z + 0.5
        v.co.x *= 1.0 + (afinar[0] - 1.0) * k
        v.co.y *= 1.0 + (afinar[1] - 1.0) * k
        v.co.x += cisalhar[0] * k
        v.co.y += cisalhar[1] * k
    eixos = [Vector(e) for e in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]
    # Facetas: chanfro largo e torto numa aresta (face `e`, para o lado `t`).
    for _ in range(facetas):
        e = r.choice(eixos)
        t = r.choice([x for x in eixos if abs(x.dot(e)) < 0.5])
        no = (e + t * r.uniform(0.45, 0.95)).normalized()
        apoio = max(v.co.dot(no) for v in bm.verts)
        meia_t = max(v.co.dot(t) for v in bm.verts)
        prof = min(meia_t * r.uniform(0.25, 0.45), menor * 0.30)
        _cortar(bm, no * (apoio - prof * 0.8), no)
    # Lascas: cantos cortados por planos.
    cantos = [Vector((sx, sy, sz)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
    r.shuffle(cantos)
    for c in cantos[:lascas]:
        d = Vector((c.x * r.uniform(0.6, 1.4), c.y * r.uniform(0.6, 1.4), c.z * r.uniform(0.6, 1.4))).normalized()
        apoio = max(v.co.dot(d) for v in bm.verts)
        prof = menor * r.uniform(0.45, 1.0) * prof_lasca
        _cortar(bm, d * (apoio - prof), d)
    giro = _rotacao(rot)
    if torto:
        giro = giro @ Euler(tuple(math.radians(r.uniform(-torto, torto)) for _ in range(3)), "XYZ").to_matrix()
    m = Matrix.Translation(Vector(centro)) @ giro.to_4x4()
    bmesh.ops.transform(bm, verts=list(bm.verts), matrix=m)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-5)
    _normais_para_fora(bm)
    cores = _pintar(bm, nome, cor, var, brilho, cor_topo, cor_baixo)
    p = Peca.de_bmesh(nome, osso, bm, cores)
    bm.free()
    return registrar(p)


def menir(nome, osso, base, ponta, largura, cor=(0.80, 0.74, 0.62), espessura=None, ponta_frac=0.22, giro=0.0,
          lascas=1, cor_topo=None):
    """Pedra em pé: bloco alto afinado de `base` até `ponta`, seção `largura` x `espessura`."""
    base, ponta = Vector(base), Vector(ponta)
    eixo = ponta - base
    comp = eixo.length
    q = eixo.normalized().to_track_quat("Z", "Y")
    q = q @ Quaternion((0, 0, 1), math.radians(giro))
    esp = espessura or largura * 0.8
    return pedra(nome, osso, base + eixo * 0.5, (largura, esp, comp), q, cor, chanfro=0.18,
                 afinar=(ponta_frac, ponta_frac * 1.3), lascas=lascas, prof_lasca=0.2, cor_topo=cor_topo)


# ---------------------------------------------------------------------------------------------------------------
# Projeção por vista: ponto 2D da vista -> raio no mundo
# ---------------------------------------------------------------------------------------------------------------
VISTAS = {
    # nome: (função 2D -> origem, direção do raio)
    "frente": (lambda a, b: Vector((a, -6.0, b)), Vector((0, 1, 0))),
    "costas": (lambda a, b: Vector((a, 6.0, b)), Vector((0, -1, 0))),
    "esq": (lambda a, b: Vector((6.0, a, b)), Vector((-1, 0, 0))),   # lado esquerdo da criatura (+X): (y, z)
    "dir": (lambda a, b: Vector((-6.0, a, b)), Vector((1, 0, 0))),   # lado direito (-X): (y, z)
    "cima": (lambda a, b: Vector((a, b, 6.0)), Vector((0, 0, -1))),  # de cima: (x, y)
}


def projetar(peca, vista, ponto):
    origem_de, direcao = VISTAS[vista]
    loc, normal, _i, _d = peca.bvh().ray_cast(origem_de(*ponto), direcao)
    if loc is None:
        return None
    if normal.dot(direcao) > 0:
        normal = -normal
    return loc, normal.normalized()


def _faixa(nome, osso, pts, nrm, larguras, alto, fundo, cor_cima, cor_lado):
    """Sólido fino ao longo de uma polilinha na superfície: seção retangular (largura x (alto + fundo))."""
    p = Peca(nome, osso)
    n = len(pts)
    aneis = []
    for i in range(n):
        t = (pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]).normalized()
        lado = nrm[i].cross(t).normalized()
        w = larguras[i] / 2
        base = len(p.v)
        for s, h in ((1, alto), (-1, alto), (-1, -fundo), (1, -fundo)):
            p.v.append(pts[i] + lado * (s * w) + nrm[i] * h)
        aneis.append(base)
    for i in range(n - 1):
        a, b = aneis[i], aneis[i + 1]
        for k in range(4):
            k2 = (k + 1) % 4
            p.f.append((a + k, a + k2, b + k2, b + k))
            p.cor.append(cor_cima if k == 0 else cor_lado)
    p.f.append((aneis[0] + 3, aneis[0] + 2, aneis[0] + 1, aneis[0]))
    p.cor.append(cor_lado)
    p.f.append((aneis[-1], aneis[-1] + 1, aneis[-1] + 2, aneis[-1] + 3))
    p.cor.append(cor_lado)
    # Normais para fora (por bmesh, mantendo a ordem das faces e das cores).
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in p.v]
    for f in p.f:
        bm.faces.new([vs[i] for i in f])
    _normais_para_fora(bm)
    p2 = Peca.de_bmesh(nome, osso, bm, p.cor)
    bm.free()
    return p2


def veio(nome, peca_nome, vista, pontos, largura=0.03, cor=(1.0, 0.72, 0.25), brilho=1.0, alto=0.006, fundo=0.02,
         subdividir=2, cor_borda=None):
    """Rachadura (ou runa) desenhada como polilinha 2D na `vista` e projetada na peça `peca_nome`. Os trechos que
    saem da peça são descartados (a faixa é partida). A faixa afina nas pontas."""
    alvo = POR_NOME[peca_nome]
    pts2 = []
    for (a0, b0), (a1, b1) in zip(pontos, pontos[1:]):
        for j in range(subdividir):
            u = j / subdividir
            pts2.append((a0 + (a1 - a0) * u, b0 + (b1 - b0) * u))
    pts2.append(pontos[-1])
    trechos, atual = [], []
    for pt in pts2:
        h = projetar(alvo, vista, pt)
        if h is None:
            if len(atual) > 1:
                trechos.append(atual)
            atual = []
        else:
            atual.append(h)
    if len(atual) > 1:
        trechos.append(atual)
    cor_cima = linear(cor, brilho)
    cor_lado = linear(cor_borda if cor_borda is not None else escala(cor, 0.8), brilho)
    criadas = []
    for i, tr in enumerate(trechos):
        n = len(tr)
        larg = [largura * (0.45 + 0.55 * math.sin(math.pi * (0.15 + 0.7 * k / max(1, n - 1)))) for k in range(n)]
        p = _faixa(f"{nome}_{i}" if len(trechos) > 1 else nome, alvo.osso, [h[0] for h in tr], [h[1] for h in tr],
                   larg, alto, fundo, cor_cima, cor_lado)
        criadas.append(registrar(p))
    return criadas


def musgo(nome, peca_nome, vista, centro, raio, n=9, cor=(0.42, 0.58, 0.22), cor_claro=(0.55, 0.70, 0.28),
          alto=0.018, fundo=0.02):
    """Remendo de musgo que acompanha a face da peça (borda irregular de n pontos, projetada na vista)."""
    alvo = POR_NOME[peca_nome]
    r = random.Random(nome)
    c = projetar(alvo, vista, centro)
    if c is None:
        raise ValueError(f"musgo {nome}: centro fora de {peca_nome}")
    borda = []
    for k in range(n):
        a = 2 * math.pi * k / n + r.uniform(-0.15, 0.15)
        rr = raio * r.uniform(0.6, 1.15)
        h = None
        while h is None and rr > raio * 0.15:
            h = projetar(alvo, vista, (centro[0] + math.cos(a) * rr, centro[1] + math.sin(a) * rr))
            rr *= 0.7
        if h is not None:
            borda.append(h)
    p = Peca(nome, alvo.osso)
    nc = c[1]
    topo_c = len(p.v); p.v.append(c[0] + nc * (alto * 1.4))
    fundo_c = len(p.v); p.v.append(c[0] - nc * fundo)
    cima, baixo = [], []
    for loc, nn in borda:
        cima.append(len(p.v)); p.v.append(loc + nn * alto)
        baixo.append(len(p.v)); p.v.append(loc - nn * fundo)
    m = len(borda)
    for k in range(m):
        k2 = (k + 1) % m
        p.f.append((topo_c, cima[k], cima[k2]))
        p.cor.append(linear(cor_claro if r.random() < 0.45 else cor))
        p.f.append((fundo_c, baixo[k2], baixo[k]))
        p.cor.append(linear(escala(cor, 0.7)))
        p.f.append((cima[k], baixo[k], baixo[k2], cima[k2]))
        p.cor.append(linear(escala(cor, 0.78)))
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in p.v]
    for f in p.f:
        bm.faces.new([vs[i] for i in f])
    _normais_para_fora(bm)
    p2 = Peca.de_bmesh(nome, alvo.osso, bm, p.cor)
    bm.free()
    return registrar(p2)


def capim(nome, peca_nome, vista, centro, n=5, altura=0.14, cor=(0.48, 0.66, 0.24), abrir=0.55):
    """Tufo de folhas finas (pirâmides de 3 lados) saindo da face da peça."""
    alvo = POR_NOME[peca_nome]
    r = random.Random(nome)
    h = projetar(alvo, vista, centro)
    if h is None:
        raise ValueError(f"capim {nome}: centro fora de {peca_nome}")
    loc, nn = h
    p = Peca(nome, alvo.osso)
    t1 = nn.orthogonal().normalized()
    t2 = nn.cross(t1)
    for i in range(n):
        a = 2 * math.pi * i / n + r.uniform(-0.3, 0.3)
        lado = t1 * math.cos(a) + t2 * math.sin(a)
        b = loc + lado * r.uniform(0.0, 0.03) - nn * 0.01
        ponta = b + (nn + lado * abrir * r.uniform(0.6, 1.3)).normalized() * altura * r.uniform(0.6, 1.0)
        w = 0.018
        u = lado.cross(nn).normalized()
        base_ids = []
        for k in range(3):
            ak = 2 * math.pi * k / 3
            base_ids.append(len(p.v))
            p.v.append(b + (u * math.cos(ak) + lado * math.sin(ak) * 0.5) * w)
        pi_ = len(p.v); p.v.append(ponta)
        claro = escala(cor, 1.0 + r.uniform(-0.1, 0.15))
        for k in range(3):
            p.f.append((base_ids[k], base_ids[(k + 1) % 3], pi_))
            p.cor.append(linear(claro if k == 0 else escala(claro, 0.85)))
        p.f.append((base_ids[2], base_ids[1], base_ids[0]))
        p.cor.append(linear(escala(cor, 0.6)))
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in p.v]
    for f in p.f:
        bm.faces.new([vs[i] for i in f])
    # Cada folha é uma ilha fechada; recalc_face_normals orienta cada ilha.
    _normais_para_fora(bm)
    p2 = Peca.de_bmesh(nome, alvo.osso, bm, p.cor)
    bm.free()
    return registrar(p2)


def estrela(nome, osso, centro, frente, cima, bracos, espessura, cor, cor_centro, brilho=1.0):
    """Estrela facetada (núcleo): `bracos` = [(ângulo em graus a partir de `cima`, comprimento)], com um vale
    entre cada braço; a frente sobe num ápice e o verso é chato."""
    frente = Vector(frente).normalized()
    u = Vector(cima) - frente * Vector(cima).dot(frente)
    u.normalize()
    v = frente.cross(u)
    centro = Vector(centro)
    contorno = []
    m = len(bracos)
    for i, (ang, comp) in enumerate(bracos):
        a = math.radians(ang)
        contorno.append((a, comp))
        a2 = math.radians((ang + bracos[(i + 1) % m][0] + (360 if i == m - 1 else 0)) / 2)
        contorno.append((a2, 0.30 * min(comp, bracos[(i + 1) % m][1])))
    p = Peca(nome, osso)
    anel_f, anel_v = [], []
    for a, rr in contorno:
        d = u * math.cos(a) + v * math.sin(a)
        anel_f.append(len(p.v)); p.v.append(centro + d * rr + frente * espessura * 0.3)
        anel_v.append(len(p.v)); p.v.append(centro + d * rr - frente * espessura)
    apice = len(p.v); p.v.append(centro + frente * espessura * 1.8)
    verso = len(p.v); p.v.append(centro - frente * espessura)
    k = len(contorno)
    for i in range(k):
        i2 = (i + 1) % k
        p.f.append((anel_f[i], anel_f[i2], apice))
        p.cor.append(linear(cor_centro if i % 2 == 0 else cor, brilho))
        p.f.append((anel_v[i2], anel_v[i], verso))
        p.cor.append(linear(cor, brilho))
        p.f.append((anel_f[i2], anel_f[i], anel_v[i], anel_v[i2]))
        p.cor.append(linear(cor, brilho))
    bm = bmesh.new()
    vs = [bm.verts.new(x) for x in p.v]
    for f in p.f:
        bm.faces.new([vs[i] for i in f])
    _normais_para_fora(bm)
    p2 = Peca.de_bmesh(nome, osso, bm, p.cor)
    bm.free()
    return registrar(p2)


def construir_malha(nome, colecao, armadura, ossos):
    """Junta todas as peças numa malha só, com a cor "Cor" por canto, um grupo de vértices por osso (peso 1,0),
    o atributo "peca" (índice da peça, para as checagens), sombreamento chapado e o modificador Armature."""
    verts, faces, cores, peca_v, osso_v = [], [], [], [], []
    for ip, p in enumerate(PECAS):
        base = len(verts)
        verts += [tuple(v) for v in p.v]
        faces += [tuple(base + i for i in f) for f in p.f]
        cores += p.cor
        peca_v += [ip] * len(p.v)
        osso_v += [p.osso] * len(p.v)
    me = bpy.data.meshes.new(nome)
    me.from_pydata(verts, [], faces)
    me.update()
    atr = me.color_attributes.new("Cor", "FLOAT_COLOR", "CORNER")
    for poli, cor in zip(me.polygons, cores):
        for li in poli.loop_indices:
            atr.data[li].color = cor
        poli.use_smooth = False
    me.color_attributes.active_color = atr
    me.color_attributes.render_color_index = me.color_attributes.find("Cor")
    at = me.attributes.new("peca", "INT", "POINT")
    at.data.foreach_set("value", peca_v)
    ob = bpy.data.objects.new(nome, me)
    colecao.objects.link(ob)
    grupos = {o: ob.vertex_groups.new(name=o) for o in ossos}
    por_osso = {}
    for i, o in enumerate(osso_v):
        por_osso.setdefault(o, []).append(i)
    for o, ids in por_osso.items():
        grupos[o].add(ids, 1.0, "REPLACE")
    ob.parent = armadura
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = armadura
    ob["pecas"] = ",".join(p.nome for p in PECAS)
    return ob


def escalar_osso(osso, centro, fator):
    """Escala todas as peças já criadas de um osso em volta de `centro` (ex.: cabeça um pouco maior)."""
    centro = Vector(centro)
    for p in PECAS:
        if p.osso == osso:
            p.v = [centro + (v - centro) * fator for v in p.v]
            if hasattr(p, "_bvh"):
                del p._bvh
