"""Menor z da malha deformada por clipe (para ver se a cauda pendente afunda no chão).
Uso: python _zmin.py -- <mestre.blend>"""
import sys
import bpy
bpy.ops.wm.open_mainfile(filepath=sys.argv[sys.argv.index("--") + 1])
cena = bpy.context.scene
arm = bpy.data.objects["Esqueleto"]
ob = bpy.data.collections["LOW"].objects[0]
ad = arm.animation_data
for t in ad.nla_tracks:
    t.mute = True
for acao in sorted(bpy.data.actions, key=lambda a: a.name):
    ad.action = acao
    if hasattr(ad, "action_slot") and len(acao.slots):
        ad.action_slot = acao.slots[0]
    menor, q_menor = 9, 0
    for q in range(int(acao.frame_range[0]), int(acao.frame_range[1]) + 1, 2):
        cena.frame_set(q)
        dg = bpy.context.evaluated_depsgraph_get()
        oe = ob.evaluated_get(dg)
        me = oe.to_mesh()
        z, vi = min(((ob.matrix_world @ v.co).z, v.index) for v in me.vertices)
        oe.to_mesh_clear()
        if z < menor:
            menor, q_menor = z, q
            ov = ob.data.vertices[vi]
            osso = max(ov.groups, key=lambda g: g.weight)
            osso_menor = ob.vertex_groups[osso.group].name
    print(f"zmin {acao.name:16s} {menor:+.3f} (quadro {q_menor}, {osso_menor})")
