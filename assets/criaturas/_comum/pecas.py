"""Biblioteca de construção das peças das criaturas (bpy + bmesh), usada pelos 03_modelo.py de cada espécie.

Cada peça é montada num Construtor (vértices, faces e uma cor por canto de face) e vira um objeto fechado (sólido
manifold), com:
  - atributo de cor "Cor" (FLOAT_COLOR no canto da face, valores lineares; alfa = 1 - brilho, como o shader toon do
    jogo espera: ver prototipo/shaders/toon.gdshader e gerar_criatura.py);
  - atributo inteiro "regra" por vértice, que diz como o vértice recebe peso (cadeia do tronco, braço, ou um osso só);
  - atributo inteiro "lado" por face (0 = fora, 1 = dentro, 2 = borda), usado para pintar e para as costuras de UV.

Espaço do Blender: X = esquerda da criatura, -Y = frente, Z = cima (igual ao gerador antigo).
"""
import math

import bpy  # noqa: I001 (bpy antes de bmesh: é o bpy que registra o bmesh)
import bmesh
from mathutils import Matrix, Quaternion, Vector

NOME_COR = "Cor"

# Regras de peso (atributo "regra"): 0 cadeia do tronco pela altura; 1/2 braço esquerdo/direito; 10+i osso rígido.
CADEIA, BRACO_L, BRACO_R = 0, 1, 2
OSSOS = ["Hips", "Spine", "Chest", "Neck", "Head", "UpperArm.L", "Forearm.L", "Hand.L", "UpperArm.R", "Forearm.R",
         "Hand.R", "Tail1", "Tail2", "Tail3", "Tail4", "Tail5",
         # Quadrúpedes (acrescentados no fim para não mudar os índices dos 16 primeiros).
         "Thigh.L", "Shin.L", "Foot.L", "Toe.L", "Thigh.R", "Shin.R", "Foot.R", "Toe.R"]


def rigido(osso):
    return 10 + OSSOS.index(osso)


def linear(cor, brilho=0.0):
    """sRGB -> linear; o alfa guarda 1 - brilho (mesma convenção do gerador antigo)."""
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in cor) + (1.0 - brilho,)


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def suave(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


class Construtor:
    """Acumula a malha de uma peça. Cores são passadas por vértice (sRGB, brilho) e copiadas para os cantos; `face`
    aceita uma cor única para a face inteira (pintura chapada, bordas nítidas no toon)."""

    def __init__(self, nome, regra):
        self.nome = nome
        self.regra = regra
        self.v = []
        self.cor_v = []
        self.f = []
        self.cor_f = []  # por face: lista de cores por canto (sRGB+brilho já em linear)
        self.lado_f = []
        self.regra_v = []
        self.corte_v = []  # 1 = coluna de corte (costura de UV), 2 = polo/ponta (a costura passa por ele)
        self.lk_v = []  # lado da varredura: +1 frente, -1 verso, 0 borda/polo (o rótulo separa frente e verso)

    def vert(self, p, cor=((1, 0, 1), 0.0), regra=None, corte=0, lk=0):
        self.corte_v.append(corte)
        self.lk_v.append(lk)
        self.v.append(Vector(p))
        self.cor_v.append(cor)
        self.regra_v.append(self.regra if regra is None else regra)
        return len(self.v) - 1

    def face(self, idx, cor=None, lado=0):
        """cor None: usa as cores dos vértices (gradiente); senão (rgb, brilho) para a face toda."""
        idx = list(idx)
        if len(set(idx)) < 3:
            return
        self.f.append(idx)
        if cor is None:
            self.cor_f.append([linear(*self.cor_v[i]) for i in idx])
        else:
            self.cor_f.append([linear(*cor)] * len(idx))
        self.lado_f.append(lado)

    def objeto(self, colecao, recalcular_normais=True):
        malha = bpy.data.meshes.new(self.nome)
        malha.from_pydata([tuple(p) for p in self.v], [], self.f)
        malha.update()
        obj = bpy.data.objects.new(self.nome, malha)
        colecao.objects.link(obj)
        # Atributos (a ordem das faces do from_pydata é a mesma da lista).
        cor = malha.color_attributes.new(NOME_COR, "FLOAT_COLOR", "CORNER")
        k = 0
        for poli, cores in zip(malha.polygons, self.cor_f):
            for j, li in enumerate(poli.loop_indices):
                cor.data[li].color = cores[j]
        regra = malha.attributes.new("regra", "INT", "POINT")
        regra.data.foreach_set("value", self.regra_v)
        corte = malha.attributes.new("corte", "INT", "POINT")
        corte.data.foreach_set("value", self.corte_v)
        lk = malha.attributes.new("lk", "INT", "POINT")
        lk.data.foreach_set("value", self.lk_v)
        lado = malha.attributes.new("lado", "INT", "FACE")
        lado.data.foreach_set("value", self.lado_f)
        for p in malha.polygons:
            p.use_smooth = True
        if recalcular_normais:
            normais_para_fora(malha)
        return obj


def normais_para_fora(malha):
    """Orienta as faces para fora (cada ilha fechada separadamente). Devolve quantas faces foram viradas."""
    bm = bmesh.new()
    bm.from_mesh(malha)
    antes = [f.normal.copy() for f in bm.faces]
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    viradas = sum(1 for f, n in zip(bm.faces, antes) if f.normal.dot(n) < 0)
    bm.to_mesh(malha)
    bm.free()
    malha.update()
    return viradas


# ---------------------------------------------------------------------------------------------------------------
# Quadros (frames) ao longo de uma curva
# ---------------------------------------------------------------------------------------------------------------
def tangentes(pontos):
    t = []
    for i in range(len(pontos)):
        a = pontos[max(0, i - 1)]
        b = pontos[min(len(pontos) - 1, i + 1)]
        t.append((b - a).normalized())
    return t


def quadros(pontos, lateral):
    """Para cada estação: (T, L, N) com T tangente, L lateral (do palpite `lateral`, vetor ou lista), N = T x L."""
    ts = tangentes(pontos)
    saida = []
    for i, t in enumerate(ts):
        palpite = Vector(lateral[i] if isinstance(lateral, list) else lateral)
        l = palpite - t * palpite.dot(t)
        if l.length < 1e-6:
            l = t.orthogonal()
        l.normalize()
        saida.append((t, l, t.cross(l).normalized()))
    return saida


# ---------------------------------------------------------------------------------------------------------------
# Varredura: sólido ao longo de uma espinha (chamas, pétalas, dedos, tubos finos, fitas)
# ---------------------------------------------------------------------------------------------------------------
def varrer(c, espinha, larguras, espessuras, lateral, lados=6, cor=None, ponta=True, base="polo", giro=0.0):
    """Sólido fechado ao longo de `espinha` (lista de Vector). Seção elíptica com `lados` pontos: meia-largura no eixo
    lateral, meia-espessura no eixo normal. `ponta`: a última estação vira um vértice só (ponta afiada).
    `base`: "polo" fecha a primeira seção num vértice central (leque).
    `cor(s, lado_k)` -> (rgb, brilho) por vértice; s de 0 (base) a 1 (ponta), lado_k = +1 na face da frente (normal),
    -1 na de trás, 0 nas bordas. Devolve a lista de anéis (índices)."""
    n = len(espinha)
    fr = quadros(espinha, lateral)
    aneis = []
    for i in range(n):
        s = i / (n - 1)
        unico = (ponta and i == n - 1) or (larguras[i] == 0 and espessuras[i] == 0)
        if unico:
            aneis.append([c.vert(espinha[i], cor(s, 0) if cor else ((1, 0, 1), 0), corte=2)])
            continue
        t, l, nn = fr[i]
        anel = []
        for k in range(lados):
            a = 2 * math.pi * k / lados + giro
            p = espinha[i] + l * (math.cos(a) * larguras[i]) + nn * (math.sin(a) * espessuras[i])
            lado_k = 1 if math.sin(a) > 0.3 else (-1 if math.sin(a) < -0.3 else 0)
            anel.append(c.vert(p, cor(s, lado_k) if cor else ((1, 0, 1), 0), corte=1 if k in (0, lados // 2) else 0,
                               lk=lado_k))
        aneis.append(anel)
    for i in range(n - 1):
        a, b = aneis[i], aneis[i + 1]
        if len(a) == 1 and len(b) == 1:
            continue
        for k in range(lados):
            k2 = (k + 1) % lados
            if len(b) == 1:
                c.face([a[k], a[k2], b[0]])
            elif len(a) == 1:
                c.face([a[0], b[k2], b[k]])
            else:
                c.face([a[k], a[k2], b[k2], b[k]])
    if base == "polo" and len(aneis[0]) > 1:
        centro = sum((c.v[i] for i in aneis[0]), Vector()) / lados
        polo = c.vert(centro - fr[0][0] * 0.002, c.cor_v[aneis[0][0]], corte=2)
        for k in range(lados):
            c.face([aneis[0][(k + 1) % lados], aneis[0][k], polo])
    if not ponta and len(aneis[-1]) > 1:
        ult = aneis[-1]
        centro = sum((c.v[i] for i in ult), Vector()) / lados
        polo = c.vert(centro + fr[-1][0] * 0.002, c.cor_v[ult[0]], corte=2)
        for k in range(lados):
            c.face([ult[k], ult[(k + 1) % lados], polo])
    return aneis


# ---------------------------------------------------------------------------------------------------------------
# Loft de anéis (tronco, cabeça, mangas, tubos, discos)
# ---------------------------------------------------------------------------------------------------------------
def loft(c, aneis_pts, cor_anel=None, polo_ini=None, polo_fim=None, cor_face=None, lado_face=None, fechar=True,
         ciclo=False, aneis_corte=()):
    """Liga anéis (listas de pontos com o mesmo número de pontos) em faixas de quads. `polo_ini`/`polo_fim`: ponto
    que fecha o primeiro/último anel em leque. `cor_anel(i, k)` dá a cor do vértice; `cor_face(i, k)` (opcional) pinta
    a faixa i, coluna k chapada; `lado_face(i)` dá o lado (0 fora, 1 dentro, 2 borda) da faixa i.
    `ciclo`: liga o último anel ao primeiro (anel fechado, como um cinto). Devolve os índices dos anéis."""
    m = len(aneis_pts[0])
    ids = []
    for i, anel in enumerate(aneis_pts):
        ids.append([c.vert(p, cor_anel(i, k) if cor_anel else ((1, 0, 1), 0),
                           corte=1 if (k == 0 or i in aneis_corte) else 0) for k, p in enumerate(anel)])
    pares = [(i, i + 1) for i in range(len(ids) - 1)] + ([(len(ids) - 1, 0)] if ciclo else [])
    for i, j in pares:
        for k in range(m if fechar else m - 1):
            k2 = (k + 1) % m
            cf = cor_face(i, k) if cor_face else None
            c.face([ids[i][k], ids[i][k2], ids[j][k2], ids[j][k]], cf, lado_face(i) if lado_face else 0)
    if polo_ini is not None:
        cor0 = cor_anel(-1, 0) if cor_anel else ((1, 0, 1), 0)
        p = c.vert(polo_ini, cor0, corte=2)
        for k in range(m):
            cf = cor_face(-1, k) if cor_face else None
            c.face([ids[0][(k + 1) % m], ids[0][k], p], cf, lado_face(-1) if lado_face else 0)
    if polo_fim is not None:
        cor1 = cor_anel(len(ids), 0) if cor_anel else ((1, 0, 1), 0)
        p = c.vert(polo_fim, cor1, corte=2)
        for k in range(m):
            cf = cor_face(len(ids) - 1, k) if cor_face else None
            c.face([ids[-1][k], ids[-1][(k + 1) % m], p], cf, lado_face(len(ids) - 1) if lado_face else 0)
    return ids


def anel_eixo(centro, eixo, ref, raio_x, raio_y, n, deslocar=None):
    """Anel de n pontos no plano perpendicular a `eixo`, com o ângulo 0 na direção de `ref` (projetado).
    `deslocar(a)` (opcional) devolve um deslocamento ao longo do eixo por ângulo (bocas inclinadas)."""
    eixo = Vector(eixo).normalized()
    r = Vector(ref) - eixo * Vector(ref).dot(eixo)
    r.normalize()
    s = eixo.cross(r)
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        p = Vector(centro) + r * (math.cos(a) * raio_x) + s * (math.sin(a) * raio_y)
        if deslocar:
            p += eixo * deslocar(a)
        pts.append(p)
    return pts


def anel_horizontal(cx, cy, z, ax, by, n, expo=2.0):
    """Anel horizontal (superelipse) com o ângulo 0 na frente (-Y) e 90° na esquerda (+X)."""
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        sa, ca = math.sin(a), math.cos(a)
        x = math.copysign(abs(sa) ** (2 / expo), sa) * ax
        y = -math.copysign(abs(ca) ** (2 / expo), ca) * by
        pts.append(Vector((cx + x, cy + y, z)))
    return pts


def estrela(c, centro, normal, cima, raio, espessura, pontas=4, interno=0.38, cor=None):
    """Estrela chata de `pontas` pontas, fechada (frente, verso e bordas)."""
    normal = Vector(normal).normalized()
    u = Vector(cima) - normal * Vector(cima).dot(normal)
    u.normalize()
    v = normal.cross(u)
    contorno = []
    for k in range(pontas * 2):
        a = math.pi * k / pontas
        r = raio if k % 2 == 0 else raio * interno
        contorno.append(u * (math.cos(a) * r) + v * (math.sin(a) * r))
    frente = [c.vert(Vector(centro) + p + normal * espessura, cor, corte=1) for p in contorno]
    verso = [c.vert(Vector(centro) + p - normal * espessura, cor) for p in contorno]
    cf = c.vert(Vector(centro) + normal * espessura * 1.6, cor)
    cv = c.vert(Vector(centro) - normal * espessura, cor)
    m = len(contorno)
    for k in range(m):
        k2 = (k + 1) % m
        c.face([frente[k], frente[k2], cf])
        c.face([verso[k2], verso[k], cv])
        c.face([frente[k2], frente[k], verso[k], verso[k2]])
