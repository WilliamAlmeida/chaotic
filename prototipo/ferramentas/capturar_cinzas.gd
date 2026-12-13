extends Node
## Evidência do plano de regiões (E2, 2026-12-13): a cena própria das Encostas de Cinza e o desfiladeiro de Teralume.
## Grava cinzas-*.webp e teralume-desfiladeiro.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_cinzas.tscn -- --saida=C:/caminho/production/qa/evidence

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Preferencias.caminho = "user://captura_cinzas.cfg"
	Preferencias.recarregar()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar"]:
		Preferencias.marcar_licao(id)
	get_tree().create_timer(150.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	var mundo := (load("res://cenas/mundo/cinzas.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(40)
	print("criaturas: ", mundo.lista_criaturas().map(func(c: Criatura) -> String: return String(c.name)))
	# 1) Chegada pela passagem do Bosque, olhando para o Norte (o planalto e o vulcão ao fundo).
	mundo.posicionar_explorador(&"sul_bosque")
	await _olhar(mundo, PI, -0.12, 60)
	await _foto("cinzas-chegada.png")
	# 2) O rio de lava a Leste.
	await _ir(mundo, Vector2(48, -10), -PI * 0.5, -0.2)
	await _foto("cinzas-lava.png")
	# 3) A fenda da fumaça ao Norte.
	await _ir(mundo, Vector2(0, -66), 0.0, -0.15)
	await _foto("cinzas-fenda.png")
	# 4) O campo de cinzas a Oeste.
	await _ir(mundo, Vector2(-30, 10), PI * 0.5, -0.18)
	await _foto("cinzas-campo.png")
	mundo.queue_free()
	await _fisica(5)
	# 5) Teralume: o desfiladeiro da passagem para as Cinzas, visto do Bosque.
	var teralume := (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(teralume)
	(teralume.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(40)
	await _ir(teralume, Vector2(0, -45), 0.0, -0.1)
	await _foto("teralume-desfiladeiro.png")
	get_tree().quit()


func _ir(m: MundoTeralume, xz: Vector2, yaw: float, pitch: float) -> void:
	var p := Vector3(xz.x, m.altura_chao(xz.x, xz.y) + 0.05, xz.y)
	m.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	await _olhar(m, yaw, pitch, 40)


func _olhar(m: MundoTeralume, yaw: float, pitch: float, quadros: int) -> void:
	m.camera.yaw = yaw
	m.camera.pitch = pitch
	await _fisica(quadros)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
