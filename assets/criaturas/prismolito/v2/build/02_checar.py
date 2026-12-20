"""Prismolito v2, passo 2: checagem da malha final (coleção LOW) antes de exportar.

Conta triângulos (teto 12.000), arestas fora de variedade (toda aresta deve ter 2 faces: sólidos fechados),
ilhas com volume negativo (faces viradas para dentro), vértices sem peso, influências por vértice (máx. 4) e
grupos que não são ossos. Grava review/checagem.json. Sai com 1 se algo falhar.

Uso: python 02_checar.py -- <mestre.blend> <saida.json>
"""
import json
import sys

import bpy
import bmesh

mestre, saida = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.open_mainfile(filepath=mestre)
corpo = next(o for o in bpy.data.collections["LOW"].objects if o.type == "MESH")
arm = bpy.data.objects["Esqueleto"]
me = corpo.data
ossos = {b.name for b in arm.data.bones}
tris = sum(len(p.vertices) - 2 for p in me.polygons)

bm = bmesh.new()
bm.from_mesh(me)
fora_variedade = sum(1 for e in bm.edges if len(e.link_faces) != 2)
# Ilhas: volume com sinal (positivo = normais para fora).
bm.faces.ensure_lookup_table()
visto, ilhas_neg, n_ilhas = set(), [], 0
for f0 in bm.faces:
    if f0.index in visto:
        continue
    n_ilhas += 1
    pilha, vol = [f0], 0.0
    while pilha:
        f = pilha.pop()
        if f.index in visto:
            continue
        visto.add(f.index)
        vs = [v.co for v in f.verts]
        for i in range(1, len(vs) - 1):
            vol += vs[0].dot(vs[i].cross(vs[i + 1])) / 6.0
        for e in f.edges:
            for g in e.link_faces:
                if g.index not in visto:
                    pilha.append(g)
    if vol <= 0:
        ilhas_neg.append((f0.index, vol))
bm.free()

gnome = {g.index: g.name for g in corpo.vertex_groups}
sem_peso = sum(1 for v in me.vertices if not any(g.weight > 1e-4 for g in v.groups))
max_inf = max(sum(1 for g in v.groups if g.weight > 1e-4) for v in me.vertices)
estranhos = sorted(set(gnome.values()) - ossos)
usados = sorted({gnome[g.group] for v in me.vertices for g in v.groups if g.weight > 1e-4})
r = {"triangulos": tris, "vertices": len(me.vertices), "ilhas": n_ilhas, "arestas_fora_de_variedade": fora_variedade,
     "ilhas_viradas": len(ilhas_neg), "sem_peso": sem_peso, "max_influencias": max_inf,
     "grupos_estranhos": estranhos, "ossos_usados": usados}
ok = tris <= 12000 and fora_variedade == 0 and not ilhas_neg and sem_peso == 0 and max_inf <= 4 and not estranhos
r["ok"] = ok
json.dump(r, open(saida, "w"), indent=1, ensure_ascii=False)
print("checagem", json.dumps(r, ensure_ascii=False))
sys.exit(0 if ok else 1)
