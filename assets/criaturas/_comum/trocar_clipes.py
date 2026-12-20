"""Troca as animações de um GLB do jogo pelas de um GLB "portador de clipes", sem mexer na malha, nos pesos, na
textura nem no esqueleto do modelo do jogo.

O portador é o GLB que o gerador antigo (prototipo/ferramentas/criaturas/gerar_criatura.py) cospe a partir do arquivo
da espécie (<id>.py: CLIPES, CLIPES_BASE): malha velha + os 18 clipes (e os clipes novos). Os dois têm o mesmo
esqueleto (mesmos nomes de ossos e mesma pose de descanso, o contrato do glb_comparar), então as chaves de rotação
servem direto. Exceção: espécie cujo modelo novo mudou o descanso de alguns ossos (Cinzalar, Tail1..Tail9): as
chaves continuam relativas ao descanso, e o clipe só fica certo se foi escrito pensando no descanso novo.

Uso: python trocar_clipes.py -- <jogo.glb> <portador.glb> <saida.glb> [clipe,clipe,...]
Com a lista, só esses clipes são trocados (ou acrescentados); os outros continuam os do jogo. Use SEMPRE a lista
quando o modelo do jogo tem clipes corrigidos à mão que o arquivo da espécie não tem (ex.: Fumarel v3: atacar,
correr e clipe_001 com slerp; veja review/comparacao_glb.txt da criatura). Sem lista, troca todos.
Depois: glb_comparar.py <portador.glb> <saida.glb> (mesmos clipes e durações) e, no Godot, --import e
criar_cena_glb.py <id> --so-arvore se entrou clipe novo.
"""
import sys
import bpy

args = sys.argv[sys.argv.index("--") + 1:]
jogo, portador, saida = args[:3]
so = set(filter(None, args[3].split(","))) if len(args) > 3 else None
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
cena.render.fps = 30
cena.render.fps_base = 1.0


# 1. Portador: guarda as ações (renomeadas) e apaga os objetos.
bpy.ops.import_scene.gltf(filepath=portador)
arm_p = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
novas = {}
for t in arm_p.animation_data.nla_tracks:
    for s in t.strips:
        if s.action:
            nome = t.name
            s.action.name = "__novo__" + nome
            s.action.use_fake_user = True
            novas[nome] = s.action
for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob)
# Sem os dados da malha velha, a malha do jogo volta com o nome dela (sem ".001").
for colecao in (bpy.data.meshes, bpy.data.materials, bpy.data.armatures, bpy.data.images):
    for dado in list(colecao):
        if dado.users == 0:
            colecao.remove(dado)
if so is not None:
    faltam = so - set(novas)
    assert not faltam, f"clipes pedidos que o portador não tem: {sorted(faltam)}"
    for nome in list(novas):
        if nome not in so:
            bpy.data.actions.remove(novas.pop(nome))
print("clipes trocados:", sorted(novas))

# 2. Modelo do jogo: tira as trilhas e ações antigas e põe as novas, uma trilha por clipe começando no quadro 0.
bpy.ops.import_scene.gltf(filepath=jogo)
arm = bpy.data.objects["Esqueleto"]
arm.animation_data.action = None
for t in list(arm.animation_data.nla_tracks):
    if t.name in novas:
        acoes = [s.action for s in t.strips if s.action]
        arm.animation_data.nla_tracks.remove(t)
        for a in acoes:
            bpy.data.actions.remove(a)
for nome in sorted(novas):
    acao = novas[nome]
    acao.name = nome
    trilha = arm.animation_data.nla_tracks.new()
    trilha.name = nome
    faixa = trilha.strips.new(nome, 0, acao)
    faixa.frame_start_ui = 0.0
# O importador põe cada faixa no quadro 1; o gerador as punha no 0 (senão os clipes mantidos ganham 1 quadro).
for t in arm.animation_data.nla_tracks:
    for faixa in t.strips:
        faixa.frame_start_ui = 0.0
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
    pb.scale = (1, 1, 1)

# 3. Exporta como o exportar.py (mesmas opções do gerador): esqueleto + malhas do modelo do jogo.
bpy.ops.object.select_all(action="DESELECT")
for ob in bpy.data.objects:
    if ob.type in ("ARMATURE", "MESH") and not ob.name.startswith("Icosphere"):
        ob.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(
    filepath=saida,
    export_format="GLB",
    use_selection=True,
    export_skins=True,
    export_animations=True,
    export_animation_mode="NLA_TRACKS",
    export_vertex_color="ACTIVE",
    export_all_vertex_colors=False,
    export_yup=True,
    export_texcoords=True,
    export_normals=True,
    export_materials="EXPORT",
)
print("exportado:", saida)
