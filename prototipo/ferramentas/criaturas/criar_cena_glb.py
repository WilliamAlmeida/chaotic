"""
Escreve a cena de uma criatura com modelo GLB (raiz ModeloGlb) e marca os clipes de loop no .import.

Uso (Python do Windows ou do WSL, sem Blender), a partir de prototipo/:
    python ferramentas/criaturas/criar_cena_glb.py <id> [--corpo bipede] [--escala 0.88] [--distancia 1.0] [--altura 1.0]
    python ferramentas/criaturas/criar_cena_glb.py <id> --so-arvore   (GLB regerado com clipes novos; cena já existe)

Gera cenas/monstros/<id>.tscn com:
  - a malha modelos/<id>/<id>.glb girada 180° (a frente do GLB é +Z; a do jogo é -Z) e na escala pedida;
  - a AnimationTree que o ModeloGlb espera (Transition "estado" com os 12 clipes base, mais os clipes próprios de
    habilidade que o GLB tiver, e TimeScale "velocidade");
  - os encaixes do equipamento (BoneAttachment3D nas mãos, ou nos ombros de um quadrúpede, e no peito, com um
    Marker3D cada).
A posição dos encaixes depende do esqueleto: ajuste-a depois com ferramentas/criaturas/ajustar_encaixes.tscn.
O .import do GLB precisa existir (rode `godot --headless --path . --import` antes) para os loops serem marcados.
"""
import argparse
import io
import json
import os
import struct

CLIPES_BASE = ["parado", "andar", "correr", "atacar", "conjurar", "investida", "salto", "esquiva", "cantar", "dano",
    "atordoado", "derrota"]
# Clipes de vida (animacoes_vida.py): entram na árvore logo depois dos base, quando o GLB os tem.
CLIPES_VIDA = ["recuo", "vitoria", "espera_olhar", "espera_sacudir"]
LOOPS = ["parado", "andar", "correr", "cantar", "atordoado", "investida", "vitoria"]
# Os quadrúpedes não têm mãos: o equipamento de mão vai nos ombros. Nos bípedes, vai nas mãos.
ENCAIXES = {
    "quadrupede": [("OssoMaoDir", "EncaixeMaoDir", "UpperArm.R"), ("OssoMaoEsq", "EncaixeMaoEsq", "UpperArm.L"),
        ("OssoPeito", "EncaixePeito", "Chest")],
    "bipede": [("OssoMaoDir", "EncaixeMaoDir", "Hand.R"), ("OssoMaoEsq", "EncaixeMaoEsq", "Hand.L"),
        ("OssoPeito", "EncaixePeito", "Chest")],
    "raptor": [("OssoMaoDir", "EncaixeMaoDir", "UpperArm.R"), ("OssoMaoEsq", "EncaixeMaoEsq", "UpperArm.L"),
        ("OssoPeito", "EncaixePeito", "Chest")],
    "gorila": [("OssoMaoDir", "EncaixeMaoDir", "UpperArm.R"), ("OssoMaoEsq", "EncaixeMaoEsq", "UpperArm.L"),
        ("OssoPeito", "EncaixePeito", "Chest")],
    "ave": [("OssoMaoDir", "EncaixeMaoDir", "UpperArm.R"), ("OssoMaoEsq", "EncaixeMaoEsq", "UpperArm.L"),
        ("OssoPeito", "EncaixePeito", "Chest")],
    "serpente": [("OssoMaoDir", "EncaixeMaoDir", "UpperArm.R"), ("OssoMaoEsq", "EncaixeMaoEsq", "UpperArm.L"),
        ("OssoPeito", "EncaixePeito", "Chest")],
    "mistico": [("OssoMaoDir", "EncaixeMaoDir", "Hand.R"), ("OssoMaoEsq", "EncaixeMaoEsq", "Hand.L"),
        ("OssoPeito", "EncaixePeito", "Chest")],
}


def clipes_do_glb(caminho):
    """Nomes das animações de um GLB (lidos do bloco JSON), para a árvore incluir os clipes próprios de habilidade."""
    with open(caminho, "rb") as arquivo:
        arquivo.seek(12)
        tamanho, _tipo = struct.unpack("<II", arquivo.read(8))
        dados = json.loads(arquivo.read(tamanho))
    return [a["name"] for a in dados.get("animations", [])]


def cena(id_, escala, distancia, altura, corpo="quadrupede"):
    do_glb = clipes_do_glb(f"modelos/{id_}/{id_}.glb")
    vida = [n for n in CLIPES_VIDA if n in do_glb]
    extras = sorted(n for n in do_glb if n not in CLIPES_BASE and n not in CLIPES_VIDA)
    CLIPES = CLIPES_BASE + vida + extras
    nome = id_.capitalize()
    t = ('[gd_scene format=3]\n\n'
        '[ext_resource type="Script" path="res://scripts/modelos/modelo_glb.gd" id="1_glb"]\n'
        f'[ext_resource type="PackedScene" path="res://modelos/{id_}/{id_}.glb" id="2_malha"]\n\n')
    for c in CLIPES:
        t += f'[sub_resource type="AnimationNodeAnimation" id="Anim_{c}"]\nanimation = &"{c}"\n\n'
    t += '[sub_resource type="AnimationNodeTransition" id="Transicao_estado"]\nxfade_time = 0.12\nallow_transition_to_self = true\n'
    for i, c in enumerate(CLIPES):
        t += (f'input_{i}/name = "{c}"\ninput_{i}/auto_advance = false\ninput_{i}/break_loop_at_end = false\n'
            f'input_{i}/reset = true\n')
    t += f'\n[sub_resource type="AnimationNodeTimeScale" id="Escala_velocidade"]\n\n[sub_resource type="AnimationNodeBlendTree" id="Arvore_{id_}"]\n'
    for i, c in enumerate(CLIPES):
        t += f'nodes/{c}/node = SubResource("Anim_{c}")\nnodes/{c}/position = Vector2(0, {i * 120})\n'
    t += ('nodes/estado/node = SubResource("Transicao_estado")\nnodes/estado/position = Vector2(400, 300)\n'
        'nodes/velocidade/node = SubResource("Escala_velocidade")\nnodes/velocidade/position = Vector2(650, 300)\n')
    conexoes = ['&"output", 0, &"velocidade"'] + [f'&"estado", {i}, &"{c}"' for i, c in enumerate(CLIPES)]
    conexoes.append('&"velocidade", 0, &"estado"')
    t += 'node_connections = [' + ", ".join(conexoes) + ']\n\n'
    t += (f'[node name="{nome}" type="Node3D" node_paths=PackedStringArray("arvore", "animacoes", "encaixe_mao_dir", '
        '"encaixe_mao_esq", "encaixe_peito")]\n'
        'script = ExtResource("1_glb")\n'
        'arvore = NodePath("Animacoes")\n'
        'animacoes = NodePath("Malha/AnimationPlayer")\n'
        'encaixe_mao_dir = NodePath("Malha/Esqueleto/Skeleton3D/OssoMaoDir/EncaixeMaoDir")\n'
        'encaixe_mao_esq = NodePath("Malha/Esqueleto/Skeleton3D/OssoMaoEsq/EncaixeMaoEsq")\n'
        'encaixe_peito = NodePath("Malha/Esqueleto/Skeleton3D/OssoPeito/EncaixePeito")\n'
        f'distancia_retrato = {distancia}\naltura_retrato = {altura}\n\n'
        '[node name="Malha" parent="." instance=ExtResource("2_malha")]\n'
        f'transform = Transform3D(-{escala}, 0, 0, 0, {escala}, 0, 0, 0, -{escala}, 0, 0, 0)\n\n')
    for osso, encaixe, nome_osso in ENCAIXES[corpo]:
        t += (f'[node name="{osso}" type="BoneAttachment3D" parent="Malha/Esqueleto/Skeleton3D"]\n'
            f'bone_name = "{nome_osso}"\n\n'
            f'[node name="{encaixe}" type="Marker3D" parent="Malha/Esqueleto/Skeleton3D/{osso}"]\n\n')
    t += ('[node name="Animacoes" type="AnimationTree" parent="."]\n'
        f'tree_root = SubResource("Arvore_{id_}")\n'
        'anim_player = NodePath("../Malha/AnimationPlayer")\n\n'
        '[editable path="Malha"]\n')
    return t


def atualizar_arvore(id_, destino):
    """Reescreve só a AnimationTree de uma cena que já existe (clipes novos do GLB), mantendo os nós como estão:
    escala da malha, retrato e as posições dos encaixes afinadas com ajustar_encaixes.tscn."""
    antiga = io.open(destino, encoding="utf-8").read()
    corte = antiga.index("[node name=")
    nova = cena(id_, 1.0, 1.0, 1.0)
    io.open(destino, "w", encoding="utf-8", newline="\n").write(nova[:nova.index("[node name=")] + antiga[corte:])


def marcar_loops(caminho):
    s = io.open(caminho, encoding="utf-8").read()
    if '"animations"' in s:
        # Já marcado: acrescenta só os loops que faltam (clipes novos).
        faltam = [n for n in LOOPS if f'"{n}": {{' not in s]
        if not faltam:
            return False
        bloco = "".join(f'"{n}": {{\n"settings/loop_mode": 1\n}},\n' for n in faltam)
        s = s.replace('"animations": {\n', '"animations": {\n' + bloco, 1)
        io.open(caminho, "w", encoding="utf-8", newline="\n").write(s)
        return True
    bloco = ('_subresources={\n"animations": {\n'
        + ",\n".join(f'"{n}": {{\n"settings/loop_mode": 1\n}}' for n in LOOPS) + "\n}\n}")
    if "_subresources={}" not in s:
        raise SystemExit(f"{caminho}: _subresources já tem conteúdo; marque os loops à mão")
    io.open(caminho, "w", encoding="utf-8", newline="\n").write(s.replace("_subresources={}", bloco))
    return True


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("id")
    ap.add_argument("--corpo", choices=sorted(ENCAIXES), default="quadrupede")
    ap.add_argument("--escala", type=float, default=0.88)
    ap.add_argument("--distancia", type=float, default=1.0)
    ap.add_argument("--altura", type=float, default=1.0)
    ap.add_argument("--so-arvore", action="store_true",
        help="cena já existe: refaz só a AnimationTree (clipes novos) e mantém nós, escala e encaixes")
    a = ap.parse_args()
    destino = f"cenas/monstros/{a.id}.tscn"
    if a.so_arvore:
        atualizar_arvore(a.id, destino)
    else:
        io.open(destino, "w", encoding="utf-8", newline="\n").write(cena(a.id, a.escala, a.distancia, a.altura, a.corpo))
    print("cena:", destino)
    importar = f"modelos/{a.id}/{a.id}.glb.import"
    if os.path.exists(importar):
        print("loops marcados:" if marcar_loops(importar) else "loops já marcados:", importar)
    else:
        print("aviso: falta", importar, "(rode o import do Godot e chame de novo)")
