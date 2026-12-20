"""Inspeciona o GLB antigo: ossos (nome, pai, cabeça, ponta), ações (nome, quadros), malha."""
import sys, bpy
caminho = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
print("bpy", bpy.app.version_string)
bpy.ops.import_scene.gltf(filepath=caminho)
for ob in bpy.data.objects:
    print("OBJ", ob.name, ob.type, tuple(round(v,3) for v in ob.location), tuple(round(v,3) for v in ob.rotation_euler), tuple(round(v,3) for v in ob.scale), "pai", ob.parent.name if ob.parent else None)
    if ob.type == "MESH":
        me = ob.data
        print("  verts", len(me.vertices), "tris", sum(len(p.vertices)-2 for p in me.polygons), "attrs", [(a.name, a.data_type, a.domain) for a in me.color_attributes], "uv", [u.name for u in me.uv_layers], "mats", [m.name for m in me.materials])
        zs=[v.co.z for v in me.vertices]
        print("  vgroups", [g.name for g in ob.vertex_groups])
        import mathutils
        bb=[ob.matrix_world @ mathutils.Vector(c) for c in ob.bound_box]
        print("  bbox min", [round(min(b[i] for b in bb),3) for i in range(3)], "max", [round(max(b[i] for b in bb),3) for i in range(3)])
    if ob.type == "ARMATURE":
        for b in ob.data.bones:
            print("  BONE", b.name, "pai", b.parent.name if b.parent else None, "head", tuple(round(v,3) for v in b.head_local), "tail", tuple(round(v,3) for v in b.tail_local))
for a in bpy.data.actions:
    print("ACTION", a.name, tuple(a.frame_range))
ob=[o for o in bpy.data.objects if o.type=="ARMATURE"][0]
if ob.animation_data:
    print("NLA", [(t.name, [(s.name, s.action.name if s.action else None, s.frame_start, s.frame_end) for s in t.strips]) for t in ob.animation_data.nla_tracks])
