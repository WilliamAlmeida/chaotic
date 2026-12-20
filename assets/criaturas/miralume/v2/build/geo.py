"""Miralume v2: biblioteca de geometria facetada (Python puro + mathutils), usada por 01_modelo.py. Cópia da do Prismolito v2
com peças a mais no fim (aro, placa projetada, faixa de pano, cinta elíptica, lâmina de cristal, painel plano).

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


# --- Peças a mais do Miralume ----------------------------------------------------------------------------------------
def arco(p, centro, r_in, r_out, a0, a1, esp, n=6, papel=None):
    """Segmento de aro no plano XZ (y = centro.y), de a0 a a1 graus a partir de +X (90 = cima); seção retangular
    com espessura `esp` em Y. Pontas fechadas."""
    c = Vector(centro)
    meia = Vector((0, esp / 2, 0))
    secs = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        d = Vector((math.cos(a), 0, math.sin(a)))
        secs.append([p.vert(c + d * r_in - meia), p.vert(c + d * r_out - meia), p.vert(c + d * r_out + meia),
                     p.vert(c + d * r_in + meia)])
    for i in range(n):
        a, b = secs[i], secs[i + 1]
        for k in range(4):
            k2 = (k + 1) % 4
            p.face([a[k], a[k2], b[k2], b[k]], papel)
    p.face(secs[0], papel)
    p.face(list(reversed(secs[-1])), papel)


def placa(p, bvh, de, mapa, nu, nv, fora, dentro, papel=None):
    """Placa fechada colada numa superfície: a grade (i/nu, j/nv) vira pontos 2D por `mapa`, projetados por raio
    `de` (ver projetar). Casca de fora a `fora` m da superfície e casca de dentro a `dentro` m (negativo = afundada),
    com paredes na borda. Devolve a grade de (ponto, normal) da superfície."""
    grade = []
    for j in range(nv + 1):
        linha = []
        for i in range(nu + 1):
            a, b = mapa(i / nu, j / nv)
            hit = projetar(bvh, [(a, b)], de, None)
            if not hit:
                raise ValueError(f"placa: raio sem acerto em {a:.3f}, {b:.3f}")
            linha.append(hit[0])
        grade.append(linha)
    F = [[p.vert(q + n * fora) for q, n in l] for l in grade]
    D = [[p.vert(q + n * dentro) for q, n in l] for l in grade]
    for j in range(nv):
        for i in range(nu):
            p.face([F[j][i], F[j][i + 1], F[j + 1][i + 1]], papel)
            p.face([F[j][i], F[j + 1][i + 1], F[j + 1][i]], papel)
            p.face([D[j][i], D[j + 1][i + 1], D[j][i + 1]], papel)
            p.face([D[j][i], D[j + 1][i], D[j + 1][i + 1]], papel)
    per = ([(0, i) for i in range(nu)] + [(j, nu) for j in range(nv)] + [(nv, i) for i in range(nu, 0, -1)]
           + [(j, 0) for j in range(nv, 0, -1)])
    for k in range(len(per)):
        (ja, ia), (jb, ib) = per[k], per[(k + 1) % len(per)]
        p.face([F[ja][ia], F[jb][ib], D[jb][ib], D[ja][ia]], papel)
    return grade


def fita(p, centros, larguras, dirs_largura, esp, ncol=2, ponta=None, papel=None):
    """Faixa de pano grosso (sólido fechado): em cada ponto da linha do meio, uma seção de `ncol` colunas na largura
    (para pintar ondas) com espessura `esp` na normal (tangente x largura). `ponta`: ponto final em V (opcional)."""
    n = len(centros)
    C = [Vector(c) for c in centros]
    secs = []
    for i in range(n):
        t = (C[min(n - 1, i + 1)] - C[max(0, i - 1)]).normalized()
        w = Vector(dirs_largura[i])
        w = (w - t * t.dot(w)).normalized()
        nrm = t.cross(w).normalized()
        frente = [C[i] + w * (larguras[i] * (k / ncol - 0.5)) + nrm * (esp / 2) for k in range(ncol + 1)]
        tras = [C[i] + w * (larguras[i] * (k / ncol - 0.5)) - nrm * (esp / 2) for k in range(ncol, -1, -1)]
        secs.append([p.vert(q) for q in frente + tras])
    m = len(secs[0])
    for i in range(n - 1):
        a, b = secs[i], secs[i + 1]
        for k in range(m):
            k2 = (k + 1) % m
            p.face([a[k], a[k2], b[k2]], papel)
            p.face([a[k], b[k2], b[k]], papel)
    p.face(list(reversed(secs[0])), papel)
    if ponta is None:
        p.face(secs[-1], papel)
    else:
        c = p.vert(ponta)
        for k in range(m):
            p.face([secs[-1][k], secs[-1][(k + 1) % m], c], papel)


def cinta(p, centro, ax, ay, perfil, n=16, papel=None, fase=0.5):
    """Anel elíptico fechado (cinto, gola): `perfil` = [(desvio_radial, dz)] fechado, ou função(ângulo) -> perfil,
    varrido em volta do eixo Z numa elipse de semieixos ax (X) e ay (Y). Ângulo 0 = frente (-Y)."""
    c = Vector(centro)
    aneis = []
    for k in range(n):
        a = 2 * math.pi * (k + fase) / n
        sx, cy = math.sin(a), -math.cos(a)
        pf = perfil(a) if callable(perfil) else perfil
        aneis.append([p.vert(c + Vector((sx * (ax + r), cy * (ay + r), z))) for r, z in pf])
    m = len(aneis[0])
    for k in range(n):
        a, b = aneis[k], aneis[(k + 1) % n]
        for j in range(m):
            j2 = (j + 1) % m
            p.face([a[j], a[j2], b[j2], b[j]], papel)


def lamina(p, raiz, ponta, cima, larg, esp, t1=0.3, t2=0.7, papel=None):
    """Lâmina de cristal achatada (asa): contorno hexagonal raiz-ombro-ombro-ponta no plano de (raiz->ponta, cima),
    com um platô central lapidado nas duas faces."""
    R, T = Vector(raiz), Vector(ponta)
    d = T - R
    L = d.length
    d.normalize()
    w = Vector(cima) - d * d.dot(Vector(cima))
    w.normalize()
    nrm = d.cross(w).normalized()
    A1, B1 = R + d * (L * t1) + w * (larg / 2), R + d * (L * t1) - w * (larg / 2)
    A2, B2 = R + d * (L * t2) + w * (larg * 0.42), R + d * (L * t2) - w * (larg * 0.42)
    ids = {k: p.vert(v) for k, v in (("R", R), ("T", T), ("A1", A1), ("B1", B1), ("A2", A2), ("B2", B2))}
    for lado, sinal in (("F", 1), ("K", -1)):
        h = nrm * (esp / 2 * sinal)
        P1 = p.vert(R + d * (L * t1) + w * (larg * 0.17) + h)
        M1 = p.vert(R + d * (L * t1) - w * (larg * 0.17) + h)
        P2 = p.vert(R + d * (L * t2) + w * (larg * 0.13) + h)
        M2 = p.vert(R + d * (L * t2) - w * (larg * 0.13) + h)
        r, t, a1, b1, a2, b2 = (ids[k] for k in ("R", "T", "A1", "B1", "A2", "B2"))
        for f in ([r, a1, P1], [r, P1, M1], [r, M1, b1], [a1, a2, P2, P1], [P1, P2, M2, M1], [M1, M2, b2, b1],
                  [a2, t, P2], [P2, t, M2], [M2, t, b2]):
            p.face(f, papel)


def painel(p, contorno, normal, esp, papel=None):
    """Placa plana fechada: `contorno` (pontos coplanares, em ordem) extrudado ±esp/2 na `normal`."""
    nrm = Vector(normal).normalized() * (esp / 2)
    F = [p.vert(Vector(q) + nrm) for q in contorno]
    D = [p.vert(Vector(q) - nrm) for q in contorno]
    p.face(F, papel)
    p.face(list(reversed(D)), papel)
    m = len(contorno)
    for k in range(m):
        k2 = (k + 1) % m
        p.face([F[k], F[k2], D[k2], D[k]], papel)
