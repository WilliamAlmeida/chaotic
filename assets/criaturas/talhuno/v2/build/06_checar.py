"""Talhuno v2, checagem da malha final "Talhuno" (coleção LOW).

Por peça (atributo "peca") e por ilha: arestas abertas ou com mais de 2 faces, faces de área zero, normais para fora
(volume com sinal de cada ilha fechada > 0). Pesos: todo vértice com exatamente um osso e peso 1,0 (pedra rígida).
Orçamento: triângulos <= 12.000. Sai com 1 se algo falhar.

Uso: python 06_checar.py -- <talhuno_v2.blend>
"""
import sys
from collections import defaultdict

import bpy
import bmesh

mestre = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.open_mainfile(filepath=mestre)
corpo = next(o for o in bpy.data.collections["LOW"].objects if o.type == "MESH")
me = corpo.data
nomes = corpo["pecas"].split(",")
erros = []

tris = sum(len(p.vertices) - 2 for p in me.polygons)
if tris > 12000:
    erros.append(f"triângulos demais: {tris}")

bm = bmesh.new()
bm.from_mesh(me)
camada = bm.verts.layers.int["peca"]
for e in bm.edges:
    if len(e.link_faces) != 2:
        erros.append(f"aresta com {len(e.link_faces)} faces na peça {nomes[e.verts[0][camada]]}")
for f in bm.faces:
    if f.calc_area() < 1e-9:
        erros.append(f"face de área zero na peça {nomes[f.verts[0][camada]]}")
# Ilhas (faces ligadas por aresta) e volume com sinal de cada uma.
visto = set()
ilhas = 0
viradas = []
for f0 in bm.faces:
    if f0.index in visto:
        continue
    pilha, ilha = [f0], []
    visto.add(f0.index)
    while pilha:
        f = pilha.pop()
        ilha.append(f)
        for e in f.edges:
            for g in e.link_faces:
                if g.index not in visto:
                    visto.add(g.index)
                    pilha.append(g)
    ilhas += 1
    vol = 0.0
    for f in ilha:
        vs = [v.co for v in f.verts]
        for i in range(1, len(vs) - 1):
            vol += vs[0].dot(vs[i].cross(vs[i + 1])) / 6.0
    if vol <= 0:
        viradas.append((nomes[ilha[0].verts[0][camada]], round(vol, 6)))
if viradas:
    erros.append(f"ilhas com normais para dentro: {viradas}")
soltos = [v.index for v in bm.verts if not v.link_faces]
if soltos:
    erros.append(f"{len(soltos)} vértices soltos")
bm.free()

# Pesos.
grupos = {g.index: g.name for g in corpo.vertex_groups}
ruins = defaultdict(int)
for v in me.vertices:
    ws = [(grupos[g.group], g.weight) for g in v.groups if g.weight > 1e-6]
    if len(ws) != 1 or abs(ws[0][1] - 1.0) > 1e-6:
        ruins[nomes[me.attributes["peca"].data[v.index].value]] += 1
if ruins:
    erros.append(f"vértices sem peso único 1,0: {dict(ruins)}")
arm = bpy.data.objects["Esqueleto"]
if corpo.parent is not arm or not any(m.type == "ARMATURE" and m.object is arm for m in corpo.modifiers):
    erros.append("malha não está presa ao Esqueleto")

print(f"peças: {len(nomes)}  ilhas: {ilhas}  vértices: {len(me.vertices)}  triângulos: {tris}")
for e in erros[:30]:
    print("ERRO", e)
print("RESULTADO", "OK" if not erros else f"{len(erros)} ERROS")
sys.exit(1 if erros else 0)
