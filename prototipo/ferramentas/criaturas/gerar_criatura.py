"""
Gera uma criatura inteira por script: malha, pintura por cores de vértice, esqueleto (até 24 ossos), pesos e as 12
animações que o jogo usa (ModeloGlb). Exporta um GLB. A forma, a pintura e as peças de cada espécie ficam num
arquivo próprio nesta pasta (fumarel.py, talhuno.py...); esqueleto e animações são compartilhados por tipo de corpo
(CORPO = "quadrupede", "bipede", "raptor", "gorila", "mistico", "ave" ou "serpente" no arquivo da espécie).

Uso (Blender como módulo Python: `pip install bpy`, Python 3.13):
    python gerar_criatura.py <especie> <saida.glb>

Como é feito:
  1. Corpo: um "esqueleto de pele" (vértices com raio ligados por arestas) vira malha pelo modificador Skin
     e é alisado por subdivisão. Os raios da tabela NOS da espécie são o raio final de cada trecho.
  2. Esqueleto: ossos nas mesmas posições dos nós; pesos automáticos (difusão de calor).
  3. Peças rígidas (chifres, lâminas, garras, olhos...): cones e esferas presos a um osso só, unidos à malha
     depois dos pesos.
  4. Pintura: cores de vértice por região, pela função pintar() da espécie.
  5. Animações: 12 clipes por funções de pose (ângulos em torno dos eixos do esqueleto), um por trilha NLA.
     A espécie ajusta o estilo por ANIM (ondulação lateral, altura da cauda, quanto senta no Cântico); deslocamentos verticais acompanham
     a altura da bacia.

Espaço do Blender: X = esquerda da criatura, -Y = frente, Z = cima. O GLB sai com Y para cima e a frente em
+Z; a cena do Godot gira a malha 180° (a frente do jogo é -Z). Design: design/conteudo/criaturas-modelos.md.

Contrato do arquivo da espécie: NOME; CORPO ("quadrupede", "bipede", "gorila", "mistico", "ave" ou "serpente",
padrão quadrupede);
NOS = [(nome, posição, raio, pai)] com bacia, lombo, peito, cernelha, pescoco, cabeca, focinho, nariz, as quatro
patas (ombro, cotovelo, pulso, pata_d, dedos_d; quadril, joelho, jarrete, pata_t, dedos_t, com .L e .R) e, se tiver
cauda, cauda0..cauda5; pintar(osso, p, n, P) -> cor sRGB ou (cor, brilho); pecas(cone, esfera, P, caixa[, folha]) cria as peças; ANIM
(opcional); CLIPES (opcional): clipes próprios de habilidade, {"clipe_001": (quadros, funcao(t, a))}.

Brilho: cada vértice leva no alfa da cor 1 - brilho (alfa 1 = não brilha). O shader toon do jogo
(usar_cor_vertice + forca_brilho_vertice) e o visualizador web acendem a cor onde o alfa é menor que 1. Peças e
pintura passam o brilho por `brilho=` (0 a 1).
Nos bípedes, "pata_d" é o punho e "jarrete" é o tornozelo (ou o calcanhar, num pé de corredor).
Nos místicos não há pernas (sem os nós de quadril a dedos_t): a cadeia "cauda0..cauda5" desce da bacia e é o manto
(ou a base em ponta), e o corpo inteiro flutua acima do chão. Na ave e na serpente, os nós dos braços ficam abertos
para os lados e viram as asas (a superfície da asa é uma `folha` que acompanha esses ossos); a serpente não tem
pernas e pode ter a cauda mais longa (cauda0..caudaN). As duas voam sempre: a pose de repouso já é a de voo (o jogo
mantém os voadores a 1,6 m do chão). O "gorila" é um bípede de braços longos apoiado nos punhos.
"""
import importlib
import inspect
import math
import os
import random
import sys
import types

import bpy
import bmesh
from mathutils import Euler, Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animacoes_vida  # noqa: E402 (depende do sys.path acima)
import passada  # noqa: E402

ESPECIE, SAIDA = sys.argv[-2], sys.argv[-1]
especie = importlib.import_module(ESPECIE)
FPS = 30
NOME_COR = "Cor"
ANIM = {"ondulacao": 1.0, "erguer_cauda": 1.0, "sentar": 1.0, **getattr(especie, "ANIM", {})}
CORPO = getattr(especie, "CORPO", "quadrupede")

NOS = especie.NOS
P = {nome: Vector(pos) for nome, pos, _r, _pai in NOS}
# Deslocamentos verticais das animações foram afinados numa bacia a 0,95 m (o Fumarel) ou a 1,0 m (os bípedes).
ALTURA = 1.0 if CORPO in ("mistico", "ave", "serpente", "gorila", "raptor") else P["bacia"].z / (0.95 if CORPO == "quadrupede" else 1.0)
N_CAUDA = sum(1 for nome in P if nome.startswith("cauda")) - 1  # -1: sem cauda


# (osso, nó da cabeça, nó da ponta, osso pai)
OSSOS = [
    ("Hips", "bacia", "lombo", None),
    ("Spine", "lombo", "peito", "Hips"),
    ("Chest", "peito", "cernelha", "Spine"),
    ("Neck", "cernelha", "pescoco", "Chest"),
    ("Head", "pescoco", "focinho", "Neck"),
]
OSSOS += [(f"Tail{i}", f"cauda{i - 1}", f"cauda{i}", "Hips" if i == 1 else f"Tail{i - 1}") for i in range(1, N_CAUDA + 1)]
for lado in ("L", "R"):
    OSSOS += [
        (f"UpperArm.{lado}", f"ombro.{lado}", f"cotovelo.{lado}", "Chest"),
        (f"Forearm.{lado}", f"cotovelo.{lado}", f"pulso.{lado}", f"UpperArm.{lado}"),
        (f"Hand.{lado}", f"pulso.{lado}", f"dedos_d.{lado}", f"Forearm.{lado}"),
    ]
    if f"quadril.{lado}" not in P:
        continue  # místico: sem pernas
    OSSOS += [
        (f"Thigh.{lado}", f"quadril.{lado}", f"joelho.{lado}", "Hips"),
        (f"Shin.{lado}", f"joelho.{lado}", f"jarrete.{lado}", f"Thigh.{lado}"),
        (f"Foot.{lado}", f"jarrete.{lado}", f"pata_t.{lado}", f"Shin.{lado}"),
        (f"Toe.{lado}", f"pata_t.{lado}", f"dedos_t.{lado}", f"Foot.{lado}"),
    ]


def linear(cor, brilho=0.0):
    """sRGB -> linear (as cores de vértice do glTF são lineares); o alfa guarda 1 - brilho."""
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in cor) + (1.0 - brilho,)


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def ativar(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene

indice = {nome: i for i, (nome, _p, _r, _pai) in enumerate(NOS)}
malha_nos = bpy.data.meshes.new("Nos")
malha_nos.from_pydata([pos for _n, pos, _r, _pai in NOS],
    [(indice[pai], indice[nome]) for nome, _p, _r, pai in NOS if pai], [])
obj_nos = bpy.data.objects.new("Nos", malha_nos)
cena.collection.objects.link(obj_nos)
ativar(obj_nos)
bpy.ops.object.modifier_add(type="SKIN")
for i, (_nome, _pos, raio, pai) in enumerate(NOS):
    sv = malha_nos.skin_vertices[0].data[i]
    sv.radius = (raio, raio)
    sv.use_root = pai is None
sub = obj_nos.modifiers.new("Subdivisao", "SUBSURF")
sub.levels = 2
malha_corpo = bpy.data.meshes.new_from_object(obj_nos.evaluated_get(bpy.context.evaluated_depsgraph_get()))
malha_corpo.name = especie.NOME
corpo = bpy.data.objects.new(especie.NOME, malha_corpo)
cena.collection.objects.link(corpo)
bpy.data.objects.remove(obj_nos)
for poligono in malha_corpo.polygons:
    poligono.use_smooth = True
print("corpo:", len(malha_corpo.vertices), "vértices,", len(malha_corpo.polygons), "faces")

# ---------------------------------------------------------------------------
# 2. Esqueleto e pesos automáticos
# ---------------------------------------------------------------------------
dados_arm = bpy.data.armatures.new("Esqueleto")
arm = bpy.data.objects.new("Esqueleto", dados_arm)
cena.collection.objects.link(arm)
ativar(arm)
bpy.ops.object.mode_set(mode="EDIT")
for nome, cabeca, ponta, pai in OSSOS:
    osso = dados_arm.edit_bones.new(nome)
    osso.head = P[cabeca]
    osso.tail = P[ponta]
    if pai:
        osso.parent = dados_arm.edit_bones[pai]
        osso.use_connect = False
bpy.ops.object.mode_set(mode="OBJECT")

bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
sem_peso = sum(1 for v in malha_corpo.vertices if not v.groups)
print("pesos automáticos: vértices sem peso =", sem_peso)

# ---------------------------------------------------------------------------
# 3. Pintura do corpo (por região)
# ---------------------------------------------------------------------------
nome_grupo = {g.index: g.name for g in corpo.vertex_groups}
atributo = malha_corpo.color_attributes.new(NOME_COR, "FLOAT_COLOR", "POINT")
for v in malha_corpo.vertices:
    osso = max(v.groups, key=lambda g: g.weight).group if v.groups else -1
    osso = nome_grupo.get(osso, "")
    pintura = especie.pintar(osso, v.co, v.normal, P)
    cor, brilho = pintura if len(pintura) == 2 else (pintura, 0.0)
    atributo.data[v.index].color = linear(cor, brilho)

# ---------------------------------------------------------------------------
# 4. Peças rígidas (um osso cada)
# ---------------------------------------------------------------------------
pecas = []


def _fechar_peca(bm, nome, osso):
    malha = bpy.data.meshes.new(nome)
    bm.to_mesh(malha)
    bm.free()
    for poligono in malha.polygons:
        poligono.use_smooth = True
    obj = bpy.data.objects.new(nome, malha)
    cena.collection.objects.link(obj)
    obj.vertex_groups.new(name=osso).add(range(len(malha.vertices)), 1.0, "REPLACE")
    pecas.append(obj)


# Superfície real do corpo (a subdivisão encolhe a malha em relação aos raios dos nós), para ancorar as peças.
_bvh_corpo = BVHTree.FromObject(corpo, bpy.context.evaluated_depsgraph_get())


def ancorar(base, ponta, raio):
    """Leva a base da peça até onde ela entra no corpo e a afunda um pouco, para não ficar solta nem vazar.

    Lança um raio da ponta em direção à base: o primeiro ponto da superfície é onde a peça "nasce". Se o raio não
    acha o corpo (peça que sai de outra peça), usa o ponto da superfície mais perto da base."""
    direcao = (base - ponta).normalized()
    acerto, _normal, _i, distancia = _bvh_corpo.ray_cast(ponta, direcao, (base - ponta).length + 1.0)
    if acerto is None:
        acerto, _normal, _i, distancia = _bvh_corpo.find_nearest(base, 0.5)
        if acerto is None:
            return base
    if (acerto - ponta).length < (base - ponta).length * 0.25:
        return base  # a ponta já está quase encostada: mantém (evita peças minúsculas)
    return acerto + direcao * max(raio * 0.9, 0.02)


def cone(nome, osso, base, ponta, raio, cor_base, cor_ponta, achatar=1.0, segmentos=10, brilho=0.0, ancorado=True,
        afinar=0.04, lamina=None):
    """Cone da `base` até a `ponta`; `achatar` < 1 vira lâmina (fina no eixo X local); `afinar` é o raio da ponta em
    relação ao da base (perto de 1 vira um cano, para tubos e chaminés); `lamina` é a direção em que a peça achatada fica
    fina (ex.: (0, 0, 1) deita a lâmina na horizontal, como uma pena de asa).

    Com `ancorado`, a base é levada até a superfície do corpo (ver ancorar) e o raio acompanha, para a parte que
    aparece ficar com a grossura pedida."""
    base, ponta = Vector(base), Vector(ponta)
    if ancorado:
        nova = ancorar(base, ponta, raio)
        raio *= max(0.6, min(1.6, (ponta - nova).length / max(1e-6, (ponta - base).length)))
        base = nova
    eixo = ponta - base
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=True, segments=segmentos, radius1=raio, radius2=raio * afinar,
        depth=eixo.length)
    camada = bm.verts.layers.float_color.new(NOME_COR)
    for v in bm.verts:
        k = v.co.z / eixo.length + 0.5
        v[camada] = linear(mistura(cor_base, cor_ponta, k), brilho * k)
    eixo_z = eixo.normalized()
    if lamina is None:
        giro = Vector((0, 0, 1)).rotation_difference(eixo_z).to_matrix().to_4x4()
    else:
        # O X local (o lado achatado) aponta para `lamina`, sem sair do plano perpendicular ao eixo.
        eixo_x = Vector(lamina) - eixo_z * Vector(lamina).dot(eixo_z)
        eixo_x = eixo_x.normalized() if eixo_x.length > 1e-6 else eixo_z.orthogonal().normalized()
        eixo_y = eixo_z.cross(eixo_x)
        giro = Matrix((eixo_x, eixo_y, eixo_z)).transposed().to_4x4()
    bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation((base + ponta) / 2) @ giro
        @ Matrix.Diagonal((achatar, 1.0, 1.0, 1.0)))
    _fechar_peca(bm, nome, osso)


def esfera(nome, osso, centro, raio, cor, escala=(1.0, 1.0, 1.0), rotacao=(0.0, 0.0, 0.0), brilho=0.0):
    """Esfera (ou elipsoide, com `escala`) girada por `rotacao` (graus, X Y Z) antes de ir para o `centro`."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=raio)
    camada = bm.verts.layers.float_color.new(NOME_COR)
    for v in bm.verts:
        v[camada] = linear(cor, brilho)
    giro = Euler(tuple(math.radians(g) for g in rotacao)).to_matrix().to_4x4()
    bmesh.ops.transform(bm, verts=bm.verts,
        matrix=Matrix.Translation(Vector(centro)) @ giro @ Matrix.Diagonal((*escala, 1.0)))
    _fechar_peca(bm, nome, osso)


def caixa(nome, osso, centro, tamanho, cor, rotacao=(0.0, 0.0, 0.0), cor_topo=None, chanfro=0.0, variar=0.0,
        brilho=0.0):
    """Bloco de `tamanho` (x, y, z) girado por `rotacao` (graus).

    `cor_topo` pinta a face de cima; `chanfro` (metros) corta as arestas; `variar` (0 a 1) dá um tom um pouco
    diferente a cada face (de cima mais claro, de baixo mais escuro), para o bloco não parecer liso."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    giro = Euler(tuple(math.radians(g) for g in rotacao)).to_matrix().to_4x4()
    bmesh.ops.transform(bm, verts=bm.verts,
        matrix=Matrix.Translation(Vector(centro)) @ giro @ Matrix.Diagonal((*tamanho, 1.0)))
    if chanfro > 0:
        bmesh.ops.bevel(bm, geom=list(bm.verts) + list(bm.edges), offset=chanfro, segments=1, affect="EDGES",
            profile=0.5)
    # Cada face com os próprios vértices, para poder ter cor própria.
    bmesh.ops.split_edges(bm, edges=list(bm.edges))
    camada = bm.verts.layers.float_color.new(NOME_COR)
    sorteio = random.Random(nome)
    cima = (giro.to_3x3() @ Vector((0, 0, 1))).normalized()
    for face in bm.faces:
        face.normal_update()
        altura = face.normal.dot(cima)
        tom = cor_topo if (cor_topo and altura > 0.7) else cor
        fator = 1.0 + variar * (0.18 * altura + sorteio.uniform(-0.10, 0.10))
        tom = tuple(max(0.0, min(1.0, c * fator)) for c in tom)
        for v in face.verts:
            v[camada] = linear(tom, brilho)
    _fechar_peca(bm, nome, osso)
    for poligono in pecas[-1].data.polygons:
        poligono.use_smooth = False  # bloco de pedra: arestas duras


def folha(nome, frente, tras, cor_frente, cor_tras, espessura=0.014, brilho=0.0):
    """Superfície fina e contínua (asa de penas, membrana, leque da cauda) entre duas bordas.

    `frente` e `tras` são listas do mesmo tamanho de (ponto, osso): cada ponto acompanha o seu osso, então a folha
    dobra junto com a asa em vez de ser uma peça rígida. É um sólido fechado (duas faces e a borda), para aparecer
    dos dois lados."""
    assert len(frente) == len(tras) and len(frente) >= 2
    n = len(frente)
    pf = [Vector(ponto) for ponto, _osso in frente]
    pt = [Vector(ponto) for ponto, _osso in tras]
    normal = Vector()
    for i in range(n - 1):
        normal += (pf[i + 1] - pf[i]).cross(pt[i] - pf[i])
    normal = normal.normalized() * (espessura / 2)
    vertices, cores, ossos = [], [], []
    for lado in (1.0, -1.0):  # face de cima e face de baixo
        for pontos, origem, cor in ((pf, frente, cor_frente), (pt, tras, cor_tras)):
            for ponto, (_p, osso) in zip(pontos, origem):
                vertices.append(ponto + normal * lado)
                cores.append(linear(cor, brilho))
                ossos.append(osso)
    # Índices: cima-frente 0..n-1, cima-trás n..2n-1, baixo-frente 2n..3n-1, baixo-trás 3n..4n-1.
    faces = []
    for i in range(n - 1):
        faces.append((i, i + 1, n + i + 1, n + i))
        faces.append((2 * n + i + 1, 2 * n + i, 3 * n + i, 3 * n + i + 1))
        faces.append((i + 1, i, 2 * n + i, 2 * n + i + 1))  # borda da frente
        faces.append((n + i, n + i + 1, 3 * n + i + 1, 3 * n + i))  # borda de trás
    faces.append((0, n, 3 * n, 2 * n))  # ponta de dentro
    faces.append((n - 1, 3 * n - 1, 4 * n - 1, 2 * n - 1))  # ponta de fora
    malha = bpy.data.meshes.new(nome)
    malha.from_pydata([tuple(v) for v in vertices], [], faces)
    malha.update()
    atributo_folha = malha.color_attributes.new(NOME_COR, "FLOAT_COLOR", "POINT")
    for i, cor in enumerate(cores):
        atributo_folha.data[i].color = cor
    obj = bpy.data.objects.new(nome, malha)
    cena.collection.objects.link(obj)
    for i, osso in enumerate(ossos):
        grupo_osso = obj.vertex_groups.get(osso) or obj.vertex_groups.new(name=osso)
        grupo_osso.add([i], 1.0, "REPLACE")
    pecas.append(obj)


if len(inspect.signature(especie.pecas).parameters) >= 5:
    especie.pecas(cone, esfera, P, caixa, folha)
else:
    especie.pecas(cone, esfera, P, caixa)

# ---------------------------------------------------------------------------
# 4b. Auditoria e correção: faces viradas para dentro e peças soltas
# ---------------------------------------------------------------------------
# Faces viradas para dentro não são desenhadas (o jogo e o visualizador descartam o lado de trás), e o corpo parece
# "vazado". O modificador Skin às vezes vira algumas faces onde os raios mudam muito ou onde há galhos (ombros, quadril).
# Peças que não encostam em nada ficam soltas no ar. As duas coisas são medidas e corrigidas aqui, e o relatório sai no
# console (a tela do gerador mostra as linhas "auditoria").
SOBRA_ENCAIXE = 0.02  # quanto a peça solta afunda na superfície depois de encostada (m)
LIMIAR_SOLTA = 0.008  # distância a partir da qual uma peça conta como solta (m)


def _normais_para_fora(malha):
    """Recalcula as normais para fora; devolve (faces que estavam viradas, arestas abertas ou com mais de 2 faces).

    Só mexe em malhas fechadas: nos blocos (caixa) cada face é uma ilha separada, para ter cor própria, e uma face
    isolada não tem "lado de fora" para o cálculo; lá as normais já saem certas do cubo."""
    bm = bmesh.new()
    bm.from_mesh(malha)
    bm.faces.ensure_lookup_table()
    abertas = sum(1 for e in bm.edges if not e.is_manifold)
    if abertas:
        bm.free()
        return 0, abertas
    antes = [f.normal.copy() for f in bm.faces]
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    viradas = sum(1 for f, n in zip(bm.faces, antes) if f.normal.dot(n) < 0)
    bm.to_mesh(malha)
    bm.free()
    malha.update()
    return viradas, abertas


def _bvh(obj):
    """Árvore de busca direto dos dados da malha (as peças recém-criadas ainda não estão na cena avaliada)."""
    malha = obj.data
    return BVHTree.FromPolygons([v.co.copy() for v in malha.vertices], [tuple(p.vertices) for p in malha.polygons])


def _contato(pontos, bvh):
    """Menor distância dos pontos até a superfície (0 se algum ponto está dentro dela) e o par (ponto, alvo) mais perto."""
    melhor = (float("inf"), None, None)
    for ponto in pontos:
        alvo, normal, _i, distancia = bvh.find_nearest(ponto)
        if alvo is None:
            continue
        if (ponto - alvo).dot(normal) < 0:
            return (0.0, ponto, alvo)  # dentro: encosta
        if distancia < melhor[0]:
            melhor = (distancia, ponto, alvo)
    return melhor


viradas, abertas = _normais_para_fora(malha_corpo)
print(f"auditoria corpo: {viradas} faces viradas corrigidas, {abertas} arestas abertas")
viradas_pecas = sum(_normais_para_fora(peca.data)[0] for peca in pecas)
print(f"auditoria peças: {viradas_pecas} faces viradas corrigidas em {len(pecas)} peças")
bvh_corpo = _bvh(corpo)
pontos_peca = {peca.name: [v.co.copy() for v in peca.data.vertices] for peca in pecas}
bvh_peca = {peca.name: _bvh(peca) for peca in pecas}
# Grupos de peças que se tocam (a placa e o magma atrás dela, o olho e a pupila) andam juntos.
grupo = {peca.name: {peca.name} for peca in pecas}
nomes = [peca.name for peca in pecas]
for i, a in enumerate(nomes):
    for b in nomes[i + 1:]:
        if grupo[a] is grupo[b]:
            continue
        if (bvh_peca[a].overlap(bvh_peca[b]) or _contato(pontos_peca[a], bvh_peca[b])[0] <= LIMIAR_SOLTA
                or _contato(pontos_peca[b], bvh_peca[a])[0] <= LIMIAR_SOLTA):
            unido = grupo[a] | grupo[b]
            for nome in unido:
                grupo[nome] = unido
vistos = set()
soltas = 0
objetos = {peca.name: peca for peca in pecas}
for nome in nomes:
    membros = grupo[nome]
    if id(membros) in vistos:
        continue
    vistos.add(id(membros))
    if any(bvh_peca[m].overlap(bvh_corpo) for m in membros):
        continue  # a superfície da peça cruza a do corpo: está presa nele
    contatos = [_contato(pontos_peca[m], bvh_corpo) for m in membros]
    distancia, ponto, alvo = min(contatos, key=lambda c: c[0])
    if distancia <= LIMIAR_SOLTA:
        continue
    # Grupo solto: leva o grupo inteiro até o corpo, pelo ponto mais próximo, e afunda um pouco.
    direcao = (alvo - ponto).normalized()
    deslocamento = (alvo - ponto) + direcao * SOBRA_ENCAIXE
    for m in membros:
        for v in objetos[m].data.vertices:
            v.co += deslocamento
        objetos[m].data.update()
    soltas += len(membros)
    print(f"auditoria peça solta: {', '.join(sorted(membros))} a {distancia * 100:.1f} cm do corpo; encostada")
print(f"auditoria: {soltas} peças soltas encostadas")

bpy.ops.object.select_all(action="DESELECT")
for peca in pecas:
    peca.select_set(True)
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.object.join()
malha_corpo.color_attributes.active_color = malha_corpo.color_attributes[NOME_COR]
malha_corpo.color_attributes.render_color_index = malha_corpo.color_attributes.find(NOME_COR)
material = bpy.data.materials.new(especie.NOME)
malha_corpo.materials.append(material)
print("modelo final:", len(malha_corpo.vertices), "vértices,", len(malha_corpo.polygons), "faces")

# ---------------------------------------------------------------------------
# 5. Animações
# ---------------------------------------------------------------------------
pose = arm.pose
for pb in pose.bones:
    pb.rotation_mode = "QUATERNION"
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# Convenções (eixos do esqueleto):
#   X: negativo leva a ponta do membro para a frente; no tronco/pescoço/cabeça, negativo ergue a frente.
#   Z: positivo vira para a esquerda da criatura.   Y: positivo rola para a esquerda (abre a pata direita).


def rot_mundo(nome, eixo, graus):
    """Quaternion local que gira o osso `graus` em torno de um eixo do espaço do esqueleto."""
    rest = pose.bones[nome].bone.matrix_local.to_3x3()
    return Quaternion((rest.inverted() @ eixo).normalized(), math.radians(graus))


def chave(acao_poses, quadro):
    """acao_poses: {osso: [(eixo, graus), ...]} e "Hips_loc": deslocamento do corpo no espaço do esqueleto."""
    for pb in pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    for nome, rotacoes in acao_poses.items():
        if nome != "Hips_loc" and nome not in pose.bones:
            continue  # osso que esta espécie não tem (cauda)
        if nome == "Hips_loc":
            rest = pose.bones["Hips"].bone.matrix_local.to_3x3()
            pose.bones["Hips"].location = rest.inverted() @ (Vector(rotacoes) * ALTURA)
            continue
        q = Quaternion()
        for eixo, graus in rotacoes:
            q = rot_mundo(nome, eixo, graus) @ q
        pose.bones[nome].rotation_quaternion = q
    for pb in pose.bones:
        pb.keyframe_insert("rotation_quaternion", frame=quadro)
        pb.keyframe_insert("location", frame=quadro)


def criar_acao(nome, quadros, funcao):
    acao = bpy.data.actions.new(nome)
    acao.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = acao
    for f in range(quadros + 1):
        chave(funcao(f / quadros), f)
    trilha = arm.animation_data.nla_tracks.new()
    trilha.name = nome
    trilha.strips.new(nome, 0, acao)
    arm.animation_data.action = None


def mescla(*dicts):
    saida = {}
    for d in dicts:
        for k, v in d.items():
            if k == "Hips_loc":
                saida[k] = v
            else:
                saida.setdefault(k, []).extend(v)
    return saida


def pesar(poses, k):
    """A mesma pose com todos os ângulos e o deslocamento do corpo multiplicados por k."""
    return {nome: tuple(v * k for v in valor) if nome == "Hips_loc" else [(eixo, graus * k) for eixo, graus in valor]
        for nome, valor in poses.items()}


def transicao(de, para, k):
    """Passa da pose `de` para a pose `para` (k de 0 a 1), somando os ângulos pesados e o deslocamento do corpo."""
    a, b = pesar(de, 1 - k), pesar(para, k)
    saida = mescla(a, b)
    saida["Hips_loc"] = tuple(x + y for x, y in zip(a.get("Hips_loc", (0, 0, 0)), b.get("Hips_loc", (0, 0, 0))))
    return saida


def cauda(fase, amp=10.0, erguer=0.0):
    """Onda lateral que corre pela cauda; `erguer` > 0 levanta a ponta."""
    erguer *= ANIM["erguer_cauda"]
    return {f"Tail{i}": [(Z, amp * math.sin(fase - i * 0.8)), (X, erguer / N_CAUDA)] for i in range(1, N_CAUDA + 1)}


def pata_dianteira(lado, fase, amp=1.0):
    """Passo de uma pata da frente: balança o braço e recolhe o antebraço enquanto vai para a frente."""
    s, erguer = math.sin(fase), max(0.0, math.cos(fase))
    return {f"UpperArm.{lado}": [(X, -24 * amp * s)], f"Forearm.{lado}": [(X, 42 * amp * erguer)],
        f"Hand.{lado}": [(X, 30 * amp * erguer)]}


def pata_traseira(lado, fase, amp=1.0):
    s, erguer = math.sin(fase), max(0.0, math.cos(fase))
    return {f"Thigh.{lado}": [(X, -22 * amp * s)], f"Shin.{lado}": [(X, 30 * amp * erguer)],
        f"Foot.{lado}": [(X, -28 * amp * erguer)], f"Toe.{lado}": [(X, 20 * amp * erguer)]}


def agachar(k, frente=1.0, tras=1.0):
    """Dobra as quatro patas (k de 0 a 1) para o corpo descer sem as patas afundarem."""
    saida = {}
    for lado in ("L", "R"):
        saida[f"UpperArm.{lado}"] = [(X, 28 * k * frente)]
        saida[f"Forearm.{lado}"] = [(X, -50 * k * frente)]
        saida[f"Hand.{lado}"] = [(X, 22 * k * frente)]
        saida[f"Thigh.{lado}"] = [(X, -30 * k * tras)]
        saida[f"Shin.{lado}"] = [(X, 48 * k * tras)]
        saida[f"Foot.{lado}"] = [(X, -18 * k * tras)]
    return saida


def suave(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


def parado(t):
    f = t * math.tau
    s = math.sin(f)
    return mescla({
        "Chest": [(X, 1.5 * s)], "Neck": [(X, -2.0 * s)], "Head": [(Z, 5 * math.sin(f + 1.0)), (X, 1.5 * s)],
        "Hips_loc": (0, 0, 0.008 * s),
    }, cauda(f, 14, 10 + 6 * s))


def andar(t):
    # Trote lento: pares diagonais juntos.
    f = t * math.tau
    s = math.sin(f)
    return mescla(pata_dianteira("L", f), pata_traseira("R", f + 0.4),
        pata_dianteira("R", f + math.pi), pata_traseira("L", f + math.pi + 0.4), {
            "Spine": [(Z, 4 * s * ANIM["ondulacao"])], "Chest": [(Z, -5 * s * ANIM["ondulacao"])],
            "Neck": [(X, 2 * math.sin(2 * f))],
            "Head": [(Z, 2 * s)], "Hips_loc": (0, 0, 0.018 * abs(math.cos(f))),
        }, cauda(f, 12, 8))


def correr(t):
    # Galope: as patas da frente quase juntas, as de trás meio ciclo depois; a coluna arqueia e estica.
    f = t * math.tau
    s = math.sin(f)
    return mescla(pata_dianteira("L", f, 1.9), pata_dianteira("R", f + 0.5, 1.9),
        pata_traseira("L", f + math.pi, 1.9), pata_traseira("R", f + math.pi + 0.5, 1.9), {
            "Hips": [(X, 5 * s)], "Spine": [(X, -9 * s), (Z, 5 * (ANIM["ondulacao"] - 1) * s)],
            "Chest": [(X, 4 * s), (Z, -6 * (ANIM["ondulacao"] - 1) * s)],
            "Neck": [(X, 10 - 5 * s)], "Head": [(X, -8)],
            "Hips_loc": (0, 0, 0.07 * abs(math.sin(f)) - 0.05),
        }, cauda(f, 6, -12))


def atacar(t):
    # Garra direita: ergue a frente e arma a pata (0-0.35), risca na diagonal (0.35-0.6), volta (0.6-1).
    if t < 0.35:
        k = suave(t / 0.35)
        erguer, braco, giro = k, -75 * k, 16 * k
    elif t < 0.6:
        k = suave((t - 0.35) / 0.25)
        erguer, braco, giro = 1 - 0.5 * k, -75 + 105 * k, 16 - 40 * k
    else:
        k = suave((t - 0.6) / 0.4)
        erguer, braco, giro = 0.5 * (1 - k), 30 * (1 - k), -24 * (1 - k)
    return mescla({
        "Hips": [(X, -16 * erguer)], "Thigh.L": [(X, 16 * erguer)], "Thigh.R": [(X, 16 * erguer)],
        "UpperArm.R": [(X, braco), (Y, 14 * erguer)], "Forearm.R": [(X, 35 * erguer)], "Hand.R": [(X, -30 * erguer)],
        "UpperArm.L": [(X, 16 * erguer)], "Chest": [(Z, giro)], "Spine": [(Z, giro * 0.4)],
        "Neck": [(X, 12 * erguer)], "Head": [(Z, -giro * 0.5)],
    }, cauda(t * math.tau, 16, 20))


def conjurar(t):
    # Rugido: abaixa a frente e a cabeça (0-0.4), depois joga a cabeça para cima e para a frente (0.4-0.65).
    if t < 0.4:
        k = suave(t / 0.4)
        baixo, rugido = k, 0.0
    elif t < 0.65:
        k = suave((t - 0.4) / 0.25)
        baixo, rugido = 1 - k, k
    else:
        k = suave((t - 0.65) / 0.35)
        baixo, rugido = 0.0, 1 - k
    return mescla(agachar(0.5 * baixo, 1.0, 0.2), {
        "Hips": [(X, 6 * baixo - 5 * rugido)], "Chest": [(X, 6 * baixo - 6 * rugido)],
        "Neck": [(X, 20 * baixo - 24 * rugido)], "Head": [(X, 12 * baixo - 22 * rugido)],
        "Thigh.L": [(X, 5 * rugido)], "Thigh.R": [(X, 5 * rugido)],
    }, cauda(t * math.tau, 10, 30 * rugido + 10))


def investida(t):
    # Arrancada: corpo baixo e esticado, patas da frente lançadas e as de trás empurrando, com um pulso rápido.
    p = math.sin(t * math.tau)
    return mescla({
        "Hips": [(X, 4 + 2 * p)], "Spine": [(X, -6 - 3 * p)], "Neck": [(X, 22)], "Head": [(X, -14)],
        "UpperArm.L": [(X, -58 - 10 * p)], "UpperArm.R": [(X, -50 + 10 * p)],
        "Forearm.L": [(X, -18)], "Forearm.R": [(X, -18)], "Hand.L": [(X, 20)], "Hand.R": [(X, 20)],
        "Thigh.L": [(X, 46 - 10 * p)], "Thigh.R": [(X, 52 + 10 * p)],
        "Shin.L": [(X, -20)], "Shin.R": [(X, -20)], "Foot.L": [(X, 26)], "Foot.R": [(X, 26)],
        "Hips_loc": (0, 0, -0.16 + 0.02 * p),
    }, cauda(t * math.tau, 5, -18))


def salto(t):
    # Bote: agacha (0-0.2), estica no ar com a frente erguida e depois mergulha (0.2-0.8), amortece (0.8-1).
    if t < 0.2:
        k = suave(t / 0.2)
        return mescla(agachar(k, 0.8, 1.0), {"Hips": [(X, 6 * k)], "Neck": [(X, -10 * k)],
            "Hips_loc": (0, 0, -0.20 * k)}, cauda(0, 0, -10 * k))
    if t < 0.8:
        k = (t - 0.2) / 0.6
        inclinar = -22 + 44 * suave(k)  # frente erguida -> nariz para baixo
        return mescla({
            "Hips": [(X, inclinar)], "Spine": [(X, -8)], "Neck": [(X, 12)], "Head": [(X, -6)],
            "UpperArm.L": [(X, -62)], "UpperArm.R": [(X, -62)], "Forearm.L": [(X, -10)], "Forearm.R": [(X, -10)],
            "Hand.L": [(X, -25)], "Hand.R": [(X, -25)],
            "Thigh.L": [(X, 50)], "Thigh.R": [(X, 50)], "Shin.L": [(X, -15)], "Shin.R": [(X, -15)],
            "Foot.L": [(X, 30)], "Foot.R": [(X, 30)],
        }, cauda(0, 0, 25))
    k = 1 - suave((t - 0.8) / 0.2)
    return mescla(agachar(0.9 * k, 1.0, 0.7), {"Hips": [(X, 8 * k)], "Neck": [(X, -8 * k)],
        "Hips_loc": (0, 0, -0.20 * k)}, cauda(0, 0, 10 * k))


def esquiva(t):
    k = math.sin(t * math.pi)
    return mescla(agachar(0.8 * k), {
        "Hips": [(Y, 14 * k)], "Spine": [(Z, 10 * k)], "Neck": [(X, 14 * k)],
        "Hips_loc": (0, 0, -0.18 * k),
    }, cauda(0, 0, -15 * k))


def cantar(t):
    # Senta e uiva: bacia no chão, frente erguida, cabeça para o alto balançando. ANIM["sentar"] < 1 só ergue
    # o peito (bichos de cauda longa e baixa, que afundariam a cauda no chão ao sentar).
    f = t * math.tau
    s = math.sin(f)
    k = ANIM["sentar"]
    saida = {
        "Hips": [(X, -27 * k)], "Hips_loc": (0, 0, -0.44 * k),
        "Neck": [(X, -8 - 3 * s - 14 * (1 - k))], "Head": [(X, -20 - 6 * s), (Z, 7 * math.sin(f + 0.8))],
        "Chest": [(X, -4 - 10 * (1 - k))],
    }
    for lado in ("L", "R"):
        saida[f"UpperArm.{lado}"] = [(X, 27 * k)]
        saida[f"Forearm.{lado}"] = [(X, -12 * (1 - k))]
        saida[f"Thigh.{lado}"] = [(X, -40 * k)]
        saida[f"Shin.{lado}"] = [(X, 62 * k)]
        saida[f"Foot.{lado}"] = [(X, -22 * k)]
    return mescla(saida, cauda(f, 16, 30))


def dano(t):
    k = math.sin(t * math.pi)
    return mescla(agachar(0.3 * k, 0.4, 1.0), {
        "Hips": [(X, -9 * k)], "Chest": [(Z, 10 * k)], "Neck": [(X, -16 * k)], "Head": [(X, 14 * k), (Z, 16 * k)],
        "Hips_loc": (0, 0.07 * k, -0.04 * k),
    }, cauda(0, 0, 35 * k))


def atordoado(t):
    f = t * math.tau
    s = math.sin(f)
    return mescla(agachar(0.25), {
        "Hips": [(Y, 5 * s)], "Neck": [(X, 26)], "Head": [(Z, 18 * s), (X, 6), (Y, 10 * math.sin(f + 1.2))],
        "UpperArm.L": [(Y, -9)], "UpperArm.R": [(Y, 9)], "Thigh.L": [(Y, -7)], "Thigh.R": [(Y, 7)],
        "Hips_loc": (0.03 * s, 0, -0.07),
    }, cauda(f, 4, -30))


def derrota(t):
    # Tomba de lado e fica.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return mescla({
        "Hips": [(Y, 84 * k)], "Hips_loc": (0, 0, -0.66 * k),
        "Spine": [(Z, -8 * k)], "Neck": [(X, 18 * k), (Z, -12 * k)], "Head": [(X, 10 * k)],
        "UpperArm.L": [(X, -22 * k)], "UpperArm.R": [(X, 14 * k)], "Forearm.L": [(X, 20 * k)], "Forearm.R": [(X, 12 * k)],
        "Thigh.L": [(X, 24 * k)], "Thigh.R": [(X, -12 * k)], "Shin.L": [(X, 14 * k)], "Shin.R": [(X, 22 * k)],
    }, cauda(0, 0, -20 * k))


# --- Bípedes ---------------------------------------------------------------
# Mesmos eixos dos quadrúpedes. Vieram do rig humanoide antigo (ferramentas/riggar_modelo.py); "Hips_loc" aqui é
# o deslocamento do corpo no espaço do esqueleto (z = para cima).
def b_parado(t):
    s = math.sin(t * math.tau)
    return mescla({
        "Chest": [(X, 2.0 * s)], "Head": [(X, -1.5 * s), (Z, 3 * math.sin(t * math.tau + 1))],
        "UpperArm.R": [(Y, 3 + 2 * s)], "UpperArm.L": [(Y, -3 - 2 * s)],
        "Forearm.R": [(X, -8)], "Forearm.L": [(X, -8)],
        "Hips_loc": (0, 0, 0.006 * s),
    }, cauda(t * math.tau, 8, 6))


def b_andar(t, amp=1.0, inclinacao=4.0):
    f = t * math.tau
    s = math.sin(f)
    return mescla({
        "Thigh.R": [(X, -28 * amp * s)], "Thigh.L": [(X, 28 * amp * s)],
        "Shin.R": [(X, 35 * amp * max(0.0, math.sin(f + 1.2)))],
        "Shin.L": [(X, 35 * amp * max(0.0, math.sin(f + 1.2 + math.pi)))],
        "Foot.R": [(X, -10 * amp * s)], "Foot.L": [(X, 10 * amp * s)],
        "UpperArm.R": [(X, 22 * amp * s), (Y, 8)], "UpperArm.L": [(X, -22 * amp * s), (Y, -8)],
        "Forearm.R": [(X, -18 * amp)], "Forearm.L": [(X, -18 * amp)],
        "Spine": [(Z, 5 * amp * s * ANIM["ondulacao"])], "Chest": [(X, inclinacao), (Z, -6 * amp * s * ANIM["ondulacao"])],
        "Hips_loc": (0, 0, 0.025 * amp * abs(math.cos(f))),
    }, cauda(f, 12 * amp, 4))


def b_correr(t):
    base = b_andar(t, 1.65, 14.0)
    base["Forearm.R"] = [(X, -75)]
    base["Forearm.L"] = [(X, -75)]
    return base


def b_atacar(t):
    # Golpe: arma o braço direito (0-0.35), desce na diagonal (0.35-0.6), volta (0.6-1).
    if t < 0.35:
        k = suave(t / 0.35)
        ang_braco, giro = -110 * k, 25 * k
    elif t < 0.6:
        k = suave((t - 0.35) / 0.25)
        ang_braco, giro = -110 + 160 * k, 25 - 55 * k
    else:
        k = suave((t - 0.6) / 0.4)
        ang_braco, giro = 50 * (1 - k), -30 * (1 - k)
    return mescla({
        "UpperArm.R": [(X, ang_braco), (Y, 20)], "Forearm.R": [(X, -30)],
        "Chest": [(Z, giro)], "Spine": [(Z, giro * 0.4)],
        "Thigh.R": [(X, 15)], "Thigh.L": [(X, -15)], "Shin.L": [(X, 20)],
    }, cauda(t * math.tau, 18, 6))


def b_conjurar(t):
    # Os dois braços se estendem à frente (projéteis e golpes de área).
    k = math.sin(min(t / 0.6, 1.0) * math.pi * 0.5) if t < 0.6 else 1 - (t - 0.6) / 0.4
    return mescla({
        "UpperArm.R": [(X, -80 * k), (Y, 15 * k)], "UpperArm.L": [(X, -80 * k), (Y, -15 * k)],
        "Forearm.R": [(X, -10 * k)], "Forearm.L": [(X, -10 * k)],
        "Chest": [(X, 6 * k)], "Thigh.R": [(X, -12 * k)], "Thigh.L": [(X, 12 * k)],
    }, cauda(t * math.tau, 15, 8))


def b_investida(t):
    # Arrancada com o ombro na frente: tronco bem inclinado para a frente, cabeça erguida olhando o alvo, braços
    # puxados para trás e pernas em passada longa, com um pulso rápido.
    p = math.sin(t * math.tau)
    return mescla({
        "Spine": [(X, 18)], "Chest": [(X, 22), (Z, 6 * p)], "Neck": [(X, -18)], "Head": [(X, -12)],
        "UpperArm.R": [(X, 40 + 10 * p), (Y, 12)], "UpperArm.L": [(X, 40 - 10 * p), (Y, -12)],
        "Forearm.R": [(X, -50)], "Forearm.L": [(X, -50)],
        "Thigh.R": [(X, -50 - 10 * p)], "Shin.R": [(X, 55)], "Thigh.L": [(X, 25 + 10 * p)], "Shin.L": [(X, 35)],
        "Hips_loc": (0, 0, -0.08),
    }, cauda(t * math.tau, 4, -6))


def b_salto(t):
    k = math.sin(t * math.pi)
    return mescla({
        "Thigh.R": [(X, -70 * k)], "Thigh.L": [(X, -70 * k)], "Shin.R": [(X, 100 * k)], "Shin.L": [(X, 100 * k)],
        "UpperArm.R": [(X, -95 * k), (Y, 20)], "UpperArm.L": [(X, -95 * k), (Y, -20)],
        "Chest": [(X, 10 * k)],
    }, cauda(t * math.tau, 20, 15))


def b_esquiva(t):
    # Abaixa e tomba o corpo para o lado, com os braços protegendo o rosto (sem inclinar para trás).
    k = math.sin(t * math.pi)
    return mescla({
        "Hips": [(Y, 14 * k)], "Spine": [(X, 12 * k), (Y, 10 * k)], "Chest": [(X, 14 * k)], "Head": [(X, -10 * k)],
        "Thigh.R": [(X, -35 * k)], "Thigh.L": [(X, -20 * k), (Y, -12 * k)], "Shin.R": [(X, 55 * k)], "Shin.L": [(X, 35 * k)],
        "UpperArm.R": [(X, -55 * k), (Y, 20 * k)], "UpperArm.L": [(X, -55 * k), (Y, -20 * k)],
        "Forearm.R": [(X, -70 * k)], "Forearm.L": [(X, -70 * k)],
        "Hips_loc": (0.06 * k, 0, -0.16 * k),
    }, cauda(0, 0, -8 * k))


def b_cantar(t):
    f = t * math.tau
    return mescla({
        "UpperArm.R": [(Y, 95), (X, -25 - 10 * math.sin(f))], "UpperArm.L": [(Y, -95), (X, -25 + 10 * math.sin(f))],
        "Forearm.R": [(X, -25)], "Forearm.L": [(X, -25)],
        "Chest": [(X, -6), (Z, 6 * math.sin(f))], "Head": [(X, -12)],
    }, cauda(f, 16, 12))


def b_dano(t):
    k = math.sin(t * math.pi)
    return mescla({
        "Chest": [(X, -18 * k)], "Head": [(X, -14 * k)], "Spine": [(X, -8 * k)],
        "UpperArm.R": [(Y, 30 * k)], "UpperArm.L": [(Y, -30 * k)],
    }, cauda(0, 0, 20 * k))


def b_atordoado(t):
    f = t * math.tau
    return mescla({
        "Head": [(Z, 18 * math.sin(f)), (X, 15)], "Chest": [(X, 15), (Y, 8 * math.sin(f))],
        "UpperArm.R": [(Y, 10)], "UpperArm.L": [(Y, -10)], "Forearm.R": [(X, -5)], "Forearm.L": [(X, -5)],
    }, cauda(f, 5, -10))


def b_derrota(t):
    # Tomba de lado e fica (de lado funciona com tronco ereto ou inclinado, e com ou sem cauda).
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return mescla({
        "Hips": [(Y, 84 * k)], "Spine": [(Z, -8 * k)], "Neck": [(X, 15 * k)], "Head": [(Z, -15 * k)],
        "UpperArm.R": [(Y, 50 * k)], "UpperArm.L": [(X, -30 * k)], "Forearm.L": [(X, -40 * k)],
        "Thigh.R": [(X, -35 * k)], "Thigh.L": [(X, -15 * k)], "Shin.R": [(X, 45 * k)], "Shin.L": [(X, 25 * k)],
        "Hips_loc": (0, 0, -0.60 * k),
    }, cauda(0, 0, -10 * k))



# --- Místicos --------------------------------------------------------------
# Flutuam: o corpo sobe e desce devagar e o manto (Tail1..TailN, descendo da bacia) balança atrás. Mesmos eixos dos
# bípedes no tronco e nos braços (X positivo inclina o tronco para a frente; X negativo leva o braço para a frente).
# No manto, X positivo leva a ponta para trás (fica para trás ao avançar) e Y a leva para o lado.
def manto(fase, amp=6.0, atras=0.0, lado=0.0):
    saida = {}
    for i in range(1, N_CAUDA + 1):
        saida[f"Tail{i}"] = [(X, atras / N_CAUDA + amp * math.sin(fase - i * 0.9)),
            (Y, lado / N_CAUDA + amp * 0.6 * math.cos(fase - i * 0.9))]
    return saida


def flutuar(t, amp=0.05, voltas=1):
    return (0, 0, amp * math.sin(t * math.tau * voltas))


def m_parado(t):
    f = t * math.tau
    s = math.sin(f)
    return mescla({
        "Chest": [(X, 2 * s)], "Head": [(X, -2 * s), (Z, 4 * math.sin(f + 1))],
        "UpperArm.R": [(Y, 12 + 4 * s), (X, -10)], "UpperArm.L": [(Y, -12 - 4 * s), (X, -10)],
        "Forearm.R": [(X, -20 - 6 * s)], "Forearm.L": [(X, -20 + 6 * s)],
        "Hips_loc": flutuar(t),
    }, manto(f, 5))


def m_andar(t, avanco=1.0):
    # Desliza: inclina para a frente, os braços ficam para trás e o manto arrasta.
    f = t * math.tau
    s = math.sin(f)
    return mescla({
        "Spine": [(X, 8 * avanco), (Z, 3 * s)], "Chest": [(X, 4 * avanco)], "Head": [(X, -8 * avanco)],
        "UpperArm.R": [(X, 18 * avanco + 6 * s), (Y, 14)], "UpperArm.L": [(X, 18 * avanco - 6 * s), (Y, -14)],
        "Forearm.R": [(X, -15)], "Forearm.L": [(X, -15)],
        "Hips_loc": flutuar(t, 0.04, 2),
    }, manto(f * 2, 4 + 3 * avanco, 25 * avanco))


def m_correr(t):
    return m_andar(t, 2.0)


def m_atacar(t):
    # Corte com o braço direito, girando o tronco.
    if t < 0.35:
        k = suave(t / 0.35)
        braco, giro = -100 * k, 25 * k
    elif t < 0.6:
        k = suave((t - 0.35) / 0.25)
        braco, giro = -100 + 150 * k, 25 - 55 * k
    else:
        k = suave((t - 0.6) / 0.4)
        braco, giro = 50 * (1 - k), -30 * (1 - k)
    return mescla({
        "UpperArm.R": [(X, braco), (Y, 25)], "Forearm.R": [(X, -25)], "UpperArm.L": [(Y, -20)],
        "Chest": [(Z, giro)], "Spine": [(Z, giro * 0.5)],
    }, manto(t * math.tau, 6, 0, -giro * 0.6))


def m_conjurar(t):
    # Junta energia com os braços abertos (0-0.5) e empurra para a frente com as duas mãos (0.5-0.7).
    if t < 0.5:
        k = suave(t / 0.5)
        abrir, empurrar = k, 0.0
    elif t < 0.7:
        k = suave((t - 0.5) / 0.2)
        abrir, empurrar = 1 - k, k
    else:
        abrir, empurrar = 0.0, 1 - suave((t - 0.7) / 0.3)
    return mescla({
        "UpperArm.R": [(Y, 60 * abrir), (X, -30 * abrir - 85 * empurrar)],
        "UpperArm.L": [(Y, -60 * abrir), (X, -30 * abrir - 85 * empurrar)],
        "Forearm.R": [(X, -40 * abrir)], "Forearm.L": [(X, -40 * abrir)],
        "Chest": [(X, -8 * abrir + 10 * empurrar)], "Head": [(X, -6 * abrir)],
        "Hips_loc": (0, 0, 0.08 * abrir),
    }, manto(t * math.tau, 5 + 6 * abrir, -15 * empurrar))


def m_investida(t):
    # Avança como um projétil: tronco deitado para a frente, braços para trás, manto esticado atrás.
    p = math.sin(t * math.tau)
    return mescla({
        "Spine": [(X, 30)], "Chest": [(X, 15)], "Head": [(X, -25)],
        "UpperArm.R": [(X, 55 + 6 * p), (Y, 10)], "UpperArm.L": [(X, 55 - 6 * p), (Y, -10)],
        "Forearm.R": [(X, -10)], "Forearm.L": [(X, -10)],
    }, manto(t * math.tau * 2, 3, 70))


def m_salto(t):
    # Sobe girando os braços para cima e desce como um golpe.
    k = math.sin(t * math.pi)
    return mescla({
        "UpperArm.R": [(X, -150 * k), (Y, 15)], "UpperArm.L": [(X, -150 * k), (Y, -15)],
        "Chest": [(X, -10 * k)], "Hips_loc": (0, 0, 0.5 * k),
    }, manto(t * math.tau, 8, -20 * k))


def m_esquiva(t):
    k = math.sin(t * math.pi)
    return mescla({
        "Hips": [(Y, 25 * k)], "Chest": [(X, 10 * k)],
        "UpperArm.R": [(X, -50 * k), (Y, 30 * k)], "UpperArm.L": [(X, -50 * k), (Y, -30 * k)],
        "Forearm.R": [(X, -60 * k)], "Forearm.L": [(X, -60 * k)],
        "Hips_loc": (0.20 * k, 0, -0.08 * k),
    }, manto(0, 0, 0, -40 * k))


def m_cantar(t):
    # Braços abertos e erguidos, girando devagar, o corpo sobe um pouco.
    f = t * math.tau
    return mescla({
        "UpperArm.R": [(Y, 100), (X, -30 - 12 * math.sin(f))], "UpperArm.L": [(Y, -100), (X, -30 + 12 * math.sin(f))],
        "Forearm.R": [(X, -20)], "Forearm.L": [(X, -20)],
        "Chest": [(X, -8), (Z, 8 * math.sin(f))], "Head": [(X, -15)],
        "Hips_loc": (0, 0, 0.10 + 0.04 * math.sin(f * 2)),
    }, manto(f, 10))


def m_dano(t):
    k = math.sin(t * math.pi)
    return mescla({
        "Chest": [(X, -20 * k)], "Head": [(X, -15 * k)], "Spine": [(X, -10 * k)],
        "UpperArm.R": [(Y, 35 * k)], "UpperArm.L": [(Y, -35 * k)],
        "Hips_loc": (0, 0.10 * k, 0),
    }, manto(0, 0, -35 * k))


def m_atordoado(t):
    f = t * math.tau
    return mescla({
        "Hips": [(Y, 8 * math.sin(f))], "Head": [(Z, 20 * math.sin(f)), (X, 15)], "Chest": [(X, 12)],
        "UpperArm.R": [(Y, 8)], "UpperArm.L": [(Y, -8)], "Forearm.R": [(X, -5)], "Forearm.L": [(X, -5)],
        "Hips_loc": (0, 0, -0.10 + 0.03 * math.sin(f * 2)),
    }, manto(f, 4))


def m_derrota(t):
    # Perde a força: desce até o chão e tomba de lado.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return mescla({
        "Hips": [(Y, 75 * k)], "Chest": [(X, 15 * k)], "Head": [(X, 20 * k)],
        "UpperArm.R": [(Y, 60 * k)], "UpperArm.L": [(X, -30 * k)],
        "Hips_loc": (0, 0, -P["cauda0"].z * 0.8 * k),
    }, manto(0, 0, 50 * k))



# --- Regra dos eixos (vale para todos os corpos) -------------------------------
# Os ângulos são em torno dos eixos do esqueleto (X = esquerda da criatura, Y = para trás, Z = para cima):
#   X positivo: inclina para a frente / para baixo (o que aponta para a frente desce, o que aponta para cima vai para
#               a frente, e a ponta de um membro que aponta para baixo vai para trás). Negativo: o contrário.
#   Y positivo: rola para a esquerda (a asa direita sobe, a esquerda desce).
#   Z positivo: vira para a esquerda (a asa direita vai para a frente; negativo leva a asa direita para trás).


# --- Asas (ave e serpente) -------------------------------------------------
def bater(fase, amp=30.0, base=0.0, dobra=0.0, varrer=0.0):
    """Batida de asas. O ombro lidera; o antebraço e a mão vêm atrasados e com menos ângulo (a ponta chicoteia sem
    passar da vertical), e a asa dobra um pouco para trás enquanto sobe. `base` ergue as duas asas, `varrer` as leva
    para trás a partir do ombro e `dobra` fecha o cotovelo e o punho."""
    saida = {}
    subindo = max(0.0, math.cos(fase)) * amp / 40.0
    for lado, sinal in (("R", 1.0), ("L", -1.0)):
        saida[f"UpperArm.{lado}"] = [(Y, sinal * (base + amp * math.sin(fase))), (Z, -sinal * varrer)]
        saida[f"Forearm.{lado}"] = [(Y, sinal * 0.35 * amp * math.sin(fase - 0.7)), (Z, -sinal * (dobra + 14 * subindo))]
        saida[f"Hand.{lado}"] = [(Y, sinal * 0.30 * amp * math.sin(fase - 1.2)), (Z, -sinal * (dobra * 0.8 + 8 * subindo))]
    return saida


def garras(soltar=0.0, atacar=0.0):
    """Pernas da ave: recolhidas no repouso; `soltar` as deixa penduradas e `atacar` as lança para a frente."""
    return {lado_osso: valor for lado in ("L", "R") for lado_osso, valor in (
        (f"Thigh.{lado}", [(X, 30 * soltar - 50 * atacar)]),
        (f"Shin.{lado}", [(X, -60 * soltar - 45 * atacar)]),
        (f"Foot.{lado}", [(X, -10 * soltar - 20 * atacar)]),
        (f"Toe.{lado}", [(X, -35 * atacar)]))}


def a_parado(t):
    # Paira: corpo mais em pé, asas batendo quatro vezes, pernas penduradas, cauda aberta para baixo freando.
    f = t * math.tau * 4
    return mescla(bater(f, 30, 8), garras(0.8), {
        "Hips": [(X, -22)], "Neck": [(X, 12)], "Head": [(X, 10), (Z, 8 * math.sin(t * math.tau))],
        "Hips_loc": (0, 0, 0.05 * math.sin(f - 1.6)),
    }, cauda(t * math.tau, 3, -22))


def a_andar(t):
    # Voo lento: duas batidas largas por ciclo, corpo nivelado, pernas recolhidas.
    f = t * math.tau * 2
    return mescla(bater(f, 26, 6), garras(0.15), {
        "Hips": [(X, 2 * math.sin(f))], "Head": [(X, -2 * math.sin(f))],
        "Hips_loc": (0, 0, 0.04 * math.sin(f - 1.6)),
    }, cauda(f, 3, -4))


def a_correr(t):
    # Voo rápido: batidas fortes, corpo esticado e inclinado para a frente.
    f = t * math.tau * 2
    return mescla(bater(f, 38, 4, 6), garras(0.0), {
        "Hips": [(X, 10)], "Neck": [(X, -6)], "Head": [(X, -4)],
        "Hips_loc": (0, 0, 0.05 * math.sin(f - 1.6)),
    }, cauda(f, 2, 4))


def a_atacar(t):
    # Garras: o corpo empina e as asas freiam abertas (0-0.35), as pernas disparam para a frente (0.35-0.6), volta.
    if t < 0.35:
        k = suave(t / 0.35)
        empina, golpe = k, 0.0
    elif t < 0.6:
        k = suave((t - 0.35) / 0.25)
        empina, golpe = 1.0, k
    else:
        k = suave((t - 0.6) / 0.4)
        empina, golpe = 1 - k, 1 - k
    return mescla(bater(0, 0, 30 * empina, 0, -12 * empina), garras(0.3 * empina, golpe), {
        "Hips": [(X, -42 * empina)], "Neck": [(X, 22 * empina)], "Head": [(X, 18 * empina)],
    }, cauda(0, 0, -30 * empina))


def a_conjurar(t):
    # Ergue as asas bem alto (0-0.5) e as fecha para a frente de uma vez (0.5-0.7), soprando o golpe.
    if t < 0.5:
        k = suave(t / 0.5)
        ergue, bate = k, 0.0
    elif t < 0.7:
        k = suave((t - 0.5) / 0.2)
        ergue, bate = 1 - k, k
    else:
        ergue, bate = 0.0, 1 - suave((t - 0.7) / 0.3)
    return mescla(bater(0, 0, 55 * ergue - 18 * bate, 0, -50 * bate), garras(0.5), {
        "Hips": [(X, -25 * ergue - 8 * bate)], "Neck": [(X, 14 * ergue)], "Head": [(X, 10 * ergue - 8 * bate)],
        "Hips_loc": (0, 0, 0.10 * ergue),
    }, cauda(0, 0, -18 * ergue))


def a_investida(t):
    # Rasante: asas meio fechadas e varridas para trás, corpo em flecha apontando para baixo.
    p = math.sin(t * math.tau)
    return mescla(bater(0, 0, 10 + 3 * p, 14, 40), garras(0.0), {
        "Hips": [(X, 32)], "Neck": [(X, -14)], "Head": [(X, -12)],
    }, cauda(t * math.tau * 2, 2, 6))


def a_salto(t):
    # Subida: três batidas fortes com o corpo empinado, e nivela no fim.
    k = math.sin(t * math.pi)
    return mescla(bater(t * math.tau * 3, 44, 6), garras(0.4 * k), {
        "Hips": [(X, -32 * k)], "Neck": [(X, 16 * k)], "Head": [(X, 12 * k)],
    }, cauda(0, 0, -20 * k))


def a_esquiva(t):
    # Tonel: gira uma volta inteira em torno do próprio eixo, com as asas meio fechadas.
    k = math.sin(t * math.pi)
    return mescla(bater(0, 0, 0, 30 * k, 25 * k), garras(0.0), {"Hips": [(Y, 360 * suave(t))]}, cauda(0, 0, 0))


def a_cantar(t):
    # Paira em pé com as asas bem abertas e erguidas, a cabeça para o alto balançando.
    f = t * math.tau
    return mescla(bater(f * 2, 10, 34), garras(0.9), {
        "Hips": [(X, -36)], "Neck": [(X, 8)], "Head": [(X, -6), (Z, 10 * math.sin(f))],
        "Hips_loc": (0, 0, 0.05 * math.sin(f * 2)),
    }, cauda(f, 5, -30))


def a_dano(t):
    k = math.sin(t * math.pi)
    return mescla(bater(0, 0, 22 * k, 20 * k, -15 * k), garras(0.6 * k), {
        "Hips": [(X, -28 * k)], "Neck": [(X, -14 * k)], "Head": [(X, 22 * k)], "Hips_loc": (0, 0.10 * k, 0.03 * k),
    }, cauda(0, 0, 18 * k))


def a_atordoado(t):
    # Voo torto: asas batendo fora de ritmo, o corpo balança e a cabeça roda.
    f = t * math.tau
    saida = mescla(bater(f * 3, 18, -6, 12), garras(0.7), {
        "Hips": [(Y, 12 * math.sin(f)), (X, -10)], "Head": [(Z, 22 * math.sin(f)), (X, 16)],
        "Hips_loc": (0.03 * math.sin(f), 0, -0.10 + 0.03 * math.sin(f * 3)),
    }, cauda(f, 5, -12))
    saida["UpperArm.L"].append((Y, 10 * math.sin(f * 3 + 1.5)))
    return saida


def a_derrota(t):
    # Perde o voo: as asas amolecem e fecham, o corpo tomba de lado (a queda até o chão é do jogo).
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return mescla(bater(0, 0, -28 * k, 45 * k, 20 * k), garras(0.8 * k), {
        "Hips": [(Y, 78 * k), (X, -8 * k)], "Neck": [(X, 20 * k)], "Head": [(X, 14 * k)],
        "Hips_loc": (0, 0, -(P["bacia"].z - 0.22) * k),
    }, cauda(0, 0, -12 * k))


# --- Serpente alada ---------------------------------------------------------
# Corpo em S na vertical (cabeça no alto, à frente; o corpo desce para trás e a cauda sobe na ponta). Uma onda corre
# da frente para a cauda; a cabeça desfaz a soma das rotações da frente, para ficar firme olhando o alvo.
def serpentear(fase, amp_cauda=10.0, amp_frente=4.0, guinada=0.4, enrolar=0.0):
    saida, soma = {}, 0.0
    for i, osso in enumerate(("Spine", "Chest", "Neck"), 1):
        a = amp_frente * math.sin(fase + i * 0.8)
        soma += a
        saida[osso] = [(X, a), (Z, a * guinada)]
    saida["Head"] = [(X, -soma), (Z, -soma * guinada)]
    for i in range(1, N_CAUDA + 1):
        a = amp_cauda * math.sin(fase - i * 0.7) * (0.5 + 0.5 * i / N_CAUDA)
        saida[f"Tail{i}"] = [(X, a + enrolar), (Z, a * guinada * 1.5)]
    return saida


def s_parado(t):
    f = t * math.tau
    return mescla(serpentear(f, 8, 3), bater(f * 3, 24, 6), {"Hips_loc": (0, 0, 0.05 * math.sin(f * 3 - 1.6))})


def s_andar(t):
    # Avança inclinada, com a onda mais forte e a cabeça nivelada.
    f = t * math.tau
    return mescla(serpentear(f * 2, 11, 4), bater(f * 2, 26, 6), {
        "Hips": [(X, 14)], "Head": [(X, -12)], "Hips_loc": (0, 0, 0.04 * math.sin(f * 2 - 1.6)),
    })


def s_correr(t):
    # Voo rápido: o corpo deita e a cauda estica atrás, ondulando de lado como um chicote.
    f = t * math.tau
    return mescla(serpentear(f * 2, 12, 3, 0.9, -4), bater(f * 2, 34, 4, 6), {
        "Hips": [(X, 36)], "Neck": [(X, -16)], "Head": [(X, -18)],
        "Hips_loc": (0, 0, 0.05 * math.sin(f * 2 - 1.6)),
    })


def s_atacar(t):
    # Bote: recolhe o pescoço para trás (0-0.4) e lança a cabeça para a frente (0.4-0.6), volta.
    if t < 0.4:
        k = suave(t / 0.4)
        arma, bote = k, 0.0
    elif t < 0.6:
        k = suave((t - 0.4) / 0.2)
        arma, bote = 1 - k, k
    else:
        arma, bote = 0.0, 1 - suave((t - 0.6) / 0.4)
    return mescla(serpentear(t * math.tau, 6, 0), bater(0, 0, 26 * arma - 8 * bote, 0, 20 * bote), {
        "Chest": [(X, -18 * arma + 22 * bote)], "Neck": [(X, -34 * arma + 30 * bote)],
        "Head": [(X, 46 * arma - 44 * bote)], "Hips_loc": (0, 0.08 * arma - 0.22 * bote, 0),
    })


def s_conjurar(t):
    # Empina com as asas abertas, a cabeça vai para trás (0-0.5) e sopra para a frente (0.5-0.7).
    if t < 0.5:
        k = suave(t / 0.5)
        ergue, sopra = k, 0.0
    elif t < 0.7:
        k = suave((t - 0.5) / 0.2)
        ergue, sopra = 1 - 0.5 * k, k
    else:
        k = suave((t - 0.7) / 0.3)
        ergue, sopra = 0.5 * (1 - k), 1 - k
    return mescla(serpentear(t * math.tau, 6, 0, 0.4, 3 * ergue), bater(0, 0, 42 * ergue, 0, -10 * ergue), {
        "Hips": [(X, -16 * ergue)], "Neck": [(X, -26 * ergue + 26 * sopra)], "Head": [(X, 20 * ergue - 26 * sopra)],
        "Hips_loc": (0, 0, 0.10 * ergue),
    })


def s_investida(t):
    # Mergulho: asas varridas para trás, o corpo vira uma lança e só a ponta da cauda ondula.
    f = t * math.tau
    saida = mescla(bater(0, 0, 8, 14, 42), {
        "Hips": [(X, 52)], "Spine": [(X, -6)], "Neck": [(X, -20)], "Head": [(X, -24)], "Hips_loc": (0, 0, -0.06),
    })
    for i in range(1, N_CAUDA + 1):
        saida[f"Tail{i}"] = [(X, -5), (Z, 9 * math.sin(f * 2 - i * 0.8) * i / N_CAUDA)]
    return saida


def s_salto(t):
    k = math.sin(t * math.pi)
    return mescla(serpentear(t * math.tau, 6, 2, 0.4, 5 * k), bater(t * math.tau * 3, 40, 6), {
        "Hips": [(X, -24 * k)], "Head": [(X, 18 * k)],
    })


def s_esquiva(t):
    # Joga o corpo de lado e a cauda chicoteia para o outro.
    k = math.sin(t * math.pi)
    saida = mescla(bater(0, 0, 10 * k, 20 * k, 20 * k), {
        "Hips": [(Y, 42 * k)], "Chest": [(Z, 14 * k)], "Head": [(Z, -14 * k), (Y, -30 * k)],
        "Hips_loc": (0.22 * k, 0, -0.04 * k),
    })
    for i in range(1, N_CAUDA + 1):
        saida[f"Tail{i}"] = [(Z, -9 * k)]
    return saida


def s_cantar(t):
    f = t * math.tau
    return mescla(serpentear(f, 10, 3, 0.8), bater(f * 2, 8, 38), {
        "Hips": [(X, -14)], "Neck": [(X, -14)], "Head": [(X, -4), (Z, 8 * math.sin(f))],
        "Hips_loc": (0, 0, 0.05 * math.sin(f * 2)),
    })


def s_dano(t):
    k = math.sin(t * math.pi)
    return mescla(serpentear(0, 0, 0, 0.4, 5 * k), bater(0, 0, 24 * k, 16 * k, -12 * k), {
        "Chest": [(X, -22 * k)], "Neck": [(X, -10 * k)], "Head": [(X, 34 * k)], "Hips_loc": (0, 0.10 * k, 0),
    })


def s_atordoado(t):
    f = t * math.tau
    return mescla(serpentear(f, 5, 2, 1.2), bater(f * 3, 14, -10, 14), {
        "Neck": [(X, 22)], "Head": [(Z, 26 * math.sin(f)), (Y, 14 * math.sin(f + 1.2))],
        "Hips": [(Y, 8 * math.sin(f))], "Hips_loc": (0, 0, -0.10 + 0.03 * math.sin(f * 3)),
    })


def s_derrota(t):
    # As asas amolecem, o corpo tomba de lado e a cauda enrola (a queda até o chão é do jogo).
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return mescla(serpentear(0, 0, 0, 0.4, 7 * k), bater(0, 0, -30 * k, 45 * k, 20 * k), {
        "Hips": [(Y, 80 * k)], "Neck": [(X, 24 * k)], "Head": [(X, 10 * k)],
        "Hips_loc": (0, 0, -(P["bacia"].z - 0.2) * k),
    })


# --- Raptor -----------------------------------------------------------------
# Bípede de corpo horizontal: a cabeça na frente e a cauda rígida atrás equilibram em cima das pernas. A pose de
# repouso já é essa. No passo, a perna que vai para a frente é a que está no ar (o pé sobe enquanto avança e desce
# para apoiar e empurrar para trás).
def perna_raptor(lado, fase, amp=1.0):
    avanco, no_ar = math.sin(fase), max(0.0, math.cos(fase))
    return {f"Thigh.{lado}": [(X, -24 * amp * avanco)],  # negativo: a ponta da coxa vai para a frente
        f"Shin.{lado}": [(X, 34 * amp * no_ar)],  # positivo: a canela dobra para trás e ergue o pé
        f"Foot.{lado}": [(X, -26 * amp * no_ar + 8 * amp * avanco)],
        f"Toe.{lado}": [(X, 30 * amp * no_ar)]}


def bracos_raptor(abrir=0.0, frente=0.0):
    return {"UpperArm.L": [(Y, -30 * abrir), (X, -45 * frente)], "UpperArm.R": [(Y, 30 * abrir), (X, -45 * frente)],
        "Forearm.L": [(X, -30 * frente)], "Forearm.R": [(X, -30 * frente)]}


def r_parado(t):
    f = t * math.tau
    s = math.sin(f)
    return mescla({
        "Chest": [(X, 1.5 * s)], "Neck": [(X, -2 * s)], "Head": [(Z, 12 * math.sin(f + 0.8)), (X, 2 * s)],
        "Forearm.L": [(X, -6 * s)], "Forearm.R": [(X, 6 * s)], "Hips_loc": (0, 0, 0.008 * s),
    }, cauda(f, 7, 2 * s))


def r_andar(t):
    f = t * math.tau
    s = math.sin(f)
    return mescla(perna_raptor("R", f), perna_raptor("L", f + math.pi), {
        "Hips": [(Z, 3 * s), (Y, 2 * s)], "Chest": [(Z, -3 * s)],
        "Neck": [(X, 5 * math.sin(2 * f))], "Head": [(X, -5 * math.sin(2 * f))],
        "Hips_loc": (0, 0, 0.02 * abs(math.cos(f))),
    }, cauda(f + math.pi, 7, 0))


def r_correr(t):
    # Corrida de caçador: passada larga, corpo mais baixo e esticado, cabeça firme e cauda reta balançando pouco.
    f = t * math.tau
    s = math.sin(f)
    return mescla(perna_raptor("R", f, 1.9), perna_raptor("L", f + math.pi, 1.9), bracos_raptor(0.0, -0.4), {
        "Hips": [(X, 8), (Z, 4 * s), (Y, 3 * s)], "Chest": [(Z, -4 * s)], "Neck": [(X, -4)], "Head": [(X, -4)],
        "Hips_loc": (0, 0, 0.05 * abs(s) - 0.06),
    }, cauda(f + math.pi, 5, 6))


def r_atacar(t):
    # Mordida: recolhe o pescoço (0-0.35) e lança a cabeça para a frente (0.35-0.55), volta.
    if t < 0.35:
        k = suave(t / 0.35)
        arma, bote = k, 0.0
    elif t < 0.55:
        k = suave((t - 0.35) / 0.2)
        arma, bote = 1 - k, k
    else:
        arma, bote = 0.0, 1 - suave((t - 0.55) / 0.45)
    return mescla(bracos_raptor(0.3 * arma, 0.8 * bote), {
        "Hips": [(X, -6 * arma + 8 * bote)], "Neck": [(X, -24 * arma + 22 * bote)],
        "Head": [(X, 22 * arma - 20 * bote)], "Hips_loc": (0, 0.06 * arma - 0.20 * bote, -0.04 * bote),
    }, cauda(0, 0, 10 * arma - 8 * bote))


def r_conjurar(t):
    # Empina com a cabeça para o alto e os braços abertos (0-0.5) e grita para a frente (0.5-0.7).
    if t < 0.5:
        k = suave(t / 0.5)
        ergue, grita = k, 0.0
    elif t < 0.7:
        k = suave((t - 0.5) / 0.2)
        ergue, grita = 1 - k, k
    else:
        ergue, grita = 0.0, 1 - suave((t - 0.7) / 0.3)
    return mescla(bracos_raptor(ergue, 0.6 * grita), {
        "Hips": [(X, -16 * ergue + 6 * grita)], "Thigh.L": [(X, 16 * ergue)], "Thigh.R": [(X, 16 * ergue)],
        "Neck": [(X, -22 * ergue + 16 * grita)], "Head": [(X, -14 * ergue - 6 * grita)],
    }, cauda(t * math.tau, 6, -14 * ergue))


def r_investida(t):
    # Arrancada: uma passada inteira bem larga e rápida, corpo baixo, cabeça apontada para o alvo.
    f = t * math.tau
    return mescla(perna_raptor("R", f, 2.1), perna_raptor("L", f + math.pi, 2.1), bracos_raptor(0.0, -0.6), {
        "Hips": [(X, 12)], "Neck": [(X, 6)], "Head": [(X, -14)], "Hips_loc": (0, 0, -0.10),
    }, cauda(f, 3, 8))


def r_salto(t):
    # Bote de raptor: agacha (0-0.2), salta com as garras dos pés para a frente (0.2-0.8), pousa (0.8-1).
    if t < 0.2:
        k = suave(t / 0.2)
        return mescla({"Thigh.L": [(X, -20 * k)], "Thigh.R": [(X, -20 * k)], "Shin.L": [(X, 30 * k)],
            "Shin.R": [(X, 30 * k)], "Foot.L": [(X, -20 * k)], "Foot.R": [(X, -20 * k)],
            "Hips_loc": (0, 0, -0.16 * k)}, cauda(0, 0, -10 * k))
    if t < 0.8:
        return mescla(bracos_raptor(0.5, 0.8), {
            "Hips": [(X, -28)], "Neck": [(X, 16)], "Head": [(X, 10)],
            "Thigh.L": [(X, -50)], "Thigh.R": [(X, -50)], "Shin.L": [(X, -15)], "Shin.R": [(X, -15)],
            "Toe.L": [(X, -35)], "Toe.R": [(X, -35)],
        }, cauda(0, 0, -20))
    k = 1 - suave((t - 0.8) / 0.2)
    return mescla({"Thigh.L": [(X, -18 * k)], "Thigh.R": [(X, -18 * k)], "Shin.L": [(X, 28 * k)], "Shin.R": [(X, 28 * k)],
        "Foot.L": [(X, -18 * k)], "Foot.R": [(X, -18 * k)], "Hips_loc": (0, 0, -0.14 * k)}, cauda(0, 0, 8 * k))


def r_esquiva(t):
    k = math.sin(t * math.pi)
    return mescla({"Hips": [(Y, 18 * k)], "Thigh.L": [(X, -18 * k)], "Thigh.R": [(X, -18 * k)],
        "Shin.L": [(X, 30 * k)], "Shin.R": [(X, 30 * k)], "Foot.L": [(X, -18 * k)], "Foot.R": [(X, -18 * k)],
        "Head": [(Y, -14 * k)], "Hips_loc": (0.20 * k, 0, -0.10 * k)}, cauda(0, 0, 0))


def r_cantar(t):
    # Cabeça para o alto, uivando, com os braços abertos e a cauda baixa.
    f = t * math.tau
    return mescla(bracos_raptor(0.8 + 0.2 * math.sin(f * 2)), {
        "Hips": [(X, -12)], "Thigh.L": [(X, 12)], "Thigh.R": [(X, 12)],
        "Neck": [(X, -26)], "Head": [(X, -20), (Z, 8 * math.sin(f))],
    }, cauda(f, 8, -16))


def r_dano(t):
    k = math.sin(t * math.pi)
    return mescla(bracos_raptor(0.6 * k), {
        "Hips": [(X, -8 * k)], "Chest": [(Z, 10 * k)], "Neck": [(X, -14 * k)], "Head": [(X, 18 * k), (Z, 14 * k)],
        "Hips_loc": (0, 0.07 * k, 0),
    }, cauda(0, 0, 16 * k))


def r_atordoado(t):
    f = t * math.tau
    s = math.sin(f)
    return mescla({"Hips": [(Y, 6 * s)], "Neck": [(X, 22)], "Head": [(Z, 20 * s), (Y, 12 * math.sin(f + 1.2))],
        "Thigh.L": [(Y, -6)], "Thigh.R": [(Y, 6)], "Hips_loc": (0.03 * s, 0, -0.05)}, cauda(f, 5, -18))


def r_derrota(t):
    # Tomba de lado e fica.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return mescla({"Hips": [(Y, 84 * k)], "Neck": [(X, 16 * k), (Z, -10 * k)], "Head": [(X, 8 * k)],
        "Thigh.L": [(X, -20 * k)], "Thigh.R": [(X, 14 * k)], "Shin.L": [(X, 24 * k)], "Shin.R": [(X, 14 * k)],
        "Hips_loc": (0, 0, -(P["bacia"].z - 0.22) * k)}, cauda(0, 0, -10 * k))


# --- Gorila -----------------------------------------------------------------
# Bípede de braços longos apoiado nos punhos: a pose de repouso já é a de quatro apoios (tronco inclinado, punhos no
# chão à frente dos pés). Anda cruzado (braço de um lado com a perna do outro) e se levanta para golpear.
def passo_braco(lado, fase, amp=1.0):
    s, erguer = math.sin(fase), max(0.0, math.cos(fase))
    return {f"UpperArm.{lado}": [(X, -20 * amp * s)], f"Forearm.{lado}": [(X, -26 * amp * erguer)],
        f"Hand.{lado}": [(X, 18 * amp * erguer)]}


def passo_perna(lado, fase, amp=1.0):
    s, erguer = math.sin(fase), max(0.0, math.cos(fase))
    return {f"Thigh.{lado}": [(X, -18 * amp * s)], f"Shin.{lado}": [(X, 30 * amp * erguer)],
        f"Foot.{lado}": [(X, -14 * amp * erguer)]}


def em_pe(k):
    """Levanta o tronco (k de 0 a 1) mantendo as pernas no chão: a bacia gira para trás e as coxas desfazem o giro."""
    return {"Hips": [(X, -40 * k)], "Thigh.L": [(X, 40 * k)], "Thigh.R": [(X, 40 * k)],
        "Neck": [(X, 14 * k)], "Head": [(X, 12 * k)]}


def g_parado(t):
    f = t * math.tau
    s = math.sin(f)
    return {"Chest": [(X, 1.5 * s)], "Neck": [(X, -1.5 * s)], "Head": [(Z, 7 * math.sin(f + 1.0))],
        "UpperArm.L": [(X, -1.5 * s)], "UpperArm.R": [(X, -1.5 * s)], "Hips_loc": (0, 0, 0.008 * s)}


def g_andar(t):
    # Anda sobre os punhos, em cruz: braço esquerdo com perna direita.
    f = t * math.tau
    s = math.sin(f)
    return mescla(passo_braco("L", f), passo_perna("R", f + 0.3), passo_braco("R", f + math.pi),
        passo_perna("L", f + math.pi + 0.3), {
            "Hips": [(Y, 4 * s)], "Spine": [(Z, 5 * s)], "Chest": [(Z, -4 * s)], "Head": [(Z, -3 * s)],
            "Hips_loc": (0, 0, 0.02 * abs(math.cos(f))),
        })


def g_correr(t):
    # Galope de gorila: os dois punhos batem quase juntos e as pernas vêm depois; o tronco sobe e desce.
    f = t * math.tau
    s = math.sin(f)
    return mescla(passo_braco("L", f, 1.9), passo_braco("R", f + 0.45, 1.9), passo_perna("L", f + math.pi, 1.8),
        passo_perna("R", f + math.pi + 0.45, 1.8), {
            "Hips": [(X, 8 * s)], "Spine": [(X, -8 * s)], "Head": [(X, -6)],
            "Hips_loc": (0, 0, 0.07 * abs(s) - 0.04),
        })


def g_atacar(t):
    # Martelada: levanta o tronco e o punho direito (0-0.4), desce o punho no chão à frente (0.4-0.6), volta.
    if t < 0.4:
        k = suave(t / 0.4)
        ergue, braco = k, -135 * k
    elif t < 0.6:
        k = suave((t - 0.4) / 0.2)
        ergue, braco = 1 - k, -135 + 150 * k
    else:
        k = suave((t - 0.6) / 0.4)
        ergue, braco = 0.0, 15 * (1 - k)
    return mescla(em_pe(0.75 * ergue), {
        "UpperArm.R": [(X, braco)], "Forearm.R": [(X, -45 * ergue)], "UpperArm.L": [(X, 26 * ergue)],
        "Chest": [(Z, 14 * ergue)],
    })


def g_conjurar(t):
    # Fica de pé com os dois punhos no alto (0-0.45) e os desce juntos no chão (0.45-0.65): golpes de área.
    if t < 0.45:
        k = suave(t / 0.45)
        ergue, bracos = k, -150 * k
    elif t < 0.65:
        k = suave((t - 0.45) / 0.2)
        ergue, bracos = 1 - k, -150 + 160 * k
    else:
        k = suave((t - 0.65) / 0.35)
        ergue, bracos = 0.0, 10 * (1 - k)
    return mescla(em_pe(ergue), {
        "UpperArm.L": [(X, bracos), (Y, -10 * ergue)], "UpperArm.R": [(X, bracos), (Y, 10 * ergue)],
        "Forearm.L": [(X, -35 * ergue)], "Forearm.R": [(X, -35 * ergue)],
    })


def g_investida(t):
    # Carga: galope rápido e baixo, com o ombro e a cabeça na frente.
    f = t * math.tau
    saida = g_correr(t)
    saida["Head"] = [(X, -16)]
    saida["Hips_loc"] = (0, 0, -0.12 + 0.03 * abs(math.sin(f)))
    saida["Chest"] = [(X, 8)]
    return saida


def g_salto(t):
    # Agacha (0-0.2), salta com os punhos acima da cabeça (0.2-0.8) e os desce na queda (0.8-1).
    if t < 0.2:
        k = suave(t / 0.2)
        return {"Thigh.L": [(X, -22 * k)], "Thigh.R": [(X, -22 * k)], "Shin.L": [(X, 42 * k)], "Shin.R": [(X, 42 * k)],
            "Forearm.L": [(X, -30 * k)], "Forearm.R": [(X, -30 * k)], "Hips_loc": (0, 0, -0.18 * k)}
    if t < 0.8:
        k = (t - 0.2) / 0.6
        bracos = -160 + 40 * suave(max(0.0, (k - 0.7) / 0.3))
        return mescla(em_pe(0.6), {
            "UpperArm.L": [(X, bracos)], "UpperArm.R": [(X, bracos)], "Forearm.L": [(X, -25)], "Forearm.R": [(X, -25)],
            "Thigh.L": [(X, -55)], "Thigh.R": [(X, -55)], "Shin.L": [(X, 75)], "Shin.R": [(X, 75)],
        })
    k = 1 - suave((t - 0.8) / 0.2)
    return {"Thigh.L": [(X, -20 * k)], "Thigh.R": [(X, -20 * k)], "Shin.L": [(X, 38 * k)], "Shin.R": [(X, 38 * k)],
        "UpperArm.L": [(X, 12 * k)], "UpperArm.R": [(X, 12 * k)], "Hips_loc": (0, 0, -0.16 * k)}


def g_esquiva(t):
    # Pulo curto de lado, encolhido.
    k = math.sin(t * math.pi)
    return {"Hips": [(Y, 16 * k)], "Forearm.L": [(X, -28 * k)], "Forearm.R": [(X, -28 * k)],
        "Thigh.L": [(X, -18 * k)], "Thigh.R": [(X, -18 * k)], "Shin.L": [(X, 36 * k)], "Shin.R": [(X, 36 * k)],
        "Head": [(X, 10 * k)], "Hips_loc": (0.18 * k, 0, -0.08 * k)}


def g_cantar(t):
    # De pé, bate no peito com os punhos alternados e ruge para o alto.
    f = t * math.tau * 2
    return mescla(em_pe(1.0), {
        "UpperArm.L": [(X, -30), (Y, 22)], "UpperArm.R": [(X, -30), (Y, -22)],
        "Forearm.L": [(X, -80 - 22 * math.sin(f))], "Forearm.R": [(X, -80 + 22 * math.sin(f))],
        "Head": [(X, -22), (Z, 6 * math.sin(f / 2))], "Chest": [(Z, 5 * math.sin(f))],
    })


def g_dano(t):
    k = math.sin(t * math.pi)
    return mescla(em_pe(0.3 * k), {"Chest": [(Z, 12 * k)], "Head": [(X, 16 * k), (Z, 14 * k)],
        "UpperArm.R": [(X, -20 * k)], "Hips_loc": (0, 0.06 * k, 0)})


def g_atordoado(t):
    f = t * math.tau
    s = math.sin(f)
    return {"Hips": [(Y, 5 * s)], "Neck": [(X, 18)], "Head": [(Z, 20 * s), (Y, 12 * math.sin(f + 1.2))],
        "UpperArm.R": [(X, -18 - 8 * s)], "Forearm.R": [(X, -30)], "Chest": [(Z, 6 * s)],
        "Hips_loc": (0.03 * s, 0, -0.05)}


def g_derrota(t):
    # Os braços escorregam para a frente e o corpo desaba de bruços.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return {"Hips": [(X, 18 * k)], "Neck": [(X, 16 * k)], "Head": [(Z, 25 * k)],
        "UpperArm.L": [(X, -62 * k), (Y, -14 * k)], "UpperArm.R": [(X, -62 * k), (Y, 14 * k)],
        "Forearm.L": [(X, 18 * k)], "Forearm.R": [(X, 18 * k)],
        "Thigh.L": [(X, -38 * k)], "Thigh.R": [(X, -38 * k)], "Shin.L": [(X, 82 * k)], "Shin.R": [(X, 82 * k)],
        "Hips_loc": (0, 0, -0.50 * ALTURA_GORILA * k)}


ALTURA_GORILA = P["bacia"].z / 1.0

if CORPO == "raptor":
    ANIMACOES = [
        ("parado", 60, r_parado), ("andar", 30, r_andar), ("correr", 16, r_correr),
        ("atacar", 18, r_atacar), ("conjurar", 21, r_conjurar), ("investida", 12, r_investida),
        ("salto", 27, r_salto), ("esquiva", 9, r_esquiva), ("cantar", 36, r_cantar),
        ("dano", 12, r_dano), ("atordoado", 30, r_atordoado), ("derrota", 36, r_derrota),
    ]
elif CORPO == "gorila":
    ANIMACOES = [
        ("parado", 60, g_parado), ("andar", 30, g_andar), ("correr", 18, g_correr),
        ("atacar", 18, g_atacar), ("conjurar", 21, g_conjurar), ("investida", 12, g_investida),
        ("salto", 27, g_salto), ("esquiva", 9, g_esquiva), ("cantar", 36, g_cantar),
        ("dano", 12, g_dano), ("atordoado", 30, g_atordoado), ("derrota", 36, g_derrota),
    ]
elif CORPO == "ave":
    ANIMACOES = [
        ("parado", 60, a_parado), ("andar", 30, a_andar), ("correr", 16, a_correr),
        ("atacar", 18, a_atacar), ("conjurar", 21, a_conjurar), ("investida", 12, a_investida),
        ("salto", 24, a_salto), ("esquiva", 12, a_esquiva), ("cantar", 36, a_cantar),
        ("dano", 12, a_dano), ("atordoado", 30, a_atordoado), ("derrota", 36, a_derrota),
    ]
elif CORPO == "serpente":
    ANIMACOES = [
        ("parado", 60, s_parado), ("andar", 30, s_andar), ("correr", 18, s_correr),
        ("atacar", 18, s_atacar), ("conjurar", 21, s_conjurar), ("investida", 12, s_investida),
        ("salto", 24, s_salto), ("esquiva", 9, s_esquiva), ("cantar", 36, s_cantar),
        ("dano", 12, s_dano), ("atordoado", 30, s_atordoado), ("derrota", 36, s_derrota),
    ]
elif CORPO == "mistico":
    ANIMACOES = [
        ("parado", 60, m_parado), ("andar", 30, m_andar), ("correr", 18, m_correr),
        ("atacar", 18, m_atacar), ("conjurar", 21, m_conjurar), ("investida", 12, m_investida),
        ("salto", 24, m_salto), ("esquiva", 9, m_esquiva), ("cantar", 36, m_cantar),
        ("dano", 12, m_dano), ("atordoado", 30, m_atordoado), ("derrota", 36, m_derrota),
    ]
elif CORPO == "bipede":
    ANIMACOES = [
        ("parado", 60, b_parado), ("andar", 30, b_andar), ("correr", 18, b_correr),
        ("atacar", 18, b_atacar), ("conjurar", 21, b_conjurar), ("investida", 12, b_investida),
        ("salto", 24, b_salto), ("esquiva", 9, b_esquiva), ("cantar", 36, b_cantar),
        ("dano", 12, b_dano), ("atordoado", 30, b_atordoado), ("derrota", 36, b_derrota),
    ]
else:
    ANIMACOES = [
        ("parado", 60, parado), ("andar", 30, andar), ("correr", 16, correr),
        ("atacar", 18, atacar), ("conjurar", 21, conjurar), ("investida", 12, investida),
        ("salto", 27, salto), ("esquiva", 9, esquiva), ("cantar", 36, cantar),
        ("dano", 12, dano), ("atordoado", 30, atordoado), ("derrota", 36, derrota),
    ]
# Clipes próprios de habilidade da espécie: CLIPES = {"clipe_001": (quadros, funcao)}, com funcao(t, a) -> poses,
# em que `a` dá acesso às funções e aos eixos deste gerador (a.mescla, a.agachar, a.bater, a.X...). Em cada clipe, a
# primeira metade (t de 0 a 0,5) é o preparo, que o jogo encaixa no tempo do aviso: em t = 0,5 a investida ou o salto
# arranca e o golpe de área acerta. A segunda metade é o golpe (investida, voo do salto) e a volta à pose de repouso.
AJUDA = types.SimpleNamespace(**{nome: valor for nome, valor in list(globals().items()) if not nome.startswith("_")})
# CLIPES_BASE (opcional) troca clipes do corpo pelos da espécie, com o mesmo nome e funcao(t, a), ANTES das revisões
# de animacoes_vida (assim a derrota própria também ganha o cambaleio e o quique).
for nome_base, (quadros_base, funcao_base) in getattr(especie, "CLIPES_BASE", {}).items():
    ANIMACOES = [(n, quadros_base, lambda t, f=funcao_base: f(t, AJUDA)) if n == nome_base else (n, q, fn)
        for n, q, fn in ANIMACOES]
# Clipes de vida (recuo, vitória, esperas) e as revisões de andar, dano e derrota: animacoes_vida.py.
ANIMACOES = animacoes_vida.aplicar(ANIMACOES, AJUDA, CORPO)
# CLIPES acrescenta os clipes de habilidade; um nome que já existe (ex.: "espera_sacudir", "andar") substitui o
# clipe pronto, já revisto, em vez de duplicar (usado quando o modelo novo pede um clipe de vida próprio).
for nome_clipe, (quadros_clipe, funcao_clipe) in getattr(especie, "CLIPES", {}).items():
    novo = (nome_clipe, quadros_clipe, lambda t, f=funcao_clipe: f(t, AJUDA))
    nomes = [n for n, _q, _f in ANIMACOES]
    if nome_clipe in nomes:
        ANIMACOES[nomes.index(nome_clipe)] = novo
    else:
        ANIMACOES.append(novo)
# PASSADA (opcional): refaz as pernas do andar e do correr para as patas acompanharem o chão (passada.py).
for nome_passo, ciclo in getattr(especie, "PASSADA", {}).items():
    ANIMACOES = [(n, ciclo.quadros, lambda t, fn=fn, c=ciclo: passada.refazer(AJUDA, fn(t), c, t)) if n == nome_passo
        else (n, q, fn) for n, q, fn in ANIMACOES]
# AJUSTAR_POSE (opcional): funcao(nome, t, pose, a) -> pose, aplicada por último a todos os clipes da espécie (ex.: a
# postura do Fumarel, cujo modelo do jogo tem as patas de trás abertas).
if hasattr(especie, "AJUSTAR_POSE"):
    ANIMACOES = [(n, q, lambda t, n=n, fn=fn: especie.AJUSTAR_POSE(n, t, fn(t), AJUDA)) for n, q, fn in ANIMACOES]
cena.render.fps = FPS
for nome, quadros, funcao in ANIMACOES:
    criar_acao(nome, quadros, funcao)
for pb in pose.bones:
    pb.rotation_quaternion = Quaternion()
    pb.location = Vector()

# ---------------------------------------------------------------------------
# 6. Exportar
# ---------------------------------------------------------------------------
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(
    filepath=SAIDA,
    export_format="GLB",
    use_selection=True,
    export_skins=True,
    export_animations=True,
    export_animation_mode="NLA_TRACKS",
    export_vertex_color="ACTIVE",
    export_all_vertex_colors=False,
    export_yup=True,
)
print("exportado:", SAIDA)
