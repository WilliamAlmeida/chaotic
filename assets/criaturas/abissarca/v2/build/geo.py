"""Abissarca v2: biblioteca de geometria (Python puro + mathutils), usada por 01_modelo.py. Cópia da do Dunamonte v2
(que veio da do Prismolito v2: facetas, placas grossas sobre superfícies paramétricas, cúpulas ocas e cones), estendida
no fim com Voronoi 2D (escudos do casco), anéis superelípticos e elos de corrente.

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
        self.nivel = []  # por vértice: 0 = base/borda, 1..3 = rumo ao centro da placa (pintura em degradê)

    def vert(self, p, nivel=0):
        self.v.append(Vector(p))
        self.nivel.append(nivel)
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


# --- Placas grossas sobre superfícies paramétricas (Dunamonte) ------------------------------------------------------
def contorno_chanfrado(u0, u1, v0, v1, chanfro=0.22, meios=False):
    """Retângulo de parâmetros com os cantos cortados (octógono; com `meios`, 12 pontos: um a mais no meio de cada
    lado, para a placa grande acompanhar a curvatura). Ordem anti-horária em (u, v)."""
    du, dv = (u1 - u0) * chanfro, (v1 - v0) * chanfro
    pts = [(u0 + du, v0), (u1 - du, v0), (u1, v0 + dv), (u1, v1 - dv), (u1 - du, v1), (u0 + du, v1), (u0, v1 - dv),
           (u0, v0 + dv)]
    if not meios:
        return pts
    saida = []
    for i, a in enumerate(pts):
        b = pts[(i + 1) % len(pts)]
        saida.append(a)
        if i % 2 == 0:  # lados longos (0-1, 2-3, 4-5, 6-7)
            saida.append(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2))
    return saida


def _lerp2(a, b, k):
    return (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k)


def placa(p, S, N, contorno, centro, alto=0.05, fundo=0.03, inset=0.14, meio=0.5, bojo=1.3, papel_topo=None,
          papel_lado=None, lerp=_lerp2):
    """Placa grossa (sólido fechado) assentada na superfície S(u, v) com normal N(u, v): contorno de parâmetros,
    borda chanfrada (anel de cima recuado `inset` rumo ao centro), topo abaulado (anel do meio e centro mais altos)
    e fundo enterrado `fundo` abaixo da superfície (`meio=None`: sem o anel do meio, topo em leque). Os lados (frestas) usam `papel_lado`; o topo, `papel_topo`."""
    n = len(contorno)
    base, cima, meio_r = [], [], []
    for uv in contorno:
        q, nn = S(*uv), N(*uv)
        base.append(p.vert(q - nn * fundo, 0))
        uv2 = lerp(uv, centro, inset)
        cima.append(p.vert(S(*uv2) + N(*uv2) * alto, 1))
        if meio is not None:
            uv3 = lerp(uv, centro, meio)
            meio_r.append(p.vert(S(*uv3) + N(*uv3) * alto * (1 + (bojo - 1) * 0.75), 2))
    qc, nc = S(*centro), N(*centro)
    topo = p.vert(qc + nc * alto * bojo, 3)
    fundo_c = p.vert(qc - nc * fundo, 0)
    for k in range(n):
        k2 = (k + 1) % n
        p.face([base[k], base[k2], cima[k2], cima[k]], papel_lado)
        if meio is None:  # placa pequena: topo em leque direto (menos triângulos)
            p.face([cima[k], cima[k2], topo], papel_topo)
        else:
            p.face([cima[k], cima[k2], meio_r[k2], meio_r[k]], papel_topo)
            p.face([meio_r[k], meio_r[k2], topo], papel_topo)
        p.face([base[k2], base[k], fundo_c], papel_lado)


def elipsoide(centro, rx, ry_frente, ry_tras, rz):
    """Superfície S(phi, theta) e normal de um elipsoide (phi = 0 na frente, -Y; phi > 0 para +X; theta = 0 no topo),
    com raio em Y diferente na frente e atrás. Ângulos em radianos."""
    c = Vector(centro)

    def S(phi, th):
        sy = -math.cos(phi)
        ry = ry_frente if sy < 0 else ry_tras
        return c + Vector((rx * math.sin(th) * math.sin(phi), ry * math.sin(th) * sy, rz * math.cos(th)))

    def N(phi, th):
        q = S(phi, th) - c
        ry = ry_frente if q.y < 0 else ry_tras
        v = Vector((q.x / rx ** 2, q.y / ry ** 2, q.z / rz ** 2))
        if v.length < 1e-9:
            return Vector((0, 0, 1))
        return v.normalized()

    return S, N


def cupula(p, S_fora, S_dentro, n_phi, n_th, tmax, papel_fora=None, papel_dentro=None, papel_borda=None):
    """Cúpula oca (sólido fechado): casca de fora e de dentro de theta 0 a tmax(phi), costuradas na borda.
    S_fora/S_dentro(phi, theta) em radianos; phi percorre a volta inteira em n_phi passos."""
    def grade(S, nivel):
        polo = p.vert(S(0.0, 0.0), nivel)
        g = []
        for i in range(n_phi):
            phi = -math.pi + 2 * math.pi * i / n_phi
            tm = tmax(phi)
            g.append([p.vert(S(phi, tm * j / n_th), nivel) for j in range(1, n_th + 1)])
        return polo, g

    pf, gf = grade(S_fora, 0)
    pd, gd = grade(S_dentro, 0)
    for i in range(n_phi):
        i2 = (i + 1) % n_phi
        p.face([pf, gf[i][0], gf[i2][0]], papel_fora)
        p.face([pd, gd[i2][0], gd[i][0]], papel_dentro)
        for j in range(n_th - 1):
            p.face([gf[i][j], gf[i][j + 1], gf[i2][j + 1], gf[i2][j]], papel_fora)
            p.face([gd[i][j], gd[i2][j], gd[i2][j + 1], gd[i][j + 1]], papel_dentro)
        p.face([gf[i][-1], gd[i][-1], gd[i2][-1], gf[i2][-1]], papel_borda)


def tubo(a, b, ref, raio):
    """Superfície S(u, t) e normal de um tubo de a até b com seção elíptica: raio(t) -> (rx, ry); rx na direção
    `ref` (ortogonalizada), ry na terceira. u em radianos, 0 na direção ref."""
    a, b = Vector(a), Vector(b)
    eixo, r, s = base_eixo(b - a, ref)

    def S(u, t):
        rx, ry = raio(t)
        return a.lerp(b, t) + r * (math.cos(u) * rx) + s * (math.sin(u) * ry)

    def N(u, t):
        rx, ry = raio(t)
        return (r * (math.cos(u) * ry) + s * (math.sin(u) * rx)).normalized()

    return S, N


def tubo_solido(p, S, n_u, estacoes, polo_ini, polo_fim, papel=None, fase_alterna=False):
    """Loft fechado da superfície S(u, t) nas estações t (n_u lados), com polos nas pontas."""
    aneis, fases = [], []
    for i, t in enumerate(estacoes):
        f = 0.5 * (i % 2) if fase_alterna else 0.0
        aneis.append([S(2 * math.pi * (k + f) / n_u, t) for k in range(n_u)])
        fases.append(f)
    return loft(p, aneis, fases, polo_ini=polo_ini, polo_fim=polo_fim, papel=papel)


def cone(p, base, ponta, raio, lados=6, ref=(1, 0, 0), papel=None, achatar=1.0, curva=None, aneis=2):
    """Espinho/garra: cone de `lados` lados de base fechada; `curva` (vetor) entorta a ponta (garra curva)."""
    base, ponta = Vector(base), Vector(ponta)
    eixo = ponta - base
    rs, fs = [], []
    for i in range(aneis):
        t = i / aneis
        c = base + eixo * t
        if curva is not None:
            c = c + Vector(curva) * (t * t)
        rs.append(anel(c, eixo, ref, raio * (1 - t * 0.85), raio * achatar * (1 - t * 0.85), lados))
        fs.append(0.0)
    fim = ponta + (Vector(curva) if curva is not None else Vector())
    loft(p, rs, fs, polo_ini=base - eixo.normalized() * raio * 0.2, polo_fim=fim, papel=papel)


# --- Abissarca v2: Voronoi 2D (escudos do casco), anéis superelípticos, elos de corrente --------------------------
def recortar(poli, n, c):
    """Sutherland-Hodgman: mantém a parte do polígono 2D com dot(p, n) <= c."""
    saida = []
    m = len(poli)
    for i in range(m):
        P, Q = poli[i], poli[(i + 1) % m]
        dp = P[0] * n[0] + P[1] * n[1] - c
        dq = Q[0] * n[0] + Q[1] * n[1] - c
        if dp <= 0:
            saida.append(P)
        if (dp < 0) != (dq < 0) and abs(dp - dq) > 1e-12:
            t = dp / (dp - dq)
            saida.append((P[0] + (Q[0] - P[0]) * t, P[1] + (Q[1] - P[1]) * t))
    return saida


def voronoi(sementes, gap, caixa=200.0):
    """Células de Voronoi (polígonos 2D convexos) das sementes, encolhidas `gap/2` de cada lado da bissetriz."""
    celulas = []
    for i, s in enumerate(sementes):
        poli = [(s[0] - caixa, s[1] - caixa), (s[0] + caixa, s[1] - caixa), (s[0] + caixa, s[1] + caixa),
                (s[0] - caixa, s[1] + caixa)]
        for j, t in enumerate(sementes):
            if i == j:
                continue
            d = (t[0] - s[0], t[1] - s[1])
            dl = math.hypot(*d)
            c = (t[0] ** 2 + t[1] ** 2 - s[0] ** 2 - s[1] ** 2) / 2 - gap / 2 * dl
            poli = recortar(poli, d, c)
            if not poli:
                break
        celulas.append(poli)
    return celulas


def subdividir(poli, passo):
    saida = []
    m = len(poli)
    for i in range(m):
        a, b = poli[i], poli[(i + 1) % m]
        k = max(1, int(math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) / passo)))
        for j in range(k):
            saida.append((a[0] + (b[0] - a[0]) * j / k, a[1] + (b[1] - a[1]) * j / k))
    return saida


def limpar(poli, dmin):
    """Tira pontos colados (consecutivos a menos de dmin)."""
    saida = []
    for q in poli:
        if not saida or math.hypot(q[0] - saida[-1][0], q[1] - saida[-1][1]) > dmin:
            saida.append(q)
    while len(saida) > 2 and math.hypot(saida[0][0] - saida[-1][0], saida[0][1] - saida[-1][1]) <= dmin:
        saida.pop()
    return saida


def area2(poli):
    return 0.5 * sum(poli[i][0] * poli[(i + 1) % len(poli)][1] - poli[(i + 1) % len(poli)][0] * poli[i][1]
                     for i in range(len(poli)))


def centroide(poli):
    a = area2(poli)
    if abs(a) < 1e-9:
        return (sum(q[0] for q in poli) / len(poli), sum(q[1] for q in poli) / len(poli))
    cx = cy = 0.0
    for i in range(len(poli)):
        x0, y0 = poli[i]
        x1, y1 = poli[(i + 1) % len(poli)]
        k = x0 * y1 - x1 * y0
        cx += (x0 + x1) * k
        cy += (y0 + y1) * k
    return (cx / (6 * a), cy / (6 * a))


def anel_super(centro, frente, cima, larg, alt_cima, alt_baixo, n, e=2.0, fase=0.0):
    """Seção superelíptica (e > 2 = mais quadrada) no plano perpendicular a `frente`: meia-largura `larg`, altura
    acima/abaixo do centro diferentes. Ângulo 0 no lado +X (lado = cima x frente)."""
    frente, cima = Vector(frente).normalized(), Vector(cima).normalized()
    lado = cima.cross(frente).normalized()
    cima = frente.cross(lado).normalized()
    pts = []
    for k in range(n):
        a = 2 * math.pi * (k + fase) / n
        c, s = math.cos(a), math.sin(a)
        x = larg * math.copysign(abs(c) ** (2 / e), c)
        y = (alt_cima if s > 0 else alt_baixo) * math.copysign(abs(s) ** (2 / e), s)
        pts.append(Vector(centro) + lado * x + cima * y)
    return pts


def elo(p, centro, tang, plano, comp, larg, tubo, n=8, lados=3, papel=None):
    """Elo de corrente: anel oval (toro) de `comp` x `larg`, no plano gerado por `tang` e `plano`."""
    c = Vector(centro)
    t = Vector(tang).normalized()
    u = Vector(plano) - t * Vector(plano).dot(t)
    u.normalize()
    m = t.cross(u)
    aneis = []
    for k in range(n):
        a = 2 * math.pi * k / n
        P = c + t * (comp / 2 - tubo) * math.cos(a) + u * (larg / 2 - tubo) * math.sin(a)
        r = (P - c).normalized()
        aneis.append([p.vert(P + (r * math.cos(2 * math.pi * j / lados) + m * math.sin(2 * math.pi * j / lados)) * tubo)
                      for j in range(lados)])
    for k in range(n):
        a, b = aneis[k], aneis[(k + 1) % n]
        for j in range(lados):
            j2 = (j + 1) % lados
            p.face([a[j], a[j2], b[j2], b[j]], papel)
