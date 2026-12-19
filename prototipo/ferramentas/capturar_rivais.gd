extends Node3D
## Folha dos seis rivais da Rede (plano de finalização v1, G1): as figuras 3D lado a lado, na mesma luz, de frente,
## em três quartos e no meio do gesto de escolhido; e um close dos rostos. Grava v1-g1-rivais-*.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_rivais.tscn -- --saida=C:/caminho/production/qa/evidence
## Sem --saida, grava em production/qa/evidence do repositório. --tamanho=1280x720 muda a janela.

const ESPACO := 1.35

var _pasta := ""
var _tamanho := Vector2i(1920, 1080)
var _figuras: Array[FiguraDuelista] = []
var _camera: Camera3D


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida=") or arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--tamanho="):
			var partes := arg.get_slice("=", 1).split("x")
			_tamanho = Vector2i(int(partes[0]), int(partes[1]))
	get_window().size = _tamanho
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: get_tree().quit(1))
	_palco()
	var ordem := Dados.npcs_em_ordem()
	for i in ordem.size():
		var f := FiguraDuelista.do_npc(ordem[i])
		f.animar = false
		f.position = Vector3(-(i - (ordem.size() - 1) * 0.5) * ESPACO, 0, 0)
		add_child(f)
		_figuras.append(f)
		_placa(ordem[i], f.position)
	await _rodar()
	get_tree().quit()


func _rodar() -> void:
	_posar(1.3)
	await _de(Vector3(0, 1.25, -9.4), Vector3(0, 0.95, 0), 34.0)
	await _foto("v1-g1-rivais-folha-frente.png")
	for f in _figuras:
		f.rotation.y = deg_to_rad(-35.0)
	await _de(Vector3(0, 1.25, -9.4), Vector3(0, 0.95, 0), 34.0)
	await _foto("v1-g1-rivais-folha-tres-quartos.png")
	for f in _figuras:
		f.rotation.y = 0.0
	for f in _figuras:
		f.posar(1.3, 0.5)
	await _de(Vector3(0, 1.25, -9.4), Vector3(0, 0.95, 0), 34.0)
	await _foto("v1-g1-rivais-folha-gesto.png")
	_posar(0.0)
	for f in _figuras:
		f.rotation.y = deg_to_rad(-20.0)
	await _de(Vector3(0, 1.62, -5.6), Vector3(0, 1.5, 0), 30.0)
	await _foto("v1-g1-rivais-folha-rostos.png")


func _posar(t: float) -> void:
	for f in _figuras:
		f.posar(t)


func _palco() -> void:
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.15, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.52, 0.88)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.45
	amb.environment = env
	add_child(amb)
	var sol := DirectionalLight3D.new()
	# A mesma luz do Salão (cenas/salao.tscn, nó Sol), virada para a frente das figuras (-Z).
	sol.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3(0.81915, 0, 0.57358), Vector3(0.42625, 0.66913,
		-0.60875), Vector3(-0.3838, 0.74314, 0.54812)), Vector3(0, 14, 0))
	sol.light_color = Color(1, 0.9, 0.78)
	sol.light_energy = 0.9
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 6.0
	disco.bottom_radius = 6.0
	disco.height = 0.1
	chao.mesh = disco
	chao.position.y = -0.05
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.34, 0.55)
	chao.material_override = mat
	add_child(chao)
	_camera = Camera3D.new()
	add_child(_camera)


func _placa(npc: NpcDados, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = "%d. %s" % [npc.posicao_escada, npc.nome]
	l.font = Tema.fonte("texto_negrito")
	l.font_size = 30
	l.pixel_size = 0.0035
	l.outline_size = 10
	l.position = pos + Vector3(0, 2.25, 0)
	l.rotation.y = PI
	add_child(l)


func _de(pos: Vector3, alvo: Vector3, fov: float) -> void:
	_camera.fov = fov
	_camera.position = pos
	_camera.look_at(alvo, Vector3.UP)
	for i in 4:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	if _tamanho != Vector2i(1920, 1080):
		nome = "%s-%dx%d.png" % [nome.get_basename(), _tamanho.x, _tamanho.y]
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", nome)
