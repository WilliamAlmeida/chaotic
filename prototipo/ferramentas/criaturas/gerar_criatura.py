"""
Gera uma criatura inteira por script: malha, pintura por cores de vértice, esqueleto (até 24 ossos), pesos e as 12
animações que o jogo usa (ModeloGlb). Exporta um GLB. A forma, a pintura e as peças de cada espécie ficam num
arquivo próprio nesta pasta (fumarel.py, talhuno.py...); esqueleto e animações são compartilhados por tipo de corpo
(CORPO = "quadrupede", "bipede", "mistico", "ave" ou "serpente" no arquivo da espécie).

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

Contrato do arquivo da espécie: NOME; CORPO ("quadrupede", "bipede", "mistico", "ave" ou "serpente", padrão
quadrupede);
NOS = [(nome, posição, raio, pai)] com bacia, lombo, peito, cernelha, pescoco, cabeca, focinho, nariz, as quatro
patas (ombro, cotovelo, pulso, pata_d, dedos_d; quadril, joelho, jarrete, pata_t, dedos_t, com .L e .R) e, se tiver
cauda, cauda0..cauda5; pintar(osso, p, n, P) -> cor sRGB ou (cor, brilho); pecas(cone, esfera, P, caixa) cria as peças; ANIM (opcional).

Brilho: cada vértice leva no alfa da cor 1 - brilho (alfa 1 = não brilha). O shader toon do jogo
(usar_cor_vertice + forca_brilho_vertice) e o visualizador web acendem a cor onde o alfa é menor que 1. Peças e
pintura passam o brilho por `brilho=` (0 a 1).
Nos bípedes, "pata_d" é o punho e "jarrete" é o tornozelo (ou o calcanhar, num pé de corredor).
Nos místicos não há pernas (sem os nós de quadril a dedos_t): a cadeia "cauda0..cauda5" desce da bacia e é o manto
(ou a base em ponta), e o corpo inteiro flutua acima do chão. Na ave e na serpente, os nós dos braços ficam abertos
para os lados e viram as asas (penas ou membrana são peças presas a eles); a serpente não tem pernas.
"""
import importlib
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Euler, Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
ESPECIE, SAIDA = sys.argv[-2], sys.argv[-1]
especie = importlib.import_module(ESPECIE)
FPS = 30
NOME_COR = "Cor"
ANIM = {"ondulacao": 1.0, "erguer_cauda": 1.0, "sentar": 1.0, "corrida": "", **getattr(especie, "ANIM", {})}
CORPO = getattr(especie, "CORPO", "quadrupede")

NOS = especie.NOS
P = {nome: Vector(pos) for nome, pos, _r, _pai in NOS}
# Deslocamentos verticais das animações foram afinados numa bacia a 0,95 m (o Fumarel) ou a 1,0 m (os bípedes).
ALTURA = 1.0 if CORPO in ("mistico", "ave", "serpente") else P["bacia"].z / (0.95 if CORPO == "quadrupede" else 1.0)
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
    if ANIM["corrida"] == "avestruz":
        return b_passada_avestruz(t, 1.0)
    base = b_andar(t, 1.65, 14.0)
    base["Forearm.R"] = [(X, -75)]
    base["Forearm.L"] = [(X, -75)]
    return base


def _perna_avestruz(lado, f, amp):
    """Uma perna de pé de corredor (joelho para a frente, calcanhar alto): a coxa quase parada, a canela e o pé fazem
    a passada, e os dedos dobram ao sair do chão."""
    s, recolher = math.sin(f), max(0.0, math.sin(f + 1.4))
    return {f"Thigh.{lado}": [(X, -14 * amp * s)],
        f"Shin.{lado}": [(X, -26 * amp * s - 30 * amp * recolher)],
        f"Foot.{lado}": [(X, 55 * amp * recolher)],
        f"Toe.{lado}": [(X, -45 * amp * max(0.0, math.sin(f + 1.0)))]}


def b_passada_avestruz(t, amp):
    f = t * math.tau
    voo = abs(math.sin(f))
    return mescla(_perna_avestruz("R", f, amp), _perna_avestruz("L", f + math.pi, amp), {
        "Spine": [(X, 10 * amp)], "Chest": [(X, 4 * amp), (Z, 3 * math.sin(f))],
        "Neck": [(X, -14 * amp + 6 * amp * math.sin(2 * f))], "Head": [(X, -6 * amp * math.sin(2 * f))],
        "UpperArm.R": [(X, 25), (Y, -6)], "UpperArm.L": [(X, 25), (Y, 6)],
        "Forearm.R": [(X, -80)], "Forearm.L": [(X, -80)],
        "Hips_loc": (0, 0, (0.06 * voo - 0.03) * amp),
    }, cauda(f, 5, -4))


def b_andar_avestruz(t):
    return b_passada_avestruz(t, 0.55)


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



# --- Asas (ave e serpente) -------------------------------------------------
# As asas usam os ossos dos braços (UpperArm, Forearm, Hand), estendidos para os lados. Em torno do eixo Y do esqueleto
# (que aponta para trás), ângulo positivo sobe a asa direita e o negativo sobe a esquerda; em torno de Z, ângulo
# negativo leva a asa direita para trás e o positivo leva a esquerda para trás (asa recolhida).
def asas(fase, amp=40.0, base=10.0, recolher=0.0):
    """Batida de asas: o ombro lidera e o antebraço e a mão vêm atrasados (a ponta chicoteia)."""
    saida = {}
    for lado, sinal in (("R", 1.0), ("L", -1.0)):
        saida[f"UpperArm.{lado}"] = [(Y, sinal * (base + amp * math.sin(fase))), (Z, -sinal * recolher)]
        saida[f"Forearm.{lado}"] = [(Y, sinal * 0.5 * amp * math.sin(fase - 0.7)), (Z, -sinal * recolher * 0.6)]
        saida[f"Hand.{lado}"] = [(Y, sinal * 0.35 * amp * math.sin(fase - 1.3))]
    return saida


def pernas_recolhidas(k=1.0):
    return {"Thigh.R": [(X, 35 * k)], "Thigh.L": [(X, 35 * k)], "Shin.R": [(X, -55 * k)], "Shin.L": [(X, -55 * k)],
        "Toe.R": [(X, 40 * k)], "Toe.L": [(X, 40 * k)]}


def a_parado(t):
    # Paira batendo as asas, com as pernas recolhidas e o corpo subindo e descendo no ritmo.
    f = t * math.tau * 2
    return mescla(asas(f, 38, 12), pernas_recolhidas(), {
        "Neck": [(X, 3 * math.sin(f))], "Head": [(Z, 6 * math.sin(t * math.tau))],
        "Hips_loc": (0, 0, 0.06 * math.sin(f - 1.6)),
    }, cauda(t * math.tau, 4, 6))


def a_andar(t):
    # Plana: asas abertas quase paradas, uma batida curta por ciclo, corpo inclinado para a frente.
    f = t * math.tau
    return mescla(asas(f, 14, 6), pernas_recolhidas(), {
        "Spine": [(X, 10)], "Chest": [(Z, 4 * math.sin(f))], "Head": [(X, -8)],
        "Hips_loc": (0, 0, 0.04 * math.sin(f)),
    }, cauda(f, 5, 4))


def a_correr(t):
    # Voo rápido: batidas fortes e corpo bem inclinado.
    f = t * math.tau * 2
    return mescla(asas(f, 50, 8), pernas_recolhidas(), {
        "Spine": [(X, 22)], "Chest": [(X, 6)], "Head": [(X, -18)],
        "Hips_loc": (0, 0, 0.05 * math.sin(f - 1.6)),
    }, cauda(f, 3, -6))


def a_atacar(t):
    # Garras para a frente: abre as asas para frear e lança as pernas (0.35-0.6).
    if t < 0.35:
        k = suave(t / 0.35)
        pe, asa = k * 0.3, k
    elif t < 0.6:
        k = suave((t - 0.35) / 0.25)
        pe, asa = 0.3 + 0.7 * k, 1.0
    else:
        k = suave((t - 0.6) / 0.4)
        pe, asa = 1 - k, 1 - k
    return mescla(asas(asa * 1.4, 30, 20 * asa), {
        "Spine": [(X, -15 * asa)], "Head": [(X, 10 * asa)],
        "Thigh.R": [(X, -70 * pe)], "Thigh.L": [(X, -70 * pe)], "Shin.R": [(X, 20 * pe)], "Shin.L": [(X, 20 * pe)],
        "Toe.R": [(X, -30 * pe)], "Toe.L": [(X, -30 * pe)],
    }, cauda(0, 0, 25 * asa))


def a_conjurar(t):
    # Ergue as asas bem alto (0-0.5) e bate para a frente de uma vez (0.5-0.7), soltando o golpe.
    if t < 0.5:
        k = suave(t / 0.5)
        ergue, bate = k, 0.0
    elif t < 0.7:
        k = suave((t - 0.5) / 0.2)
        ergue, bate = 1 - k, k
    else:
        ergue, bate = 0.0, 1 - suave((t - 0.7) / 0.3)
    saida = asas(0, 0, 70 * ergue - 40 * bate, -25 * bate)
    return mescla(saida, pernas_recolhidas(), {"Spine": [(X, -10 * ergue + 15 * bate)], "Head": [(X, -10 * ergue)],
        "Hips_loc": (0, 0, 0.12 * ergue)}, cauda(0, 0, 15 * ergue))


def a_investida(t):
    # Rasante: asas recolhidas para trás, corpo esticado como uma flecha.
    p = math.sin(t * math.tau)
    return mescla(asas(0, 0, 5 + 4 * p, 65), pernas_recolhidas(), {
        "Spine": [(X, 35)], "Chest": [(X, 10)], "Neck": [(X, -20)], "Head": [(X, -15)],
        "Hips_loc": (0, 0, -0.1),
    }, cauda(t * math.tau * 2, 3, -15))


def a_salto(t):
    # Grande batida para cima: asas embaixo (0-0.3), sobe batendo (0.3-1).
    k = math.sin(t * math.pi)
    return mescla(asas(t * math.tau * 1.5 - 1.6, 55, 10), pernas_recolhidas(k), {
        "Spine": [(X, -10 * k)], "Hips_loc": (0, 0, 0.4 * k),
    }, cauda(0, 0, 10 * k))


def a_esquiva(t):
    # Gira de lado: rola o corpo inteiro com uma asa para cima e a outra para baixo.
    k = math.sin(t * math.pi)
    return mescla(asas(0, 0, 0), {
        "Hips": [(Y, 55 * k)], "UpperArm.R": [(Z, 20 * k)], "UpperArm.L": [(Z, -20 * k)],
        "Hips_loc": (0.25 * k, 0, 0),
    }, pernas_recolhidas(), cauda(0, 0, 0))


def a_cantar(t):
    # Asas abertas e erguidas, balançando devagar; a cabeça para o alto.
    f = t * math.tau
    return mescla(asas(f, 12, 45), pernas_recolhidas(), {
        "Spine": [(X, -12)], "Neck": [(X, -18)], "Head": [(X, -20), (Z, 8 * math.sin(f))],
        "Hips_loc": (0, 0, 0.05 * math.sin(f * 2)),
    }, cauda(f, 8, 20))


def a_dano(t):
    k = math.sin(t * math.pi)
    return mescla(asas(0, 0, 30 * k, -20 * k), pernas_recolhidas(), {
        "Spine": [(X, -25 * k)], "Head": [(X, 20 * k)], "Hips_loc": (0, 0.10 * k, 0.04 * k),
    }, cauda(0, 0, -20 * k))


def a_atordoado(t):
    f = t * math.tau
    return mescla(asas(f * 2, 12, -15), pernas_recolhidas(), {
        "Hips": [(Y, 10 * math.sin(f))], "Head": [(Z, 22 * math.sin(f)), (X, 15)],
        "Hips_loc": (0, 0, -0.12 + 0.03 * math.sin(f)),
    }, cauda(f, 4, -15))


def a_derrota(t):
    # Perde o voo: asas moles e cai de lado no chão.
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return mescla(asas(0, 0, -30 * k, 20 * k), {
        "Hips": [(Y, 80 * k)], "Neck": [(X, 20 * k)], "Head": [(X, 15 * k)],
        "Thigh.R": [(X, -20 * k)], "Thigh.L": [(X, 10 * k)],
        "Hips_loc": (0, 0, -P["bacia"].z * 0.75 * k),
    }, cauda(0, 0, -15 * k))


# Serpente alada: o corpo ondula em S (lado a lado e para cima e para baixo) enquanto as asas batem.
COLUNA = ("Hips", "Spine", "Chest", "Neck", "Head")


def ondular(fase, lado=12.0, cima=6.0):
    saida = {}
    for i, osso in enumerate(COLUNA):
        saida[osso] = [(Z, lado * math.sin(fase - i * 0.9)), (X, cima * math.sin(fase - i * 0.9 + 1.2))]
    for i in range(1, N_CAUDA + 1):
        saida[f"Tail{i}"] = [(Z, lado * 1.3 * math.sin(fase + i * 0.9)), (X, cima * math.sin(fase + i * 0.9 + 1.2))]
    return saida


def s_parado(t):
    f = t * math.tau
    return mescla(ondular(f, 8, 4), asas(f * 2, 32, 12), {"Hips_loc": (0, 0, 0.06 * math.sin(f * 2 - 1.6))})


def s_andar(t):
    f = t * math.tau
    return mescla(ondular(f, 14, 5), asas(f, 18, 8), {"Hips_loc": (0, 0, 0.04 * math.sin(f))})


def s_correr(t):
    f = t * math.tau
    return mescla(ondular(f * 2, 18, 6), asas(f * 2, 48, 6), {"Hips_loc": (0, 0, 0.05 * math.sin(f * 2))})


def s_atacar(t):
    # Bote: recolhe o pescoço em S (0-0.4) e dá o bote com a cabeça (0.4-0.6).
    if t < 0.4:
        k = suave(t / 0.4)
        arma, bote = k, 0.0
    elif t < 0.6:
        k = suave((t - 0.4) / 0.2)
        arma, bote = 1 - k, k
    else:
        arma, bote = 0.0, 1 - suave((t - 0.6) / 0.4)
    return mescla(asas(0, 0, 25 * arma), {
        "Chest": [(X, -25 * arma + 15 * bote)], "Neck": [(X, 40 * arma - 20 * bote)], "Head": [(X, -30 * arma + 10 * bote)],
        "Hips_loc": (0, -0.15 * bote, 0),
    }, ondular(t * math.tau, 4, 2))


def s_conjurar(t):
    k = math.sin(min(t / 0.6, 1.0) * math.pi * 0.5) if t < 0.6 else 1 - (t - 0.6) / 0.4
    return mescla(asas(0, 0, 50 * k), {"Chest": [(X, -15 * k)], "Neck": [(X, -15 * k)], "Head": [(X, 10 * k)],
        "Hips_loc": (0, 0, 0.10 * k)}, ondular(t * math.tau, 6, 3))


def s_investida(t):
    # Mergulho: asas recolhidas, corpo reto como uma lança, só a cauda ondulando.
    f = t * math.tau
    saida = mescla(asas(0, 0, 0, 65), {"Hips_loc": (0, 0, -0.08)})
    for i in range(1, N_CAUDA + 1):
        saida[f"Tail{i}"] = [(Z, 10 * math.sin(f * 2 + i * 0.9))]
    return saida


def s_salto(t):
    k = math.sin(t * math.pi)
    return mescla(asas(t * math.tau * 1.5 - 1.6, 50, 10), {"Hips_loc": (0, 0, 0.4 * k)}, ondular(t * math.tau, 8, 10))


def s_esquiva(t):
    k = math.sin(t * math.pi)
    return mescla(asas(0, 0, 0), {"Hips": [(Y, 60 * k)], "Hips_loc": (0.25 * k, 0, 0)}, ondular(0, 0, 0))


def s_cantar(t):
    f = t * math.tau
    return mescla(asas(f, 10, 45), {"Neck": [(X, -20)], "Head": [(X, -15)], "Hips_loc": (0, 0, 0.05 * math.sin(f * 2))},
        ondular(f, 10, 4))


def s_dano(t):
    k = math.sin(t * math.pi)
    return mescla(asas(0, 0, 30 * k, -20 * k), {"Chest": [(X, 20 * k)], "Neck": [(X, -25 * k)], "Hips_loc": (0, 0.1 * k, 0)},
        ondular(0, 0, 0))


def s_atordoado(t):
    f = t * math.tau
    return mescla(asas(f * 2, 10, -15), {"Head": [(Z, 25 * math.sin(f))], "Hips_loc": (0, 0, -0.12)}, ondular(f, 6, 3))


def s_derrota(t):
    k = min(t / 0.7, 1.0)
    k = 1 - (1 - k) ** 3
    return mescla(asas(0, 0, -30 * k, 20 * k), {"Hips": [(Y, 70 * k)], "Hips_loc": (0, 0, -P["bacia"].z * 0.8 * k)},
        ondular(0.5, 15 * k, 0))


if CORPO == "ave":
    ANIMACOES = [
        ("parado", 30, a_parado), ("andar", 30, a_andar), ("correr", 18, a_correr),
        ("atacar", 18, a_atacar), ("conjurar", 21, a_conjurar), ("investida", 12, a_investida),
        ("salto", 24, a_salto), ("esquiva", 9, a_esquiva), ("cantar", 36, a_cantar),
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
        ("parado", 60, b_parado), ("andar", 30, b_andar_avestruz if ANIM["corrida"] == "avestruz" else b_andar),
        ("correr", 16 if ANIM["corrida"] == "avestruz" else 18, b_correr),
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
