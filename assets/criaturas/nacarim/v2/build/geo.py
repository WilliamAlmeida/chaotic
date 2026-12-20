"""Nacarim v2: biblioteca de geometria facetada (Python puro + mathutils), usada por 01_modelo.py.

Cada peça é uma lista de vértices, faces (índices) e um "papel" por face (que diz a cor), mais uma regra de peso
(função posição -> {osso: peso}). As peças são sólidos fechados; a orientação das faces é acertada no fim
(recalc_face_normals por ilha), então aqui a ordem dos índices não importa.

Espaço do Blender: X = esquerda da criatura, -Y = frente, Z = cima.
"""
import math

from mathutils import Vector
from mathutils.bvhtree import BVHTree


class Peca:
    def __init__(self, nome, papel, pesos):
        self.nome = nome
        self.papel = papel
        self.pesos = pesos  # função (Vector) -> {osso: peso}
        self.v = []
        self.f = []
        self.papeis = []

    def vert(self, p):
        self.v.append(Vector(p))
        return len(self.v) - 1

    def face(self, idx, papel=None):
        idx = list(idx)
        if len(set(idx)) < 3:
            return
        self.f.append(idx)
        self.papeis.append(papel or self.papel)

    def bvh(self):
        return BVHTree.FromPolygons([tuple(p) for p in self.v], self.f)


# --- Anéis -----------------------------------------------------------------------------------------------------------
def base_eixo(eixo, ref):
    eixo = Vector(eixo).normalized()
    r = Vector(ref) - eixo * Vector(ref).dot(eixo)
    if r.length < 1e-6:
        r = eixo.orthogonal()
    r.normalize()
    return eixo, r, eixo.cross(r)


def anel(centro, eixo, ref, rx, ry, n, fase=0.0, ry_tras=None):
    """n pontos no plano perpendicular ao eixo; ângulo 0 na direção `ref`. `fase` em frações do passo (0,5 = meio
    passo, para lofts em antiprisma, que dão facetas triangulares). `ry_tras`: raio no lado oposto de `ref`
    (seções mais fundas atrás que na frente)."""
    eixo, r, s = base_eixo(eixo, ref)
    pts = []
    for k in range(n):
        a = 2 * math.pi * (k + fase) / n
        ca, sa = math.cos(a), math.sin(a)
        raio_r = rx if (ca >= 0 or ry_tras is None) else ry_tras
        pts.append(Vector(centro) + r * (ca * raio_r) + s * (sa * ry))
    return pts


def loft(p, aneis, fases, polo_ini=None, polo_fim=None, papel=None):
    """Liga anéis de mesmo tamanho. Anéis com a mesma fase viram quads partidos em 2 triângulos; com fases
    diferentes de 0,5, antiprisma (facetas triangulares). Polos fecham as pontas em leque."""
    ids = [[p.vert(q) for q in a] for a in aneis]
    n = len(aneis[0])
    for i in range(len(ids) - 1):
        a, b = ids[i], ids[i + 1]
        fa, fb = fases[i] % 1.0, fases[i + 1] % 1.0
        if abs(fa - fb) < 1e-6:
            for k in range(n):
                k2 = (k + 1) % n
                if (k + i) % 2:
                    p.face([a[k], a[k2], b[k2]], papel); p.face([a[k], b[k2], b[k]], papel)
                else:
                    p.face([a[k], a[k2], b[k]], papel); p.face([a[k2], b[k2], b[k]], papel)
        elif (fb - fa) % 1.0 < 0.5 + 1e-6:
            _faixa_p(p, a, b, papel)
        else:
            _faixa_p(p, b, a, papel)
    if polo_ini is not None:
        c = p.vert(polo_ini)
        for k in range(n):
            p.face([ids[0][k], ids[0][(k + 1) % n], c], papel)
    if polo_fim is not None:
        c = p.vert(polo_fim)
        for k in range(n):
            p.face([ids[-1][k], ids[-1][(k + 1) % n], c], papel)
    return ids


def _faixa_p(p, baixo, alto, papel):
    """alto[k] fica entre baixo[k] e baixo[k+1] (antiprisma)."""
    n = len(baixo)
    for k in range(n):
        k2 = (k + 1) % n
        p.face([baixo[k], baixo[k2], alto[k]], papel)
        p.face([alto[k], baixo[k2], alto[k2]], papel)


def cristal(p, base, ponta, raio, lados=4, meio=0.35, ref=(1, 0, 0), papel=None, achatar=1.0, giro=0.0):
    """Bipirâmide (cristal de ponta dupla): anel de `lados` pontos a `meio` do comprimento, polos nas pontas.
    `achatar` escala o raio no segundo eixo do anel (lâminas mais chatas)."""
    base, ponta = Vector(base), Vector(ponta)
    c = base.lerp(ponta, meio)
    a = anel(c, ponta - base, ref, raio, raio * achatar, lados, fase=giro)
    loft(p, [a], [0.0], polo_ini=base, polo_fim=ponta, papel=papel)


def prisma(p, base, ponta, estacoes, lados=6, ref=(1, 0, 0), papel=None, achatar=1.0, anti=True):
    """Cristal comprido com pontas: `estacoes` = [(t, raio)] ao longo de base->ponta; polos nas pontas.
    `anti`: anéis alternados em meio passo (facetas triangulares)."""
    base, ponta = Vector(base), Vector(ponta)
    aneis, fases = [], []
    for i, (t, r) in enumerate(estacoes):
        fase = 0.5 * (i % 2) if anti else 0.0
        aneis.append(anel(base.lerp(ponta, t), ponta - base, ref, r, r * achatar, lados, fase))
        fases.append(fase)
    loft(p, aneis, fases, polo_ini=base, polo_fim=ponta, papel=papel)


def losango(p, centro, frente, cima, meia_larg, meia_alt, prof_frente, prof_tras, papel=None):
    """Octaedro achatado (losango com ponta para a frente e para trás): olho, núcleo, molduras."""
    frente, cima = Vector(frente).normalized(), Vector(cima).normalized()
    lado = cima.cross(frente).normalized()
    c = Vector(centro)
    r = [p.vert(c + lado * meia_larg), p.vert(c + cima * meia_alt), p.vert(c - lado * meia_larg),
         p.vert(c - cima * meia_alt)]
    f, t = p.vert(c + frente * prof_frente), p.vert(c - frente * prof_tras)
    for k in range(4):
        p.face([r[k], r[(k + 1) % 4], f], papel)
        p.face([r[(k + 1) % 4], r[k], t], papel)


def anel_poligonal(p, centro, perfil, n=8, papel=None, fase=0.5):
    """Anel de `n` lados (octógono) varrendo um `perfil` fechado [(raio_apotema, z)] em volta do eixo Z; os cantos
    ficam a meio passo da frente (lado plano virado para a frente)."""
    c = Vector(centro)
    aneis = []
    for k in range(n):
        a = 2 * math.pi * (k + fase) / n
        d = Vector((math.sin(a), -math.cos(a), 0))
        esc = 1 / math.cos(math.pi / n)
        aneis.append([p.vert(c + d * (r * esc) + Vector((0, 0, z))) for r, z in perfil])
    m = len(perfil)
    for k in range(n):
        a, b = aneis[k], aneis[(k + 1) % n]
        for j in range(m):
            j2 = (j + 1) % m
            p.face([a[j], a[j2], b[j2], b[j]], papel)


def toro(p, centro, raio, tubo, n=16, lados=4, papel=None):
    c = Vector(centro)
    aneis = []
    for k in range(n):
        a = 2 * math.pi * k / n
        d = Vector((math.cos(a), math.sin(a), 0))
        aneis.append([p.vert(c + d * (raio + tubo * math.cos(2 * math.pi * j / lados + math.pi / 4))
                             + Vector((0, 0, tubo * math.sin(2 * math.pi * j / lados + math.pi / 4))))
                      for j in range(lados)])
    for k in range(n):
        a, b = aneis[k], aneis[(k + 1) % n]
        for j in range(lados):
            j2 = (j + 1) % lados
            p.face([a[j], a[j2], b[j2], b[j]], papel)


# --- Veios de energia sobre a superfície -------------------------------------------------------------------------
def projetar(bvh, pontos_2d, de, eixos):
    """Projeta pontos 2D numa superfície por raio. `de`: direção do raio ("-Y" = de frente para trás, "+Y" = de trás
    para a frente). `eixos`: para pontos (a, b) -> (x, z). Devolve [(ponto, normal)] dos que acertaram."""
    saida = []
    for a, b in pontos_2d:
        if de == "-Y":
            origem, direc = Vector((a, -2.0, b)), Vector((0, 1, 0))
        elif de == "+Y":
            origem, direc = Vector((a, 2.0, b)), Vector((0, -1, 0))
        elif de == "+X":
            origem, direc = Vector((2.0, a, b)), Vector((-1, 0, 0))
        else:
            origem, direc = Vector((-2.0, a, b)), Vector((1, 0, 0))
        hit = bvh.ray_cast(origem, direc, 5.0)
        if hit[0] is not None:
            n = hit[1]
            if n.dot(direc) > 0:
                n = -n
            saida.append((hit[0], n))
    return saida


def densificar(pontos, passo=0.02):
    saida = []
    for i in range(len(pontos) - 1):
        a, b = Vector(pontos[i]), Vector(pontos[i + 1])
        k = max(1, int((b - a).length / passo))
        for j in range(k):
            saida.append(tuple(a.lerp(b, j / k)))
    saida.append(tuple(pontos[-1]))
    return saida


def veio(p, amostras, largura=0.012, espessura=0.006, saliencia=0.002, papel="veio", afinar_pontas=True):
    """Fita fechada (seção retangular) que passa pelos pontos (ponto, normal) da superfície: linha de energia."""
    n = len(amostras)
    if n < 2:
        return
    aneis = []
    for i, (q, nrm) in enumerate(amostras):
        a = amostras[max(0, i - 1)][0]
        b = amostras[min(n - 1, i + 1)][0]
        t = (b - a).normalized()
        lado = t.cross(nrm).normalized()
        w = largura * 0.5
        if afinar_pontas and i in (0, n - 1):
            w *= 0.4
        c = q + nrm * saliencia
        h = espessura * 0.5
        aneis.append([p.vert(c + lado * w + nrm * h), p.vert(c - lado * w + nrm * h), p.vert(c - lado * w - nrm * h),
                      p.vert(c + lado * w - nrm * h)])
    for i in range(n - 1):
        a, b = aneis[i], aneis[i + 1]
        for k in range(4):
            k2 = (k + 1) % 4
            p.face([a[k], a[k2], b[k2], b[k]], papel)
    p.face(aneis[0], papel)
    p.face(list(reversed(aneis[-1])), papel)


# --- Pesos -----------------------------------------------------------------------------------------------------------
def rigido(osso):
    return lambda _q: {osso: 1.0}


def mistura_pesos(a, b, k):
    """Pesos de a para b (k = 0 -> a, 1 -> b)."""
    k = max(0.0, min(1.0, k))
    saida = {}
    for o, w in a.items():
        saida[o] = saida.get(o, 0.0) + w * (1 - k)
    for o, w in b.items():
        saida[o] = saida.get(o, 0.0) + w * k
    return {o: w for o, w in saida.items() if w > 1e-4}


def congelar(funcao, ponto):
    """Peça rígida que segue a mistura de pesos de outra região num ponto (núcleo no tronco, por exemplo)."""
    w = funcao(Vector(ponto))
    return lambda _q: w


# --- Peças do Nacarim: lâminas (véu, concha, mangas) e lofts fechados em anel ------------------------------------
def normal_grade(grade, i, j):
    """Normal aproximada no ponto (i, j) de uma grade de pontos (diferenças centradas)."""
    R, C = len(grade), len(grade[0])
    a = grade[min(i + 1, R - 1)][j] - grade[max(i - 1, 0)][j]
    b = grade[i][min(j + 1, C - 1)] - grade[i][max(j - 1, 0)]
    n = a.cross(b)
    if n.length < 1e-9:
        return Vector((0, 0, 1))
    return n.normalized()


def lamina(p, grade, espessura, papel=None):
    """Placa fechada com espessura a partir de uma grade aberta R x C (R, C >= 2): face de cima, face de baixo e as
    paredes do contorno. `espessura`: número ou função (i, j) -> número."""
    R, C = len(grade), len(grade[0])
    esp = espessura if callable(espessura) else (lambda _i, _j: espessura)
    N = [[normal_grade(grade, i, j) for j in range(C)] for i in range(R)]
    A = [[p.vert(grade[i][j] + N[i][j] * esp(i, j) * 0.5) for j in range(C)] for i in range(R)]
    Bx = [[p.vert(grade[i][j] - N[i][j] * esp(i, j) * 0.5) for j in range(C)] for i in range(R)]
    for i in range(R - 1):
        for j in range(C - 1):
            p.face([A[i][j], A[i][j + 1], A[i + 1][j + 1], A[i + 1][j]], papel)
            p.face([Bx[i][j], Bx[i + 1][j], Bx[i + 1][j + 1], Bx[i][j + 1]], papel)
    borda = ([(0, j) for j in range(C)] + [(i, C - 1) for i in range(1, R)] +
             [(R - 1, j) for j in range(C - 2, -1, -1)] + [(i, 0) for i in range(R - 2, 0, -1)])
    for k in range(len(borda)):
        a, b = borda[k], borda[(k + 1) % len(borda)]
        p.face([A[a[0]][a[1]], A[b[0]][b[1]], Bx[b[0]][b[1]], Bx[a[0]][a[1]]], papel)


def loft_ciclico(p, aneis, papel=None):
    """Liga anéis de mesmo tamanho e fecha o último no primeiro (perfil fechado: casca de fora e de dentro), sem polos."""
    ids = [[p.vert(q) for q in a] for a in aneis]
    m, n = len(ids), len(ids[0])
    for i in range(m):
        a, b = ids[i], ids[(i + 1) % m]
        for k in range(n):
            k2 = (k + 1) % n
            p.face([a[k], a[k2], b[k2], b[k]], papel)


def tubo_caminho(p, pontos, raios, lados=6, ref=(0, 0, 1), achatar=1.0, papel=None, fechado=False):
    """Tubo ao longo de uma polilinha (raio por ponto). `ref` fixa a orientação da seção (eixo largo); `achatar` afina
    a seção na outra direção (fita). Aberto: polos nas pontas; fechado: o caminho volta ao começo."""
    n = len(pontos)
    aneis = []
    for i in range(n):
        if fechado:
            t = pontos[(i + 1) % n] - pontos[i - 1]
        else:
            t = pontos[min(i + 1, n - 1)] - pontos[max(i - 1, 0)]
        aneis.append(anel(pontos[i], t, ref, raios[i], raios[i] * achatar, lados))
    if fechado:
        loft_ciclico(p, aneis, papel)
        return
    d0 = (pontos[1] - pontos[0]).normalized()
    d1 = (pontos[-1] - pontos[-2]).normalized()
    loft(p, aneis, [0.0] * n, polo_ini=pontos[0] - d0 * raios[0] * 0.6, polo_fim=pontos[-1] + d1 * raios[-1] * 0.8,
         papel=papel)


def esfera(p, centro, raio, n=12, m=7, papel=None):
    """Esfera facetada (anéis de latitude alternados em meio passo)."""
    c = Vector(centro)
    aneis, fases = [], []
    for i in range(1, m):
        lat = math.pi * i / m - math.pi / 2
        f = 0.5 * (i % 2)
        aneis.append(anel(c + Vector((0, 0, raio * math.sin(lat))), (0, 0, 1), (0, -1, 0), raio * math.cos(lat),
                          raio * math.cos(lat), n, f))
        fases.append(f)
    loft(p, aneis, fases, polo_ini=c - Vector((0, 0, raio)), polo_fim=c + Vector((0, 0, raio)), papel=papel)
