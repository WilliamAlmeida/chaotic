import sys, bpy
bpy.ops.wm.open_mainfile(filepath=sys.argv[sys.argv.index("--") + 1])
arm = bpy.data.objects["Esqueleto"]
for b in arm.data.bones:
    m = b.matrix_local.to_3x3()
    print(f"{b.name:11s} X={tuple(round(v,2) for v in m.col[0])} Y={tuple(round(v,2) for v in m.col[1])} Z={tuple(round(v,2) for v in m.col[2])}")
