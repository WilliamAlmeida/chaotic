extends Node
## Evidência do plano de regiões (E4, 2026-12-13): a cena própria do Mar de Dunas e o desfiladeiro Leste de Teralume.
## Grava dunas-*.webp e teralume-desfiladeiro-leste.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_dunas.tscn

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	Preferencias.caminho = "user://captura_dunas.cfg"
	Preferencias.recarregar()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar"]:
		Preferencias.marcar_licao(id)
	get_tree().create_timer(150.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	var mundo := (load("res://cenas/mundo/dunas.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(40)
	print("criaturas: ", mundo.lista_criaturas().map(func(c: Criatura) -> String: return String(c.name)))
	# 1) Chegada pela passagem do Bosque, olhando para as dunas (Leste).
	await _ir(mundo, Vector2(-100, 0), -PI * 0.5, -0.1)
	await _foto("dunas-chegada.png")
	# 2) A ruína do vento, com a porta a Oeste.
	await _ir(mundo, Vector2(8, 8), -PI * 0.55, -0.12)
	await _foto("dunas-ruina.png")
	# 3) O campo de cristais ao Norte.
	await _ir(mundo, Vector2(-10, 10), 0.0, -0.1)
	await _foto("dunas-cristais.png")
	# 4) As ossadas e os restos de ruína ao Sul.
	await _ir(mundo, Vector2(-10, -10), PI, -0.1)
	await _foto("dunas-ossadas.png")
	# 5) O arco de ossada gigante atrás das dunas altas do Leste.
	await _ir(mundo, Vector2(-20, -12), -PI * 0.5, 0.06)
	await _foto("dunas-arco.png")
	mundo.queue_free()
	await _fisica(5)
	# 6) Teralume: o desfiladeiro do Leste com a passagem para as Dunas, visto do Bosque.
	var teralume := (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(teralume)
	(teralume.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _fisica(40)
	await _ir(teralume, Vector2(45, 0), -PI * 0.5, -0.1)
	await _foto("teralume-desfiladeiro-leste.png")
	get_tree().quit()


func _ir(m: MundoTeralume, xz: Vector2, yaw: float, pitch: float) -> void:
	var p := Vector3(xz.x, m.altura_chao(xz.x, xz.y) + 0.05, xz.y)
	m.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	m.camera.yaw = yaw
	m.camera.pitch = pitch
	await _fisica(40)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
