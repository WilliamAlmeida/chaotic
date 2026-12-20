"""Cindravil v2: tubos com placas hexagonais (fissuras de lava entre elas) e lâminas de chama. Usada por 01_modelo.py.

Tubo em antiprisma: anéis de n pontos (n múltiplo de 3), os ímpares a meio passo. A malha é uma rede triangular em
que todo vértice de dentro tem 6 vizinhos; com a 3-coloração da rede, cada triângulo tem exatamente um vértice de
cor 0, e os 6 triângulos em volta de cada vértice de cor 0 formam um hexágono. Cada hexágono vira uma placa elevada
(miolo estufado) com a borda inclinada até o contorno, que fica no nível da pele: essa borda é a fissura acesa.
Hexágonos incompletos (nas pontas do tubo) ficam lisos. O tubo é um sólido fechado (polos nas pontas).

Espaço do Blender: X = esquerda da criatura, -Y = frente, Z = cima.
"""
import math

from mathutils import Vector


def _hash(*v):
    s = math.sin(sum(x * c for x, c in zip(v, (12.9898, 78.233, 37.719, 4.581)))) * 43758.5453
    return s - math.floor(s)


def spow(v, e):
    return math.copysign(abs(v) ** e, v)


def suave(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


class Perfil:
    """Tabela [(chave, v1, v2, ...)] interpolada por Catmull-Rom (uniforme por trecho) na chave."""

    def __init__(self, linhas):
        self.l = linhas

    def em(self, x):
        L = self.l
        if x <= L[0][0]:
            return L[0][1:]
        if x >= L[-1][0]:
            return L[-1][1:]
        j = max(i for i in range(len(L) - 1) if L[i][0] <= x)
        t = (x - L[j][0]) / (L[j + 1][0] - L[j][0])
        p0, p1, p2, p3 = L[max(0, j - 1)], L[j], L[j + 1], L[min(len(L) - 1, j + 2)]
        saida = []
        for c in range(1, len(p1)):
            a, b, cc, d = p0[c], p1[c], p2[c], p3[c]
            saida.append(0.5 * ((2 * b) + (-a + cc) * t + (2 * a - 5 * b + 4 * cc - d) * t * t
                                + (-a + 3 * b - 3 * cc + d) * t * t * t))
        return tuple(saida)


# --- Anéis do tronco (seção superelíptica, barriga mais funda que o dorso) ---------------------------------------
def aneis_corpo(perfil, y0, y1, n, passo, expo=0.82, semente=0.0, tremor=0.22):
    """perfil.em(y) -> (zc, meia_largura, alto_cima, alto_baixo). passo(s_volta) -> distância entre anéis.
    Devolve (aneis, normais, meta) com meta[i][k] = (theta, y); theta 0 = dorso, pi = barriga."""
    ys = [y0]
    while ys[-1] < y1 - 1e-6:
        zc, hw, ht, hb = perfil.em(ys[-1])
        s = (math.pi * (hw + 0.5 * (ht + hb))) / n
        ys.append(min(y1, ys[-1] + passo(s)))
    if len(ys) > 2 and ys[-1] - ys[-2] < 0.4 * (ys[-2] - ys[-3]):
        ys.pop(-2)
    aneis, normais, meta = [], [], []
    for i, y in enumerate(ys):
        zc, hw, ht, hb = perfil.em(y)
        dz = (perfil.em(y + 0.01)[0] - perfil.em(y - 0.01)[0]) / 0.02
        T = Vector((0, 1, dz)).normalized()
        cima = Vector((0, -dz, 1)).normalized()
        X = Vector((1, 0, 0))
        s_volta = (math.pi * (hw + 0.5 * (ht + hb))) / n
        a_ring, n_ring, m_ring = [], [], []
        for k in range(n):
            th = 2 * math.pi * (k + 0.5 * (i % 2)) / n
            st, ct = math.sin(th), math.cos(th)
            h = ht if ct > 0 else hb
            x, zo = hw * spow(st, expo), h * spow(ct, expo)
            nrm = (X * (x / hw ** 2) + cima * (zo / h ** 2)).normalized()
            p = Vector((0, y, zc)) + X * x + cima * zo
            if 0 < i < len(ys) - 1:
                tang = (X * (hw * ct) - cima * (h * st)).normalized()
                p += tang * ((_hash(i, k, semente) - 0.5) * 2 * tremor * s_volta)
                p += T * ((_hash(k, i, semente + 3.1) - 0.5) * 2 * tremor * s_volta)
            a_ring.append(p)
            n_ring.append(nrm)
            m_ring.append((th, y))
        aneis.append(a_ring)
        normais.append(n_ring)
        meta.append(m_ring)
    return aneis, normais, meta


def aneis_linha(pontos, raios, n, passo, ref=(0, 0, 1), achatar=1.0, semente=0.0, tremor=0.14):
    """Tubo ao longo de uma polilinha suavizada (Catmull-Rom) com raio interpolado. Anel com ângulo 0 em `ref`."""
    pts = [Vector(p) for p in pontos]
    # Amostra densa da curva.
    dens, rs = [], []
    for j in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(0, j - 1)], pts[j], pts[j + 1], pts[min(len(pts) - 1, j + 2)]
        for m in range(20):
            t = m / 20
            q = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                       + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t)
            dens.append(q)
            rs.append(raios[j] + (raios[j + 1] - raios[j]) * (t * t * (3 - 2 * t)))
    dens.append(pts[-1]); rs.append(raios[-1])
    comp = [0.0]
    for j in range(1, len(dens)):
        comp.append(comp[-1] + (dens[j] - dens[j - 1]).length)

    def em(d):
        for j in range(1, len(comp)):
            if comp[j] >= d:
                t = (d - comp[j - 1]) / max(1e-9, comp[j] - comp[j - 1])
                return dens[j - 1].lerp(dens[j], t), rs[j - 1] + (rs[j] - rs[j - 1]) * t, (dens[j] - dens[j - 1]).normalized()
        return dens[-1], rs[-1], (dens[-1] - dens[-2]).normalized()

    ds = [0.0]
    while ds[-1] < comp[-1] - 1e-6:
        _p, r, _t = em(ds[-1])
        ds.append(min(comp[-1], ds[-1] + passo(2 * math.pi * r / n)))
    if len(ds) > 2 and ds[-1] - ds[-2] < 0.4 * (ds[-2] - ds[-3]):
        ds.pop(-2)
    aneis, normais, meta = [], [], []
    ref = Vector(ref)
    for i, d in enumerate(ds):
        c, r, T = em(d)
        a = (ref - T * ref.dot(T)).normalized()
        b = T.cross(a)
        a_ring, n_ring, m_ring = [], [], []
        for k in range(n):
            th = 2 * math.pi * (k + 0.5 * (i % 2)) / n
            dirr = a * math.cos(th) + b * (math.sin(th) * achatar)
            nrm = (a * math.cos(th) + b * (math.sin(th) / achatar)).normalized()
            p = c + dirr * r
            if 0 < i < len(ds) - 1:
                tang = (b * math.cos(th) - a * math.sin(th)).normalized()
                s = 2 * math.pi * r / n
                p += tang * ((_hash(i, k, semente) - 0.5) * 2 * tremor * s)
                p += T * ((_hash(k, i, semente + 7.7) - 0.5) * 2 * tremor * s)
            a_ring.append(p)
            n_ring.append(nrm)
            m_ring.append((th, d / comp[-1]))
        aneis.append(a_ring)
        normais.append(n_ring)
        meta.append(m_ring)
    return aneis, normais, meta


# --- Rede hexagonal com placas ----------------------------------------------------------------------------------
def cor3(i, k):
    return (k - i // 2 - i) % 3


def vizinhos(i, k, n):
    a = k - i // 2
    saida = []
    for da, db in ((1, 0), (0, 1), (-1, 1), (-1, 0), (0, -1), (1, -1)):
        b = i + db
        saida.append((b, (a + da + b // 2) % n))
    return saida


def malha_hex(p, aneis, normais, meta, papel_placa, papel_fresta, polo_ini, polo_fim, inset=0.17, alto=0.07,
              bojo=0.13, placas=True, sem_placa=None):
    """Monta a rede em `p` (Peca). papel_placa(meta_centro, normal_centro, (i, k)) -> papel da placa (ou de
    triângulo liso); papel_fresta(meta_centro, normal_centro) -> papel da borda acesa. `sem_placa(i, k)` -> True deixa
    o hexágono liso (economia de triângulos onde não se vê)."""
    R, n = len(aneis), len(aneis[0])
    assert n % 3 == 0
    idx = [[p.vert(q) for q in anel] for anel in aneis]
    tris = []
    for i in range(R - 1):
        for k in range(n):
            k1 = (k + 1) % n
            if i % 2 == 0:
                tris += [((i, k), (i, k1), (i + 1, k)), ((i + 1, k), (i, k1), (i + 1, k1))]
            else:
                tris += [((i, k), (i, k1), (i + 1, k1)), ((i, k), (i + 1, k1), (i + 1, k))]
    centros = set()
    if placas:
        centros = {(i, k) for i in range(1, R - 1) for k in range(n) if cor3(i, k) == 0
                   and not (sem_placa and sem_placa(i, k))}
    for t in tris:
        if any(v in centros for v in t):
            continue
        c0 = next(v for v in t if cor3(*v) == 0)
        p.face([idx[i][k] for i, k in t], papel_placa(meta[c0[0]][c0[1]], normais[c0[0]][c0[1]], c0))
    for (i, k) in centros:
        c = aneis[i][k]
        nc = normais[i][k]
        viz = vizinhos(i, k, n)
        vs = [aneis[a][b] for a, b in viz]
        lado = sum(((v - c).length for v in vs), 0.0) / 6
        ic = p.vert(c + nc * (bojo * lado))
        ws = []
        for (a, b), v in zip(viz, vs):
            nv = normais[a][b]
            ws.append(p.vert(v.lerp(c, inset) + (nv + nc).normalized() * (alto * lado)))
        pp = papel_placa(meta[i][k], nc, (i, k))
        pf = papel_fresta(meta[i][k], nc)
        for j in range(6):
            j1 = (j + 1) % 6
            vj, vj1 = idx[viz[j][0]][viz[j][1]], idx[viz[j1][0]][viz[j1][1]]
            p.face([ic, ws[j], ws[j1]], pp)
            p.face([vj, vj1, ws[j1]], pf)
            p.face([vj, ws[j1], ws[j]], pf)
    if polo_ini is not None:
        c = p.vert(polo_ini)
        for k in range(n):
            p.face([idx[0][k], idx[0][(k + 1) % n], c], papel_placa(meta[0][k], normais[0][k], (0, k)))
    if polo_fim is not None:
        c = p.vert(polo_fim)
        for k in range(n):
            p.face([idx[-1][k], idx[-1][(k + 1) % n], c], papel_placa(meta[-1][k], normais[-1][k], (R - 1, k)))
    return idx


# --- Lâmina de chama --------------------------------------------------------------------------------------------
# Contornos (u ao longo do comprimento 0..1, v de través), em estrela a partir de (0,25; 0): leque sem dobras.
CHAMA_LINGUAS = [(0, -0.5), (0.33, -0.46), (0.52, -0.7), (0.56, -0.3), (1.0, 0.0), (0.62, 0.3), (0.76, 0.55),
                 (0.46, 0.4), (0, 0.46)]
CHAMA_SIMPLES = [(0, -0.5), (0.45, -0.38), (1.0, 0.0), (0.5, 0.36), (0, 0.48)]
TRIDENTE = [(0, -0.22), (0.34, -0.26), (0.62, -0.56), (0.56, -0.15), (1.0, 0.0), (0.56, 0.16), (0.74, 0.6),
            (0.36, 0.26), (0, 0.22)]


def lamina(p, base, direc, travez, comp, larg, espessura, contorno=CHAMA_LINGUAS, papel=lambda u, dentro: "chama",
           espelhar=False, curva=0.0):
    """Chama chata facetada: contorno no plano (direc, travez), miolo estufado nos dois lados (±espessura) e um anel
    a meio caminho (miolo claro, borda escura). `curva` dobra a ponta para o lado de `travez` (chama que ondula)."""
    base, d = Vector(base), Vector(direc).normalized()
    t = Vector(travez)
    t = (t - d * t.dot(d)).normalized()
    nrm = d.cross(t).normalized()
    pts = [(u, -v if espelhar else v) for u, v in contorno]
    if espelhar:
        pts = list(reversed(pts))

    def pos(u, v):
        return base + d * (u * comp) + t * (v * larg + curva * comp * u * u)

    centro = pos(0.25, 0.0)
    ids_o = [p.vert(pos(u, v)) for u, v in pts]
    mids = {}
    for lado in (1, -1):
        ic = p.vert(centro + nrm * (lado * espessura))
        im = [p.vert(pos(0.25 + (u - 0.25) * 0.5, v * 0.5) + nrm * (lado * espessura * 0.55)) for u, v in pts]
        mids[lado] = im
        N = len(pts)
        for j in range(N):
            j1 = (j + 1) % N
            u_m = 0.5 * (pts[j][0] + pts[j1][0])
            p.face([ic, im[j], im[j1]], papel(0.25 + (u_m - 0.25) * 0.5, True))
            p.face([im[j], ids_o[j], ids_o[j1]], papel(u_m, False))
            p.face([im[j], ids_o[j1], im[j1]], papel(u_m, False))
    return centro
