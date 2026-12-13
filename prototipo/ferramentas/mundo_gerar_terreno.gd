extends Node
## Pré-gera o chão e a navegação do mundo de Teralume (rodar de novo sempre que MapaTeralume, as cores das regiões
## em dados/regioes/ ou o cenário com colisão mudarem):
##   godot --headless --path prototipo res://ferramentas/mundo_gerar_terreno.tscn
## Grava em cenas/mundo/: teralume_grade.res (alturas), teralume_terreno_malha.res (malha do chão) e
## teralume_navegacao.res (malha de navegação assada com o chão e as colisões do cenário). Assar o navmesh deste
## mapa na carga passaria do limite de 3 s (fluxo-de-cenas.md); a Regiao usa o recurso salvo.
## --so=terreno pula a navegação; --so=navegacao só reassa a navegação (usa a grade salva).
## Plano de regiões (E1): --geografia=<id> escolhe a GeografiaRegiao (padrão teralume) e --cena=<res://...tscn> a
## cena cujas colisões entram na navegação (padrão: a de Teralume). Os arquivos saem com o prefixo da geografia.

const CENA := "res://cenas/mundo/teralume.tscn"

var _geo: GeografiaRegiao
var _cena := CENA


func _ready() -> void:
	var so := ""
	var id_geo: StringName = &"teralume"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--so="):
			so = arg.get_slice("=", 1)
		elif arg.begins_with("--geografia="):
			id_geo = StringName(arg.get_slice("=", 1))
		elif arg.begins_with("--cena="):
			_cena = arg.get_slice("=", 1)
	_geo = GeografiaRegiao.de(id_geo)
	if so != "navegacao":
		_gerar_terreno()
	if so != "terreno":
		await _assar_navegacao()
	get_tree().quit()


func _gerar_terreno() -> void:
	var t0 := Time.get_ticks_msec()
	var grade := TerrenoTeralume.gerar_grade(_geo)
	print("grade %dx%d em %d ms" % [grade.n, grade.n, Time.get_ticks_msec() - t0])
	_salvar(grade, _geo.caminho_grade())
	t0 = Time.get_ticks_msec()
	var malha := TerrenoTeralume.gerar_malha(grade, _geo.biomas(), _geo)
	print("malha em %d ms" % (Time.get_ticks_msec() - t0))
	_salvar(malha, _geo.caminho_malha())


func _assar_navegacao() -> void:
	if not ResourceLoader.exists(_cena):
		print("sem a cena %s; navegação não assada" % _cena)
		return
	var mundo := (load(_cena) as PackedScene).instantiate() as Node3D
	mundo.set(&"assar_ao_carregar", false)
	add_child(mundo)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var nav := mundo.get_node(^"Navegacao") as NavigationRegion3D
	var molde: NavigationMesh = nav.navigation_mesh
	var navmesh := NavigationMesh.new()
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	navmesh.geometry_source_group_name = &"navegacao_fonte"
	navmesh.geometry_collision_mask = Camadas.TERRENO | Camadas.OBSTACULOS
	if molde != null:
		navmesh.agent_radius = molde.agent_radius
		navmesh.agent_height = molde.agent_height
		navmesh.agent_max_climb = molde.agent_max_climb
		navmesh.agent_max_slope = molde.agent_max_slope
		navmesh.cell_size = molde.cell_size
		navmesh.cell_height = molde.cell_height
		navmesh.region_min_size = molde.region_min_size
	var fonte := NavigationMeshSourceGeometryData3D.new()
	var t0 := Time.get_ticks_msec()
	NavigationServer3D.parse_source_geometry_data(navmesh, fonte, mundo)
	print("fonte da navegação em %d ms" % (Time.get_ticks_msec() - t0))
	t0 = Time.get_ticks_msec()
	NavigationServer3D.bake_from_source_geometry_data(navmesh, fonte)
	print("navegação assada em %d ms: %d polígonos, %d vértices" % [Time.get_ticks_msec() - t0,
			navmesh.get_polygon_count(), navmesh.get_vertices().size()])
	_salvar(navmesh, _geo.caminho_navegacao())
	mundo.queue_free()


func _salvar(recurso: Resource, caminho: String) -> void:
	var erro := ResourceSaver.save(recurso, caminho, ResourceSaver.FLAG_COMPRESS)
	print("salvo ", caminho, ": ", error_string(erro))
