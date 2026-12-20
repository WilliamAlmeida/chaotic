"""Fase 1: arquivo-mestre. Importa o GLB atual (esqueleto + 18 animações), apaga a malha antiga e organiza as coleções.

Uso: python 02_base.py -- <glb_antigo> <master.blend>
A cena fica a 30 quadros/s ANTES de importar, para os clipes caírem em quadros inteiros (o GLB foi gerado a 30 q/s).
"""
import sys
import bpy

glb, saida = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
cena.render.fps = 30
cena.render.fps_base = 1.0
bpy.ops.import_scene.gltf(filepath=glb)

arm = bpy.data.objects["Esqueleto"]
for ob in list(bpy.data.objects):
    if ob.type == "MESH":
        bpy.data.objects.remove(ob)  # malha antiga e o Icosphere de exibição dos ossos
for me in list(bpy.data.meshes):
    if me.users == 0:
        bpy.data.meshes.remove(me)
for b in arm.pose.bones:
    b.custom_shape = None

def colecao(nome):
    c = bpy.data.collections.get(nome) or bpy.data.collections.new(nome)
    if c.name not in cena.collection.children:
        cena.collection.children.link(c)
    return c

rig = colecao("RIG_DEF")
for c in arm.users_collection:
    c.objects.unlink(arm)
rig.objects.link(arm)
for nome in ("PECAS", "LOW", "REF"):
    colecao(nome)
# Pose de descanso sem ação ativa (as ações ficam nas trilhas NLA, uma por clipe, como no GLB).
arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.rotation_quaternion = (1, 0, 0, 0)
    pb.location = (0, 0, 0)
    pb.scale = (1, 1, 1)
for a in bpy.data.actions:
    a.use_fake_user = True
# O importador põe cada faixa NLA no quadro 1; o gerador antigo as punha no 0 (o clipe começa em t = 0 no GLB).
for t in arm.animation_data.nla_tracks:
    for s in t.strips:
        s.frame_start_ui = 0.0
print("ossos:", len(arm.data.bones), "ações:", sorted((a.name, round(a.frame_range[1] - a.frame_range[0], 2)) for a in bpy.data.actions))
print("trilhas:", [(t.name, [(s.frame_start, s.frame_end) for s in t.strips]) for t in arm.animation_data.nla_tracks])
bpy.ops.wm.save_as_mainfile(filepath=saida)
print("salvo", saida)
