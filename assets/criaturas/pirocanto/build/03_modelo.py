"""Fases 2-6: modelagem do Pirocanto em volta do esqueleto do GLB antigo, pintura por cor de vértice, UVs, pesos.

Uso: python 03_modelo.py -- <master.blend>
Reexecutável: apaga e refaz as coleções PECAS (peças separadas, para revisão) e LOW (a malha única "Pirocanto",
vinculada ao "Esqueleto", que é o que vai para o GLB). Constantes em metros; a origem das medidas é a folha
ref/conceito_v2_gemini.jpeg (frente, lado, costas), recortada e medida por 01_referencia.py: escala 0,00381 m/px,
topo da coroa em z = 2,36 e ponta mais baixa do manto em z ~ 0,22 (mesma altura do modelo antigo). Valores marcados
com "# inferido" não aparecem na referência (ou o esqueleto fixo obrigou a ajustar).

Peças separadas de propósito (sólidos fechados, encaixados com sobreposição de 1-3 cm, sem fresta): gola de pétalas,
núcleo e raios, cinto, lapelas, mangas, punhos de carvão, mãos, chamas dos punhos, coroa, olhos e boca, tubos e
estrelas, base dos tubos, batuta, brasas. O tronco com a cabeça é um sólido só (loft), e o manto com as línguas de
fogo é uma folha contínua com espessura (as línguas nascem da barra, não são coladas).
"""
import math
import os
import random
import sys

import bpy  # noqa: I001 (bpy antes de bmesh: é o bpy que registra o bmesh)
import bmesh
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pecas as P  # noqa: E402
from pecas import Construtor, linear, mistura, suave  # noqa: E402

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
cena = bpy.context.scene

# --- Paleta (sRGB), tirada da referência e ajustada para o toon do jogo ----------------------------------------------
VERMELHO = (0.72, 0.19, 0.15)
VERMELHO_CLARO = (0.86, 0.29, 0.18)
VERMELHO_VIVO = (0.93, 0.36, 0.15)
VINHO = (0.40, 0.09, 0.09)
LARANJA = (0.99, 0.52, 0.15)
AMARELO = (1.00, 0.78, 0.30)
CREME = (1.00, 0.94, 0.66)
OURO = (0.90, 0.64, 0.25)
OURO_CLARO = (1.00, 0.83, 0.44)
OURO_ESCURO = (0.60, 0.39, 0.15)
BRONZE = (0.74, 0.52, 0.26)
BRONZE_ESCURO = (0.52, 0.34, 0.15)
CARVAO = (0.14, 0.12, 0.14)
CARVAO_CLARO = (0.24, 0.20, 0.22)
PRETO = (0.06, 0.04, 0.04)

# --- Coleções -------------------------------------------------------------------------------------------------------
def limpar(nome):
    col = bpy.data.collections[nome]
    for ob in list(col.objects):
        me = ob.data if ob.type == "MESH" else None
        bpy.data.objects.remove(ob)
        if me is not None and me.users == 0:
            bpy.data.meshes.remove(me)
    return col


PECAS = limpar("PECAS")
LOW = limpar("LOW")
arm = bpy.data.objects["Esqueleto"]
OSSO = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
objetos = []


def curva(pts, n):
    """Catmull-Rom pelos pontos de controle, com n pontos (as chamas ficam curvas, não quebradas)."""
    pts = [Vector(p) for p in pts]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    saida = []
    for i in range(n):
        u = i / (n - 1) * (len(pts) - 1)
        k = min(int(u), len(pts) - 2)
        t = u - k
        p0, p1, p2, p3 = ext[k], ext[k + 1], ext[k + 2], ext[k + 3]
        saida.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                            + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    return saida


PERFIL_CHAMA = [0.78, 1.0, 0.97, 0.85, 0.66, 0.44, 0.22, 0.0]


def perfil_chama(n):
    """Meia-largura relativa ao longo de uma chama (base cheia, barriga, ponta fina), reamostrada em n pontos."""
    saida = []
    for i in range(n):
        u = i / (n - 1) * (len(PERFIL_CHAMA) - 1)
        k = min(int(u), len(PERFIL_CHAMA) - 2)
        t = u - k
        saida.append(PERFIL_CHAMA[k] * (1 - t) + PERFIL_CHAMA[k + 1] * t)
    return saida


def guardar(c, uv="corte"):
    ob = c.objeto(PECAS)
    ob["uv"] = uv
    objetos.append(ob)
    return ob


def bvh_de(c):
    tris = []
    for f in c.f:
        for k in range(1, len(f) - 1):
            tris.append((f[0], f[k], f[k + 1]))
    return BVHTree.FromPolygons([tuple(v) for v in c.v], tris)


# =====================================================================================================================
# 1. Tronco + pescoço + cabeça: um loft só (sem emenda entre cabeça e corpo)
# =====================================================================================================================
# (z, cy, ax, by) — frente da cabeça em y ~ -0,14 (lado, ref), rosto 0,19 m de largura (frente, ref), queixo fino.
ANEIS_TRONCO = [
    (1.972, -0.030, 0.040, 0.044),
    (1.955, -0.034, 0.066, 0.072),
    (1.925, -0.040, 0.084, 0.090),
    (1.890, -0.045, 0.091, 0.097),   # olhos
    (1.850, -0.048, 0.087, 0.096),
    (1.812, -0.050, 0.073, 0.090),   # boca
    (1.780, -0.050, 0.056, 0.082),
    (1.755, -0.044, 0.040, 0.072),   # queixo
    (1.728, -0.022, 0.040, 0.052),
    (1.690, -0.010, 0.044, 0.047),   # pescoço
    (1.645, 0.000, 0.060, 0.054),
    (1.610, 0.000, 0.120, 0.084),    # trapézio (sob a gola)
    (1.575, 0.000, 0.182, 0.104),    # ombros
    (1.530, 0.000, 0.188, 0.114),
    (1.470, -0.004, 0.174, 0.114),   # peito
    (1.400, 0.000, 0.158, 0.106),
    (1.330, 0.000, 0.140, 0.098),
    (1.270, 0.000, 0.130, 0.094),    # cintura marcada (0,30 m de largura na frente, ref)
    (1.210, 0.000, 0.134, 0.096),
    (1.130, 0.005, 0.138, 0.100),
    (1.050, 0.010, 0.130, 0.098),
    (0.995, 0.010, 0.085, 0.064),
]
N_TRONCO = 20


def cor_tronco(p, n):
    """Pintura chapada do tronco por posição do centro da face."""
    x, y, z = p
    if z > 1.735:
        return (CARVAO, 0.0)
    # Decote em V de carvão (pescoço e alto do peito) e o pescoço inteiro.
    if z > 1.64 or (y < 0 and z > 1.565 + 0.9 * abs(x)):
        return (CARVAO, 0.0)
    if y > 0.06 and z > 1.30:
        return (mistura(VERMELHO, VINHO, 0.25), 0.0)  # costas um pouco mais escuras
    return (VERMELHO, 0.0)


c = Construtor("Tronco", P.CADEIA)
aneis = [P.anel_horizontal(0.0, cy, z, ax, by, N_TRONCO, expo=2.15) for z, cy, ax, by in ANEIS_TRONCO]
ids = P.loft(c, aneis, polo_ini=Vector((0.0, -0.030, 1.985)), polo_fim=Vector((0.0, 0.010, 0.975)))
# Pinta cada face pelo centro (a cor por canto já foi gravada como magenta; refaz aqui).
for fi, f in enumerate(c.f):
    centro = sum((c.v[i] for i in f), Vector()) / len(f)
    c.cor_f[fi] = [linear(*cor_tronco(centro, None))] * len(f)
bvh_tronco = bvh_de(c)
tronco = guardar(c, uv="costura")


def superficie_frente(x, z):
    """y da superfície da frente do tronco/cabeça em (x, z), por um raio vindo da frente."""
    acerto = bvh_tronco.ray_cast(Vector((x, -1.0, z)), Vector((0, 1, 0)), 2.0)
    return acerto[0].y if acerto[0] is not None else None


def superficie_tras(x, z):
    acerto = bvh_tronco.ray_cast(Vector((x, 1.0, z)), Vector((0, -1, 0)), 2.0)
    return acerto[0].y if acerto[0] is not None else None


# =====================================================================================================================
# 2. Manto em sino com as línguas de fogo: folha contínua com espessura (Solidify). Duas camadas: a de fora, com 8
#    línguas largas que nascem da barra, e uma de dentro, só com línguas mais curtas defasadas, que aparecem nos vãos
#    (as chamas em camadas da referência). Cada camada é um sólido fechado; a de dentro fica inteira por dentro do sino.
# =====================================================================================================================
N_MANTO = 48                      # colunas (7,5° cada); 6 por língua
N_LINGUAS = 8
M_LINGUA = 9                      # estações por língua (a última é a ponta)
# (z, cy, ax, by) do sino, da cintura até a barra. Larguras da frente (ref): 0,39 m em z 1,14; 0,49 em 1,0; as línguas
# abrem até ~1,1 m em z 0,5.
ANEIS_SINO = [
    (1.245, 0.000, 0.146, 0.106),
    (1.160, 0.010, 0.182, 0.128),
    (1.070, 0.020, 0.214, 0.150),
    (0.980, 0.032, 0.238, 0.170),
    (0.890, 0.045, 0.256, 0.190),
    (0.800, 0.060, 0.270, 0.210),   # barra: as línguas se separam em z ~0,8 (ref frente, y 440 px)
]
# Por ângulo da língua (0 = frente, 90 = esquerda, 180 = costas): comprimento, queda (para baixo), abertura (para
# fora), arrasto (para trás), balanço lateral (S da chama) e enrolar da ponta. Medidas: a da frente desce até z ~0,23
# (ref frente); as laterais abrem até |x| ~0,6 em z ~0,5 com a ponta virando para cima; as de trás arrastam até
# y ~ +0,7 (ref lado, um pouco menos que os +0,79 do desenho).
PERFIL_LINGUA = {
    0: (0.62, 0.92, 0.18, 0.02, 0.16, 0.08),
    45: (0.58, 0.76, 0.48, 0.10, -0.18, 0.24),
    90: (0.60, 0.58, 0.60, 0.28, 0.16, 0.34),
    135: (0.60, 0.48, 0.36, 0.50, -0.16, 0.22),
    180: (0.60, 0.44, 0.10, 0.52, 0.12, 0.12),   # arrasto curto: de lado não vira cauda
}


def perfil_lingua(theta, sorteio):
    t = theta % 360
    espelho = t > 180
    tt = 360 - t if espelho else t
    chaves = sorted(PERFIL_LINGUA)
    for a, b in zip(chaves, chaves[1:]):
        if a <= tt <= b:
            k = (tt - a) / (b - a)
            base = [PERFIL_LINGUA[a][i] * (1 - k) + PERFIL_LINGUA[b][i] * k for i in range(6)]
            break
    comp, queda, abre, arrasta, balanco, enrola = base
    return (comp * sorteio.uniform(0.9, 1.1), queda, abre, arrasta,
            balanco * (-1 if espelho else 1) * sorteio.uniform(0.75, 1.25), enrola * sorteio.uniform(0.8, 1.2))


def construir_saia(nome, aneis_sino, desloc_ang, escala_comp, escala_abre, alargar, semente, costura_theta,
                   N_MANTO=N_MANTO, M_LINGUA=M_LINGUA):
    """Folha do sino + línguas, com espessura. desloc_ang: ângulo (graus) do centro da primeira língua."""
    sorteio = random.Random(semente)
    R = len(aneis_sino) - 1
    cols_lingua = N_MANTO // N_LINGUAS
    meia = cols_lingua // 2
    desloc_col = int(round(desloc_ang / (360 / N_MANTO)))

    def ponto(j, i):
        z, cy, ax, by = aneis_sino[j]
        a = 2 * math.pi * i / N_MANTO
        if j == R:
            z -= 0.04 * (1 - math.cos(a)) / 2  # a barra cai um pouco atrás
        return Vector((ax * math.sin(a), cy - by * math.cos(a), z))

    c = Construtor(nome, P.CADEIA)
    theta_v, f_v = [], []
    grade = []
    for j in range(R + 1):
        linha = []
        for i in range(N_MANTO):
            linha.append(c.vert(ponto(j, i)))
            theta_v.append(360.0 * i / N_MANTO)
            f_v.append(j / R)
        grade.append(linha)
    for j in range(R):
        for i in range(N_MANTO):
            i2 = (i + 1) % N_MANTO
            c.face([grade[j][i], grade[j + 1][i], grade[j + 1][i2], grade[j][i2]])
    for k in range(N_LINGUAS):
        centro_col = (cols_lingua * k + desloc_col) % N_MANTO
        cols = [(centro_col + d) % N_MANTO for d in range(-meia, meia + 1)]
        theta = 360.0 * centro_col / N_MANTO
        comp, queda, abre, arrasta, balanco, enrola = perfil_lingua(theta, sorteio)
        comp *= escala_comp * (0.86 if k % 2 else 1.0)
        abre *= escala_abre
        a = math.radians(theta)
        base_pts = [c.v[grade[R][ci]] for ci in cols]
        B = base_pts[meia].copy()
        radial = Vector((math.sin(a), -math.cos(a), 0.0))
        tang = Vector((math.cos(a), math.sin(a), 0.0))
        fase = sorteio.uniform(0, math.tau)
        sinal_enrola = 1 if sorteio.random() > 0.5 else -1

        def espinha(s):
            p = B + radial * (abre * comp * s ** 1.15) + Vector((0, 0, -queda * comp * s))
            p += Vector((0, arrasta * comp * s ** 1.5, 0))
            p += tang * (balanco * comp * (math.sin(math.pi * s * 1.6 + fase) - math.sin(fase)) * 0.8)  # S de chama
            ponta = max(0.0, (s - 0.55) / 0.45)
            p += Vector((0, 0, enrola * comp * ponta ** 2)) + tang * (enrola * 0.6 * comp * ponta ** 2 * sinal_enrola)
            return p

        t0 = (espinha(0.04) - espinha(0.0)).normalized()
        anterior = [grade[R][ci] for ci in cols]
        for m in range(1, M_LINGUA + 1):
            s = m / M_LINGUA
            S = espinha(s)
            if m == M_LINGUA:
                ponta_id = c.vert(S)
                theta_v.append(theta)
                f_v.append(2.0)
                for q in range(cols_lingua):
                    c.face([anterior[q], ponta_id, anterior[q + 1]])
                break
            ts = (espinha(min(1.0, s + 0.04)) - espinha(max(0.0, s - 0.04))).normalized()
            giro = t0.rotation_difference(ts)
            # Larga até perto da ponta e alargando ao abrir (a saia cresce em volta): chama, não tentáculo.
            largura = (1 - s ** 2.2) * (1 + alargar * math.sin(math.pi * min(1.0, s * 1.4)))
            atual = []
            for q, bp in enumerate(base_pts):
                off = giro @ (bp - B) * largura
                bojo = radial * (0.03 * (1 - abs(q - meia) / meia) * math.sin(math.pi * s))
                atual.append(c.vert(S + off + bojo))
                theta_v.append(360.0 * cols[q] / N_MANTO)
                f_v.append(1.0 + s)
            for q in range(cols_lingua):
                c.face([anterior[q], atual[q], atual[q + 1], anterior[q + 1]])
            anterior = atual

    bruto = c.objeto(PECAS, recalcular_normais=False)
    me = bruto.data
    fora = 0
    for p in me.polygons[: R * N_MANTO]:
        radial = Vector((p.center.x, p.center.y - 0.03, 0)).normalized()
        fora += 1 if p.normal.dot(radial) > 0 else -1
    if fora < 0:
        me.flip_normals()
    at = me.attributes.new("p_theta", "FLOAT", "POINT")
    at.data.foreach_set("value", theta_v)
    at = me.attributes.new("p_f", "FLOAT", "POINT")
    at.data.foreach_set("value", f_v)
    n_orig = len(me.vertices)
    sol = bruto.modifiers.new("Espessura", "SOLIDIFY")
    sol.thickness = 0.014
    sol.offset = -1.0
    sol.use_even_offset = True
    sol.use_quality_normals = True
    sol.use_rim = True
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    malha = bpy.data.meshes.new_from_object(bruto.evaluated_get(dg))
    bpy.data.objects.remove(bruto)
    ob = bpy.data.objects.new(nome, malha)
    PECAS.objects.link(ob)
    malha.name = nome
    pintar_saia(malha, n_orig)
    for p in malha.polygons:
        p.use_smooth = True
    P.normais_para_fora(malha)
    ob["uv"] = "costura"
    ob["costura_theta"] = costura_theta
    objetos.append(ob)
    return ob


def cor_painel(theta, f_face, lado):
    """Cor chapada do sino por face: vermelho, painel da frente mais claro com borda dourada, painel das costas em ponta."""
    dtheta = (theta + 180) % 360 - 180  # -180..180, 0 = frente
    tras = abs(abs(dtheta) - 180)
    if lado == 1:
        return VINHO
    if abs(dtheta) < 15:
        base = VERMELHO_CLARO
    elif abs(dtheta) < 22.5 and f_face < 0.92:
        base = OURO
    elif tras < 15 and f_face < 0.78 - tras / 15 * 0.30:
        base = VERMELHO_CLARO
    elif tras < 22.5 and f_face < 0.86 - tras / 22.5 * 0.30:
        base = OURO
    else:
        base = VERMELHO
    return mistura(base, VINHO, 0.35) if lado == 2 else base


ESCALA_CHAMA = [(0.0, VERMELHO_VIVO, 0.0), (0.30, LARANJA, 0.15), (0.62, AMARELO, 0.45), (0.88, CREME, 0.85),
                (1.0, CREME, 0.95)]


def cor_chama(s):
    for (s0, c0, b0), (s1, c1, b1) in zip(ESCALA_CHAMA, ESCALA_CHAMA[1:]):
        if s <= s1:
            k = (s - s0) / (s1 - s0)
            return mistura(c0, c1, k), b0 + (b1 - b0) * k
    return CREME, 0.95


def pintar_saia(malha, n_orig):
    """Sino chapado por face (painéis e bordas) esquentando para o vermelho vivo na barra; línguas em gradiente por
    vértice do vermelho vivo ao creme aceso na ponta. Por dentro, mais escuro. Grava também o atributo "lado"."""
    cor = malha.color_attributes.get(P.NOME_COR) or malha.color_attributes.new(P.NOME_COR, "FLOAT_COLOR", "CORNER")
    pf = malha.attributes["p_f"].data
    lados = []
    for poli in malha.polygons:
        vs = list(poli.vertices)
        dentro = sum(1 for v in vs if v >= n_orig)
        lado = 0 if dentro == 0 else (1 if dentro == len(vs) else 2)
        lados.append(lado)
        th = math.degrees(math.atan2(poli.center.x, -(poli.center.y - 0.03))) % 360
        f_face = sum(pf[v].value for v in vs) / len(vs)
        base = cor_painel(th, f_face, lado)
        for v, li in zip(vs, poli.loop_indices):
            f = pf[v].value
            if f <= 1.0:
                k = suave((f - 0.55) / 0.45) * (0.85 if lado != 1 else 0.5)
                rgb, brilho = mistura(base, VERMELHO_VIVO if lado != 1 else mistura(VERMELHO_VIVO, VINHO, 0.4), k), 0.0
            else:
                rgb, brilho = cor_chama(f - 1.0)
                if lado == 1:
                    rgb, brilho = mistura(rgb, VINHO, 0.3), brilho * 0.5
                elif lado == 2:
                    rgb = mistura(rgb, VINHO, 0.12)
            cor.data[li].color = linear(rgb, brilho)
    # O Construtor já criou "lado" e "regra" (o Solidify copia): reaproveita, senão nasce "lado.001" e a costura
    # entre fora/dentro/borda some (cada língua virava uma "meia" fechada no UV).
    for nome_at in ("lado", "regra"):
        if nome_at in malha.attributes:
            malha.attributes.remove(malha.attributes[nome_at])
    at = malha.attributes.new("lado", "INT", "FACE")
    at.data.foreach_set("value", lados)
    at = malha.attributes.new("regra", "INT", "POINT")
    at.data.foreach_set("value", [P.CADEIA] * len(malha.vertices))


# Camada de fora: 8 línguas largas a partir da barra (z 0,80). Costura de UV no vão entre as línguas das costas.
construir_saia("Manto", ANEIS_SINO, 0.0, 1.0, 1.0, 0.30, 7, 202.5)
# Camada de dentro: sino curto inteiro por dentro do de fora (raios 90%), línguas defasadas 22,5°, mais curtas e menos
# abertas, para preencher os vãos.
ANEIS_DENTRO = [(z, cy, ax * 0.90, by * 0.90) for z, cy, ax, by in ANEIS_SINO[3::2]]
construir_saia("MantoDentro", ANEIS_DENTRO, 22.5, 0.82, 0.55, 0.25, 11, 180.0, N_MANTO=32, M_LINGUA=7)

# =====================================================================================================================
# 3. Cinto dourado (cobre a junção tronco/manto) com a placa da frente
# =====================================================================================================================
c = Construtor("Cinto", P.CADEIA)
aneis = [
    P.anel_horizontal(0.0, 0.0, 1.288, 0.152, 0.114, 24),
    P.anel_horizontal(0.0, 0.002, 1.205, 0.160, 0.121, 24),
    P.anel_horizontal(0.0, 0.002, 1.205, 0.127, 0.092, 24),
    P.anel_horizontal(0.0, 0.0, 1.288, 0.122, 0.089, 24),
]
P.loft(c, aneis, cor_face=lambda i, k: (OURO if i == 0 else OURO_ESCURO, 0.0), ciclo=True, aneis_corte=(2,))
yf = -0.118
P.varrer(c, [Vector((0, yf - 0.004, 1.30)), Vector((0, yf - 0.012, 1.25)), Vector((0, yf - 0.012, 1.20)),
             Vector((0, yf - 0.006, 1.15))], [0.045, 0.040, 0.026, 0.0], [0.010, 0.010, 0.008, 0.0],
         Vector((1, 0, 0)), lados=6, cor=lambda s, l: (OURO_CLARO if s < 0.7 else OURO, 0.0))
guardar(c)

# =====================================================================================================================
# 4. Mangas em sino (sólido em taça: casca de fora, boca, casca de dentro), punhos de carvão e mãos
# =====================================================================================================================
def lado_sinal(lado):
    return 1.0 if lado == "L" else -1.0


for lado in ("L", "R"):
    s = lado_sinal(lado)
    S = OSSO[f"UpperArm.{lado}"][0]
    E = OSSO[f"Forearm.{lado}"][0]
    W = OSSO[f"Hand.{lado}"][0]
    d1 = (E - S).normalized()
    d2 = (W - E).normalized()
    fora_v = Vector((s, 0.0, 0.0))

    def aba(a, k=1.0):
        # Ponta que pende para fora na boca da manga (ref frente): mais comprida do lado de fora.
        return 0.075 * k * max(0.0, math.cos(a)) ** 3

    N_MANGA = 14
    def anel(centro, eixo, r, desl=None):
        return P.anel_eixo(centro, eixo, fora_v, r, r * 0.92, N_MANGA, desl)

    fora_aneis = [
        anel(S - d1 * 0.03, d1, 0.064),
        anel(S + d1 * 0.04, d1, 0.074),
        anel(S.lerp(E, 0.55), d1, 0.070),
        anel(E, (d1 + d2).normalized(), 0.068),
        anel(E.lerp(W, 0.35), d2, 0.084),
        anel(E.lerp(W, 0.70), d2, 0.106),
        anel(W + d2 * 0.02, d2, 0.128, lambda a: aba(a, 0.6)),
        anel(W + d2 * 0.06, d2, 0.142, aba),
    ]
    dentro_aneis = [
        anel(W + d2 * 0.058, d2, 0.126, aba),
        anel(W + d2 * 0.0, d2, 0.110, lambda a: aba(a, 0.5)),
        anel(E.lerp(W, 0.70), d2, 0.088),
    ]
    todos = fora_aneis + dentro_aneis
    n_fora = len(fora_aneis)

    def cor_face_manga(i, k, n_fora=n_fora):
        if i < 0 or i < n_fora - 2:
            return None  # gradiente pelos vértices (cor_anel_manga)
        if i >= n_fora - 1:
            return (VINHO if i > n_fora - 1 else OURO, 0.0)  # boca dourada, dentro vinho
        return (OURO, 0.0)  # faixa do punho

    def cor_anel_manga(i, k, n_fora=n_fora):
        a = 2 * math.pi * k / N_MANGA
        onda = 0.5 + 0.5 * math.sin(a * 3 + 0.7)
        if i < n_fora - 4:
            return (VERMELHO, 0.0)
        if i == n_fora - 4:
            return (mistura(VERMELHO, VERMELHO_VIVO, 0.35 * onda), 0.0)
        if i == n_fora - 3:
            return (mistura(VERMELHO_VIVO, LARANJA, onda), 0.1 * onda)
        return (OURO, 0.0)

    def lado_face_manga(i, n_fora=n_fora):
        return 0 if i < n_fora - 1 else (2 if i == n_fora - 1 else 1)

    c = Construtor(f"Manga.{lado}", P.BRACO_L if lado == "L" else P.BRACO_R)
    P.loft(c, todos, polo_ini=S - d1 * 0.07, polo_fim=E.lerp(W, 0.45), cor_face=cor_face_manga, cor_anel=cor_anel_manga,
           lado_face=lado_face_manga)
    guardar(c, uv="costura")

    # Punho de carvão (o braço que aparece dentro do sino) e a mão.
    c = Construtor(f"Pulso.{lado}", P.rigido(f"Forearm.{lado}"))
    P.varrer(c, [E.lerp(W, 0.5), E.lerp(W, 0.8), W + d2 * 0.01], [0.030, 0.029, 0.027], [0.030, 0.029, 0.027],
             fora_v, lados=8, cor=lambda s_, l: (CARVAO, 0.0), ponta=False)
    guardar(c)

    h0, h1 = OSSO[f"Hand.{lado}"]
    h = (h1 - h0).normalized()
    dobra = Vector((-s, -0.35, 0.0)).normalized()  # dedos dobram para dentro (palma para o corpo)
    lateral = h.cross(dobra).normalized()
    c = Construtor(f"Mao.{lado}", P.rigido(f"Hand.{lado}"))
    P.varrer(c, [h0 - h * 0.015, h0 + h * 0.035, h0 + h * 0.07], [0.026, 0.034, 0.030], [0.019, 0.017, 0.014],
             lateral, lados=8, cor=lambda s_, l: (CARVAO, 0.0), ponta=False)
    raiz = h0 + h * 0.065
    for q, dx in enumerate((-0.024, -0.008, 0.008, 0.024)):
        comp = (0.085, 0.10, 0.095, 0.08)[q]
        b0 = raiz + lateral * dx
        pts = [b0, b0 + h * comp * 0.4 + dobra * 0.004, b0 + h * comp * 0.75 + dobra * 0.016,
               b0 + h * comp + dobra * 0.036]
        P.varrer(c, pts, [0.0085, 0.0075, 0.006, 0.0], [0.0085, 0.0075, 0.006, 0.0], lateral, lados=5,
                 cor=lambda s_, l: (CARVAO_CLARO if s_ > 0.7 else CARVAO, 0.0))
    b0 = h0 + h * 0.02 + lateral * 0.03 + dobra * 0.012
    P.varrer(c, [b0, b0 + h * 0.03 + lateral * 0.018 + dobra * 0.012, b0 + h * 0.06 + lateral * 0.016 + dobra * 0.03],
             [0.009, 0.007, 0.0], [0.009, 0.007, 0.0], lateral, lados=5,
             cor=lambda s_, l: (CARVAO_CLARO if s_ > 0.7 else CARVAO, 0.0))
    guardar(c)

    # Chamas que lambem para cima a partir da boca da manga (ref frente e costas).
    c = Construtor(f"ChamaPunho.{lado}", P.rigido(f"Forearm.{lado}"))
    boca = fora_aneis[-1]
    centro_boca = W + d2 * 0.06
    for q, (ka, comp, larg, fase) in enumerate(((0, 0.24, 0.052, 0.0), (2, 0.17, 0.042, 1.2),
                                                 (N_MANGA - 2, 0.16, 0.040, 2.1))):
        p0 = boca[ka] - d2 * 0.025
        rad = (boca[ka] - centro_boca).normalized()
        tang_b = d2.cross(rad).normalized()
        ctrl = [p0, p0 + rad * 0.05 + Vector((0, 0, comp * 0.30)) + tang_b * 0.02 * math.sin(fase),
                p0 + rad * 0.08 + Vector((0, 0, comp * 0.62)) - tang_b * 0.025 * math.sin(fase + 1),
                p0 + rad * 0.07 + Vector((0, 0, comp)) + tang_b * 0.03]
        n = 7
        pts = curva(ctrl, n)
        perf = perfil_chama(n)
        P.varrer(c, pts, [larg * f for f in perf], [larg * 0.42 * f for f in perf], tang_b, lados=6,
                 cor=lambda s_, l: cor_chama(0.12 + s_ * 0.88))
    guardar(c)

# =====================================================================================================================
# 5. Gola alta de pétalas douradas (rígida no peito)
# =====================================================================================================================
PETALAS = []
for s in (1.0, -1.0):
    PETALAS += [
        # (base, meio, ponta, largura) — ref frente: as de dentro emolduram o rosto até a altura dos olhos; as de fora
        # deitam sobre os ombros até |x| ~0,4.
        (Vector((s * 0.060, -0.065, 1.585)), Vector((s * 0.125, -0.095, 1.74)), Vector((s * 0.155, -0.075, 1.905)), 0.060),
        (Vector((s * 0.100, -0.020, 1.595)), Vector((s * 0.190, -0.035, 1.73)), Vector((s * 0.245, -0.010, 1.875)), 0.075),
        (Vector((s * 0.130, 0.010, 1.595)), Vector((s * 0.270, 0.000, 1.675)), Vector((s * 0.400, 0.020, 1.760)), 0.085),
        (Vector((s * 0.150, 0.030, 1.585)), Vector((s * 0.280, 0.050, 1.620)), Vector((s * 0.380, 0.080, 1.660)), 0.070),
        (Vector((s * 0.070, 0.058, 1.605)), Vector((s * 0.130, 0.120, 1.70)), Vector((s * 0.170, 0.150, 1.800)), 0.065),
    ]
PETALAS.append((Vector((0.0, 0.074, 1.605)), Vector((0.0, 0.130, 1.71)), Vector((0.0, 0.160, 1.82)), 0.070))
# As de trás ficam abaixo da coroa: a cabeça vai até 33° para trás ("recuo") e a coroa não pode entrar nelas.

c = Construtor("Gola", P.rigido("Chest"))
for base, meio, ponta, larg in PETALAS:
    pts = [base * (1 - t) ** 2 + meio * 2 * t * (1 - t) + ponta * t * t for t in (0, 0.2, 0.4, 0.6, 0.8, 1.0)]
    radial = Vector((base.x, base.y - 0.005, 0.0))
    radial = radial.normalized() if radial.length > 1e-4 else Vector((0, 1, 0))
    lateral = Vector((0, 0, 1)).cross(radial).normalized()
    t_mid = (pts[3] - pts[2]).normalized()
    nn = t_mid.cross(lateral)
    sinal = 1 if nn.dot(radial) > 0 else -1
    P.varrer(c, pts, [larg * f for f in (0.55, 0.85, 1.0, 0.9, 0.55, 0.0)],
             [0.011, 0.012, 0.012, 0.010, 0.008, 0.0], lateral, lados=6,
             cor=lambda s_, l, sinal=sinal: ((OURO_CLARO, 0.0) if s_ > 0.78 else
                                             ((OURO, 0.0) if l * sinal >= 0 else (OURO_ESCURO, 0.0))))
guardar(c)

# =====================================================================================================================
# 6. Núcleo de sol no peito: disco dourado, miolo aceso e raios (ref frente: centro em z ~1,55; aqui 1,52 pelo osso)
# =====================================================================================================================
C_NUC = Vector((0.0, 0.0, 1.522))
y_peito = superficie_frente(0.0, C_NUC.z)
c = Construtor("Nucleo", P.rigido("Chest"))
eixo = Vector((0, -1, 0))
aneis_nuc = [
    P.anel_eixo(Vector((0, y_peito + 0.025, C_NUC.z)), eixo, Vector((0, 0, 1)), 0.068, 0.068, 16),
    P.anel_eixo(Vector((0, y_peito - 0.012, C_NUC.z)), eixo, Vector((0, 0, 1)), 0.080, 0.080, 16),
    P.anel_eixo(Vector((0, y_peito - 0.026, C_NUC.z)), eixo, Vector((0, 0, 1)), 0.072, 0.072, 16),
    P.anel_eixo(Vector((0, y_peito - 0.030, C_NUC.z)), eixo, Vector((0, 0, 1)), 0.054, 0.054, 16),
    P.anel_eixo(Vector((0, y_peito - 0.042, C_NUC.z)), eixo, Vector((0, 0, 1)), 0.044, 0.044, 16),
]
cores_nuc = {-1: (OURO_ESCURO, 0.0), 0: (OURO, 0.0), 1: (OURO_CLARO, 0.0), 2: (AMARELO, 0.9), 3: (CREME, 1.0),
             4: (CREME, 1.0)}
P.loft(c, aneis_nuc, polo_ini=Vector((0, y_peito + 0.03, C_NUC.z)), polo_fim=Vector((0, y_peito - 0.050, C_NUC.z)),
       cor_face=lambda i, k: cores_nuc[i])
for q in range(12):
    a = q / 12 * math.tau
    d = Vector((math.sin(a), 0, math.cos(a)))
    longo = q % 3 == 0
    comp = 0.155 if longo else 0.115
    if q == 0:
        comp = 0.125  # o raio de cima não invade o decote
    p0 = Vector((0, y_peito - 0.020, C_NUC.z)) + d * 0.062
    pts = [p0, p0 + d * (comp - 0.062) * 0.5 + Vector((0, 0.003, 0)), Vector((0, y_peito - 0.012, C_NUC.z)) + d * comp]
    P.varrer(c, pts, [0.020 if longo else 0.015, 0.012 if longo else 0.009, 0.0], [0.006, 0.005, 0.0],
             Vector((0, 1, 0)).cross(d), lados=6,
             cor=lambda s_, l: (OURO_CLARO if s_ < 0.6 else OURO, 0.0))
guardar(c)

# =====================================================================================================================
# 7. Lapelas douradas (V que desce da gola ao cinto, sobre o casaco)
# =====================================================================================================================
c = Construtor("Lapela", P.CADEIA)
for s in (1.0, -1.0):
    guia = [(s * 0.082, 1.600), (s * 0.104, 1.545), (s * 0.100, 1.470), (s * 0.072, 1.400), (s * 0.040, 1.340),
            (s * 0.012, 1.292)]
    pts = []
    for x, z in guia:
        y = superficie_frente(x, z)
        pts.append(Vector((x, y - 0.004, z)))
    lat = [((pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()).cross(Vector((0, -1, 0)))
           for i in range(len(pts))]
    P.varrer(c, pts, [0.011] * len(pts), [0.0045] * len(pts), lat, lados=4, cor=lambda s_, l: (OURO, 0.0),
             ponta=False, giro=math.pi / 4)
guardar(c)

# =====================================================================================================================
# 8. Rosto: olhos de brasa amendoados e boca de canto (sobre a máscara de carvão)
# =====================================================================================================================
c = Construtor("Rosto", P.rigido("Head"))
for s in (1.0, -1.0):
    zc = 1.893
    pts = []
    for t in (0.0, 0.25, 0.5, 0.75, 1.0):
        x = s * (0.016 + 0.048 * t)
        z = zc - 0.005 + 0.018 * t  # canto de fora mais alto (olhar intenso)
        y = superficie_frente(x, z)
        pts.append(Vector((x, y + 0.002, z)))
    P.varrer(c, pts, [0.0, 0.012, 0.0145, 0.010, 0.0], [0.0, 0.006, 0.007, 0.005, 0.0], Vector((0, 0, 1)), lados=6,
             cor=lambda s_, l: ((CREME, 1.0) if 0.3 < s_ < 0.7 else (AMARELO, 0.9)), base="nenhuma")
# Boca em "O" de canto: um disco aceso com a borda de carvão mais escura.
zb = 1.815
yb = superficie_frente(0.0, zb)
eixo_b = Vector((0, -1, 0))
aneis_b = [
    P.anel_eixo(Vector((0, yb + 0.010, zb)), eixo_b, Vector((0, 0, 1)), 0.016, 0.012, 10),
    P.anel_eixo(Vector((0, yb - 0.004, zb)), eixo_b, Vector((0, 0, 1)), 0.019, 0.014, 10),
    P.anel_eixo(Vector((0, yb - 0.006, zb)), eixo_b, Vector((0, 0, 1)), 0.012, 0.009, 10),
]
P.loft(c, aneis_b, polo_ini=Vector((0, yb + 0.012, zb)), polo_fim=Vector((0, yb - 0.003, zb)),
       cor_face=lambda i, k: (PRETO, 0.0) if i < 2 else (AMARELO, 1.0))
guardar(c)

# =====================================================================================================================
# 9. Coroa de chama (rígida na cabeça): sobe, varre para trás e a maior enrola para a esquerda no alto
# =====================================================================================================================
LINGUAS_COROA = [
    # (pontos de controle, meia-largura máx., meia-espessura máx., clara?, eixo lateral). Ref: massa de chama da largura
    # da cabeça (x de -0,12 a +0,18 em z 2,05), topo em z 2,33 com a ponta enrolando para +X; de lado vai de y -0,12 a
    # +0,30. Três pontas altas no meio (a maior enrola), lambidas dos lados e a linha da testa varrida para trás.
    ([(0.0, -0.010, 1.900), (0.01, 0.030, 2.04), (0.04, 0.060, 2.17), (0.09, 0.070, 2.28), (0.15, 0.045, 2.34),
      (0.195, 0.000, 2.30)], 0.095, 0.060, False, (1, 0, 0)),
    ([(-0.03, 0.000, 1.900), (-0.05, 0.040, 2.03), (-0.06, 0.080, 2.14), (-0.05, 0.110, 2.23), (-0.02, 0.120, 2.27)],
     0.075, 0.048, False, (1, 0, 0)),
    ([(0.0, 0.040, 1.890), (0.00, 0.090, 1.98), (-0.01, 0.150, 2.06), (-0.02, 0.200, 2.12), (-0.035, 0.235, 2.16)],
     0.065, 0.042, False, (1, 0, 0)),
    ([(0.070, 0.000, 1.910), (0.115, 0.030, 2.00), (0.150, 0.065, 2.08), (0.165, 0.110, 2.15), (0.150, 0.150, 2.20)],
     0.068, 0.042, False, (0.6, 0.8, 0)),
    ([(-0.070, 0.000, 1.910), (-0.120, 0.035, 1.99), (-0.160, 0.075, 2.06), (-0.180, 0.115, 2.11), (-0.175, 0.150, 2.16)],
     0.068, 0.042, False, (0.6, -0.8, 0)),
    ([(0.035, -0.072, 1.925), (0.050, -0.060, 1.975), (0.060, -0.030, 2.015), (0.062, 0.005, 2.04)], 0.040, 0.024,
     True, (1, 0, 0)),
    ([(-0.035, -0.072, 1.925), (-0.050, -0.062, 1.970), (-0.058, -0.035, 2.010), (-0.060, 0.000, 2.03)], 0.038, 0.023,
     True, (1, 0, 0)),
    ([(0.050, 0.050, 1.900), (0.100, 0.090, 1.96), (0.135, 0.130, 2.01), (0.150, 0.160, 2.05)], 0.052, 0.033, False,
     (0.7, -0.7, 0)),
    ([(-0.050, 0.050, 1.900), (-0.090, 0.090, 1.97), (-0.125, 0.130, 2.02), (-0.145, 0.160, 2.06)], 0.052, 0.033, False,
     (0.7, 0.7, 0)),
]
c = Construtor("Coroa", P.rigido("Head"))
for pts, larg, esp, clara, lat in LINGUAS_COROA:
    n = 8
    pts = curva(pts, n)
    perf = perfil_chama(n)
    larguras = [larg * f for f in perf]
    esps = [esp * f for f in perf]
    lat = Vector(lat)

    def cor_coroa(s_, l, clara=clara):
        if clara:
            return mistura(AMARELO, CREME, s_), 0.5 + 0.45 * s_
        return cor_chama(min(1.0, 0.05 + s_ * 0.95))

    P.varrer(c, pts, larguras, esps, lat, lados=6, cor=cor_coroa)
guardar(c)

# =====================================================================================================================
# 10. Tubos de órgão em leque nas costas (rígidos no peito): 10 tubos, sem o do meio (a coroa passa por ali quando a
#     cabeça vai para trás: até -33° no "recuo"). Base dourada presa às costas e estrelas de 4 pontas.
# =====================================================================================================================
y_costas = superficie_tras(0.0, 1.40)
HUB = Vector((0.0, y_costas + 0.018, 1.40))
c = Construtor("Orgao", P.rigido("Chest"))
aneis_hub = [P.anel_horizontal(0.0, HUB.y, z, ax, by, 12) for z, ax, by in
             ((1.315, 0.060, 0.026), (1.36, 0.090, 0.036), (1.45, 0.110, 0.040), (1.50, 0.070, 0.030))]
P.loft(c, aneis_hub, polo_ini=Vector((0, HUB.y, 1.30)), polo_fim=Vector((0, HUB.y, 1.515)),
       cor_face=lambda i, k: (OURO_ESCURO if i in (-1, 3) else OURO, 0.0))
ANGULOS = (-52, -40, -28, -16, -7, 7, 16, 28, 40, 52)
for alfa in ANGULOS:
    # Ref costas: os do meio quase em pé, descendo até a cintura (z ~1,32) e subindo até z ~2,0; os de fora em leque
    # até |x| ~0,5, com a base escondida atrás dos do meio. Ref lado: inclinados ~23° para trás, topo em y ~ +0,4.
    a = math.radians(alfa)
    k = abs(alfa) / 52
    dentro = abs(alfa) <= 16
    comp = 0.72 - 0.08 * k if dentro else 0.58 - 0.14 * (k - 0.54) / 0.46
    tras = 0.25 + 0.17 * (1 - k) if dentro else 0.36
    direc = Vector((math.sin(a), tras, math.cos(a))).normalized()
    # Vão no meio (os dois de dentro a ±0,07): é por ali que a coroa passa quando a cabeça vai para trás.
    base = Vector((0.08 * math.sin(a) + math.copysign(0.06, alfa), HUB.y + 0.012 + 0.045 * (1 - k) + (0 if dentro else 0.02),
                   1.33 if dentro else 1.47))
    topo = base + direc * comp
    r = 0.042
    ref = Vector((0, -1, 0))  # coluna 0 (costura de UV) virada para o corpo
    aneis_t = [
        P.anel_eixo(base, direc, ref, r * 0.9, r * 0.9, 8),
        P.anel_eixo(base + direc * comp * 0.50, direc, ref, r, r, 8),
        P.anel_eixo(base + direc * comp * 0.53, direc, ref, r * 1.12, r * 1.12, 8),
        P.anel_eixo(base + direc * comp * 0.57, direc, ref, r, r, 8),
        P.anel_eixo(topo, direc, ref, r, r, 8),
        P.anel_eixo(topo + direc * 0.004, direc, ref, r * 0.74, r * 0.74, 8),
        P.anel_eixo(topo - direc * 0.07, direc, ref, r * 0.72, r * 0.72, 8),
    ]
    cores_t = {-1: (BRONZE_ESCURO, 0.0), 0: (BRONZE, 0.0), 1: (OURO, 0.0), 2: (OURO, 0.0), 3: (BRONZE, 0.0),
               4: (OURO_CLARO, 0.0), 5: (CARVAO, 0.0), 6: (PRETO, 0.0)}
    P.loft(c, aneis_t, polo_ini=base - direc * 0.01, polo_fim=topo - direc * 0.08, cor_face=lambda i, k: cores_t[i])
    # Estrela nas costas do tubo (o lado que aparece de trás).
    centro = base + direc * comp * (0.76 if dentro else 0.74)
    costas = (Vector((0, 1, 0)) - direc * direc.y).normalized()
    P.estrela(c, centro + costas * (r + 0.002), costas, direc, 0.036, 0.003, cor=(OURO_CLARO, 0.0))
guardar(c)

# =====================================================================================================================
# 11. Brasas flutuando em volta (rígidas no peito; soltas de propósito, sem encostar no corpo)
# =====================================================================================================================
def brasa(c, centro, tam, inclina):
    o = Vector(centro)
    pts = [o + Vector((inclina * tam * t * t, 0, tam * (t * 2.2 - 0.6))) for t in (0.0, 0.18, 0.4, 0.62, 0.82, 1.0)]
    larg = [tam * f for f in (0.30, 0.48, 0.45, 0.30, 0.14, 0.0)]
    P.varrer(c, pts, larg, larg, Vector((1, 0, 0)), lados=6,
             cor=lambda s_, l: ((AMARELO, 0.9) if s_ < 0.45 else ((LARANJA, 0.8) if s_ < 0.8 else (VERMELHO_VIVO, 0.7))))


# Presas à cabeça, ao lado da coroa (os braços erguidos passam por fora delas).
c = Construtor("Brasas", P.rigido("Head"))
brasa(c, (0.31, 0.03, 2.13), 0.060, 0.15)
brasa(c, (-0.30, 0.05, 2.16), 0.052, -0.2)
guardar(c)
# Uma em cada braço, flutuando por fora do cotovelo (acompanha o braço e nunca entra na manga).
for lado in ("L", "R"):
    s_ = lado_sinal(lado)
    E = OSSO[f"Forearm.{lado}"][0]
    c = Construtor(f"Brasas.{lado}", P.rigido(f"UpperArm.{lado}"))
    brasa(c, (E.x + s_ * 0.18, E.y - 0.14, E.z + 0.03), 0.055, 0.2 * s_)  # à frente: braço erguido não a leva aos tubos
    guardar(c)

# =====================================================================================================================
# 12. Batuta acesa na mão direita (rígida na mão; mesma posição da antiga, que o clipe_022 usa)
# =====================================================================================================================
h0, h1 = OSSO["Hand.R"]
hd = (h1 - h0).normalized()
G = h0 + hd * 0.10
dbat = Vector((-0.08, -0.95, -0.30)).normalized()
c = Construtor("Batuta", P.rigido("Hand.R"))
pts = [G - dbat * 0.05, G + dbat * 0.02, G + dbat * 0.14, G + dbat * 0.27]
P.varrer(c, pts, [0.011, 0.012, 0.009, 0.007], [0.011, 0.012, 0.009, 0.007], Vector((1, 0, 0)), lados=6,
         cor=lambda s_, l: (OURO if s_ < 0.3 else CREME, 0.0), ponta=False)
ponta_b = G + dbat * 0.29
aneis_p = [P.anel_eixo(ponta_b + dbat * dz, dbat, Vector((0, 0, 1)), r, r, 8)
           for dz, r in ((-0.018, 0.014), (-0.008, 0.024), (0.008, 0.024), (0.018, 0.014))]
P.loft(c, aneis_p, polo_ini=ponta_b - dbat * 0.025, polo_fim=ponta_b + dbat * 0.025,
       cor_face=lambda i, k: (CREME, 1.0) if i in (0, 1, 2) else (AMARELO, 1.0))
guardar(c)

# =====================================================================================================================
# 13. UVs por peça, junção na malha única "Pirocanto", pesos e vínculo ao esqueleto
# =====================================================================================================================
def ativar(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def costuras(ob):
    """Costuras: entre faces de lados diferentes (fora/dentro/borda) e uma linha para abrir cada casca fechada:
    no tronco, a coluna de trás (x = 0, y > 0); no manto, a coluna de 195° do sino (entre as duas línguas das costas);
    nas mangas, a coluna 7 (ângulo 180°, o lado de dentro, virado para o corpo)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    lado = bm.faces.layers.int.get("lado")
    pth = bm.verts.layers.float.get("p_theta")
    pfl = bm.verts.layers.float.get("p_f")
    corte = bm.verts.layers.int.get("corte")
    nv = len(bm.verts)
    for e in bm.edges:
        fs = e.link_faces
        if len(fs) == 2 and lado is not None and fs[0][lado] != fs[1][lado]:
            e.seam = True
            continue
        a, b = e.verts
        if ob["uv"] == "corte":
            ca, cb = a[corte], b[corte]
            e.seam = (ca, cb) in ((1, 1), (1, 2), (2, 1))
        elif ob.name == "Tronco":
            nas_costas = abs(a.co.x) < 1e-5 and abs(b.co.x) < 1e-5 and a.co.y > 0 and b.co.y > 0
            pescoco = abs(a.co.z - 1.728) < 1e-4 and abs(b.co.z - 1.728) < 1e-4  # a cabeça vira ilha própria
            e.seam = nas_costas or pescoco
        elif ob.name.startswith("Manto"):
            alvo = ob["costura_theta"]
            na_costura = abs(a[pth] - alvo) < 0.01 and abs(b[pth] - alvo) < 0.01 and a[pfl] <= 1.0 and b[pfl] <= 1.0
            # Barra: cada língua vira uma ilha própria (sem isso o desdobramento dobra as línguas umas sobre as outras).
            na_barra = abs(a[pfl] - 1.0) < 1e-6 and abs(b[pfl] - 1.0) < 1e-6
            # Ponta: corta a borda (faixa em U em volta da língua) na ponta, para ela não se dobrar sobre si mesma.
            na_ponta = abs(a[pfl] - 2.0) < 1e-6 and abs(b[pfl] - 2.0) < 1e-6
            e.seam = na_costura or na_barra or na_ponta
        elif ob.name.startswith("Manga"):
            i, j = sorted((a.index, b.index))
            n = 14
            col_i = i < nv - 2 and i % n == 7
            col_j = j < nv - 2 and j % n == 7
            e.seam = col_i and ((col_j and j - i == n) or j >= nv - 2)
    bm.to_mesh(ob.data)
    bm.free()


for ob in objetos:
    # Triangula já no mestre: a entrega é em triângulos (glTF) e o desdobramento, a checagem de sobreposição e o
    # sombreamento passam a ver os mesmos triângulos (um quad torto podia dobrar 1-2 px no UV).
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.triangulate(bm, faces=list(bm.faces), quad_method="BEAUTY", ngon_method="BEAUTY")
    bm.to_mesh(ob.data)
    bm.free()
    ativar(ob)
    if not ob.data.uv_layers:
        ob.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    if ob["uv"] in ("costura", "corte"):
        bpy.ops.object.mode_set(mode="OBJECT")
        costuras(ob)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", margin=0.01)  # SLIM: sem dobras (o conformal dobrava as línguas)
    else:
        bpy.ops.uv.smart_project(angle_limit=math.radians(40), island_margin=0.01, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")

# Índice da peça em cada vértice (para as checagens de faces e de colisão por peça depois da junção).
for indice, ob in enumerate(objetos):
    at = ob.data.attributes.get("peca") or ob.data.attributes.new("peca", "INT", "POINT")
    at.data.foreach_set("value", [indice] * len(ob.data.vertices))
corpo_nomes = [ob.name for ob in objetos]

# Junta tudo numa cópia (as peças ficam na PECAS para revisão).
copias = []
for ob in objetos:
    cp = ob.copy()
    cp.data = ob.data.copy()
    LOW.objects.link(cp)
    copias.append(cp)
bpy.ops.object.select_all(action="DESELECT")
for cp in copias:
    cp.select_set(True)
principal = copias[0]
bpy.context.view_layer.objects.active = principal
bpy.ops.object.join()
corpo = principal
corpo.name = "Pirocanto"
corpo.data.name = "Pirocanto"
for o in objetos:
    o.hide_render = True
    o.hide_set(True)

# Empacota as ilhas de UV num atlas só (mesma densidade, sem sobreposição).
ativar(corpo)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.object.mode_set(mode="OBJECT")
# Mais texel onde o olho vai: cabeça (rosto de frente) 2x, olhos e boca 2,5x, núcleo 1,5x, gola e coroa 1,25x.
ESCALA_UV = {"Rosto": 2.5, "Nucleo": 1.5, "Gola": 1.25, "Coroa": 1.25}
idx_peca = {n: i for i, n in enumerate(corpo_nomes)}
bm = bmesh.new()
bm.from_mesh(corpo.data)
camada_uv = bm.loops.layers.uv.active
camada_peca = bm.verts.layers.int.get("peca")
grupos_uv = {}
for f in bm.faces:
    nome = corpo_nomes[f.verts[0][camada_peca]]
    if nome == "Tronco" and f.calc_center_median().z > 1.728:
        grupos_uv.setdefault(("cabeca", 2.0), []).append(f)
    elif nome in ESCALA_UV:
        grupos_uv.setdefault((nome, ESCALA_UV[nome]), []).append(f)
for (_nome, fator), faces in grupos_uv.items():
    loops = [l for f in faces for l in f.loops]
    centro = sum((l[camada_uv].uv for l in loops), Vector((0, 0))) / len(loops)
    for l in loops:
        l[camada_uv].uv = centro + (l[camada_uv].uv - centro) * fator
bm.to_mesh(corpo.data)
bm.free()
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.select_all(action="SELECT")
print("empacotar:", bpy.ops.uv.pack_islands(rotate=True, margin=0.004, shape_method="CONCAVE", scale=True))
bpy.ops.object.mode_set(mode="OBJECT")

# --- Pesos ------------------------------------------------------------------------------------------------------------
CENTROS = [("Head", 1.750), ("Neck", 1.665), ("Chest", 1.500), ("Spine", 1.290), ("Hips", 1.080), ("Tail1", 0.840),
           ("Tail2", 0.720), ("Tail3", 0.600), ("Tail4", 0.490), ("Tail5", 0.390)]


def pesos_cadeia(z):
    if z >= CENTROS[0][1]:
        return {"Head": 1.0}
    for (a, za), (b, zb) in zip(CENTROS, CENTROS[1:]):
        if z >= zb:
            k = (za - z) / (za - zb)
            return {a: 1 - k, b: k}
    return {"Tail5": 1.0}


def pesos_braco(p, lado):
    S = OSSO[f"UpperArm.{lado}"][0]
    E = OSSO[f"Forearm.{lado}"][0]
    W = OSSO[f"Hand.{lado}"][0]
    L1 = (E - S).length

    def proj(a, b):
        ab = b - a
        t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
        return t, (a + ab * t - p).length

    t1, d1 = proj(S, E)
    t2, d2 = proj(E, W)
    d = t1 * L1 if d1 <= d2 else L1 + t2 * (W - E).length
    if d1 <= d2 and t1 <= 0.0:
        d = -(S - p).dot((E - S).normalized())  # acima do ombro (dentro do tronco)
    if d < 0.06:
        k = max(0.0, min(1.0, (d + 0.04) / 0.10))
        return {"Chest": 1 - k, f"UpperArm.{lado}": k}
    if d < L1 - 0.05:
        return {f"UpperArm.{lado}": 1.0}
    if d < L1 + 0.05:
        k = (d - (L1 - 0.05)) / 0.10
        return {f"UpperArm.{lado}": 1 - k, f"Forearm.{lado}": k}
    return {f"Forearm.{lado}": 1.0}


me = corpo.data
grupos = {nome: corpo.vertex_groups.new(name=nome) for nome in P.OSSOS}
regra = me.attributes["regra"].data
contagem = {}
for v in me.vertices:
    r = regra[v.index].value
    if r == P.CADEIA:
        w = pesos_cadeia(v.co.z)
    elif r == P.BRACO_L:
        w = pesos_braco(v.co, "L")
    elif r == P.BRACO_R:
        w = pesos_braco(v.co, "R")
    else:
        w = {P.OSSOS[r - 10]: 1.0}
    for nome, peso in w.items():
        if peso > 1e-4:
            grupos[nome].add([v.index], peso, "REPLACE")
    contagem[r] = contagem.get(r, 0) + 1
corpo.parent = arm
mod = corpo.modifiers.new("Armature", "ARMATURE")
mod.object = arm
me.color_attributes.active_color = me.color_attributes[P.NOME_COR]
me.color_attributes.render_color_index = me.color_attributes.find(P.NOME_COR)
for nome in ("p_theta", "p_f"):
    if nome in me.attributes:
        me.attributes.remove(me.attributes[nome])
corpo["pecas"] = ",".join(corpo_nomes)
mat = bpy.data.materials.get("Pirocanto") or bpy.data.materials.new("Pirocanto")
me.materials.clear()
me.materials.append(mat)

tris = sum(len(p.vertices) - 2 for p in me.polygons)
print("peças:", [(o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)) for o in objetos])
print("malha final:", len(me.vertices), "vértices,", tris, "triângulos; regras:", contagem)
bpy.ops.wm.save_as_mainfile(filepath=mestre)
print("salvo", mestre)
