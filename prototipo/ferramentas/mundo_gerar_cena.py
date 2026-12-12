"""Gera prototipo/cenas/mundo/teralume.tscn: a raiz do mundo de Teralume (MundoTeralume), os 5 Nós, as criaturas com
os pontos de rotina de cada uma e a HUD de exploração. A cena guarda só x e z: o MundoTeralume põe tudo na altura
do chão ao carregar. O relevo, o cenário e o clima são montados por código (TerrenoTeralume, CenarioTeralume,
ClimaTeralume); a navegação é pré-assada por ferramentas/mundo_gerar_terreno.tscn.

Rodar de prototipo/ (ou de qualquer pasta):  python ferramentas/mundo_gerar_cena.py
Depois: godot --headless --path prototipo --import  e  godot --headless --path prototipo res://ferramentas/mundo_gerar_terreno.tscn
Fonte das quantidades e regiões: design/conteudo/mundo-de-teralume.md, "Criaturas por região".
"""
import math
import os

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
SAIDA = os.path.join(RAIZ, "cenas", "mundo", "teralume.tscn")

# Nós: id, nome, (x, z). A frente do portal olha para fora do centro (a do central olha para o Norte).
NOS = [
    ("central", "Portal da Clareira", (0.0, 9.0)),
    ("cinzas", "Portal das Cinzas", (6.0, -96.0)),
    ("mares", "Portal das Marés", (-8.0, 100.0)),
    ("rocha", "Portal da Rocha", (-90.0, 21.0)),
    ("dunas", "Portal das Dunas", (100.0, -6.0)),
]


def eixo_canion(x):
    return 7.0 * math.sin((x + 82.0) / 21.0)


# Criaturas: nome do nó, espécie, posição (x, z) e pontos de rotina (o primeiro é a origem). Tanques e
# territoriais mais fundo na região; ariscas nas bordas (perto das faixas); visitantes do Bosque perto da Clareira.
CRIATURAS = [
    # Bosque Sussurrante (visitantes, perto da chegada para o primeiro scan).
    ("Bosque_Fumarel", "fumarel", [(12, -15), (20, -8), (7, -24), (16, -26)]),
    ("Bosque_Craguil", "craguil", [(-17, -5), (-25, 4), (-11, -14), (-20, -12)]),
    ("Bosque_Velamar", "velamar", [(16, 28), (22, 33), (12, 34), (20, 24)]),
    # Encostas de Cinza.
    ("Cinzas_Fumarel1", "fumarel", [(-30, -78), (-42, -86), (-22, -90)]),
    ("Cinzas_Fumarel2", "fumarel", [(34, -84), (46, -92), (26, -98)]),
    ("Cinzas_Cindravil1", "cindravil", [(-62, -100), (-70, -90), (-55, -110)]),
    ("Cinzas_Cindravil2", "cindravil", [(66, -98), (74, -88), (60, -108)]),
    ("Cinzas_Braseonte", "braseonte", [(24, -147), (34, -151), (14, -154)]),
    ("Cinzas_Pirocanto", "pirocanto", [(22, -116), (12, -108), (32, -122)]),
    ("Cinzas_Cinzalar1", "cinzalar", [(52, -116), (60, -126), (44, -106)]),
    ("Cinzas_Cinzalar2", "cinzalar", [(-46, -146), (-34, -152), (-56, -136)]),
    # Costa das Marés.
    ("Mares_Velamar1", "velamar", [(-30, 122), (-18, 128), (-40, 130)]),
    ("Mares_Velamar2", "velamar", [(40, 126), (28, 132), (50, 120)]),
    ("Mares_Abissarca", "abissarca", [(30, 104), (27, 100), (34, 107)]),
    ("Mares_Nacarim1", "nacarim", [(-60, 92), (-68, 102), (-52, 104)]),
    ("Mares_Nacarim2", "nacarim", [(64, 84), (70, 96), (56, 92)]),
    # Colmeia de Rocha (o Talhuno no fundo do cânion).
    ("Rocha_Craguil1", "craguil", [(-80, -30), (-92, -40), (-72, -44)]),
    ("Rocha_Craguil2", "craguil", [(-110, 46), (-120, 36), (-100, 58)]),
    ("Rocha_Talhuno", "talhuno", [(-126, eixo_canion(-126)), (-114, eixo_canion(-114)), (-138, eixo_canion(-138))]),
    ("Rocha_Prismolito1", "prismolito", [(-118, -50), (-130, -40), (-108, -62)]),
    ("Rocha_Prismolito2", "prismolito", [(-136, 34), (-126, 46), (-144, 22)]),
    # Mar de Dunas.
    ("Dunas_Sirocal1", "sirocal", [(78, -56), (88, -46), (70, -66)]),
    ("Dunas_Sirocal2", "sirocal", [(80, 58), (90, 50), (72, 68)]),
    ("Dunas_Dunamonte", "dunamonte", [(140, 6), (132, -8), (146, 18)]),
    ("Dunas_Miralume1", "miralume", [(112, -40), (122, -30), (104, -50)]),
    ("Dunas_Miralume2", "miralume", [(118, 40), (108, 30), (128, 48)]),
    ("Dunas_Aerisca1", "aerisca", [(96, 30), (108, 18), (88, 40)]),
    ("Dunas_Aerisca2", "aerisca", [(126, -18), (136, -30), (118, -6)]),
    # Anciãs dos segredos (design/conteudo/mundo-de-teralume.md, "Segredos"; SegredosTeralume): no fim da lista para
    # não mudar a semente das outras. A da ilhota fica no topo dela; o da Fenda, na câmara de basalto.
    ("Mares_Abissarca_Ancia", "abissarca", [(-78, 112.5), (-76, 114), (-80, 111)], True),
    ("Cinzas_Braseonte_Ancio", "braseonte", [(0, -138), (2.5, -135), (-2.5, -140)], True),
]


def num(x):
    s = f"{x:.4f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def transform_yaw(yaw, x, y, z):
    c, s = math.cos(yaw), math.sin(yaw)
    return f"Transform3D({num(c)}, 0, {num(s)}, 0, 1, 0, {num(-s)}, 0, {num(c)}, {num(x)}, {num(y)}, {num(z)})"


def pos(x, z):
    return f"Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {num(x)}, 0, {num(z)})"


def main():
    especies = sorted({c[1] for c in CRIATURAS})
    ext = [
        ('Script', 'res://scripts/mundo/mundo_teralume.gd', 'sc_mundo'),
        ('PackedScene', 'res://cenas/mundo/explorador.tscn', 'cn_explorador'),
        ('PackedScene', 'res://cenas/camera_orbita.tscn', 'cn_camera'),
        ('PackedScene', 'res://cenas/ui/reticulo.tscn', 'cn_reticulo'),
        ('PackedScene', 'res://cenas/mundo/criatura.tscn', 'cn_criatura'),
        ('Script', 'res://scripts/mundo/agendador_ia.gd', 'sc_agendador'),
        ('PackedScene', 'res://cenas/ui/barra_scan.tscn', 'cn_barra'),
        ('Script', 'res://scripts/ui/hud_exploracao.gd', 'sc_hud'),
        ('Script', 'res://scripts/ui/guia_objetivos.gd', 'sc_guia'),
        ('Script', 'res://scripts/mundo/terreno_teralume.gd', 'sc_terreno'),
        ('Script', 'res://scripts/mundo/cenario_teralume.gd', 'sc_cenario'),
        ('Script', 'res://scripts/mundo/clima_teralume.gd', 'sc_clima'),
        ('PackedScene', 'res://cenas/mundo/no_teralume.tscn', 'cn_no'),
        ('Script', 'res://scripts/mundo/travessia_teralume.gd', 'sc_travessia'),
        ('Script', 'res://scripts/mundo/ecos.gd', 'sc_ecos'),
    ]
    for e in especies:
        ext.append(('Resource', f'res://dados/monstros/{e}.tres', f'mo_{e}'))
    L = ["[gd_scene format=3]", ""]
    for tipo, caminho, ident in ext:
        L.append(f'[ext_resource type="{tipo}" path="{caminho}" id="{ident}"]')
    L += ["", '[sub_resource type="ProceduralSkyMaterial" id="ceu_material"]',
          "sky_top_color = Color(0.2, 0.46, 0.72, 1)", "sky_horizon_color = Color(0.78, 0.9, 0.82, 1)",
          "sky_curve = 0.12", "ground_bottom_color = Color(0.12, 0.18, 0.11, 1)",
          "ground_horizon_color = Color(0.78, 0.9, 0.82, 1)", "sun_angle_max = 18.0", "",
          '[sub_resource type="Sky" id="ceu"]', 'sky_material = SubResource("ceu_material")', "",
          '[sub_resource type="Environment" id="ambiente"]', "background_mode = 2", 'sky = SubResource("ceu")',
          "ambient_light_source = 2", "ambient_light_color = Color(0.62, 0.78, 0.68, 1)",
          "ambient_light_energy = 0.55", "tonemap_mode = 2", "glow_enabled = true", "glow_intensity = 0.55",
          "glow_bloom = 0.03", "fog_enabled = true", "fog_light_color = Color(0.72, 0.87, 0.78, 1)",
          "fog_density = 0.0026", "fog_sky_affect = 0.2", "fog_height = 1.5", "fog_height_density = 0.12", "",
          '[sub_resource type="NavigationMesh" id="navmesh"]', "geometry_parsed_geometry_type = 1",
          "geometry_collision_mask = 9", "geometry_source_geometry_mode = 1",
          'geometry_source_group_name = &"navegacao_fonte"', "agent_radius = 0.75", "agent_max_climb = 0.5",
          "agent_max_slope = 38.0", "region_min_size = 8.0", ""]
    L += ['[node name="Teralume" type="Node3D"]', 'script = ExtResource("sc_mundo")', 'id_regiao = &"teralume"', ""]
    L += ['[node name="Ambiente" type="WorldEnvironment" parent="."]', 'environment = SubResource("ambiente")', ""]
    L += ['[node name="Sol" type="DirectionalLight3D" parent="."]',
          "transform = Transform3D(0.5736, 0.6275, -0.5265, 0, 0.6428, 0.766, 0.8192, -0.4394, 0.3687, 0, 30, 0)",
          "light_color = Color(1, 0.95, 0.8, 1)", "light_energy = 1.15", "shadow_enabled = true",
          "directional_shadow_max_distance = 45.0", ""]
    L += ['[node name="Cenario" type="Node3D" parent="." groups=["navegacao_fonte"]]', ""]
    L += ['[node name="Terreno" type="StaticBody3D" parent="Cenario"]', 'script = ExtResource("sc_terreno")', ""]
    L += ['[node name="Enfeites" type="Node3D" parent="Cenario"]', 'script = ExtResource("sc_cenario")', ""]
    L += ['[node name="Nos" type="Node3D" parent="Cenario"]', ""]
    for ident, nome, (x, z) in NOS:
        if ident == "central":
            yaw = math.pi
        else:
            d = math.hypot(x, z)
            yaw = math.atan2(x / d, z / d)
        L += [f'[node name="{ident}" parent="Cenario/Nos" instance=ExtResource("cn_no")]',
              f"transform = {transform_yaw(yaw, x, 0, z)}", f'id_no = &"{ident}"', f'nome = "{nome}"', ""]
    # Bloqueios de travessia (Grota Velha): montados por código; entram na navegação assada (navegacao_fonte).
    L += ['[node name="Travessia" type="Node3D" parent="." groups=["navegacao_fonte"]]',
          'script = ExtResource("sc_travessia")', ""]
    L += ['[node name="Navegacao" type="NavigationRegion3D" parent="."]', 'navigation_mesh = SubResource("navmesh")',
          "navigation_layers = 3", ""]
    L += ['[node name="Spawns" type="Node3D" parent="."]', ""]
    L += ['[node name="PontosInteresse" type="Node3D" parent="."]', ""]
    for nome, _e, pontos, *_ in CRIATURAS:
        L += [f'[node name="{nome}" type="Node3D" parent="PontosInteresse"]', ""]
        for k, (x, z) in enumerate(pontos):
            L += [f'[node name="P{k + 1}" type="Marker3D" parent="PontosInteresse/{nome}"]', f"transform = {pos(x, z)}", ""]
    L += ['[node name="AgendadorIA" type="Node" parent="."]', 'script = ExtResource("sc_agendador")', ""]
    L += ['[node name="Criaturas" type="Node3D" parent="."]', ""]
    for nome, e, pontos, *extra in CRIATURAS:
        x, z = pontos[0]
        L += [f'[node name="{nome}" parent="Criaturas" instance=ExtResource("cn_criatura")]',
              f"transform = {pos(x, z)}", f'especie = ExtResource("mo_{e}")']
        L += ["ancia = true", ""] if extra and extra[0] else [""]
    L += ['[node name="Clima" type="Node3D" parent="."]', 'script = ExtResource("sc_clima")', ""]
    L += ['[node name="Explorador" parent="." instance=ExtResource("cn_explorador")]', ""]
    # Ecos do scanner (travessia-e-bloqueios.md): componente do Explorador só no mundo de Teralume.
    L += ['[node name="Ecos" type="Node" parent="Explorador"]', 'script = ExtResource("sc_ecos")', ""]
    L += ['[node name="Camera" parent="." instance=ExtResource("cn_camera")]', ""]
    L += ['[node name="HUD" type="CanvasLayer" parent="."]', ""]
    L += ['[node name="Reticulo" parent="HUD" instance=ExtResource("cn_reticulo")]', ""]
    cheio = ["layout_mode = 3", "anchors_preset = 15", "anchor_right = 1.0", "anchor_bottom = 1.0",
             "grow_horizontal = 2", "grow_vertical = 2", "mouse_filter = 2"]
    L += ['[node name="HudExploracao" type="Control" parent="HUD"]'] + cheio + ['script = ExtResource("sc_hud")', ""]
    L += ['[node name="BarraScan" parent="HUD" instance=ExtResource("cn_barra")]', ""]
    L += ['[node name="GuiaObjetivos" type="Control" parent="HUD"]'] + cheio + ['script = ExtResource("sc_guia")',
                                                                                 'cena = &"regiao"', ""]
    L += ['[node name="Aviso" type="Label" parent="HUD"]', "anchors_preset = 7", "anchor_left = 0.5", "anchor_top = 1.0",
          "anchor_right = 0.5", "anchor_bottom = 1.0", "offset_left = -400.0", "offset_top = -150.0",
          "offset_right = 400.0", "offset_bottom = -100.0", "grow_horizontal = 2", "grow_vertical = 0",
          "theme_override_font_sizes/font_size = 30", "theme_override_colors/font_color = Color(1, 0.8901961, 0.627451, 1)",
          "theme_override_colors/font_outline_color = Color(0, 0, 0, 1)", "theme_override_constants/outline_size = 8",
          "horizontal_alignment = 1", ""]
    with open(SAIDA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L).rstrip("\n") + "\n")
    print("gravado", SAIDA, "com", len(CRIATURAS), "criaturas")


if __name__ == "__main__":
    main()
