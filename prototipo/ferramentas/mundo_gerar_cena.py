"""Gera prototipo/cenas/mundo/teralume.tscn, cinzas.tscn, mares.tscn e dunas.tscn (plano de regiões, E2: as Encostas de Cinza têm cena própria;
em Teralume o setor Norte é serra, com a passagem para elas no desfiladeiro).
Teralume: a raiz do mundo de Teralume (MundoTeralume), os Nós, as criaturas com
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
SAIDA_CINZAS = os.path.join(RAIZ, "cenas", "mundo", "cinzas.tscn")
SAIDA_MARES = os.path.join(RAIZ, "cenas", "mundo", "mares.tscn")
SAIDA_DUNAS = os.path.join(RAIZ, "cenas", "mundo", "dunas.tscn")

# Nós: id, nome, (x, z). A frente do portal olha para fora do centro (a do central olha para o Norte).
NOS = [
    ("central", "Portal da Clareira", (0.0, 9.0)),
    ("rocha", "Portal da Rocha", (-90.0, 21.0)),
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
    # Colmeia de Rocha (o Talhuno no fundo do cânion).
    ("Rocha_Craguil1", "craguil", [(-80, -30), (-92, -40), (-72, -44)]),
    ("Rocha_Craguil2", "craguil", [(-110, 46), (-120, 36), (-100, 58)]),
    ("Rocha_Talhuno", "talhuno", [(-126, eixo_canion(-126)), (-114, eixo_canion(-114)), (-138, eixo_canion(-138))]),
    ("Rocha_Prismolito1", "prismolito", [(-118, -50), (-130, -40), (-108, -62)]),
    ("Rocha_Prismolito2", "prismolito", [(-136, 34), (-126, 46), (-144, 22)]),
    # Anciãs dos segredos (design/conteudo/mundo-de-teralume.md, "Segredos"; SegredosTeralume): no fim da lista para
    # não mudar a semente das outras. As duas (Braseonte e Abissarca) foram com as regiões delas para as cenas próprias.
]

# Passagens: id, destino, chegada no destino, nome mostrado, (x, z), yaw (a frente +Z local aponta para dentro).
PASSAGENS = [("norte_cinzas", "cinzas", "sul_bosque", "as Encostas de Cinza", (0.0, -80.0), 0.0),
             ("sul_mares", "mares", "norte_bosque", "a Costa das Marés", (0.0, 80.0), math.pi),
             ("leste_dunas", "dunas", "oeste_bosque", "o Mar de Dunas", (80.0, 0.0), -math.pi / 2.0)]

# Placa de setas da Clareira (ferramentas/gerar_placa_rumos.py), em MapaTeralume.PLACA_RUMOS.
PLACA_RUMOS = (4.6, -4.6)

# --- Encostas de Cinza (cena própria; GeografiaCinzas) ------------------------------------------------------------
NOS_CINZAS = [("cinzas", "Portal das Cinzas", (16.0, 86.0), math.pi)]
# Só a anciã é fixa; as outras criaturas vêm da tabela de aparições (dados/regioes/cinzas_aparicoes.tres).
CRIATURAS_CINZAS = [
    ("Cinzas_Braseonte_Ancio", "braseonte", [(0, -104), (2.5, -101), (-2.5, -106)], True),
]
PASSAGENS_CINZAS = [("sul_bosque", "teralume", "norte_cinzas", "o Bosque Sussurrante", (0.0, 112.0), math.pi)]
# --- Costa das Marés (cena própria; GeografiaMares) -------------------------------------------------------------
NOS_MARES = [("mares", "Portal das Marés", (16.0, -88.0), 0.0)]
CRIATURAS_MARES = [
    ("Mares_Abissarca_Ancia", "abissarca", [(-60, 44), (-58, 45.5), (-62, 42.5)], True),
]
PASSAGENS_MARES = [("norte_bosque", "teralume", "sul_mares", "o Bosque Sussurrante", (0.0, -112.0), 0.0)]
APARICOES_MARES = [
    ("P1", (-40, -40), [(-50, -48), (-30, -30)]),
    ("P2", (35, -30), [(45, -38), (26, -22)]),
    ("P3", (-10, -15), [(-20, -22), (0, -8)]),
    ("P4", (60, -10), [(70, -18), (52, -4)]),
    ("P5", (30, 70), [(36, 76), (24, 64)]),
    ("P6", (-25, 75), [(-34, 82), (-16, 68)]),
    ("P7", (10, 84), [(18, 88), (2, 80)]),
    ("P8", (-80, -5), [(-88, 4), (-72, -12)]),
]

# --- Mar de Dunas (cena própria; GeografiaDunas) ----------------------------------------------------------------
NOS_DUNAS = [("dunas", "Portal das Dunas", (-88.0, 16.0), math.pi / 2.0)]
# Nenhuma criatura fixa: todas vêm da tabela de aparições (dados/regioes/dunas_aparicoes.tres).
CRIATURAS_DUNAS = []
PASSAGENS_DUNAS = [("oeste_bosque", "teralume", "leste_dunas", "o Bosque Sussurrante", (-112.0, 0.0), math.pi / 2.0)]
APARICOES_DUNAS = [
    ("P1", (-50, -50), [(-60, -42), (-40, -58)]),
    ("P2", (-30, 45), [(-40, 52), (-20, 38)]),
    ("P3", (0, -15), [(-10, -22), (8, -6)]),
    ("P4", (10, 60), [(20, 66), (0, 54)]),
    ("P5", (20, -70), [(30, -76), (10, -62)]),
    ("P6", (70, -40), [(80, -48), (62, -30)]),
    ("P7", (75, 45), [(84, 52), (66, 38)]),
    ("P8", (90, 0), [(96, -10), (96, 10)]),
]

# Pontos de aparição: nome, (x, z) e os pontos de rotina em volta (o próprio ponto entra como o primeiro).
APARICOES_CINZAS = [
    ("P1", (-60, -40), [(-70, -48), (-52, -30)]),
    ("P2", (-75, 30), [(-84, 40), (-66, 22)]),
    ("P3", (-40, 70), [(-50, 62), (-30, 78)]),
    ("P4", (10, -40), [(18, -48), (2, -32)]),
    ("P5", (25, 20), [(34, 12), (16, 28)]),
    ("P6", (55, -30), [(60, -20), (48, -40)]),
    ("P7", (92, -20), [(98, -30), (86, -10)]),
    ("P8", (-35, -75), [(-44, -68), (-28, -84)]),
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
    gerar(SAIDA, "Teralume", "teralume", NOS, CRIATURAS, PASSAGENS)
    gerar(SAIDA_CINZAS, "Cinzas", "cinzas", NOS_CINZAS, CRIATURAS_CINZAS, PASSAGENS_CINZAS, geografia="cinzas",
          modo_travessia="cinzas", aparicoes=("res://dados/regioes/cinzas_aparicoes.tres", APARICOES_CINZAS))
    gerar(SAIDA_MARES, "Mares", "mares", NOS_MARES, CRIATURAS_MARES, PASSAGENS_MARES, geografia="mares",
          modo_travessia="mares", aparicoes=("res://dados/regioes/mares_aparicoes.tres", APARICOES_MARES))
    gerar(SAIDA_DUNAS, "Dunas", "dunas", NOS_DUNAS, CRIATURAS_DUNAS, PASSAGENS_DUNAS, geografia="dunas",
          modo_travessia="dunas", aparicoes=("res://dados/regioes/dunas_aparicoes.tres", APARICOES_DUNAS))


def gerar(saida, nome_raiz, id_regiao, nos, criaturas, passagens, geografia="", modo_travessia="", aparicoes=None):
    especies = sorted({c[1] for c in criaturas})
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
        ('Script', 'res://scripts/mundo/passagem.gd', 'sc_passagem'),
    ]
    if id_regiao == "teralume":
        ext.append(('PackedScene', 'res://cenas/mundo/placa_rumos.tscn', 'cn_placa'))
    if aparicoes:
        ext.append(('Resource', aparicoes[0], 'tb_aparicoes'))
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
    raiz = [f'[node name="{nome_raiz}" type="Node3D"]', 'script = ExtResource("sc_mundo")', f'id_regiao = &"{id_regiao}"']
    if aparicoes:
        raiz.append('aparicoes = ExtResource("tb_aparicoes")')
    L += raiz + [""]
    L += ['[node name="Ambiente" type="WorldEnvironment" parent="."]', 'environment = SubResource("ambiente")', ""]
    L += ['[node name="Sol" type="DirectionalLight3D" parent="."]',
          "transform = Transform3D(0.5736, 0.6275, -0.5265, 0, 0.6428, 0.766, 0.8192, -0.4394, 0.3687, 0, 30, 0)",
          "light_color = Color(1, 0.95, 0.8, 1)", "light_energy = 1.15", "shadow_enabled = true",
          "directional_shadow_max_distance = 45.0", ""]
    L += ['[node name="Cenario" type="Node3D" parent="." groups=["navegacao_fonte"]]', ""]
    terreno = ['[node name="Terreno" type="StaticBody3D" parent="Cenario"]', 'script = ExtResource("sc_terreno")']
    if geografia:
        terreno.append(f'id_geografia = &"{geografia}"')
    L += terreno + [""]
    L += ['[node name="Enfeites" type="Node3D" parent="Cenario"]', 'script = ExtResource("sc_cenario")', ""]
    L += ['[node name="Nos" type="Node3D" parent="Cenario"]', ""]
    for ident, nome, (x, z), *giro in nos:
        if giro:
            yaw = giro[0]
        elif ident == "central":
            yaw = math.pi
        else:
            d = math.hypot(x, z)
            yaw = math.atan2(x / d, z / d)
        L += [f'[node name="{ident}" parent="Cenario/Nos" instance=ExtResource("cn_no")]',
              f"transform = {transform_yaw(yaw, x, 0, z)}", f'id_no = &"{ident}"', f'nome = "{nome}"', ""]
    if id_regiao == "teralume":
        L += ['[node name="PlacaRumos" parent="Cenario" instance=ExtResource("cn_placa")]',
              f"transform = {pos(*PLACA_RUMOS)}", ""]
    # Bloqueios de travessia (Grota Velha): montados por código; entram na navegação assada (navegacao_fonte).
    trav = ['[node name="Travessia" type="Node3D" parent="." groups=["navegacao_fonte"]]', 'script = ExtResource("sc_travessia")']
    if modo_travessia:
        trav.append(f'modo = &"{modo_travessia}"')
    L += trav + [""]
    # Passagens nas bordas (fluxo-de-cenas.md, regra 9): a altura é posta pelo MundoTeralume ao carregar.
    L += ['[node name="Passagens" type="Node3D" parent="."]', ""]
    for ident, destino, chegada, nome, (x, z), yaw in passagens:
        L += [f'[node name="{ident}" type="Area3D" parent="Passagens"]', f"transform = {transform_yaw(yaw, x, 0, z)}",
              'script = ExtResource("sc_passagem")', f'id_passagem = &"{ident}"', f'destino = &"{destino}"',
              f'chegada_no_destino = &"{chegada}"', f'nome_destino = "{nome}"', ""]
    if aparicoes:
        L += ['[node name="Aparicoes" type="Node3D" parent="."]', ""]
        for nome, (x, z), extras in aparicoes[1]:
            L += [f'[node name="{nome}" type="Marker3D" parent="Aparicoes"]', f"transform = {pos(x, z)}", ""]
            for k, (ex, ez) in enumerate(extras):
                L += [f'[node name="R{k + 1}" type="Marker3D" parent="Aparicoes/{nome}"]',
                      f"transform = {pos(ex - x, ez - z)}", ""]
    L += ['[node name="Navegacao" type="NavigationRegion3D" parent="."]', 'navigation_mesh = SubResource("navmesh")',
          "navigation_layers = 3", ""]
    L += ['[node name="Spawns" type="Node3D" parent="."]', ""]
    L += ['[node name="PontosInteresse" type="Node3D" parent="."]', ""]
    for nome, _e, pontos, *_ in criaturas:
        L += [f'[node name="{nome}" type="Node3D" parent="PontosInteresse"]', ""]
        for k, (x, z) in enumerate(pontos):
            L += [f'[node name="P{k + 1}" type="Marker3D" parent="PontosInteresse/{nome}"]', f"transform = {pos(x, z)}", ""]
    L += ['[node name="AgendadorIA" type="Node" parent="."]', 'script = ExtResource("sc_agendador")', ""]
    L += ['[node name="Criaturas" type="Node3D" parent="."]', ""]
    for nome, e, pontos, *extra in criaturas:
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
    with open(saida, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L).rstrip("\n") + "\n")
    print("gravado", saida, "com", len(criaturas), "criaturas fixas")


if __name__ == "__main__":
    main()
